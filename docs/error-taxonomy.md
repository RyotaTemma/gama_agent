# GAMLエラー分類体系 (Error Taxonomy) v0.1

対象: GAMA Platform **2025.6.4** / GAML言語
最終更新: 2026-07-06

> **重要**: 本文書に記載する「典型的なエラーメッセージ」は、GAMA 2025.6.4での実際の文言を検証したものではなく、すべて `hypothesis`(過去バージョンの知識・一般的なコンパイラ/インタプリタの慣習からの推測)である。
> 実際のエラーに遭遇した場合は、必ず `memory/failures/` にエラーメッセージの原文・発生条件・修正結果を記録し、本文書の該当項目を更新すること(メッセージ文言を実物に差し替え、該当エントリの検証状況を追記する)。
> 分類コード自体(カテゴリ・連番)は実際の文言に依存しない運用上の骨組みであり、これは初回制定時点でそのまま使ってよい。

## 分類コードの形式

```
E-<カテゴリ>-<連番2桁>
```

例: `E-SYN-01`

- カテゴリは3文字の英字略号(SYN/TYP/REF/RUN/SIM/EXP)
- 連番はカテゴリ内で01から始まる2桁の通し番号
- 1コード = 1つの典型的な誤りパターン(エラーメッセージの文言差異ではなく、原因パターンで区切る)

## 各エントリの記載項目

各エラーコードには以下を記載する:

- **エラーメッセージ(推定)**: GAMA/GAML Editorが表示すると想定される文言。status=hypothesis
- **原因**: 何が起きているか
- **修正方針**: どう直すか
- **根拠**: このパターンの元になった知識(現時点では一般的なプログラミング言語知識からの類推。実エラー確認後は `FL-YYYYMMDD-NN` を追記)

---

## E-SYN: 構文エラー

GAMLパーサ/コンパイラの段階で検出される、文法規則違反。GAML EditorでValidateした時点、あるいはロード時に検出される想定。

### E-SYN-01 セミコロン欠落

- **エラーメッセージ(推定)**: `Syntax error: ';' expected` / `missing ';' at '<token>'`
- **原因**: 文末の `;` を書き忘れている。特に `let`, `ask`, `do` 文の直後や、複数行にわたる式で発生しやすい。
- **修正方針**: 該当行および直前行の文末を確認し、`;` を補う。GAML Editorのエラー行番号は文末の次のトークン位置を指すことが多いため、1行上も確認する。

### E-SYN-02 ブロック閉じ忘れ (`{` `}` の不整合)

- **エラーメッセージ(推定)**: `Syntax error: '}' expected` / `mismatched input '<EOF>' expecting '}'`
- **原因**: `species`, `reflex`, `action`, `if`, `loop` などのブロックで `{` に対応する `}` が不足、または逆に余分。ネストが深いモデルで発生しやすい。
- **修正方針**: エディタの対応括弧ハイライト機能を使い、ブロックの開始・終了を1つずつ突き合わせる。インデントを揃えてから目視確認すると発見しやすい。

### E-SYN-03 予約語・キーワードの誤用

- **エラーメッセージ(推定)**: `'<keyword>' is a reserved word` / `no viable alternative at input '<keyword>'`
- **原因**: `species`, `global`, `world`, `self`, `myself`, `agent`, `int`, `list` などの予約語を変数名・species名として使ってしまう。
- **修正方針**: 予約語一覧(GAMA公式リファレンス)と照合し、変数名を変更する(例: `list` → `item_list`)。

### E-SYN-04 属性定義の記法誤り

- **エラーメッセージ(推定)**: `Syntax error: unexpected token '<-'` / `'<-' or ':' expected`
- **原因**: 変数宣言時の初期値代入で `<-` と `:` の使い分けを誤る(例: `int x <- 0;` を `int x: 0;` と書く、あるいはfacet指定で逆にする)。
- **修正方針**: 変数宣言の初期値は `<-`、species/experiment宣言のfacet(`parent:`, `skills:` 等)は `:` を使う、という使い分けを確認して修正する。

### E-SYN-05 文字列・コメントの閉じ忘れ

- **エラーメッセージ(推定)**: `token recognition error at: '"'` / `unterminated string literal`
- **原因**: 文字列リテラルの `"` が片方しかない、または `/* ... */` コメントが閉じられていない。
- **修正方針**: ファイル全体で `"` と `/* */` の対応数を数える。長いコメントアウトの範囲を疑う。

---

## E-TYP: 型エラー

型の不一致・暗黙変換の失敗に起因するエラー。コンパイル時に検出される場合と、実行時に初めて顕在化する場合がある。

### E-TYP-01 int/float混同

- **エラーメッセージ(推定)**: `Type mismatch: cannot convert from float to int` / `incompatible types: int and float`
- **原因**: 整数除算の結果を想定してint型に代入しているが実際はfloatが返る、または逆にfloat変数にintリテラルを代入しようとして型宣言と矛盾する。
- **修正方針**: 明示的に `int(...)` / `float(...)` でキャストする。除算は `/` がfloat除算、`div` が整数除算である点を確認する。

### E-TYP-02 list/map操作ミス

- **エラーメッセージ(推定)**: `Type mismatch: expected list<T> but got map<K,V>` / `operator 'add' not defined for type map`
- **原因**: `list` と `map` を混同した操作(例: `map` に対して `list` 用のメソッドを呼ぶ、`list` の要素をキーとして扱う)。
- **修正方針**: 変数宣言時の型(`list<species>`, `map<string, int>` など)を確認し、対応するメソッド(`add`, `remove`, `at` など)がその型でサポートされているかGAML公式リファレンスで確認する。

### E-TYP-03 キャスト漏れ(species/agent型)

- **エラーメッセージ(推定)**: `Type mismatch: cannot assign agent to species<predator>` / `ClassCastException`相当のGAMLエラー
- **原因**: `agent` 型の汎用変数を特定のspecies型変数に代入する際、明示キャストを省略している。
- **修正方針**: `species<predator>(the_agent)` のような明示キャストを挿入する。またはそもそも変数の型宣言を `agent` のままにして扱う。

### E-TYP-04 nilとの比較・演算の型不整合

- **エラーメッセージ(推定)**: `Type mismatch: 'nil' cannot be compared to int` / `unexpected type: nil`
- **原因**: 初期化されていない可能性のある変数(`nil` になりうる)を、数値・文字列と直接演算・比較している。
- **修正方針**: `is nil` でのnullチェックを演算・比較の前に挟む。デフォルト値を持つ型(0, "", []) を使うことも検討する。

### E-TYP-05 単位付き数値(unit)の扱い誤り

- **エラーメッセージ(推定)**: `Type mismatch: unit expected` / 単位変換の意図しない値
- **原因**: GAMLの `#m`, `#s`, `#km` などの単位付きリテラルと、単位なし数値を混同して演算する。
- **修正方針**: 単位付きリテラルの演算結果の型を確認し、必要に応じて単位換算を明示する(例: `distance / #m` のように無次元化する)。

---

## E-REF: 参照エラー

未定義の識別子、スコープ外アクセスなど、名前解決に関するエラー。

### E-REF-01 未定義変数の参照

- **エラーメッセージ(推定)**: `Error: unknown variable '<name>'` / `'<name>' cannot be resolved`
- **原因**: 宣言前に変数を使用している、スペルミス、あるいは別スコープの変数を参照しようとしている。
- **修正方針**: 変数名のスペルを確認し、宣言位置がスコープ内で使用箇所より前にあるか確認する。

### E-REF-02 species名の誤り

- **エラーメッセージ(推定)**: `Error: species '<name>' does not exist` / `unknown type '<name>'`
- **原因**: `create <species>` や型宣言 `<species> x;` で存在しないspecies名を指定している。単純なタイプミス、または `import` し忘れたモデルのspeciesを参照している。
- **修正方針**: species名のスペルを確認し、必要な `import` 文があるか確認する。

### E-REF-03 globalとspecies間のスコープ違反

- **エラーメッセージ(推定)**: `Error: cannot access global variable '<name>' from species context` / `'<name>' is not visible here`
- **原因**: `species` 内から `global` の変数に `world.` を付けずに直接アクセスしようとする、あるいは逆にspecies固有の変数をglobal reflexから修飾なしで参照しようとする。
- **修正方針**: global変数へのアクセスは `world.<var>` または(globalブロックの変数は暗黙にどのspeciesからも参照可能な場合が多いため)まず本当にスコープ外か確認する。species間の変数参照は `myself.<var>` / `<agent>.<var>` の記法を使う。

### E-REF-04 action/reflex名の重複・誤参照

- **エラーメッセージ(推定)**: `Error: action '<name>' is already defined` / `Error: no action '<name>' found in species '<species>'`
- **原因**: 同名の `action` を同一species内で2回定義している、または継承元(`parent:`)にしか存在しないactionを誤った名前で呼んでいる。
- **修正方針**: species定義全体を検索し重複を解消する。継承チェーン(`parent:`)を辿ってaction/reflexの定義元を確認する。

### E-REF-05 skill未宣言によるプリミティブ参照エラー

- **エラーメッセージ(推定)**: `Error: unknown action 'move' for species '<name>'` / `'<name>' requires skill '<skill>'`
- **原因**: `moving` などのskillを `skills:` facetで宣言せずに、そのskillが提供するaction/変数(`speed`, `move` 等)を使用している。
- **修正方針**: species宣言に `skills: [moving]` 等を追加する。

---

## E-RUN: 実行時エラー

構文・型・参照上は問題ないが、実行中の状態に依存して発生するエラー。

### E-RUN-01 nil参照(NullPointer相当)

- **エラーメッセージ(推定)**: `Runtime error: NullPointerException` / `cannot invoke method on nil value`
- **原因**: `nil` の可能性がある変数(未初期化のagent参照、検索結果が空の `list` から取り出した要素など)に対してメソッド呼び出しやプロパティアクセスを行う。
- **修正方針**: アクセス前に `is nil` または `empty(...)` でチェックする。`closest_to`, `first_with` 等の検索系オペレータは結果がnilになりうる点を常に想定する。

### E-RUN-02 ゼロ除算

- **エラーメッセージ(推定)**: `Runtime error: division by zero` / `ArithmeticException`
- **原因**: 分母となる変数(population数、正規化用の合計値など)が0になりうる状況を考慮していない。特にagent数が0の時に平均を計算する処理で頻出。
- **修正方針**: 除算前に分母が0でないことを確認する分岐を入れる(例: `denom = 0 ? 0 : x / denom`)。

### E-RUN-03 範囲外アクセス(list/matrix/grid)

- **エラーメッセージ(推定)**: `Runtime error: Index out of bounds` / `ArrayIndexOutOfBoundsException`
- **原因**: `list` や `matrix`、gridのセルに対して、要素数・グリッドサイズを超えたインデックスでアクセスしている。ループ境界の off-by-one が典型。
- **修正方針**: `length(list)` やグリッドの `width`/`height` を使って境界チェックを行う。ループは `0 to length(list) - 1` のように明示的に範囲を書く。

### E-RUN-04 die後のagent参照

- **エラーメッセージ(推定)**: `Runtime error: agent already dead` / `cannot access dead agent`
- **原因**: `do die;` でagentを削除した後、そのagentへの参照(他agentが保持しているリストの要素など)を使い続けている。GAMAのスケジューリング内で同一サイクル中に他agentがdieしたagentを参照するタイミング問題が起きやすい。
- **修正方針**: `die` させる前後でリストから当該agentを除去する処理を入れる。参照側は `dead(agent)` でチェックしてからアクセスする。

### E-RUN-05 空collectionに対する集約関数呼び出し

- **エラーメッセージ(推定)**: `Runtime error: cannot compute mean of empty list` / `Undefined result for empty container`
- **原因**: `mean_of`, `sum_of`, `max_of` などの集約系オペレータを、要素が0件になりうる `list`/`population` に対して呼ぶ。
- **修正方針**: 集約前に `empty(...)` でチェックし、空の場合のデフォルト値(0など)を用意する。

---

## E-SIM: シミュレーション意味論の誤り

構文・実行エラーとしては顕在化しないが、意図した振る舞いと異なる結果を生む、GAMAのシミュレーションモデル特有の誤り。

### E-SIM-01 reflexの実行順依存

- **エラーメッセージ(推定)**: (エラーは出ない。意図しない挙動として顕在化)
- **原因**: 同一species内、または複数species間のreflexの実行順序に処理が依存しているが、GAMAのデフォルトのスケジューリング順(定義順/species宣言順、あるいは `scheduler:` facetの指定)を誤解している。
- **修正方針**: `global` の `schedule:` / speciesの `schedules:` facetで明示的に実行順を制御する。順序に依存しないロジック(2フェーズ化: 計算reflexと適用reflexを分離する等)へ書き換える。

### E-SIM-02 schedulingの誤解(全agent一斉実行の前提崩れ)

- **エラーメッセージ(推定)**: (エラーは出ない)
- **原因**: 「同じstep内で全agentが同時に同じ状態を見て動く」と誤解しているが、実際にはagentごとに逐次実行されるため、先に実行されたagentの状態変化を後続agentが見てしまう。
- **修正方針**: 状態の読み取りと書き込みを分離する(現在の状態をコピーしてから全agentが参照し、step末でまとめて更新する)。`reflex` を複数段階に分けて設計する。

### E-SIM-03 grid空間とcontinuous空間の混同

- **エラーメッセージ(推定)**: `Runtime error: incompatible topology` / (エラーにならず移動量や近傍取得の結果が想定と異なる)
- **原因**: `grid` トポロジー(離散セル、`neighbors_at` はセル単位)と `continuous`(連続座標、`#m` 単位の距離)の前提を混同し、距離・移動量の計算式を誤る。
- **修正方針**: 使用している空間(`environment` の定義、`grid` species宣言の有無)を確認し、該当トポロジーに合った距離・近傍オペレータ(`neighbors_at` vs `agents_at`/`closest_to`)を使い分ける。

### E-SIM-04 `step` と `time` の混同

- **エラーメッセージ(推定)**: (エラーは出ない。時間換算のずれとして顕在化)
- **原因**: シミュレーションの1サイクル(`cycle`)の長さを表す `step`(実時間換算、例 `1 #mn`)と、離散的なサイクル数 `cycle`(int)を混同し、時間計算に誤った値を使う。
- **修正方針**: `global` の `step:` facetで定義された時間単位を確認し、実時間が必要な計算には `time`(累積実時間)を、サイクル回数が必要な計算には `cycle` を使い分ける。

### E-SIM-05 乱数シードによる再現性の誤解

- **エラーメッセージ(推定)**: (エラーは出ない。実行ごとに結果が変わる/意図せず同じ結果になる)
- **原因**: `seed` を固定していないため実行毎に結果が変わる、または逆にデバッグ用に固定したseedを本番実験でも使い続けて多様性のある結果と誤認する。
- **修正方針**: `global` の `seed:` facetまたは実験定義での明示的なseed指定を確認する。再現性が必要な検証時と、統計を取るための多数試行時とでseed運用を分ける。

---

## E-EXP: experiment/出力定義の誤り

`experiment` ブロック、`display`、`batch` 等、GUIやバッチ実行・出力に関する定義の誤り。

### E-EXP-01 display定義ミス(存在しない変数・species参照)

- **エラーメッセージ(推定)**: `Error: cannot display '<name>': unknown` / GUI上で該当レイヤーが表示されない
- **原因**: `display` ブロック内の `chart`, `species`, `grid` レイヤーで、存在しない変数名・species名を参照している。あるいは `aspect:` で定義されていないaspectを指定している。
- **修正方針**: 参照先のspecies/変数/aspect名が正しく定義されているか確認する。aspectを使う場合は該当speciesに `aspect <name> { ... }` があるか確認する。

### E-EXP-02 experiment種別とfacetの不整合

- **エラーメッセージ(推定)**: `Syntax error: facet 'repeat' not allowed in type 'gui'` 相当
- **原因**: `experiment type: gui` と `experiment type: batch` でそれぞれ許可されるfacet(`repeat:`, `parameter:`, `permanent:` 等)が異なることを理解せず混在させている。
- **修正方針**: GUI実験とバッチ実験でfacetの対応表を確認し、種別に応じたfacetのみを使う。

### E-EXP-03 batchのexploration設定ミス

- **エラーメッセージ(推定)**: `Error: method 'exploration' requires 'parameter' definitions` / 探索が実行されず1パターンのみ回る
- **原因**: `batch` experimentで `method:` (`exhaustive`, `genetic` 等)と `parameter:` の組み合わせが不整合(パラメータ範囲未定義、min/maxの型不一致など)で、意図した探索が行われない。
- **修正方針**: `parameter:` の `min:`/`max:`/`step:` の型と範囲を確認し、`method:` が要求する設定が揃っているかドキュメントと照合する。

### E-EXP-04 permanent/outputの重複定義

- **エラーメッセージ(推定)**: `Error: output '<name>' already defined`
- **原因**: 同一experiment内で同名の `display`/`monitor`/`output` を複数回定義している。
- **修正方針**: experiment内のoutput名一覧を洗い出し、重複を解消する。

### E-EXP-05 parameter facetの型・初期値不整合

- **エラーメッセージ(推定)**: `Type mismatch in parameter '<name>': expected float got int`
- **原因**: `parameter` 宣言の `var:` が参照するglobal変数の型と、`init:`/`min:`/`max:` に与えるリテラルの型が食い違う。
- **修正方針**: global変数の型宣言と、parameter facetの値の型を揃える(int変数にはintリテラルのみ使う等)。

---

## 新カテゴリ・新コードの追加手順

1. **新規パターン発見時**: `memory/failures/` に実際のエラー(原文メッセージ・発生条件・修正結果)を記録する(`FL-YYYYMMDD-NN`)。
2. **既存カテゴリに当てはまる場合**: 該当カテゴリ末尾に新しい連番(例: 既存が05までなら `E-XXX-06`)を追加し、上記と同じ形式(エラーメッセージ/原因/修正方針)で追記する。エラーメッセージが実際に確認できたものであれば「(推定)」を外し、根拠として `FL-YYYYMMDD-NN` を明記する。
3. **既存カテゴリに当てはまらない場合**: 新カテゴリを追加する。
   - 3文字の英字略号を決める(既存の SYN/TYP/REF/RUN/SIM/EXP と意味が衝突しないこと)。
   - 本文書に新規セクションとして追加し、連番01から開始する。
   - `docs/architecture.md` 第8節の方針に従い、Error Taxonomy改訂は Fable(設計変更相当)に委任するか、少なくともOpus以上でレビューしてからマージする。
4. **エラーメッセージの実文言が判明した場合**: 該当エントリの「エラーメッセージ(推定)」を実際の文言に置き換え、末尾の「(推定)」表記を削除し、根拠となった `FL-YYYYMMDD-NN` を追記する。この更新は知識の `hypothesis → verified` 相当の扱いとして、`memory/lessons/` にも一言記録することが望ましい。
5. **分類コードは変更・欠番の再利用をしない**: 一度発行した `E-<CAT>-<NN>` は、内容が誤りと判明しても削除せず「非推奨」注記を追記して残す(知識カードの `deprecated` 運用に準ずる)。番号の欠番は詰めない。

---

## 実文言の収集記録 (GAMA 2025.6.4 実測)

tools/gama_lint.py の導入(SC-20260706-03)により、実際のエラーメッセージが
行番号・エラーコード付きで取得できるようになった。確認済みの実文言:

| 分類 | GAMA内部コード | 実際のメッセージ(原文) | 根拠 |
|---|---|---|---|
| E-SYN(予約語誤用) | `gaml.general.issue` | `Syntax errors: XtextSyntaxDiagnostic: null:<行> Symbol 'reflex' seems to be incomplete or misplaced` (reflex名にcatchを使用した際) | FL-20260706-03 |
| E-REF(未定義変数) | `gaml.unknown.var.issue` | `<名前> is not defined or accessible in this context. Check its name or declare it` | SC-20260706-03の実証テスト |

今後、lintがFAILするたびにこの表へ実文言を追記していく(上記「新カテゴリ・新コードの追加手順」4項)。
GAMAの内部コード(`gaml.*.issue`)は本taxonomyのE-xxxと併記して対応付けを蓄積する。
