# GAMAヘッドレス検証ガイド (LLMエージェント向け)

このフォルダ内の材料だけで、GAMLコードのコンパイル検証(L1)と実行検証(L2)ができる。
**GAMLコードを書いた・直したら、必ずこの2つを通してから「できた」と言うこと。**

## 前提

- GAMA Platform 2025.6.4 が `/Applications/Gama 2.app` にインストールされていること
  (別の場所なら環境変数 `GAMA_APP` で指定: `GAMA_APP="/path/to/Gama.app" bash tools/...`)
- 1回の実行に**最低20秒**かかる(JVM+全プラグインのコールドブート)。連続で何度も叩かず、
  修正をまとめてから検証する

## L1: コンパイル検証 (lintに相当)

```bash
bash tools/validate_gaml.sh <model.gaml>
# PASS: ... コンパイル成功 (L1クリア)    → exit 0
# FAIL: ... コンパイルエラーあり          → exit 1
```

- 所要 約20秒
- **エラーの行番号・内容は出ない**(GAMAヘッドレスの仕様)。FAILしたら:
  1. `docs/error-taxonomy.md` で分類の当たりを付ける
  2. 怪しい構文を `knowledge/source/` の公式コーパスとgrepで突き合わせる
     (実例: `reflex catch` → catchは予約語だった。FL-20260706-03)
  3. 直したら再度L1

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
// L2検証用の定型: displayなし、until:で必ず止まる、進捗をwriteで出す
experiment headless_check type: batch until: (cycle >= 300) or (<終了条件>) {
	init { headless_mode <- true; }
}
```

```gaml
// globalに置く定型: 観測用フラグとレポート
bool headless_mode <- false;
reflex headless_report when: headless_mode and every(50 #cycle) {
	write "[L2] cycle=" + cycle + " <観測したい値をここに>";
}
// 注意: `do pause` はheadless_mode時に実行しないこと(ハング要因)
```

- run_gaml.sh は `[L2]` で始まるwrite出力を表示する。**PASSは「クラッシュしない」ことしか
  保証しない。** 出力の数値が意図通りに変化しているか(L3)を必ず目で確認すること。
  実例: ドロケイ初版はL2 PASSだが300サイクルで逮捕0件 → 警察が泥棒より遅い設計ミスを
  この出力から発見した(FL-20260706-04)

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
