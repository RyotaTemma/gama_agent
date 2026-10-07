---
name: gaml
description: GAMA Platform 2025.6.4のGAML作業(生成・デバッグ・レビュー・公式モデル検索)を行うとき必ず使う。「GAML書いて」「GAMAのエラー」「モデルをレビュー」「公式モデルを探して」などGAMA/GAML/エージェントベースモデリングに関する依頼全般で発動。
---

# GAML作業スキル (GAMA Platform 2025.6.4)

GAMA関連の作業を、このリポジトリの知識基盤(Index・知識カード・Memory)を使って行うためのスキル。

## 手順

### 0. 共通セットアップ(毎回必ず)

1. `prompts/system-prompt.md` を読み、絶対規律(未検証を「動く」と言わない・根拠ID引用・作業前検索/作業後記録)を適用する
2. `knowledge/index/models_index.json` が存在するか確認する
   - 無ければユーザーに伝える: 「公式モデルを `knowledge/source/` に配置後、`python3 tools/index_gaml.py` を実行してください。Index無しでも作業は可能ですが、公式モデル参照ができず精度が下がります」

### 1. タスク種別を判定して該当プロンプトに従う

| ユーザーの依頼 | 使うプロンプト |
|---|---|
| 新しいGAMLコード・モデルを書く | `prompts/generate.md` |
| エラー・想定外挙動を直す | `prompts/debug.md` |
| 既存GAMLの品質を見る | `prompts/review.md` |
| 公式モデル・パターンを探すだけ | 下記「検索のみ」 |

**検索のみの場合**: `python3 tools/search_index.py "<キーワード>"` を実行し(空白区切りの複数語可。語幹一致+ソース全文も検索する。0件なら英語の類義語・GAML用語で言い換えて再検索)、ヒットした公式モデルのパスと概要を提示。深掘りが必要ならそのファイルを読んで該当パターンを抜粋する。当たりが付かないときは先に `knowledge/CORPUS_NOTES.md`(頻出構文と領域別の置き場)を見る。

### 2. モデル委任(トークン節約。サブエージェントが使える環境のみ)

- Index検索・ファイル存在確認・公式モデルの該当箇所探し → **軽量モデルのサブエージェントに委任**(Claude Code では Haiku/Explore)
- 方針が決まった定型的なGAML編集・Memory記録の追記 → **中位モデルのサブエージェント**(Claude Code では Sonnet)
- 生成方針の判断・レビューの最終判定・知識カードの昇格/廃止 → **メインモデル**

### 2.5 検証ゲート(GAMLを書いた・直したら必ず)

1. `python3 tools/gama_lint.py <file>` — L1コンパイル検証。**行番号付きで全エラーが出る**
   (初回のみ約20秒でサーバー自動起動、以降は約0.2秒)。**FAILのまま完成報告禁止**
2. モデルに `headless_check`(type: batch keep_seed: true、displayなし、until:で必ず停止)
   + globalに `float seed <- 42.0;` と `abort { }` でのL2-ASSERT自己検査を追加し、
   `bash tools/run_gaml.sh <file> headless_check` — L2実行検証(約30秒)。
   L2-ASSERT-FAILがあれば自動でFAIL。`[L2]` 出力で挙動も目視確認
3. 定型コードとトラブル対応は `docs/headless-guide.md` 参照。
   注意: type: gui のexperimentはヘッドレス実行不可(ハング)。L2修正はまとめてから検証

### 3. 作業後(毎回必ず)

1. 結果を `memory/failures|successes|lessons/` に記録(各ディレクトリのTEMPLATE.mdの書式で、IDはarchitecture.md第3節の規約)
2. `memory/MEMORY_INDEX.md` に1行追記
3. 同じパターンの再利用が3回目以降なら、知識カード(`knowledge/cards/`)への昇格を提案

## 検証に関する注意

出力には必ず `docs/validation-protocol.md` の検証レベル(L0〜L3)を添える。
GAMA 2025.6.4 がインストールされていれば上記2.5の L1/L2 をこのスキル内で実行できる。
`gama_lint.py` が環境エラー(終了コード2: GAMA本体が見つからない等)のときだけ、
L0(机上確認)止まりであることを明記し、ユーザーにGAMA Editorでの検証手順を案内する。
