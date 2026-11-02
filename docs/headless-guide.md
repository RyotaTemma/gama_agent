# GAMAヘッドレス検証ガイド (LLMエージェント向け)

このフォルダ内の材料だけで、GAMLコードのコンパイル検証(L1)と実行検証(L2)ができる。
**GAMLコードを書いた・直したら、必ずこの2つを通してから「できた」と言うこと。**

## 前提

- GAMA Platform 2025.6.4 が `/Applications/Gama 2.app` にインストールされていること
  (別の場所なら環境変数 `GAMA_APP` で指定: `GAMA_APP="/path/to/Gama.app" bash tools/...`)
- Windows では `%LOCALAPPDATA%\Programs\Gama` が既定。`bash tools/...` は Git Bash から実行する
  (OS差分は `tools/gama_env.sh`。初回のサーバー起動は約90秒)
- 1回の実行に**最低20秒**かかる(JVM+全プラグインのコールドブート)。連続で何度も叩かず、
  修正をまとめてから検証する

## L1: コンパイル検証 (lint) — まずこれを使う

```bash
python3 tools/gama_lint.py <model.gaml>
# PASS: ... コンパイル成功 (L1クリア)                     → exit 0
# FAIL: ... コンパイルエラー N件
#   <file>:<行番号>: <エラーメッセージ>  [エラーコード]    → exit 1
```

- **行番号・メッセージ・エラーコード付き**で全エラーが出る(本物のlint)
- 所要: 初回のみ約20秒(GAMAサーバー自動起動)、**2回目以降は約0.2秒**。
  サーバーは常駐する。明示的に止めたいときは `python3 tools/gama_lint.py --stop`
- `--json` でJSON出力(機械処理用)
- 仕組み: GAMAサーバー(`gama-headless.sh -socket`)にWebSocketで接続し、
  実在しないexperiment名でloadを送る。コンパイルエラーなら構造化エラー配列が、
  成功なら「experimentが無い」応答が返る(詳細はgama_lint.py冒頭のdocstring)

### フォールバック(Pythonやサーバーに問題があるとき)

```bash
bash tools/validate_gaml.sh <model.gaml>   # 合否のみ・毎回約20秒・エラー箇所は出ない
```

## L2: 実行検証 (数百サイクル走らせて挙動を観測)

```bash
bash tools/run_gaml.sh <model.gaml> <batch実験名> [timeout秒(既定120)]
# PASS: 完走・実行時エラーなし (L2クリア)  → exit 0
# FAIL: 実行時エラーを検出                → exit 1
# TIMEOUT: 強制終了                       → exit 3
```

- **`type: gui` のexperimentは実行できない**(ヘッドレスでは描画待ちでハングする。
  ツール側で拒否される)。モデルに**L2専用のbatch experimentを追加**すること:

```gaml
// L2検証用の定型: displayなし、until:で必ず止まる、keep_seedで再現性を確保
experiment headless_check type: batch keep_seed: true until: (cycle >= 300) or (<終了条件>) {
	init { headless_mode <- true; }
}
```

```gaml
// globalに置く定型: シード固定・観測レポート・終了時の自己検査
float seed <- 42.0;        // 乱数シード固定(keep_seed: trueと併用で毎回同一結果)
bool headless_mode <- false;

reflex headless_report when: headless_mode and every(50 #cycle) {
	write "[L2] cycle=" + cycle + " <観測したい値をここに>";
}

// abortブロックはシミュレーション終了時に必ず実行される(公式機能)。
// L2-ASSERT-FAIL 行があると run_gaml.sh が自動でFAILを返す(機械判定)
abort {
	if (headless_mode) {
		if (<満たすべき条件>) { write "L2-ASSERT-OK: <説明>"; }
		else { write "L2-ASSERT-FAIL: <何が期待と違うか>"; }
	}
}
// 注意: `do pause` はheadless_mode時に実行しないこと(ハング要因)
```

- run_gaml.sh は `[L2]` write出力と `L2-ASSERT-OK/FAIL` を表示し、**FAILが1件でもあれば
  終了コード1を返す**(機械判定)。アサーションが無いモデルではPASSは「クラッシュしない」
  ことしか保証しないため、abortブロックの自己検査を必ず書くこと。
  実例: ドロケイで「警察が遅く逮捕0件」(FL-20260706-04)と「脱獄の二重カウント」
  (update:変数の鮮度バグ、FL-20260706-05)をこの仕組みが検出した

## 完了報告の規律

| 到達レベル | 言ってよい表現 |
|---|---|
| L1のみPASS | 「コンパイルは通る(L1)。実行挙動は未確認」 |
| L2 PASS | 「実行時エラーなく完走する(L2)。挙動の詳細確認はGUIで」 |
| L2出力で挙動確認 | 「◯◯の挙動を出力で確認済み(L3相当の根拠: [L2]ログ)」 |

L1すら通していないコードを「できました」と報告することは**禁止**(system-prompt.md 絶対規律)。

## トラブルシューティング

- **ハングした/終わらない**: run_gaml.shはtimeoutで自動強制終了する。手動で残った場合は
  `pkill -f gama-headless.sh; pkill -f equinox.launcher`
- **`generate an empty XML` エラー**: `-xml` にbatch experimentを渡したときの正常な拒否。
  validate_gaml.shは正しくPASS判定する(コンパイル自体は成功している)
- **GAMA本体が見つからない**: `GAMA_APP` 環境変数を設定
- 既知の教訓の全記録: `memory/lessons/LS-20260706-04.md`, `memory/failures/FL-20260706-03.md`
