#!/bin/bash
# validate_gaml.sh — GAMLモデルをGAMAヘッドレスでコンパイル検証する(L1相当)。
#
# 用法:
#   bash tools/validate_gaml.sh <model.gaml> [experimentName]
#
# 挙動:
#   GAMAヘッドレスの -xml (モデルをコンパイルしてXML化する)機能を使い、
#   モデルがコンパイル可能か(=構文・型・参照エラーが無いか)を PASS/FAIL で返す。
#   終了コード 0=PASS, 1=FAIL, 2=環境エラー。
#
# 重要な限界:
#   GAMAヘッドレスの -xml は「コンパイルの可否」は返すが、
#   **個々のエラーの行番号・内容は標準出力に出さない**(GAMA 2025.6.4で確認)。
#   詳細なエラー箇所が必要な場合は GAMA GUI の Problems ビューを使うこと。
#   本スクリプトは自動化された「合否ゲート」であって、エラー詳細の表示器ではない。
#   これはL1(構文チェック)に相当する。L2(実行)以上は別途 run_gaml.sh 等で行う。
#
# 前提: GAMA 2025.6.4 が /Applications/Gama 2.app にインストールされていること。
#   別の場所にある場合は環境変数 GAMA_APP で指定する。

set -u

# GAMA_APP / HEADLESS_DIR / gama_headless などのOS差分は gama_env.sh で吸収
. "$(dirname "$0")/gama_env.sh"
HEADLESS="$HEADLESS_DIR/$HEADLESS_LAUNCHER"

MODEL="${1:-}"
EXP="${2:-}"

if [ -z "$MODEL" ]; then
	echo "usage: bash tools/validate_gaml.sh <model.gaml> [experimentName]" >&2
	exit 2
fi
if [ ! -f "$MODEL" ]; then
	echo "ERROR: model file not found: $MODEL" >&2
	exit 2
fi
if [ ! -f "$HEADLESS" ]; then
	echo "ERROR: $HEADLESS_LAUNCHER not found at: $HEADLESS" >&2
	echo "       set GAMA_APP to your GAMA install path." >&2
	exit 2
fi

# experiment名が未指定なら、モデルから gui のexperimentを優先して拾う
# (-xml はbatch experimentを受け付けないため。type: 省略時のデフォルトはgui)
if [ -z "$EXP" ]; then
	# 行頭アンカー必須: コメント中の"experiment ..."を宣言と誤認しないため
	EXP=$(grep -E '^[[:space:]]*experiment[[:space:]]+[A-Za-z_"]' "$MODEL" \
		| grep -vE "type[[:space:]]*:[[:space:]]*(batch|test)" \
		| head -1 | sed -E 's/^[[:space:]]*experiment[[:space:]]+"?([A-Za-z_][A-Za-z0-9_]*)"?.*/\1/')
	# guiが無ければ任意のexperimentで代用(コンパイル検証自体は走る)
	if [ -z "$EXP" ]; then
		EXP=$(grep -E '^[[:space:]]*experiment[[:space:]]+[A-Za-z_"]' "$MODEL" \
			| head -1 | sed -E 's/^[[:space:]]*experiment[[:space:]]+"?([A-Za-z_][A-Za-z0-9_]*)"?.*/\1/')
	fi
	if [ -z "$EXP" ]; then
		echo "ERROR: no experiment found in $MODEL (specify one as 2nd arg)" >&2
		exit 2
	fi
fi

MODEL_ABS=$(cd "$(dirname "$MODEL")" && pwd)/$(basename "$MODEL")
WS=$(mktemp -d /tmp/gama_validate_ws.XXXXXX)
XML_OUT=$(mktemp /tmp/gama_validate_xml.XXXXXX)
LOG=$(mktemp /tmp/gama_validate_log.XXXXXX)

# ヘッドレスはCWD依存があるため headless ディレクトリで実行する
gama_headless -ws "$(to_native "$WS")" -xml "$EXP" "$(to_native "$MODEL_ABS")" "$(to_native "$XML_OUT")" \
	> "$LOG" 2>&1

if grep -q "didn't compile" "$LOG"; then
	echo "FAIL: $MODEL (experiment: $EXP) — コンパイルエラーあり"
	echo "  GAMAヘッドレスはエラー箇所を出力しません。詳細はGAMA GUIのProblemsビューで確認してください。"
	echo "  ログ: $LOG"
	rm -rf "$WS" "$XML_OUT"
	exit 1
elif [ -s "$XML_OUT" ]; then
	echo "PASS: $MODEL (experiment: $EXP) — コンパイル成功 (L1クリア)"
	rm -rf "$WS" "$XML_OUT" "$LOG"
	exit 0
elif grep -q "generate an empty XML" "$LOG"; then
	# batch/test experimentを-xmlに渡すとXML生成は拒否されるが、
	# その段階に到達している時点でコンパイル自体は成功している
	echo "PASS: $MODEL (experiment: $EXP) — コンパイル成功 (L1クリア)"
	echo "  (注: '$EXP' はbatch/test experimentのためXMLは未生成。L1判定には影響なし)"
	rm -rf "$WS" "$XML_OUT" "$LOG"
	exit 0
else
	echo "UNKNOWN: 判定不能。ログを確認してください: $LOG"
	echo "  (XML未生成だが 'didn't compile' メッセージも無し)"
	rm -rf "$WS"
	exit 2
fi
