# GAMA Agent 全体設計 (v0.2)

対象: GAMA Platform **2025.6.4** / GAML言語
最終更新: 2026-07-09

## 1. 目的

GAMLコードの **生成・デバッグ・レビュー・リファクタリング・検証・公式モデル検索** を支援するエージェント基盤。
単なるプロンプト集ではなく、**使うたびに賢くなる循環**を持つ:

```
[1] 公式モデル収集 → [2] GAML解析 → [3] Index生成 → [4] 知識カード化
        ↑                                                    ↓
[7] 知識の更新・廃止 ← [6] 生成/デバッグ/レビューで参照 ← [5] Memory蓄積
```

## 2. ディレクトリ構成

```
gama_agent/
├── README.md                     # 入口。運用手順はここから
├── SUMMARY.md                    # 今夜の成果・未完成・次の作業
├── docs/
│   ├── architecture.md           # 本ファイル。全体設計と規約
│   ├── memory-design.md          # Memory設計
│   ├── knowledge-design.md       # Knowledge設計
│   ├── error-taxonomy.md         # GAMLエラー分類
│   ├── validation-protocol.md    # 検証プロトコル
│   └── self-improvement-loop.md  # 自己改善ループの運用手順
├── prompts/
│   ├── system-prompt.md          # GAMA AgentのSystem Prompt
│   ├── generate.md               # GAML生成用
│   ├── debug.md                  # デバッグ用
│   └── review.md                 # レビュー用
├── knowledge/
│   ├── source/                   # ★公式モデル置き場 (Library/Test/Plugin models)
│   ├── cards/                    # 知識カード (.md) ※活性セット(active)。作業前読込・検索対象
│   │   └── TEMPLATE.md
│   ├── archive/                  # deprecated化した知識カードの退避先(削除せず移動)
│   └── index/                    # Indexer出力 (models_index.json)
├── memory/
│   ├── failures/                 # 失敗記録
│   ├── successes/                # 成功記録
│   ├── lessons/                  # 修正理由・教訓
│   ├── archive/                  # 要約化・老朽化したMemoryの退避先(削除せず移動)
│   └── MEMORY_INDEX.md           # Memory一覧(1行1件, activeのみ)
├── tools/
│   ├── index_gaml.py             # GAMLモデルIndexer
│   └── search_index.py           # Index検索CLI
└── .claude/skills/gaml/SKILL.md  # Claude Code用Skill
```

## 3. ID・トレーサビリティ規約 (全ファイル共通)

エージェントの判断根拠を後から追跡できるよう、全知識・記憶に一意IDを振る。

| 種別 | ID形式 | 例 |
|---|---|---|
| 知識カード | `KC-<連番3桁>` | `KC-001` |
| 失敗記録 | `FL-<YYYYMMDD>-<連番2桁>` | `FL-20260706-01` |
| 成功記録 | `SC-<YYYYMMDD>-<連番2桁>` | `SC-20260706-01` |
| 教訓 | `LS-<YYYYMMDD>-<連番2桁>` | `LS-20260706-01` |

**引用規約**: エージェントが生成・デバッグ・レビューの出力を出すとき、判断に使った知識は
`[根拠: KC-001, FL-20260706-01]` の形で出力末尾に明記する。根拠ゼロの断定は禁止。

## 4. 知識の信頼度ステータス (必須)

GAMA 2025.6.4 で実行検証していない知識を「事実」と混ぜないための3値:

- `verified` — GAMA 2025.6.4 で実行確認済み、または公式モデルのコードそのもの
- `hypothesis` — ドキュメント・過去バージョン知識・推測に基づく。**未検証**
- `deprecated` — 誤りと判明、または古くなった知識。削除せず理由を残して廃止し、活性セットから `knowledge/archive/`(Memoryは`memory/archive/`)へ物理移動する(詳細は knowledge-design.md §3 / self-improvement-loop.md)

**原則: 新規知識はすべて `hypothesis` で始まり、validation-protocol.md の手順を経てのみ `verified` に昇格する。**

## 5. Index形式 (Indexer ⇔ 検索CLI ⇔ エージェントの共通契約)

`knowledge/index/models_index.json`:

```json
{
  "generated_at": "2026-07-06T01:42:00",
  "gama_version": "2025.6.4",
  "indexer_version": "0.1",
  "models": [
    {
      "file": "knowledge/source/Library models/.../Ants.gaml",
      "model_name": "ants",
      "imports": [],
      "species": [
        {"name": "ant", "parent": null, "skills": ["moving"],
         "reflexes": ["wander", "carry_food"], "actions": [], "aspects": ["default"]}
      ],
      "grids": ["ant_grid"],
      "experiments": [{"name": "ants_gui", "type": "gui"}],
      "global_vars": ["nb_ants", "evaporation_rate"],
      "keywords": ["diffuse", "grid", "pheromone"],
      "loc": 120
    }
  ]
}
```

- キーはすべて英語。値のうち自由記述は日本語可。
- Indexerは**正規表現ベースの軽量解析**(v0.1)。限界は tools/index_gaml.py 冒頭と README に明記。

## 6. 知識カード形式 (frontmatter規約)

```markdown
---
id: KC-001
title: <短い日本語タイトル>
status: verified | hypothesis | deprecated
gama_version: "2025.6.4"
sources:
  - <公式モデルのファイルパス or URL>
related: [KC-002, FL-20260706-01]
supersedes: KC-000        # このカードが置き換えた旧カードID。無ければ省略 or null
superseded_by: null       # このカードを置き換えた新カードID。無ければ省略 or null
created: 2026-07-06
updated: 2026-07-06
last_used: "2026-07"      # 最後に [根拠: KC-xxx] で引用された年月。未使用なら created と同じ
use_count: 0              # 引用回数の目安（整数）
---
## パターン
<何をするときのパターンか>
## GAMLコード
<最小の例>
## 落とし穴
<既知の注意点>
## 検証状況
<verified なら実行確認の内容。hypothesis なら何が未確認か>
```

## 7. 処理フロー (エージェントの動き方)

### 生成 (prompts/generate.md)
1. `search_index.py` で類似の公式モデルを検索 → 該当カード・Memoryを読む
2. 参照した KC/FL/SC/LS を明記してコードを生成
3. 未検証構文は「hypothesis由来」と明記。「動く」と断言しない
4. 結果(成功/失敗)を Memory に記録

### デバッグ (prompts/debug.md)
1. エラーを error-taxonomy.md で分類
2. 同型の失敗を memory/failures/ から検索
3. 修正案を提示、修正理由を lessons に記録

### レビュー (prompts/review.md)
1. Index上の類似モデルと比較し、公式の書き方との乖離を指摘
2. 指摘には必ず根拠ID
3. 新パターン発見時は知識カード化を提案

### 学習更新 (docs/self-improvement-loop.md)
- セッション終了時に Memory 追記 → 定期的にカード昇格/廃止判定

## 8. モデル委任方針 (Claude Code運用時)

- Index検索・ファイル確認: Haiku/Exploreサブエージェント
- 定型的なGAML編集・カード追記: Sonnet
- 生成コードのレビュー・知識の昇格/廃止判定: Opus以上
- 設計変更・Error Taxonomy改訂: Fable

## 9. v0.1の既知の限界

- Indexerは正規表現ベース。ネストした species、複数行文、文字列内キーワードを誤検出しうる
- knowledge/source/ は空。公式モデル群の配置はユーザー作業(README参照)
- 知識カードの初期セットは少数、大半が `hypothesis`
- GAMA実行環境との自動連携(ヘッドレス実行での検証自動化)は未実装 → validation-protocol.md では手動手順を定義
