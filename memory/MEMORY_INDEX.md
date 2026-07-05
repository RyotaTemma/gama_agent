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

（記録なし）

## successes

- [SC-20260706-01] successes | 基盤v0.1構築、Indexer→検索を公式テストモデル7件で検証成功 | 関連: KC-001, KC-002, KC-003, LS-20260706-01

## lessons

- [LS-20260706-01] lessons | Index結果が不自然でもバグと即断せず原本の.gamlと突き合わせる | 関連: SC-20260706-01
