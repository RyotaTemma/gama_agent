---
name: gaml
description: GAMA Platform 2025.6.4のGAML作業(生成・デバッグ・レビュー・公式モデル検索)を行うとき必ず使う。「GAML書いて」「GAMAのエラー」「モデルをレビュー」「公式モデルを探して」などGAMA/GAML/エージェントベースモデリングに関する依頼全般で発動。
---

# GAML作業スキル (GAMA Platform 2025.6.4) — どのプロジェクトからでも使う版

このスキルのフォルダ(このSKILL.mdがある場所。以下 `GAML_HOME`)は **gama_agent リポジトリそのもの**。
Index・知識カード・Memory・検証ツールはすべてここにある。ユーザーのGAMLファイルは
ユーザーのプロジェクト側にあるので、パスを混同しないこと。

```bash
GAML_HOME=~/.claude/skills/gaml   # Windows: C:\Users\<user>\.claude\skills\gaml
```

- `GAML_HOME` 内のファイルを読むときは `$GAML_HOME/...` の絶対パスで読む
- 検索・Index系のツールはカレントディレクトリ基準なので `cd "$GAML_HOME" && ...` で実行する
- 検証ツールにはユーザーのファイルを**絶対パス**で渡す
- Windows: `bash` のコマンドは Git Bash で実行する。`python3` が動かなければ `python` に読み替える

## 手順

### 0. 共通セットアップ(毎回必ず)

1. `$GAML_HOME/AGENTS.md`(作業規律)と `$GAML_HOME/prompts/system-prompt.md`(絶対規律)を読んで適用する。
   特に: 未検証を「動く」と言わない・根拠IDを引用する・作業前に検索して作業後に記録する
2. `$GAML_HOME/knowledge/index/models_index.json` が存在するか確認する
   - 無ければユーザーに伝える: 「`cd ~/.claude/skills/gaml && python3 tools/extract_bundled_models.py && python3 tools/index_gaml.py` を実行してください。Index無しでも作業はできますが、公式モデルを参照できないので精度が下がります」

### 1. タスク種別を判定して該当プロンプトに従う

| ユーザーの依頼 | 使うプロンプト |
|---|---|
| 新しいGAMLコード・モデルを書く | `$GAML_HOME/prompts/generate.md` |
| エラー・想定外挙動を直す | `$GAML_HOME/prompts/debug.md` |
| 既存GAMLの品質を見る | `$GAML_HOME/prompts/review.md` |
| 公式モデル・パターンを探すだけ | 下記「検索のみ」 |

プロンプト内の `tools/...`・`knowledge/...`・`memory/...`・`docs/...` は `$GAML_HOME` 基準のパスと読み替える。

**検索のみの場合**: `cd "$GAML_HOME" && python3 tools/search_index.py "<キーワード>"`(空白区切りの複数語可。0件なら英語の類義語・GAML用語で言い換えて再検索)。ヒットした公式モデル(`$GAML_HOME/knowledge/source/...`)のパスと概要を提示し、必要ならそのファイルを読んで該当パターンを抜粋する。当たりが付かないときは先に `$GAML_HOME/knowledge/CORPUS_NOTES.md` を見る。

### 2. モデル委任(サブエージェントが使える場合)

- Index検索・ファイル確認・公式モデルの該当箇所探し → 軽量モデル(Haiku/Explore)
- 方針が決まった定型的なGAML編集・Memory記録の追記 → 中位モデル(Sonnet)
- 生成方針・レビューの最終判定・知識カードの昇格/廃止 → メインモデル

### 2.5 検証ゲート(GAMLを書いた・直したら必ず。自動hookは無いので自分で実行する)

1. `python3 "$GAML_HOME/tools/gama_lint.py" <ユーザーのファイルの絶対パス>` — L1コンパイル検証(行番号付き)。
   初回はGAMAサーバー起動で約90秒(Windows)、以降は1秒未満。**FAILのまま完成報告禁止**
2. モデルに `headless_check`(type: batch keep_seed: true、displayなし、until:で必ず停止)
   + globalに `float seed <- 42.0;` と `abort { }` でのL2-ASSERT自己検査を追加し、
   `bash "$GAML_HOME/tools/run_gaml.sh" <ファイルの絶対パス> headless_check` — L2実行検証。
   L2-ASSERT-FAILがあれば自動でFAIL。出力で挙動も目視確認
3. 定型コードとトラブル対応は `$GAML_HOME/docs/headless-guide.md`。
   type: gui のexperimentはヘッドレス実行不可(ハング)。L2修正はまとめてから検証

### 3. 作業後(毎回必ず)

1. 結果を `$GAML_HOME/memory/failures|successes|lessons/` に記録(各ディレクトリのTEMPLATE.mdの書式、IDは `$GAML_HOME/docs/architecture.md` 第3節の規約)。
   ユーザーのプロジェクト名とファイルパスを記録に含める
2. `$GAML_HOME/memory/MEMORY_INDEX.md` に1行追記
3. 同じパターンの再利用が3回目以降なら、知識カード(`$GAML_HOME/knowledge/cards/`)への昇格を提案

## 検証に関する注意

出力には必ず `$GAML_HOME/docs/validation-protocol.md` の検証レベル(L0〜L3)を添える。
`gama_lint.py` が環境エラー(終了コード2: GAMA本体が見つからない等)のときだけ、
L0(机上確認)止まりであることを明記し、ユーザーにGAMA Editorでの検証手順を案内する。
