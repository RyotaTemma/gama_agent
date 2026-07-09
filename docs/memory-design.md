# GAMA Agent Memory設計

対象: GAMA Platform **2025.6.4** / GAML言語
最終更新: 2026-07-09
関連: [architecture.md](./architecture.md)（ID規約・status 3値・全体設計の一次情報源）, [knowledge-design.md](./knowledge-design.md)

## 1. Memoryの位置づけ

Memoryは「セッション単位の生の経験」を蓄積する層であり、`knowledge/cards/`（一般化・恒久化された知識）とは役割が異なる。

```
[経験] → memory/{failures,successes,lessons} → (昇格判定) → knowledge/cards/*.md
```

- Memoryは**時系列・個別事象**の記録。同じ失敗が2回起きても2件のFLレコードとして残してよい。
- 知識カード(KC)は**汎化されたパターン**。Memoryの中から繰り返し・確度の高いものだけが昇格する。
- Memoryを直接エージェントの判断根拠として引用してもよい(`[根拠: FL-20260706-01]` のように)。ただしKCより信頼度は低い前提で扱う。

## 2. 3種のMemoryの役割と書式

### 2.1 failures（失敗記録）

**役割**: GAMLコード生成・実行・レビューで発生したエラーや期待外れの挙動を記録する。デバッグ時に同型の失敗を検索して再発防止に使う。

**書式**: `memory/failures/TEMPLATE.md` を参照。frontmatterは `id, date, status(open|resolved), related, model_file`。本文は「何をしようとしたか / エラー・症状 / 原因 / 試したこと / 解決策」の5節構成。

**ファイル名規約**: `memory/failures/FL-<YYYYMMDD>-<連番2桁>.md`（idと同名）

### 2.2 successes（成功記録）

**役割**: 生成・修正したGAMLコードが意図通り動いた事例を記録する。再利用可能なパターンの候補として蓄積し、知識カード昇格の元ネタにする。

**書式**: `memory/successes/TEMPLATE.md` を参照。frontmatterは `id, date, related, model_file`。本文は「達成したこと / 使ったパターン(GAMLコード断片) / 参照した知識 / 再利用条件」の4節構成。

**ファイル名規約**: `memory/successes/SC-<YYYYMMDD>-<連番2桁>.md`

### 2.3 lessons（教訓）

**役割**: failuresやsuccessesを踏まえて「なぜその修正・判断が正しかったか」を一段抽象化して記録する。知識カードのstatus変更（verified化・deprecated化）の直接の根拠になることが多い。

**書式**: `memory/lessons/TEMPLATE.md` を参照。frontmatterは `id, date, related, supersedes`。本文は「教訓 / なぜそう修正したか / 適用範囲 / 反例・例外」の4節構成。

**ファイル名規約**: `memory/lessons/LS-<YYYYMMDD>-<連番2桁>.md`

## 3. ID規約

architecture.md 第3節に準拠する。

| 種別 | ID形式 | 例 |
|---|---|---|
| 失敗記録 | `FL-<YYYYMMDD>-<連番2桁>` | `FL-20260706-01` |
| 成功記録 | `SC-<YYYYMMDD>-<連番2桁>` | `SC-20260706-01` |
| 教訓 | `LS-<YYYYMMDD>-<連番2桁>` | `LS-20260706-01` |

- 連番2桁は**同一日付内での発生順**。同じ日に3件目のfailureがあれば `FL-20260706-03`。
- 日付は記録した日（=セッション終了時の日付）。事象が発生した日ではなく記録した日を使う。
- 連番はfailures/successes/lessonsそれぞれ独立にカウントする（`FL-20260706-01`と`SC-20260706-01`は無関係）。
- 採番前に必ず `memory/MEMORY_INDEX.md` と対象ディレクトリの既存ファイルを確認し、重複を避ける。

## 4. 記録タイミング（いつ書くか）

architecture.md 第7節「学習更新」に対応する具体手順:

1. **failures**: GAMLの生成・修正・実行検証中にエラー（構文エラー・実行時エラー・意図しない挙動）が発生した**その場で**記録する。未解決のまま切り上げる場合も `status: open` で残す。
2. **successes**: 生成/デバッグ/レビューの結果、ユーザーまたは検証プロトコル（validation-protocol.md）によって「意図通り動いた」と確認できた時点で記録する。単発の思いつきコードではなく、**他でも使えそうなパターン**を含む場合に優先して記録する。
3. **lessons**: 以下のいずれかのタイミングで記録する。
   - failureの解決策が見つかり、「なぜその修正が正しいか」を一般化できるとき
   - 知識カードの記述と実際の挙動が食い違い、修正が必要と判明したとき
   - セッション終了時、その日の失敗・成功を振り返って再発防止の教訓が抽出できるとき
4. 記録は**セッション終了時にまとめて**行ってもよいが、複雑な失敗（原因究明に複数手順を要したもの）はその場で下書きを残すことを推奨する。

## 5. MEMORY_INDEX.mdへの登録手順

`memory/MEMORY_INDEX.md` は全Memoryの1行サマリ一覧。新規Memoryファイルを作成したら**必ず同じセッション内で**登録する。

手順:
1. `memory/{failures,successes,lessons}/` 配下に該当ファイルを作成する（TEMPLATE.mdをコピーして編集）。
2. `MEMORY_INDEX.md` の対応する種別セクション（failures / successes / lessons）の末尾に1行追加する。

   ```
   - [FL-20260706-01] failures | GUIエラー: 'reflex' 二重定義でコンパイル失敗 | 関連: KC-002
   ```

3. `related` に書いたKC/FL/SC/LSのIDと、MEMORY_INDEX側の「関連」欄は一致させる。
4. 追記は**末尾追加のみ**。既存行の書き換えは、対象Memoryファイル自体のstatusが変わった場合（例: failureがresolvedになった）に限り、サマリ文言を更新してよい。

## 6. 知識カード(KC)への昇格条件（概要）

Memoryは知識カードの「原材料」であり、以下の条件を満たしたときに昇格候補となる。

- 同種のsuccessesが**複数件**蓄積し、再現性のあるパターンだと判断できる
- lessonsの内容が特定モデルに閉じず、**他のモデルにも一般化できる**
- 既存の知識カードと矛盾する内容が見つかり、カードの`status`を`deprecated`にする必要がある

昇格・廃止判定の詳細な手順（判定基準の重み付け、レビュー担当モデル、承認フロー等）は本ファイルでは扱わない。**`docs/self-improvement-loop.md` に委ねる**。

## 7. 肥大化対策（古いMemoryの整理方針）

Memoryは記録し続けると際限なく増え、作業前に読み込む集合（活性セット）が単調増加してコンテキストを圧迫する。KC側と同じく**活性セット(active)とアーカイブ(archive)**を分け、要約化・老朽化したMemoryを活性セットから外していく。

- **物理配置**: 現役のMemoryは `memory/{failures,successes,lessons}/` に置く（active）。要約化・老朽化して作業前に読み込む必要がなくなったMemoryは `memory/archive/` へ**物理的に移動**する（削除ではなく退避。git履歴で内容は保全される）。移動後は作業前読み込みの対象から外れる。
- **昇格済みは要約化 → archive**: 知識カードに昇格したfailures/successes/lessonsは、本文を全文残す必要はない。frontmatterと結論1-2行に要約し、詳細は昇格先KCの`sources`または`related`経由で辿れるようにする。要約化したレコードは `memory/archive/` へ移動する（ファイル自体は削除しない）。
- **重複の統合**: 同一原因のfailuresが複数ある場合、最新のもの以外は本文冒頭に「→ FL-YYYYMMDD-NN に類似、詳細はそちらを参照」と追記して簡潔化し、`memory/archive/` へ移動する。
- **老朽化したhypothesis由来メモの棚卸し**: GAMAのバージョンが上がった、または該当カードが`deprecated`になったMemoryは、`lessons`側に「廃止済み」の教訓を1件残し、元のfailure/success記録には`related`でその教訓IDを追記した上で `memory/archive/` へ移動する。
- **整理の実行トリガーと優先順位**:
  - **件数軸**: `MEMORY_INDEX.md`の各セクションが概ね30件を超えたら整理を検討する目安とする。
  - **関連度軸（追加）**: 件数トリガーに達したら、**最後に `[根拠: FL/SC/LS-...]` として引用された時期（last_used に相当）が古いものから優先的に**要約化・archive移動の候補にする。KCに昇格済みで長く再参照されていないもの、`date` が古く一度も引用されていないものが最優先。直近で引用されているものは件数超過でもactiveに残す。
- `MEMORY_INDEX.md` は active のみを一覧する。archive へ移動したレコードは、対応するIndex行の末尾に「(archived: YYYY-MM)」を付す（または archive 専用の別セクションへ退避する）。Memoryは作業前に `memory/{failures,successes,lessons}/` を直接読む経路なので、`memory/archive/` へ移動すればそれだけで読み込み対象から外れる（ツール改修は不要。`tools/search_index.py` は公式モデルIndex用でMemoryは対象外）。
- 整理作業自体もlessonsとして残してよいが、整理目的だけのLSレコードを乱発しない（実質的な教訓がある場合のみ記録する）。
