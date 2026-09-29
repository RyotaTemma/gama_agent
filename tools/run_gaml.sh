#!/bin/bash
# run_gaml.sh — GAMLモデルをGAMAヘッドレスで実行するL2検証ランナー。
#
# 用法:
#   bash tools/run_gaml.sh <model.gaml> <experimentName> [timeoutSec]
#
#   <experimentName> は type: batch または type: test のexperimentであること。
#   timeoutSec のデフォルトは 120秒(JVM起動の約20秒を含む)。
#
# 挙動:
#   gama-headless.sh -batch <exp> <model> を実行し、
#   - 実行が完走したか(タイムアウト/クラッシュしなかったか)
#   - 実行時例外が出ていないか
#   を判定して PASS/FAIL を返す。モデル内の write 文の出力(進捗レポート)を表示するので、
#   呼び出し側(人間/LLMエージェント)はそれを見て挙動の妥当性(L3)を判断する。
#
# ガード(LS-20260706-04の教訓):
#   1. type: gui のexperimentは実行を拒否する。ヘッドレスでは画面描画待ちでハングするため。
#      L2検証には displayを持たない type: batch / test のexperimentをモデルに追加すること。
#   2. タイムアウトで必ずプロセスツリーを強制終了する(ハング対策)。
#
# 終了コード: 0=PASS, 1=FAIL(実行時エラー), 2=環境/引数エラー, 3=タイムアウト

set -u

GAMA_APP="${GAMA_APP:-/Applications/Gama 2.app}"
HEADLESS_DIR="$GAMA_APP/Contents/headless"

MODEL="${1:-}"
EXP="${2:-}"
TIMEOUT="${3:-120}"

if [ -z "$MODEL" ] || [ -z "$EXP" ]; then
	echo "usage: bash tools/run_gaml.sh <model.gaml> <experimentName> [timeoutSec]" >&2
	exit 2
fi
if [ ! -f "$MODEL" ]; then
	echo "ERROR: model file not found: $MODEL" >&2; exit 2
fi
if [ ! -f "$HEADLESS_DIR/gama-headless.sh" ]; then
	echo "ERROR: gama-headless.sh not found under: $GAMA_APP" >&2
	echo "       set GAMA_APP to your GAMA .app path." >&2; exit 2
fi

# --- ガード1: experimentの存在と型を確認(gui実行はハングするため拒否) ---
# 行頭アンカー必須: コメント中の言及(例: ヘッダの検証記録)を宣言と誤認しないため
EXP_DECL=$(grep -E "^[[:space:]]*experiment[[:space:]]+\"?${EXP}\"?([[:space:]]|\{)" "$MODEL" | head -1)
if [ -z "$EXP_DECL" ]; then
	echo "ERROR: experiment '$EXP' not found in $MODEL" >&2; exit 2
fi
if ! echo "$EXP_DECL" | grep -qE "type[[:space:]]*:[[:space:]]*(batch|test)"; then
	echo "REFUSED: experiment '$EXP' は type: batch/test ではありません。" >&2
	echo "  GUI experimentのヘッドレス実行はハングします(LS-20260706-04)。" >&2
	echo "  displayを持たない 'experiment <name> type: batch until: (...)' をモデルに追加してください。" >&2
	exit 2
fi

MODEL_ABS=$(cd "$(dirname "$MODEL")" && pwd)/$(basename "$MODEL")
WS=$(mktemp -d /tmp/gama_run_ws.XXXXXX)
LOG=$(mktemp /tmp/gama_run_log.XXXXXX)

echo "RUN : $MODEL (experiment: $EXP, timeout: ${TIMEOUT}s)"
( cd "$HEADLESS_DIR" && bash ./gama-headless.sh -ws "$WS" -batch "$EXP" "$MODEL_ABS" ) \
	> "$LOG" 2>&1 &
PID=$!

# --- ガード2: タイムアウト監視(ハングしたら必ず殺す) ---
ELAPSED=0
while kill -0 "$PID" 2>/dev/null; do
	if [ "$ELAPSED" -ge "$TIMEOUT" ]; then
		pkill -TERM -P "$PID" 2>/dev/null; kill -TERM "$PID" 2>/dev/null
		sleep 2
		pkill -KILL -P "$PID" 2>/dev/null; kill -KILL "$PID" 2>/dev/null
		echo "TIMEOUT: ${TIMEOUT}秒以内に終了せずプロセスを強制終了しました(ハングの可能性)。"
		echo "  ログ: $LOG"
		rm -rf "$WS"
		exit 3
	fi
	sleep 1
	ELAPSED=$((ELAPSED + 1))
done
wait "$PID"; RC=$?

# --- 判定 ---
# 起動ノイズ(プラグインロード等)を除いた実行部分のエラーを検出
# "^Runtime error:" はスタックトレース無しで出ることがある(例: CRS不整合でinit中断, FL-20260929-02)
RUNTIME_ERRORS=$(grep -aiE "exception|error in|GamaRuntimeException|java\.lang\.|^Runtime error:" "$LOG" \
	| grep -viE "loaded in|done in|built in|error_log|enable" | head -10)

echo "--- モデルからの出力(write文) ---"
MODEL_OUTPUT=$(grep -aE "^\[|ゲーム終了|L2-ASSERT|^GAMA.*simulation|Simulation.*duration" "$LOG" | head -40)
[ -n "$MODEL_OUTPUT" ] && echo "$MODEL_OUTPUT"
echo "---------------------------------"

ASSERT_FAILS=$(grep -ac "L2-ASSERT-FAIL" "$LOG")
ASSERT_OKS=$(grep -ac "L2-ASSERT-OK" "$LOG")

if [ -n "$RUNTIME_ERRORS" ]; then
	echo "FAIL: 実行時エラーを検出 (L2不合格)"
	echo "$RUNTIME_ERRORS"
	echo "  完全なログ: $LOG"
	rm -rf "$WS"
	exit 1
elif [ "$RC" -ne 0 ]; then
	echo "FAIL: 異常終了 (exit=$RC)。ログ: $LOG"
	rm -rf "$WS"
	exit 1
elif [ "$ASSERT_FAILS" -gt 0 ]; then
	echo "FAIL: 挙動アサーション失敗 ${ASSERT_FAILS}件 (L2完走したが挙動が不正 = L3不合格)"
	echo "  完全なログ: $LOG"
	rm -rf "$WS"
	exit 1
else
	echo "PASS: 完走・実行時エラーなし (L2クリア / アサーションOK ${ASSERT_OKS}件)"
	if [ "$ASSERT_OKS" -eq 0 ]; then
		echo "  ※このモデルには L2-ASSERT が無い。abortブロックでの自己検査追加を推奨"
		echo "    (定型: docs/headless-guide.md)。挙動の正しさは上記write出力で目視判断すること。"
	fi
	if [ -z "$MODEL_OUTPUT" ]; then
		# keep the log: empty output usually means init aborted silently
		echo "  ※WARNING: モデル出力が0行。initで中断した可能性がある(ログ: $LOG)"
		rm -rf "$WS"
		exit 0
	fi
	rm -rf "$WS" "$LOG"
	exit 0
fi
