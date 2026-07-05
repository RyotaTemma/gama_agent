# GAMA Agent 作業規律 (常時適用)

対象: GAMA Platform 2025.6.4 / このリポジトリの詳細設計は docs/architecture.md

## 検証ゲート (GAMLを書いた・直したら必ず)

1. `python3 tools/gama_lint.py <file>` — L1 lint(行番号付き。常駐時0.2秒)。
   **FAILのまま「できた」と報告することは禁止**
2. 可能なら L2 まで: モデルに `headless_check`(type: batch keep_seed: true)+
   abortブロックのL2-ASSERTを付け、`bash tools/run_gaml.sh <file> headless_check`
3. 定型・トラブル対応: docs/headless-guide.md。type: gui はヘッドレス実行不可(ハング)
4. 報告には到達検証レベル(L1/L2/L3)を必ず添える。未検証コードを「動く」と言わない

## Memory記録 (作業を終えるとき必ず)

- 失敗→ `memory/failures/FL-YYYYMMDD-NN.md`、成功→ `memory/successes/SC-...`、
  教訓→ `memory/lessons/LS-...`(各TEMPLATE.mdの書式)
- 記録したら `memory/MEMORY_INDEX.md` に1行追記
- 判断の根拠は `[根拠: KC-xxx, FL-xxx]` 形式で出力に明記。知識のstatus
  (verified/hypothesis/deprecated)を尊重し、hypothesisは断定しない

## 作業前 (GAML関連タスクの開始時)

- `python3 tools/search_index.py "<キーワード>"` で公式モデルIndexを検索
- 関連する `knowledge/cards/KC-*.md` と `memory/` の過去記録を読む
- 当たりが付かないときは `knowledge/CORPUS_NOTES.md`(頻出構文と置き場)

## モデル委任

- Index検索・ファイル確認: Haiku/Exploreサブエージェント
- 定型的なGAML編集・Memory追記: Sonnet
- 生成方針・レビュー判定・知識の昇格/廃止・taxonomy改訂: メインモデル
