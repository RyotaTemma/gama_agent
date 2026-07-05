# Memory Index

`memory/failures/`, `memory/successes/`, `memory/lessons/` に記録した全Memoryの1行サマリ一覧。
新規Memoryを作成したら、同じセッション内で該当セクションの末尾に追記すること（手順は `docs/memory-design.md` 第5節）。

## 書式

1行1件、以下の形式で記述する。

```
- [ID] 種別 | 一言サマリ | 関連: KC-xxx, FL-xxxxxxxx-xx, ...
```

- `ID`: `FL-YYYYMMDD-NN` / `SC-YYYYMMDD-NN` / `LS-YYYYMMDD-NN`
- `種別`: `failures` / `successes` / `lessons`
- `一言サマリ`: 本文を読まなくても内容が推測できる程度の具体性を持たせる（例: 「reflexの二重定義でコンパイル失敗」）
- `関連`: 対象Memoryファイルのfrontmatter `related`（および`supersedes`）と一致させる。関連が無ければ `関連: なし`

追記は末尾追加を基本とする。既存行の書き換えは、対象Memoryのstatus変化（failureがresolvedになった等）でサマリ文言を更新する場合に限る。

## failures

- [FL-20260706-01] failures | 公式モデル配置がmacOSエイリアスで実体9割欠け、Index7件のみ(resolved) | 関連: LS-20260706-02, SC-20260706-01
- [FL-20260706-02] failures | Indexerが.gamlのみ対象で.experiment29件を取りこぼし(resolved) | 関連: FL-20260706-01
- [FL-20260706-03] failures | ドロケイのreflex catchが予約語衝突でコンパイル失敗、arrestにリネームで解決(resolved) | 関連: LS-20260706-04, KC-002
- [FL-20260706-04] failures | L2 PASSでも逮捕0件=警察が泥棒より遅い挙動バグ。[L2]定点観測で発見(resolved) | 関連: FL-20260706-03, SC-20260706-02
- [FL-20260706-05] failures | update:変数の鮮度バグで脱獄二重カウント。L2アサーションが検出(resolved) | 関連: SC-20260706-02, KC-002

## successes

- [SC-20260706-01] successes | 基盤v0.1構築、Indexer→検索を公式テストモデル7件で検証成功 | 関連: KC-001, KC-002, KC-003, LS-20260706-01
- [SC-20260706-02] successes | 初のL2検証済みモデル(ドロケイ)完成、L1/L2検証パイプライン確立 | 関連: FL-20260706-03, FL-20260706-04, LS-20260706-04, KC-003, KC-007
- [SC-20260706-03] successes | GAMAサーバー経由で行番号付きlint実現(常駐0.2秒、従来比100倍) | 関連: LS-20260706-05, LS-20260706-04, FL-20260706-03
- [SC-20260706-04] successes | 旧 CityScope 系5モデルを GAMA 2025.6.4 向けに互換修正し L1 コンパイル成功 | 関連: LS-20260706-06, SC-20260706-03

## lessons

- [LS-20260706-01] lessons | Index結果が不自然でもバグと即断せず原本の.gamlと突き合わせる | 関連: SC-20260706-01
- [LS-20260706-02] lessons | データ配置は件数とfileコマンドで実体確認する(エイリアス/拡張子の思い込み対策) | 関連: FL-20260706-01, FL-20260706-02
- [LS-20260706-03] lessons | LLM事前知識のカードには実在しない構文が混入しうる(KC-003のtype:memorize捏造をコーパス調査で検出・除去) | 関連: KC-003, LS-20260706-01
- [LS-20260706-04] lessons | GAMAヘッドレス: L1検証可(エラー箇所は非表示)/GUI experimentのL2実行はハング/起動20秒 | 関連: FL-20260706-03
- [LS-20260706-05] lessons | GAMAサーバーモード実測知識(lint原理/gui無応答/スペースパス/update:鮮度) | 関連: SC-20260706-03, LS-20260706-04, FL-20260706-05
- [LS-20260706-06] lessons | 旧 GAML 移植では inline parameter 宣言と旧 display facet(camera/rotate/synchronized)を優先点検する | 関連: SC-20260706-04, SC-20260706-03
