# GAMA Agent Knowledge（知識カード）設計

対象: GAMA Platform **2025.6.4** / GAML言語
最終更新: 2026-07-09
関連: [architecture.md](./architecture.md)（第6節: 知識カード形式が一次情報源）, [memory-design.md](./memory-design.md)

## 1. 知識カードの目的

知識カード(Knowledge Card, KC)は、GAMLコードの生成・デバッグ・レビューでエージェントが**繰り返し参照できる汎化されたパターン**を保持する単位である。

- Memory（`memory/failures,successes,lessons`）が個別事象の記録であるのに対し、KCは「こういう場面ではこう書く」という**再利用可能な知識**を蓄積する。
- エージェントは生成・デバッグ・レビューの出力で、参照したKCを`[根拠: KC-001]`の形で必ず明記する（architecture.md 第3節）。
- KCは公式モデル(`knowledge/source/`)・公式ドキュメント・Memoryからの昇格のいずれかを出典として持つ。出典のない断定はKC化しない。

### 活性セット(active set)とアーカイブ(archive)

知識は「追加するだけ」では、作業前に読み込む集合が単調増加し、deprecatedカードや死蔵hypothesisがコンテキストを圧迫してエージェント性能をむしろ下げる。これを防ぐため、KCを次の2つの物理的な置き場に分ける。

- **活性セット (active set)**: `knowledge/cards/` に置く。AGENTS.md「作業前」で**直接読み込む**のは**このactiveのみ**。`status: verified` / `hypothesis` の現役カードが入る。
- **アーカイブ (archive)**: `knowledge/archive/` に置く。deprecated化したカードは**削除せず、ここへ物理的に移動**する。git履歴で内容は保全され（「消さない」思想は維持）、かつ作業前には読み込まれない（活性セットから外れる）。

つまり deprecated 化とは「activeからarchiveへ移す」操作である。「忘却」を一級の運用操作として扱い、賢くなりながら不要・矛盾した知識を活性セットから外していく。

> ※ カードは作業前に `knowledge/cards/` を**直接読む**経路であり、`knowledge/archive/` へ移動すればそれだけで作業前読み込みから外れる（ツール改修は不要）。`tools/search_index.py` は `knowledge/source/` の公式モデルIndex(`models_index.json`)を検索するツールでカードは対象外のため、archive分離の影響を受けない。

## 2. frontmatter規約（architecture.md 第6節と一致）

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

- `id`は`KC-<連番3桁>`（例: `KC-001`）。連番は全カード通番で、種別を跨いだ重複ID発行を避けるため新規作成前に`knowledge/cards/`の既存ファイルを確認する。
- `sources`は必須（第4節参照）。空配列や省略は不可。
- `related`は空配列`[]`を許容する（関連知識がまだない場合）。

### 忘却・置換・使用実績のためのフィールド

活性セットの棚卸し（第3節・self-improvement-loop.md）を機械的に回すため、次のフィールドを持つ。

- `supersedes`: このカードが置き換えた**旧カードID**。統合・更新で新カードを作ったときに記録する。無ければ省略または`null`。
- `superseded_by`: このカードを置き換えた**新カードID**。deprecated化と同時に記録する。無ければ省略または`null`。
- `last_used`: このカードが最後に `[根拠: KC-xxx]` の形で引用された**年月**（例 `"2026-07"`）。一度も使われていなければ`created`と同じ月を入れる。忘却トリガー（第3節）の判定軸になる。
- `use_count`: 引用回数の目安（整数）。厳密なカウントではなく、活発に使われているかの粗い指標。

上記4フィールド（`supersedes` / `superseded_by` / `last_used` / `use_count`）は architecture.md 第6節(v0.2)にも追加済みで、両ファイルは一致している。フィールドの追加・省略は従来どおり禁止（この4つを含む第6節の全フィールドが規約）。齟齬が生じた場合は architecture.md を正とする。

## 3. statusの3値と遷移条件

architecture.md 第4節の3値をKCに適用する際の具体的な遷移条件を定める。

```
        [新規作成]
            │
            ▼
      hypothesis ───────────────► deprecated
            │                         ▲
            │ 検証成功                │ 誤りと判明 / 古くなった
            ▼                         │
        verified ────────────────────┘
```

### hypothesis → verified

以下をすべて満たしたときに昇格させる。手順の詳細は `validation-protocol.md` に従う。

- GAMA 2025.6.4のヘッドレス実行またはGUI実行で、カードの「GAMLコード」節の内容が**実際に動作した**ことを確認した
- 確認内容を「検証状況」節に具体的に追記した（例: 実行日、使用した最小モデル、確認できた挙動）
- 確認した`successes`記録がある場合は`related`に`SC-...`のIDを追加する

### hypothesis → deprecated（検証前に廃止する場合）

- 公式ドキュメントの記述と矛盾すると判明した
- より新しい・より正しいパターンを記載した別カードBが作られ、当該カードAが不要になった（置換）

### verified → deprecated

- GAMAのマイナーバージョンアップ等でAPI仕様が変わり、実行しても動かなくなったことを確認した
- 「原因」は`lessons`に記録し、当該KCの`related`にそのLS IDを追加してから`status: deprecated`に変更する（削除はしない。architecture.md第4節）

### deprecated化に伴う archive への移動（共通手順）

`status: deprecated` へ変更したカードは、上記どの経路であっても次を必ず行う。**deprecated は削除ではなく活性セットからの退避**である。

1. カードの `status` を `deprecated` に変更し、`updated` を当日に更新する。
2. 当該カードファイルを `knowledge/cards/` から `knowledge/archive/` へ**物理的に移動**する（git mv 推奨。git履歴で内容は保全される）。移動後は作業前の直接読み込み対象から外れる。
3. **置換の場合**（新カードBが旧カードAを置き換えた）:
   - `A.superseded_by = B`、`B.supersedes = A` を frontmatter に記録する。
   - 新カードBの `related` に旧カードAのIDを残す。
   - 「なぜ置き換えたか」を `lessons`（`LS-*`）に1件記録し、A・B双方の `related` にそのLS IDを追加する。
4. **誤り・老朽化の場合**: 「原因」を `lessons` に記録し、A の `related` にそのLS IDを追加する（置換先が無い場合 `superseded_by` は `null` のまま）。

### 忘却トリガー（死蔵 hypothesis の棚卸し）

`last_used` が **N ヶ月以上前**（Nの目安は**3ヶ月**、要調整）**かつ `status: hypothesis`** のカードは、月次棚卸し（self-improvement-loop.md §3）で以下の二択を強制する。放置してactiveに滞留させない。

- **検証して `verified` に上げる**（validation-protocol.md の手順で実行確認する）、または
- **`archive/` へ落とす**（上記「deprecated化に伴う archive への移動」に従い `deprecated` 化して退避する）。

verified カードは実行確認済みの資産なので `last_used` が古いだけでは自動的には落とさない（ただし API 変更で動かなくなった場合は verified → deprecated の対象）。

### deprecated → verified/hypothesis への差し戻し

原則として行わない。GAMAのバージョンが変わり再び有効になった場合は、**新しいKCを新規IDで作成**し、`related`で旧カードを参照する形にする（履歴の一意性を保つため）。

## 4. sources必須・GAMA 2025.6.4未検証は必ずhypothesis

- **すべてのKCは`sources`に最低1件のエントリを持つ**。エントリは以下のいずれか。
  - `knowledge/source/` 配下の公式モデルファイルパス（例: `knowledge/source/Library models/Ants/models/Ants.gaml`）
  - GAMA公式ドキュメントのURL（例: `https://gama-platform.org/wiki/DefiningActionsAndBehaviors`）
- **GAMA 2025.6.4上での実行検証を行っていないKCは、出典の種類に関わらず必ず`status: hypothesis`とする。** 公式ドキュメントの記述を根拠にしていても、それだけでは`verified`にできない。`verified`は「実行確認済み、または公式モデルのコードそのもの」に限定される（architecture.md第4節）。
- 公式ドキュメントが対象にしているGAMAバージョンが2025.6.4と異なる場合（例: 1.9.x時代のドキュメント）、その旨を「検証状況」節に明記する。

## 5. カードの粒度基準

**原則: 1カード = 1パターン。** 「1つの状況判断につき、どう書けば良いかが1つ決まる」単位を目安にする。

### 適切な粒度の例

- 「reflexにwhenファセットで条件付き実行を書く」→ 1カード
- 「actionに引数とデフォルト値を持たせる」→ 1カード
- 「batch experimentでパラメータのmin/max/stepを指定する」→ 1カード

### 大きすぎる例（分割すべき）

- 「GAMLの書き方全部」のような1ファイルに全構文を詰め込むカード → global宣言・species定義・experiment定義など、責務ごとに複数カードへ分割する
- 「捕食者-被食者モデルの実装方法」のようにモデル1本まるごとをカード化する → reflexの使い方、species間相互作用、chart表示、といったパターン単位に分解する

### 小さすぎる例（統合すべき）

- 「`write`文で文字列を出力する」だけの単独カード → 他の基本文（`do`, `loop`等）とまとめて「基本ステートメント」カードに統合するか、他カードの「GAMLコード」節の一部として扱う
- 構文上のtypo回避のような些末な注意点だけのカード → 関連する上位パターンのカードの「落とし穴」節に統合する

### 判断の目安

- カードを見た人が「これは1つのユースケースに対する回答だ」と即答できるか
- `title`が「〜の書き方」「〜する方法」で1文にまとまるか（2つの「と」で繋がる場合は分割を検討）
- 「GAMLコード」節が20-30行を大きく超える場合は、複数パターンが混在していないか疑う

## 6. カードのライフサイクル運用との接続

- Memoryからの昇格条件の詳細フロー、レビュー担当（Opus以上、architecture.md第8節）、定期棚卸しのタイミングは `docs/self-improvement-loop.md` に委ねる。
- 検証の実施手順（ヘッドレス実行コマンド、確認項目のチェックリスト）は `docs/validation-protocol.md` に委ねる。
- エラー分類との対応（`落とし穴`節とerror-taxonomy.mdのカテゴリ対応）は `docs/error-taxonomy.md` を参照する。
