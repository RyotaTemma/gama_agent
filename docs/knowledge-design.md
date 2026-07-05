# GAMA Agent Knowledge（知識カード）設計

対象: GAMA Platform **2025.6.4** / GAML言語
最終更新: 2026-07-06
関連: [architecture.md](./architecture.md)（第6節: 知識カード形式が一次情報源）, [memory-design.md](./memory-design.md)

## 1. 知識カードの目的

知識カード(Knowledge Card, KC)は、GAMLコードの生成・デバッグ・レビューでエージェントが**繰り返し参照できる汎化されたパターン**を保持する単位である。

- Memory（`memory/failures,successes,lessons`）が個別事象の記録であるのに対し、KCは「こういう場面ではこう書く」という**再利用可能な知識**を蓄積する。
- エージェントは生成・デバッグ・レビューの出力で、参照したKCを`[根拠: KC-001]`の形で必ず明記する（architecture.md 第3節）。
- KCは公式モデル(`knowledge/source/`)・公式ドキュメント・Memoryからの昇格のいずれかを出典として持つ。出典のない断定はKC化しない。

## 2. frontmatter規約（architecture.md 第6節と完全一致）

```markdown
---
id: KC-001
title: <短い日本語タイトル>
status: verified | hypothesis | deprecated
gama_version: "2025.6.4"
sources:
  - <公式モデルのファイルパス or URL>
related: [KC-002, FL-20260706-01]
created: 2026-07-06
updated: 2026-07-06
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

- フィールドの追加・省略は禁止。本ファイルとarchitecture.mdの間で齟齬が生じた場合はarchitecture.mdを正とし、本ファイルを修正する。
- `id`は`KC-<連番3桁>`（例: `KC-001`）。連番は全カード通番で、種別を跨いだ重複ID発行を避けるため新規作成前に`knowledge/cards/`の既存ファイルを確認する。
- `sources`は必須（第4節参照）。空配列や省略は不可。
- `related`は空配列`[]`を許容する（関連知識がまだない場合）。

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
- より新しい・より正しいパターンを記載した別カードが作られ、当該カードが不要になった（`supersedes`は`lessons`側に記録し、新カードの`related`に旧カードIDを残す）

### verified → deprecated

- GAMAのマイナーバージョンアップ等でAPI仕様が変わり、実行しても動かなくなったことを確認した
- 「原因」は`lessons`に記録し、当該KCの`related`にそのLS IDを追加してから`status: deprecated`に変更する（削除はしない。architecture.md第4節）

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
