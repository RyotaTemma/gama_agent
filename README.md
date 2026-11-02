# GAMA Agent — 自律的に改善するGAML支援エージェント基盤

**対象: GAMA Platform 2025.6.4** / v0.1 (2026-07-06)

GAMLコードの生成・デバッグ・レビュー・リファクタリング・検証・公式モデル検索を支援し、
**使うたびに知識が蓄積・更新される**エージェント基盤です。

## これは何か

```
[1] 公式モデル収集 → [2] GAML解析 → [3] Index生成 → [4] 知識カード化
        ↑                                                    ↓
[7] 知識の更新・廃止 ← [6] 生成/デバッグ/レビューで参照 ← [5] Memory蓄積
```

- **Knowledge**: 公式モデルのIndexと、パターンごとの知識カード(信頼度付き)
- **Memory**: 失敗・成功・修正理由の記録。次回の作業で参照される
- **Prompts**: 生成/デバッグ/レビューの手順書。根拠IDの引用を強制
- **Tools**: GAMLファイルのIndexerと検索CLI(Python、標準ライブラリのみ)

詳細設計は [docs/architecture.md](docs/architecture.md)。

## セットアップ (初回のみ)

### Windows の場合

macOS と同じツールが Git Bash 上で動く(`tools/gama_env.sh` と `gama_lint.py` がOS差分を吸収)。

- GAMA 2025.6.4 を既定の `%LOCALAPPDATA%\Programs\Gama` に入れる(別の場所なら環境変数 `GAMA_APP`)
- Python 3.9+ と Git for Windows(Git Bash)。jq は不要
- `python3` が Microsoft Store のスタブ(何も実行されない)になっている場合は、
  Git Bash で `~/bin/python3` に `exec python "$@"` だけのシムを置くか、`python3` を `python` に読み替える
- **リポジトリは短いパスに置く**(例: `C:\Users\<you>\gama_agent`)。公式モデルは階層が深く、
  Windows の260文字制限に当たるとIndex生成が失敗する
- 公式モデルは GAMA 本体に同梱されているので、手順1は次の1行で済む:

```bash
python3 tools/extract_bundled_models.py   # plugins/*.jar から knowledge/source/ へ展開(約450ファイル)
```

- GAMAサーバーのコールドブートは macOS より遅い(実測約90秒)。2回目以降の lint は1秒未満

### 1. 公式モデルを配置する

GAMA 2025.6.4 の Library models / Test models / Plugin models を `knowledge/source/` 以下にコピーする。

入手方法(いずれか):
- GAMAインストールディレクトリ内の models フォルダからコピー
- GitHub: https://github.com/gama-platform/gama のリポジトリから該当バージョンのモデルを取得

```
knowledge/source/
├── library_models/   # Library models
├── test_models/      # Test models
└── plugin_models/    # Plugin models
```

(サブディレクトリ名は任意。`.gaml` を再帰探索するので構造は自由)

### 2. Indexを生成する

```bash
cd gama_agent
python3 tools/index_gaml.py
# → knowledge/index/models_index.json が生成される
```

### 3. 検索できることを確認する

```bash
python3 tools/search_index.py "predator"
python3 tools/search_index.py "diffuse" --field keywords
```

## 日常の使い方

Claude Code でこのディレクトリを開くと、GAMA関連の依頼で `gaml` スキル
([.claude/skills/gaml/SKILL.md](.claude/skills/gaml/SKILL.md)) が発動する。

| やりたいこと | 依頼の例 | 内部で使われるもの |
|---|---|---|
| 生成 | 「捕食者-被食者モデルをGAMLで書いて」 | prompts/generate.md |
| デバッグ | 「このエラーを直して: ...」 | prompts/debug.md + error-taxonomy |
| レビュー | 「このmodelをレビューして」 | prompts/review.md |
| 検索 | 「gridでdiffuseを使う公式モデルは？」 | tools/search_index.py |

エージェントの出力には判断根拠のID(`KC-xxx` など)が付く。根拠を追いたいときは
`knowledge/cards/` と `memory/` の該当IDのファイルを見る。

## GAMLの検証 (このフォルダ内で完結)

GAMA 2025.6.4本体(`/Applications/Gama 2.app`)を使ったヘッドレス検証を自動化済み。
エージェントはGAMLを書いたら必ずこれを通してから完成報告する(詳細: [docs/headless-guide.md](docs/headless-guide.md))。

```bash
python3 tools/gama_lint.py <model.gaml>               # L1: lint(行番号付きエラー。常駐時0.2秒)
bash tools/run_gaml.sh <model.gaml> headless_check    # L2: 実行検証+アサーション機械判定
bash tools/validate_gaml.sh <model.gaml>              # L1のフォールバック(合否のみ・毎回20秒)
```

## 重要な規律

- **未検証コードは「動く」と言わない。** 知識には信頼度がある: `hypothesis`(未検証) / `verified`(2025.6.4で実行確認済み) / `deprecated`(廃止)。新しい知識は必ず hypothesis から始まる。昇格条件は [docs/validation-protocol.md](docs/validation-protocol.md)
- **作業のたびにMemoryが増える。** 記録の書き方は [docs/memory-design.md](docs/memory-design.md)。溜まったMemoryを知識カードに昇格・整理する手順は [docs/self-improvement-loop.md](docs/self-improvement-loop.md)(日次5分・週次30分・月次1時間の想定)

## ディレクトリ構成

```
gama_agent/
├── README.md               # 本ファイル
├── SUMMARY.md              # 初回構築時の成果と次の作業
├── docs/                   # 設計文書(architecture / memory / knowledge /
│                           #   error-taxonomy / validation / self-improvement)
├── prompts/                # system-prompt / generate / debug / review
├── knowledge/
│   ├── source/             # ★公式モデルをここに置く(初期状態は空)
│   ├── cards/              # 知識カード KC-xxx
│   └── index/              # Indexer出力
├── memory/                 # failures(FL) / successes(SC) / lessons(LS) + INDEX
├── tools/                  # index_gaml.py / search_index.py
└── .claude/skills/gaml/    # Claude Code用スキル
```

## 既知の制限

- **Indexerは正規表現ベース**(v0.2: .gaml/.experiment対応、キーワードは実コーパス頻度で選定)。ネストしたブロックや複数行宣言で誤検出しうる(詳細は tools/index_gaml.py 冒頭)。正式なparserへの置換は将来課題
- **GAMA実行との自動連携は無い**。検証はGAMA Editor/headlessでの手動実行(手順は validation-protocol.md)
- 知識カードKC-001〜009は公式コード逐語抜粋によりverified。ただし実行時挙動(reflex実行順等)の一部は未検証のままカード内に明記。コーパスの実態は [knowledge/CORPUS_NOTES.md](knowledge/CORPUS_NOTES.md) 参照
