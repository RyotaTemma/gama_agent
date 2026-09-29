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

- [FL-20260706-01] failures | 公式モデル配置がmacOSエイリアスで実体9割欠け、Index7件のみ(resolved) | 関連: LS-20260706-02, SC-20260706-01
- [FL-20260706-02] failures | Indexerが.gamlのみ対象で.experiment29件を取りこぼし(resolved) | 関連: FL-20260706-01
- [FL-20260706-03] failures | ドロケイのreflex catchが予約語衝突でコンパイル失敗、arrestにリネームで解決(resolved) | 関連: LS-20260706-04, KC-002
- [FL-20260706-04] failures | L2 PASSでも逮捕0件=警察が泥棒より遅い挙動バグ。[L2]定点観測で発見(resolved) | 関連: FL-20260706-03, SC-20260706-02
- [FL-20260706-05] failures | update:変数の鮮度バグで脱獄二重カウント。L2アサーションが検出(resolved) | 関連: SC-20260706-02, KC-002
- [FL-20260706-06] failures | マリオ風モデルが上下逆さに見える。display type:2dのy下向きと物理式の符号不一致が原因(resolved) | 関連: SC-20260706-05, LS-20260706-09
- [FL-20260706-07] failures | type:2d display内のcamera文がGUIでサイレント無視され追従カメラ無効。type:3d化で解決(resolved) | 関連: SC-20260706-06, LS-20260706-11, LS-20260706-06

## successes

- [SC-20260706-01] successes | 基盤v0.1構築、Indexer→検索を公式テストモデル7件で検証成功 | 関連: KC-001, KC-002, KC-003, LS-20260706-01
- [SC-20260706-02] successes | 初のL2検証済みモデル(ドロケイ)完成、L1/L2検証パイプライン確立 | 関連: FL-20260706-03, FL-20260706-04, LS-20260706-04, KC-003, KC-007
- [SC-20260706-03] successes | GAMAサーバー経由で行番号付きlint実現(常駐0.2秒、従来比100倍) | 関連: LS-20260706-05, LS-20260706-04, FL-20260706-03
- [SC-20260706-04] successes | 旧 CityScope 系5モデルを GAMA 2025.6.4 向けに互換修正し L1 コンパイル成功 | 関連: LS-20260706-06, SC-20260706-03
- [SC-20260706-05] successes | マリオ風2Dプラットフォーマー新規作成、重力/ジャンプ/敵/コイン/ゴールをL2実測確認 | 関連: KC-001, KC-002, KC-003, LS-20260706-07, LS-20260706-08
- [SC-20260706-06] successes | マリオ風を大改修(インパルス+摩擦操作/ドット絵/コース210/追従カメラ)、L2オートプレイで全コースクリア実測 | 関連: SC-20260706-05, LS-20260706-07, LS-20260706-08, LS-20260706-09, LS-20260706-10, KC-003
- [SC-20260706-07] successes | マリオ風3点改修(保持タイマー移動の無脈動化/クリボー踏みつけ/歩行・ジャンプアニメ)、L2で9アサート全PASS | 関連: SC-20260706-06, LS-20260706-10, LS-20260706-12, LS-20260706-08, LS-20260706-09

## lessons

- [LS-20260706-01] lessons | Index結果が不自然でもバグと即断せず原本の.gamlと突き合わせる | 関連: SC-20260706-01
- [LS-20260706-02] lessons | データ配置は件数とfileコマンドで実体確認する(エイリアス/拡張子の思い込み対策) | 関連: FL-20260706-01, FL-20260706-02
- [LS-20260706-03] lessons | LLM事前知識のカードには実在しない構文が混入しうる(KC-003のtype:memorize捏造をコーパス調査で検出・除去) | 関連: KC-003, LS-20260706-01
- [LS-20260706-04] lessons | GAMAヘッドレス: L1検証可(エラー箇所は非表示)/GUI experimentのL2実行はハング/起動20秒 | 関連: FL-20260706-03
- [LS-20260706-05] lessons | GAMAサーバーモード実測知識(lint原理/gui無応答/スペースパス/update:鮮度) | 関連: SC-20260706-03, LS-20260706-04, FL-20260706-05
- [LS-20260706-06] lessons | 旧 GAML 移植では inline parameter 宣言と旧 display facet(camera/rotate/synchronized)を優先点検する | 関連: SC-20260706-04, SC-20260706-03
- [LS-20260706-07] lessons | display event文はif/elseでaction分岐させるとバリデータでNPE、単純action呼び出しに限定すべき | 関連: SC-20260706-05
- [LS-20260706-08] lessons | overlapping判定用speciesはgeometry shapeを明示宣言しないと当たり判定が機能しないことがある | 関連: SC-20260706-05
- [LS-20260706-09] lessons | display type:2dはy軸下向き(yが大きいほど画面下)。2D物理コードはこの前提で符号を統一する | 関連: FL-20260706-06, SC-20260706-05
- [LS-20260706-10] lessons | GAMLにキーリリースeventは無い(公式doc確認済みverified)。実装推奨はLS-20260706-12の保持タイマー方式に更新 | 関連: SC-20260706-06, LS-20260706-05, LS-20260706-07
- [LS-20260706-11] lessons | camera文はOpenGL専用(type:3d/opengl必須、2dでは警告なく無視)。公式パターン流用時はdisplay typeと親継承まで確認する | 関連: FL-20260706-07, SC-20260706-06, LS-20260706-09
- [LS-20260706-12] lessons | 押下中移動はインパルス+摩擦だと速度が脈動(ピクピク)する。キーイベント毎に満充填する保持タイマー+目標速度イージングを使う | 関連: LS-20260706-10, SC-20260706-06, SC-20260706-07
- [FL-20260929-01] failures | 歩行者パス生成: global 変数の `parameter: true` は Unknown facet(experiment で parameter var: を使う)。wall 0体で `(wall closest_to self) distance_to self` は NPE。入力 openarea.shp への save 上書きで実行ごとに入力が変わる | 関連: LS-20260929-01
- [LS-20260929-01] lessons | generate_pedestrian_network は wall 無しでも動く(実データ L2 で paths=2094)。wall を消すなら initialize を固定 distance にし masked_by を外す。生成物は入力と別名で save | 関連: FL-20260929-01
- [SC-20260929-01] successes | 歩行者パス生成を wall 任意化(file_exists+empty(wall)分岐、masked_by 空リスト可)+入力非上書き(_carved 別名保存)。L2 3通り PASS・入力md5不変 | 関連: FL-20260929-01, LS-20260929-01
- [FL-20260929-02] failures | LOCAL_CS の .prj(CityScope_Local_Meter)で GAMA が "Inconsistency between the data and the CRS" → ナビゲータ全ファイル 0 object。`shape_file(path,"EPSG:3857")` 上書きか .prj 削除で全14ファイル読込OK。run_gaml.sh は "Runtime error:" を見逃し誤PASS | 関連: LS-20260929-02
- [LS-20260929-02] lessons | "0 object" 表示はまずレコード数をバイナリで数え、headless で contents 長を実測。L2 PASS でも [L2] 出力が出ているか必ず確認 | 関連: FL-20260929-02
- [SC-20260929-02] successes | run_gaml.sh の誤PASS修正: `^Runtime error:` 検出追加、出力0行で WARNING+ログ保持。5ケースで判定確認 | 関連: FL-20260929-02, LS-20260929-02
