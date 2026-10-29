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
- [FL-20260812-01] failures | 格子テスト41件全PASSのRLソルバが実網で2バグ露呈(平行リンク経由のUターン残存でρ0.582→0.771、絶対許容誤差のzを確率の分母に使い流量が質量創出)(resolved) | 関連: SC-20260812-02, SC-20260812-03, LS-20260812-04
- [FL-20260812-02] failures | nilを返すactionの戻り値がlist型ローカルで空リストに化け`p = nil`がすり抜け、空経路を採用してindex out of bounds+headlessハング(resolved) | 関連: SC-20260812-04, LS-20260812-05, SC-20260812-03
- [FL-20261024-01] failures | 2 点の線で `loop k from: 1 to: length(pts)-2`(=1 to 0)が逆向きに回り [A,B,A,B] の往復形状になり、車がリンク終端に重なった。length>2 のガードで解決(resolved) | 関連: SC-20261024-01, LS-20261024-01
- [FL-20261024-02] failures | driving の自前停止線制御で 8 段の破綻(max_speed 0/加速度 0 で NaN、IDM は停止から a で加速しにじり出る、内蔵 priority 判定が衝突、1 ステップ未満の区間で pending 漏れ、列後続への譲り、隣接信号の位相ずれ、終点減速の列)。全て解決 | 関連: SC-20261024-02, LS-20261024-02, LS-20261024-01, FL-20261024-01

## successes

- [SC-20260706-01] successes | 基盤v0.1構築、Indexer→検索を公式テストモデル7件で検証成功 | 関連: KC-001, KC-002, KC-003, LS-20260706-01
- [SC-20260706-02] successes | 初のL2検証済みモデル(ドロケイ)完成、L1/L2検証パイプライン確立 | 関連: FL-20260706-03, FL-20260706-04, LS-20260706-04, KC-003, KC-007
- [SC-20260706-03] successes | GAMAサーバー経由で行番号付きlint実現(常駐0.2秒、従来比100倍) | 関連: LS-20260706-05, LS-20260706-04, FL-20260706-03
- [SC-20260706-04] successes | 旧 CityScope 系5モデルを GAMA 2025.6.4 向けに互換修正し L1 コンパイル成功 | 関連: LS-20260706-06, SC-20260706-03
- [SC-20260706-05] successes | マリオ風2Dプラットフォーマー新規作成、重力/ジャンプ/敵/コイン/ゴールをL2実測確認 | 関連: KC-001, KC-002, KC-003, LS-20260706-07, LS-20260706-08
- [SC-20260706-06] successes | マリオ風を大改修(インパルス+摩擦操作/ドット絵/コース210/追従カメラ)、L2オートプレイで全コースクリア実測 | 関連: SC-20260706-05, LS-20260706-07, LS-20260706-08, LS-20260706-09, LS-20260706-10, KC-003
- [SC-20260706-07] successes | マリオ風3点改修(保持タイマー移動の無脈動化/クリボー踏みつけ/歩行・ジャンプアニメ)、L2で9アサート全PASS | 関連: SC-20260706-06, LS-20260706-10, LS-20260706-12, LS-20260706-08, LS-20260706-09
- [SC-20260808-01] successes | Brix.gaml送信reflexをO(N)化(list蓄積+concatenate/CRS_transform1回/with_precision 6/サンプリング上限)、L1 PASS | 関連: SC-20260706-04, LS-20260808-01
- [SC-20261023-01] successes | 茨木駅OSM Phase1: 車道137区間を歩道距離中央値で separated/shared 分類+クラス別既定値+free space から generate_pedestrian_network(4372 paths)、L2 15/15・XML headless で PNG 目視 | 関連: LS-20261023-01, LS-20260929-01, LS-20261008-02, FL-20260929-01, KC-003
- [SC-20261023-02] successes | 茨木 Phase1.1: 歩行網生成を別モデルに分離(自動分類+Street View CSV上書き+sidewalk_gen 片側歩道帯→generated/ に shp+manifest)、本体は path_id で free_space 復元。L2 generator 14/14・本体 28/28、init 12.6s→1.3s | 関連: SC-20261023-01, LS-20261023-02, LS-20261023-01, LS-20261008-02, LS-20260808-01
- [SC-20261024-01] successes | 茨木 Phase2: 車 120 台(driving・左側通行・方向別車線/狭い道の区間予約/一方通行)+2 現示信号 8 交差点+ビュワー軌跡 JSON 6.1MB。L2 31/32 全 PASS(赤進入 0・陰性対照 239 件検出)、Python 独立検査 PASS、600s 記録 8.3s | 関連: SC-20261023-02, LS-20261024-01, FL-20261024-01, SC-20260813-01, SC-20260812-05, LS-20260812-06
- [SC-20261024-02] successes | 茨木 Phase2.1/2.2: 2 本の研究通り+30 m 切り端に縮小(study_area 切替)、停止線後退+前端停止+車間 1.6-2.8 m、交差点ゾーン排他(ベジエ軌跡で衝突)、優先関係、狭道の方向ロック、所要時間経路、ポアソン発生。L2 40/40、check_traj PASS、重なり 1891→0、停止線越え 14.4→0 m | 関連: SC-20261024-01, FL-20261024-02, LS-20261024-02, LS-20261024-01, SC-20261023-02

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
- [LS-20260808-01] lessons | 大量文字列結合はループ内+連結でなくlist蓄積→concatenate一括結合(2025.6.4でconcatenate/sum/with_precisionをL2実測済み) | 関連: SC-20260808-01
- [SC-20260812-01] successes | gama-server経由で走行中の実験速度を動的変更(expressionで`minimum_cycle_duration <- x;`直接代入、pause/playも動作、60947→2.0 cycles/s実測) | 関連: LS-20260812-01, LS-20260706-05
- [SC-20260812-02] successes | Recursive Logit価値関数ソルバをGIS非依存のrl_solver speciesで実装、単体テスト41件がL2全PASS(手計算一致1e-9・uターン除去・行和ゲート・性能実測) | 関連: LS-20260812-02, LS-20260812-03, KC-002, KC-003
- [LS-20260812-01] lessons | expressionコマンドは代入文を実行可能・gui experimentのloadは即応答(LS-20260706-05の当該項目を訂正)・GamaSyncClientでtime.sleepはハング(asyncio.sleepを使う) | 関連: SC-20260812-01, LS-20260706-05
- [LS-20260812-02] lessons | gama_lint常駐サーバーは失敗したモデルの結果をキャッシュする。FAIL後は--stopしてから再lintしないと古いエラーが返り続ける | 関連: SC-20260812-02, SC-20260706-03 (archived: 2026-10, superseded by LS-20261007-07)
- [LS-20260812-03] lessons | GAMLのコンテナ要素アクセスは約0.6μs/回でこれが数値ループの性能上限(list≒matrix、属性ローカル退避も無効)。matrix*matrixは要素積で行列積ではない | 関連: SC-20260812-02, LS-20260808-01
- [SC-20260812-03] successes | RLソルバを実網(740アーク)で検証し安全弁/リンク流量/solve_changedを追加、テスト74件L2全PASS。z+flow x20がコールド4.8s・ウォーム3.4s | 関連: SC-20260812-02, FL-20260812-01, LS-20260812-04
- [LS-20260812-04] lessons | 合成格子テストは実網の病理を検出しない/十分条件ゲート(行和)の失敗を異常扱いしない(実網は‖M‖∞1.86でもρ0.58)/絶対許容誤差の値を確率の分母に使わない | 関連: FL-20260812-01, SC-20260812-03
- [SC-20260812-04] successes | RLソルバを実GISに載せ住民1000体が実歩道網を歩き卓の変更で行き先が変わるモデル完成、L2で7アサート全PASS(リンク離れ0.0m実測) | 関連: SC-20260812-03, FL-20260812-02, LS-20260812-05, LS-20260812-03
- [LS-20260812-05] lessons | list返しactionのnil判定は`= nil`不可(代入時に空リストへ変換)/式中の直接empty()はNPE/実行時例外のフレーム並びで箇所を機械的に特定する | 関連: FL-20260812-02, SC-20260812-04
- [FL-20260812-03] failures | reflexのwhen:から毎サイクル1000体ぶんアクションを呼びGAMAのThreadLocalリークで実行が停止(Entry481万個/269MB、jstack全サンプル一致)(resolved) | 関連: SC-20260812-05, LS-20260812-06
- [SC-20260812-05] successes | 住民1000体モデルに車とpark-and-walkを実装(車道RL+drivingスキル+駐車場MNL+逐次探索+3回打ち切り)、L2で11アサート全PASS。車リンク離れ0.0m/探索+歩行6.91分(文献6分27秒) | 関連: SC-20260812-04, FL-20260812-03, LS-20260812-06, LS-20260812-07
- [LS-20260812-06] lessons | GAMA 2025.6.4はreflexのwhen:や毎サイクル式からのアクション呼び出しでThreadLocalが溜まり実行が劣化して停止する。状態変更時に真偽値属性を維持する/jstack+jcmd GC.class_histogramで数分で確定できる | 関連: FL-20260812-03, SC-20260812-05, LS-20260812-03
- [LS-20260812-07] lessons | RLでノードを目的地にするには長さ一定の仮想スタブアークを往復2本足して吸収状態を一意にする。スタブはRLの状態空間だけに置きas_driving_graphには入れない。compute_path nodes:版はlocationを始点へ動かしfinal_targetも設定する(バイトコードで確認) | 関連: SC-20260812-05, LS-20260812-04
- [SC-20260812-06] successes | 参加者向け4指標(A/B/C/D)を実装、A/B/Cは解析計算でエージェント非依存。R0の指標Aが独立検算値と完全一致、決定論性の差0.0、L2で18アサート全PASS | 関連: SC-20260812-05, SC-20260812-03, LS-20260812-08
- [LS-20260812-08] lessons | 反復ソルバの値を人に見せるときは(1)入力を単位量に正規化(2)暖機開始点を渡さない(3)一括版と分割版の一致をアサート。許容誤差は指示のまま採らず実測して決める | 関連: SC-20260812-06, SC-20260812-03, LS-20260812-04
- [SC-20260812-07] successes | deck.gl補間のための固定長スロット送信(歩行者300/車200/電車8)と電車+駅の乗降を実装、L2で23アサート全PASS。同一スロット1フレーム最大移動12.5m(=歩行速度そのもの)・すり替わり0件・枯渇0回 | 関連: SC-20260812-06, LS-20260812-09, LS-20260812-06
- [LS-20260812-09] lessons | 添字で補間する受け手へは固定長スロット+位置据え置き+**不可視はアルファ0**(radius/sizeの0はfalsy判定と最小ピクセル下限で消えない)。再利用前に不可視で1フレーム送出する。検査上限は実時間でなく経過シミュレーション時間で正規化する | 関連: SC-20260812-07, LS-20260812-06
- [SC-20260813-01] successes | 送信位置だけを横オフセットして車を左車線・歩行者を歩行帯へ寄せ、角度を移動ベクトル+補間に、電車を駅長120mの4両編成にした。L2で27アサート全PASS(左車線ずれ0.0m/shared歩行者1.5m/編成間隔30.0m) | 関連: SC-20260812-07, SC-20260812-05, LS-20260813-01, LS-20260812-09
- [LS-20260813-01] lessons | 「進行方向の左」はGAMAの世界y反転を実データで判定してから符号を決める。描画オフセットを入れたら「ネットワークからの距離0m」検査もオフセット後の位置で測り直す。角度規約は推測せず同一リンク上でheading由来値と突き合わせて実測する | 関連: SC-20260813-01, LS-20260812-09
- [SC-20260813-02] successes | 車アイコンの角度を位置差分から**走行中リンク(current_road)の方向**由来に変更。同条件(2 cycle刻み)で1フレーム最大変化 62.89度(=180x補間係数に張り付き=移動ベクトルの反転)→36.26度、30度超 1.313%→0.014%、直進中のリンク方向との差 7006件すべて0.0度 | 関連: SC-20260813-01, LS-20260813-02, LS-20260813-01
- [LS-20260813-02] lessons | 「1フレームあたりの変化量」の検査はライブと同じフレーム刻み(実時間送信間隔÷minimum_cycle_duration)で回す。刻みが違うと同じ実装で桁が変わる。アサーションが落ちたら入力GISのmtimeを疑い、改修前コードを同じデータで走らせて切り分ける | 関連: SC-20260813-02, LS-20260813-01, LS-20260812-09
- [FL-20260929-01] failures | 歩行者パス生成: global 変数の `parameter: true` は Unknown facet(experiment で parameter var: を使う)。wall 0体で `(wall closest_to self) distance_to self` は NPE。入力 openarea.shp への save 上書きで実行ごとに入力が変わる | 関連: LS-20260929-01
- [LS-20260929-01] lessons | generate_pedestrian_network は wall 無しでも動く(実データ L2 で paths=2094)。wall を消すなら initialize を固定 distance にし masked_by を外す。生成物は入力と別名で save | 関連: FL-20260929-01
- [SC-20260929-01] successes | 歩行者パス生成を wall 任意化(file_exists+empty(wall)分岐、masked_by 空リスト可)+入力非上書き(_carved 別名保存)。L2 3通り PASS・入力md5不変 | 関連: FL-20260929-01, LS-20260929-01
- [FL-20260929-02] failures | LOCAL_CS の .prj(CityScope_Local_Meter)で GAMA が "Inconsistency between the data and the CRS" → ナビゲータ全ファイル 0 object。`shape_file(path,"EPSG:3857")` 上書きか .prj 削除で全14ファイル読込OK。run_gaml.sh は "Runtime error:" を見逃し誤PASS | 関連: LS-20260929-02
- [LS-20260929-02] lessons | "0 object" 表示はまずレコード数をバイナリで数え、headless で contents 長を実測。L2 PASS でも [L2] 出力が出ているか必ず確認 | 関連: FL-20260929-02
- [SC-20260929-02] successes | run_gaml.sh の誤PASS修正: `^Runtime error:` 検出追加、出力0行で WARNING+ログ保持。5ケースで判定確認 | 関連: FL-20260929-02, LS-20260929-02
- [SC-20260929-03] successes | LOCAL_CS の temma_table を EPSG:6674 へ平行移動し gama_environment+CityIO(32x18x25m, virtual)に設置。GAMA CRS_transform と pyproj の差は最大0.10mm(576セル+145ノード) | 関連: FL-20260929-02, LS-20260929-03
- [LS-20260929-03] lessons | CityScopeJS 連携では .prj削除/EPSG:3857上書きは不可(lon/lat が赤道付近に飛ぶ)。実在投影系へ平行移動し GEOGRID も同一変換で作る。Brix の with_precision 6 が約0.1mの精度上限。gama_lint は同名ファイルの結果をキャッシュし得る | 関連: SC-20260929-03, FL-20260929-02
- [SC-20260929-04] successes | temma_table に SFM 歩行者+時刻表CSVの4両電車+cityscopeJS送信を1種1ファイルで実装(BrixBase slot_pool 汎用化)。L2 14アサート全OK: 停止誤差0.0m・スロット固定300+8・可視すり替わり0 | 関連: SC-20260929-03, SC-20260812-07, LS-20260812-09, LS-20260929-04
- [LS-20260929-04] lessons | compute_virtual_path は現在地=目的地で例外→距離>1mのときだけ呼ぶ / 引数名 path 不可 / 分割ファイルは model 名を別に / lint「0件FAIL」は import 先エラー / gui 実験に minimum_cycle_duration が無いとライブが全速 | 関連: SC-20260929-04, LS-20260812-02
- [SC-20261007-01] successes | GAMA プロジェクトを CS_Simulation_GAMA/CityScope_GAMA/{models/{common,driving,residents,temma},includes/{gama_environment,_legacy}} に平坦化し全参照更新。L1 全PASS、L2 Temma/Residents PASS | 関連: SC-20260929-04
- [SC-20261007-02] successes | GAMA 側を common / real_city(共有 gama_environment) / virtual_city/<table>(独立プロジェクト+gama.json) に再編、brix.py が gama.json で自動選択。L2 Temma/Residents PASS、5コミット | 関連: SC-20261007-01, LS-20261007-01
- [LS-20261007-01] lessons | GAMA の相対パスはエントリーモデル基準→import 元の順で解決 / プロジェクト跨ぎ import は動く / zsh は $P を分割しない / autocrlf=input で改行だけの差分が残る | 関連: SC-20261007-02
- [SC-20261007-03] successes | temma_table を cityscopeJS でライブ確認(L3)。CityIO ws を LISTEN して歩行者最大92・電車101フレームを実測、Pause で停車中4両が駅中央に描画されることを目視 | 関連: SC-20261007-02, SC-20260929-04
- [FL-20261007-01] failures | pedestrian スキルの walk(経路追従)は人同士の力を計算しない(正面衝突実験で forces 0 回・横ずれ 0.0m・すり抜け)。waypoints を得て walk_to bounds で角から角へ+各人の lane オフセットで解決、L2 で斥力 95.9% | 関連: LS-20261007-02
- [LS-20261007-02] lessons | SFM の効き目は正面衝突の小実験で forces 割合・横ずれ・最小間隔を数値で確認。walk は斥力なし/walk_to bounds はあり。検査は歩行中の人に限定。0.8px/m の地図で目視判定しない | 関連: FL-20261007-01
- [SC-20261007-04] successes | temma: 上下線を帯の上下半分へ分離(9.5 m)、ドア位置での乗降、出入口を戸口化して重なり 6%→3%。L2 21/21、L3 で停車位置を目視 | 関連: FL-20261007-01, LS-20261007-03
- [LS-20261007-03] lessons | 重なりはパラメータでなく発生場所の分類で原因特定 / 同 seed でも L2 指標は数%揺れる / 電車スプライト幅 7.5 m を線路間隔に見込む / gama stop 直後の start は brix が落ちやすい | 関連: SC-20261007-04
- [SC-20261007-05] successes | gama_lint を一時コピー方式にして前回FAILのキャッシュを解消(--stop不要)、Error/Info区別・複数ファイル対応。search_index に語幹一致・複数語・全文フォールバック(pheromone→Ant Foraging)。fixture の lint FAIL を修正 | 関連: LS-20261007-07
- [LS-20261007-07] lessons | 同じツール不具合の回避手順がMemoryに2回以上出たらツールを直す。lintキャッシュは修正済みで --stop 回避は不要(import先のキャッシュは未検証) | 関連: SC-20261007-05, supersedes LS-20260812-02
- [FL-20261007-02] failures | CityIO gama stop 直後の start が終わりかけの古い GAMA(ポート8000)を再利用し brix が接続できない競合。プロセス消滅待ちでは不足(SIGKILL 後もソケットが約0.45s残る)、ポート閉鎖待ちで解決、brix 先死の再現条件で5回検証 | 関連: LS-20261007-04
- [LS-20261007-04] lessons | 上書きされたログは矛盾から書き手のプロセスを推理 / ラッパー経由の子は killpg(pgid,0)==ESRCH まで待つ / gama_lint は連続起動で 6868 が二重化しうる | 関連: FL-20261007-02
- [LS-20261007-05] lessons | GUI のカクカクは描画間隔(step/live_speed、補間なし)が主因。temma で SFM 揺れ 1.1% のみ。step 0.1 s で 1コマ 0.13 m・重なり 0.44%・21 検査 PASS | 関連: SC-20261007-04, FL-20261007-01
- [LS-20261007-06] lessons | 規律は AGENTS.md に一本化し CLAUDE.md は @AGENTS.md の import のみ(親に CLAUDE.md があると AGENTS.md は読まれない)/ Codex 用に .agents/skills/gaml を symlink / Memory ID は書く直前に空き確認 | 関連: SC-20261007-05, LS-20261007-07
- [LS-20261008-01] lessons | gama_lint の同フォルダ一時コピーは GUI のビルド情報を乱し、相互 import で偽の二重定義を出した。OS 一時フォルダに import 閉包をミラー(データは symlink)する方式に変更。GUI だけのずれたエラーは Project→Clean | 関連: SC-20261007-05, LS-20261007-07, LS-20260812-02
- [SC-20261008-01] successes | temma: WalkwayGenerator で路地込み歩行網と建物出入口を生成し、出入口から出入りするように。生成 L2 5/5、Temma L2 24/24(入館は出入口1.5 m以内) | 関連: SC-20261007-04, LS-20261008-02
- [LS-20261008-02] lessons | generate_pedestrian_network は clean_network で最大成分のみ→部分ごとに呼ぶ / 直線アクセス路は内側の家で隣家をなぞる(intersects で判定) / 生成物は描画して目視 | 関連: SC-20261008-01
- [SC-20261008-02] successes | temma に世帯3種・mall(区域自動配置)・来訪者・商店街前通過数・household 送信。施設変更は facility_planner が退避→予定変更→撤去。L2 4シナリオ全PASS、実行中切替で取り残し0。来訪者の商店街通過 RD01 0人/RD02 70人 | 関連: SC-20261008-01, LS-20261008-03
- [LS-20261008-03] lessons | ask 内の myself は呼び出し側 / create 内は同名属性が優先(生成元は myself) / among 付き変数を batch で固定すると全候補を探索→parameter にも among / 施設撤去は退避→予定変更→撤去→網再構築 | 関連: SC-20261008-02
- [SC-20261008-03] successes | temma の見た目を JS 側だけで改善: 3コマ歩行アニメ(移動量で切替)・人流ヒートマップ(移動した人のみ90秒蓄積)・household 色分け・街の描き方3案(canvas→BitmapLayer)。CityIO display でプロジェクションも追従。両アプリ build 成功・ライブで目視 | 関連: SC-20261008-02
- [LS-20261008-04] lessons | walk_to+点の角なら build_intersection_areas 不要(起動 14.5→1.6 s)/ GUI のカクカクは描画を疑い静的層は refresh:false・重い層は visible でオフ / batch 実験名1文字は起動失敗 | 関連: SC-20261008-02, LS-20261007-05, FL-20261007-01
- [FL-20261008-01] failures | GUI の周期停止は Gama.ini(-Xms16G -Xmx32G AlwaysPreTouch)が全 GAMA に効いてスワップ 9.4 GB。-Xms2G -Xmx8G・PreTouch 削除で解消(ユーザー確認) | 関連: LS-20261008-04, LS-20261007-05
- [LS-20261009-01] lessons | プロジェクションの枠合わせは四隅を投影した px で行い縦は scaleY 補正(deck.gl 球面 mercator と GRS80 で南北が 0.45% 伸びる)。調整は fit 比の倍率・ずれで保存し解像度変化に強く | 関連: SC-20261008-03
- [FL-20261009-01] failures | temma ライブが実時間の1/10: brix が .env の GAMA_STEP_SECONDS=1 で x1 を minimum_cycle_duration=1.0 に換算(temma の step は 0.1)。jstack でシミュレーションのスレッドが waitDelay で寝ていると判明、モデルは 1.3 ms/サイクル。brix が GAMA に step を問い合わせるよう修正 | 関連: LS-20261008-04
- [SC-20261010-01] successes | temma の送信を毎サイクル(0.1 s)に。1秒おきの直線補間で角を斜めに切りカクついていた。L2 33件 PASS、ライブで毎秒約10コマ。遅さの真因は brix の速度換算(GAMA_STEP_SECONDS=1)で f743624 で修正済み | 関連: SC-20261008-02, SC-20261008-03
- [LS-20261010-01] lessons | GAML の `x in map` は値を探す。キーは `contains_key`。ライブ専用の分岐(use_brix)は L2 で通らないので、ライブで途中経過まで測る | 関連: SC-20261010-01
- [FL-20261014-01] failures | 新規カメラ別設定 temma_table@<camera>.json は送信既定ON。未補正scanが192セルをErrで上書き→includesから復旧。本番卓でscan前に送信フラグ確認とGEOGRIDDATA退避 | 関連: SC-20261010-01
- [LS-20261014-01] lessons | ガラス越しの四隅マーカーは映り込みで毎フレーム欠ける→3秒合算で2/10→10/10。UVCのAF停止は既定(無限遠)で止まりボケる。focus_absoluteを掃引しLaplacian最大で固定・camera_focusに保存。ssh越しpkill -fは自分のbashにも一致する | 関連: FL-20261014-01
- [LS-20261014-02] lessons | GAMA 座標の描画はフレーム間補間しない(高速再生で直線補間が建物を突っ切りワープに見える)。ワープ報告はまず GAMA 側の1サイクル移動量で切り分け(temma 最大 0.25 m/0.1 s・飛び0) | 関連: FL-20261009-01
- [SC-20261014-01] successes | temma に LEGO 施設5種(mall 4x5/office 2x3/park 3x3/apartment 2x2/shop 1x1)。完成ブロック+再開発地+3秒静止で反映、撤去は退避と経路の引き直し。Huff で買い物先。北と南のモールで商店街前の通行 593 対 385。L2 7実験PASS、ライブで確認 | 関連: LS-20261014-03, SC-20261008-02
- [LS-20261014-03] lessons | compute_virtual_path は網の外の人を網上へ瞬間移動させる→最寄りの網上の点で計算して戻し、そこまで歩かせる。撤去した近道を通る予定の人は経路を引き直す | 関連: SC-20261014-01
- [SC-20261015-01] successes | temma の模擬時間を 11-15 時に限定し、翌日へループ。平日/休日をライブで切替(brix day → ask simulation)。匿名の人の目的を行き先から決め「その他」0%。DayClock とパネルのボタン。L2 8実験PASS | 関連: SC-20261014-01
- [LS-20261015-01] lessons | 四隅マーカーを表裏両方で読んで混ぜると鏡像ペアが入れ替わり4点でねじれ解がrms0で通る→片方の向きだけで解き凸性で棄却。ピント変更後は再キャリブ。クリック補助の精度 | 関連: LS-20261014-01
- [LS-20261015-02] lessons | GAML の loop from: 0 to: length-1 は空リストで逆向きに1回回り index out of bounds。if(!empty) で包む(三項で range/[] は型 unknown) | 関連: SC-20261015-02
- [SC-20261015-02] successes | temma 先読みモード: GAMA が step 0.5・MAX で1秒ごとの軽量フレーム→brix が圧縮保持(4h=77MB)し任意速度・任意時刻で再生。LEGO変更で同じ日を再計算(画面時刻は保持)、ライブへは追いつき後に続き。ライブ MAX x51→x200。L2 10実験PASS | 関連: SC-20261015-01, LS-20261015-02
- [FL-20261015-01] failures | temma ライブが SimulationError(index out of bounds)で停止。原因は compute_virtual_path の内部(Do/If/Reflex のスタックで特定、Loop なし)。try/catch で直進にフォールバック。brix は sim_error をパネルに表示 | 関連: LS-20261014-03, LS-20261015-02
- [FL-20261015-02] failures | 「GAMA と接続」が無言で失敗: 手動 brix がポート占有でも CityIO は :8765 が開けば成功扱い、temma_lab は gama.json 無しで Main.gaml に黙ってフォールバック、.env の既定値と明示指定が区別不能。CityIO がポート占有者・brix 即死をエラーで返し、brix はモデル無し/読込失敗を sim_error に | 関連: FL-20261015-01
- [LS-20261015-03] lessons | 日次モデルは先読み(GAMA最大速度で先に計算→ブラウザで任意速度・時刻再生)だけを出す。ライブは遅く議論に使えず切替を見せると混乱。brix が day_seq で判定して自動で先読みへ、JS のモード切替は削除 | 関連: SC-20261015-02, FL-20261015-02
- [SC-20261015-03] successes | temma 再生を下部プレイヤーバー1本に集約(状態はセグメントの塗りで表示、シークバー1本、凡例と重ならない)。スキャン切替前に盤面をシナリオ自動保存→戻すで復元(GAMAまで追従を確認) | 関連: SC-20261015-02, LS-20261015-03
- [FL-20261015-03] failures | GAMA network 拡張の websocket スレッドが接続ごとに1コアを回し続け、実験破棄後も残る→同じ gama-headless を使い回すと溜まって先読み x54 に低下。再起動で x178。CityIO start は管理下の GAMA を毎回再起動 | 関連: FL-20261015-02, SC-20261015-02
- [LS-20261015-04] lessons | CityScoPy 認識不良は px/bit(720pで6x6は3.4-4.1)・ガラス反射・ID不一致に分けて取り込みフレームで比較。最大ch+CLAHE+範囲限定+1.5倍で c922 0.9→2.0枚。A4シートが並び順IDで印刷する不具合(mall=3≠35)。ndarray.max(axis=2)は遅い | 関連: LS-20261015-01
- [SC-20261015-04] successes | 四隅マーカーMALLを3隅で建て、建った後は2隅で保持(layout_held=建っている施設キー)。GAMLにstarts_withは無い→copy_between。split_with "@,x" でキー分解。L2全10実験PASS | 関連: LS-20261015-04, SC-20261015-02
- [LS-20261015-05] lessons | 展示Mac(macOS26.2)デプロイ: brew python@3.12 は libexpat 不一致で壊れる→uv管理Pythonでvenv。アプリ内ブラウザペインは別ポート通信を止める→本物のChrome(headless+CDP)で確認。Gama.app の gama-headless.sh に実行権限。先読み x527 | 関連: FL-20261015-03
- [SC-20261015-05] successes | 仮想/実在都市の判定を GEOGRID header context に一本化(JSとbrixが同じ値)。brix は real→real_city Main.gaml+gama_environment/<table>、欠け・食い違いは理由付き sim_error、status に city_kind。展示サーバーで temma_lab→temma_table 統一、テーブル3つに整理(バックアップ済み) | 関連: LS-20261015-05, FL-20261015-02
- [FL-20261015-04] failures | ThinkPad の .env が別 CityIO に切替わっていたのに気づかず本番 scan を pkill で停止。daemon に死活監視なし→revive 追加。共有PCは daemon.log の watching 先を確認してから触る | 関連: FL-20261014-01
- [LS-20261020-01] lessons | 共通乱数: 実行中の seed <- 42 で乱数列は巻き戻る(L2確認)。every(N #cycle) は日の始まり基準に。やり直しの位置がきっかけで違うと発散。ライブは実時間のきっかけ等で同配置でも約1%ずれる→完全一致には回ごとにモデル再読込 | 関連: SC-20261015-02
- [SC-20261020-01] successes | temma 論文2シナリオ: 北=高齢者/南=子育て、大学生3種(一人暮らし・実家・電車通学、大学はオフィス方式)、指標(旧商店街の利用者・買い物の道のり・モール利用者)、open_areas で題材の区域を限定。L2 新規49件PASS、既存は lookahead_off の既知4件以外PASS | 関連: SC-20261014-01, LS-20261020-02(2026-10-21 ui-overhaul へ取り込み済み。課題A は RD04 消滅で要作り直し)
- [LS-20261020-02] lessons | 流れを足したら指標に占める割合を測ってから人数を決める(学生43%→27%)。置けば一定数の流れ(モール来街者)は比較指標にならない。GAML に join は無い / run_gaml.sh は出力先頭40行のみ | 関連: SC-20261020-01
- [LS-20261020-03] lessons | GAMA network拡張のスレッドは while(isAlive){} の空ループで、stop も do disconnect も効かない→JVMごと捨てる。計算1回=新実験を2台(8000/8001)交代で回すと切替3.9s・空回りは1本で頭打ち。init 冒頭でも seed 固定が要る。ただし新しいJVMどうしで結果が2通りに分かれる(原因未特定、約0.4%) | 関連: LS-20261020-01, FL-20261015-03
- [LS-20261020-04] lessons | GAMA は import 由来の global reflex の順も species の step 順も JVM 起動ごとに変わる→乱数の割り当てが入れ替わり同条件でも結果が2通り。global は action 化して1つの reflex から順に呼ぶ、species は schedules: [] + 管理 species(town_clock)で順を固定→新JVM 5回の丸1日がバイト一致。species 内 write は gama-server に転送されない | 関連: LS-20261020-03
- [FL-20261021-01] failures | 代入文に min:/max: facet を付けて Unknown facet min(宣言専用)→max(min())で解決。advanced_driving は 2025.6.4 で未定義(driving に統一)(resolved) | 関連: SC-20261021-01, LS-20261021-01
- [LS-20261021-01] lessons | moving スキルはグラフ重みが移動時間の倍率(重み2倍で到着10→20ステップ、goto on:/follow とも)。知覚コストで path_between し follow move_weights: 長さ/速度係数 で物理移動を分離できる(L2実測) | 関連: SC-20261021-01, FL-20261021-01
- [SC-20261021-01] successes | 自転車利用者の最小モデル(moving+自転車用有向グラフ+知覚コスト経路+move_weights物理速度)L2 5アサートPASS。自転車道の滞在比率0.260(対照0.090、延長比0.083)、実効/希望速度0.893、網離れ0.0m | 関連: LS-20261021-01, FL-20261021-01, KC-004, SC-20260812-05
- [SC-20261021-02] successes | temma 展示: 印刷モールを全表示モードで商業施設の描画に(3隅置く/2隅維持をJSにも)、auto_run:false+「この街で1日を動かす」ボタン(押下→0.1〜0.5s)、60型TV ?tv=<table>(MIT風レーダー+3D、指標は runs.py indicators())。デプロイ後は CityIO 再起動で GAMA が管理外→stop/kill/start | 関連: LS-20261020-04
- [FL-20261021-02] failures | gama-server の expression で begin_run(歩道 create+グラフ再構築)すると compute_virtual_path が全経路 nil で失敗→人が直進して詰まる。init/ステップ内なら正常。begin_run は記録だけ→world_step で建てる | 関連: LS-20261020-04, SC-20261021-02
- [LS-20261021-02] lessons | 卓の基本配置を変えるときは GAMA 環境データ・CityIO の GEOGRID/GEOGRIDDATA・scan_cells をそろえ、最後にスキャナを再起動(起動時に読んだ古い用途で書き戻す)。順序: CityIO更新→scanner_run 再起動→GEOGRIDDATA 再投入 | 関連: SC-20261021-02
- [SC-20261021-03] successes | temma の大学生が北西角から入る→大学のドア3つが自動配置で北辺に並び、university.shp も L 字だった。shp を 9×5 長方形に、門を南(正門)/西/北の辺中央に固定(entrances の gate 属性)、door_for で正門に 80 m の引力。generate L2 7/7、TemmaCheck 15実験は既知5件以外 FAIL 0。商店街前の学生通行 269→148 | 関連: LS-20261021-03, SC-20261008-01
- [LS-20261021-03] lessons | 入り方が不自然ならドア位置と建物 shp を描いて確認。自動ドアは同じ辺に並ぶことがある→意味のある門は固定点、最寄り選択で正門にならないなら正門に距離の引力。マス用途の変更時は建物 shp も(LS-20261021-02 の「shp は元々全体」は誤り) | 関連: SC-20261021-03, LS-20261021-02
- [SC-20261022-01] successes | temma の学生がキャンパス内を歩くように: 3D モデルどおりの門3つ・並木道・中庭環状路・入口6を WalkwayGenerator に(門ごとに独立した枝)、大学の door を建物入口に(門は経由点、door_for は門を選んでその枝の入口)。generate L2 12/12、TemmaCheck 15実験は既知5件以外 FAIL 0。キャンパス内の標本 0→2697/日 | 関連: SC-20261021-03, LS-20261022-01
- [LS-20261022-01] lessons | 敷地内を歩かせるなら歩道は門ごとの独立した枝に(つなぐと門の選択が経路計算に上書きされ街の人の近道にもなる)、入口を door・門は経由点、回廊は walk_area へ。door_for の one_of は乱数列をずらし指標が数%動く | 関連: SC-20261022-01, LS-20261021-03
- [LS-20261022-02] lessons | 基本配置で置けない土地にしたマスには GEOGRIDDATA の古い施設が残る(スキャナーは読まない・GAMA は無視)→描画も buildable_types と同じ規則で描く。古い値を消すのはスキャナー再起動→再投入 | 関連: LS-20261021-02, SC-20261021-03
- [LS-20261022-03] lessons | 卓のルールを他クライアントに写すなら印刷モールの角検出(3角)も写す(写さないと角4マスの案を「モールなし」と数え二重配置を許す)。画面から置くときはブロック全マス、消すときはブロック単位。種類ごとの個数上限は GAML に無い→仮置きは明記して確認 | 関連: LS-20261022-02, LS-20261021-02
- [LS-20261023-01] lessons | GUI display の PNG はヘッドレス XML 実行(Output name/width/height)で約20秒で取れる(-batch とは別) / list<pair<rgb,string>> リテラルは値まで color に cast され実行時エラー / 2d の draw width は見えないので幅員バッファで描く | 関連: SC-20261023-01, LS-20260706-04
- [LS-20261023-02] lessons | GAML に join 無し→concatenate / save shp は PolylineZ・PolygonZ(13/15)+.fix で出る / csv_file(path,",",string,true) で ID を文字列のまま読める / error 文は headless で "Runtime error:" になり run_gaml.sh が FAIL | 関連: SC-20261023-02, LS-20260808-01
- [LS-20261023-03] lessons | 歩道帯は断片ごとに分け、短い断片(world 境界の切れ端)と主歩行空間に連結しない断片は生成前に捨てて警告。生成側で「全帯を path が通る」を検査し、利用側は生成された帯だけを検査 / ネストした each は内側を指し L1 を通る | 関連: SC-20261023-02, LS-20261008-02
- [LS-20261024-01] lessons | driving の location は車両中心(停止列で leading_distance=Δs−(Lf+Lb)/2)/test_next_road(agent new_road) は readyToCross が呼ぶ上書き可能な進入フック(javap で確認)/segment_index_on_road は極短リンク終端で古い値が残る/loop from>to は逆向きに回る/書き出しは GAMA 外で独立検査 | 関連: SC-20261024-01, FL-20261024-01, SC-20260813-01, LS-20260812-07, LS-20260812-06
- [LS-20261024-02] lessons | driving で停止線制御: max_speed √(2b·残り) で絞り、手前で speed 0+max_acceleration 1e-4 で保持(0 は NaN)、黄判定は 4 m/s2、proba_respect_priorities 0、出口容量は Σ(車長+車間)で見て短い出口は一括許可、飛ばした区間も解放、競合は列先頭のみ、交差点内はベジエで描く。詰まりは保持理由別集計+連鎖ダンプで特定 | 関連: FL-20261024-02, SC-20261024-02, LS-20261024-01, LS-20261023-03
- [FL-20261024-03] failures | 茨木 Phase 3 歩行者×車: 停止車の姿勢の揺れ(頂点の向き・停止中の横ずらし)、曲線進入前の未検査、revert→hold 持ち越しの自己ロック、車へのスナップ、階段足元を高架扱い、よける側の往復、列途中の許可保持による全域渋滞、黄で止まると決めた車が後で許可され赤越え | 関連: SC-20261024-03, LS-20261024-03
- [LS-20261024-03] lessons | 車×歩行者は seed 8 本で種類別に数え1件ずつ追跡/衝突判定は全箇所同じ車体矩形+r、停止車は姿勢固定・横ずらしは走行中のみ/前方は経路・ベジエ上の将来位置で検査/歩行者側に解消手段(横によける・迂回・退避、素の一歩)、hold は持ち越さない、礼儀は時間上限付き/待ち指標は拘束時のみ/列途中の許可は返す/黄で止まると決めたら許可しない/OSM 階段足元は layer<0.15 で地上扱い | 関連: FL-20261024-03, SC-20261024-03
- [SC-20261024-03] successes | 茨木 Phase 3 歩行者(2本の通り): 横断歩道6・歩道橋(40%)・W14 共有空間の譲り合い・歩行者信号 G/F/R・ped 書き出し。seed42 で L2 47/47・46/46、衝突/車道上/赤横断/占有横断歩道進入 0、W14 端寄り 98.8%、追越し ≤14.8 km/h、1.59 MB。8 seed 中 7 が全合格 | 関連: FL-20261024-03, LS-20261024-03, SC-20261024-02
- [LS-20261024-04] lessons | 3D street_layout を正に: 幅員=3D・two-way separated ±幅/4・shared/one-way は軸で lane_center と一致(作り直し不要)/W14 ずらしは交差点ベジエでも保持/斜め停止線は車ごとに角で判定/自由端は面の端-1 m/3D 横断歩道の隅切りの隙間は延長+一歩で越える、北西は到達不能/`(bnd+0.01) covers` を毎ステップ書かない(450→13 s)/停止車の前を横切る人は渡らせる | 関連: SC-20261024-03, LS-20261024-03
- [FL-20261025-01] failures | 茨木 triflow の分割: seed42 の書き出しが分割前と byte 一致せず(ロジックは同一、空行だけで実現値が分かれる)/新しい実現値で歩道橋の階段の下端の 1.2 m の膨らみから地上の人が分離型の車道に入った(seed 4/7)→ overpass_area の地上部分から幹線の車道を除いた | 関連: LS-20261025-01, SC-20261025-01, LS-20261024-04
- [LS-20261025-01] lessons | GAMA 2025.6.4 のエージェントの hashCode は species の identity hash 依存(javap)。import 分割では空行だけで実現値が変わる。同一性は「空行・コメントだけ違う版を経由した byte 一致の連鎖」とトークン比較で示す。乱数の消費は rng_usage で追う。実行順は管理 species の schedules で明示(init の最後に作る)。ブロックコメント内の */ に注意 | 関連: FL-20261025-01, SC-20261025-01
- [SC-20261025-01] successes | 茨木 triflow を種類ごとのファイル(species/ io/ checks/、本体 530 行)に分け、コメントを日本語化、.gaml を正本に(パッチスクリプト廃止)。生成側は 1 ファイルのまま日本語化して出力 byte 一致。9 seed で export 48/48・headless 47/47・check_traj 35/35 | 関連: FL-20261025-01, LS-20261025-01
- [FL-20261025-02] failures | 茨木 Phase 4 自転車: 9 seed 全合格に届かず(headless は全合格、export 720 s で毎回 3〜6 本が 1〜2 項目)。車⇔自転車・自転車⇔自転車・自転車⇔歩行者の相互待ち、IDM の緩い減速、交差点内の待ちで領域占有、書き出し検査のフレーム時点のずれ、`at_distance a + b` の優先順位バグ | 関連: LS-20261025-02, LS-20261025-01
- [LS-20261025-02] lessons | 混合交通では「互いに待ったら誰が動くか」を決め、待ち時間で余裕を段階的に下げる/`species at_distance (a + b)` は括弧必須/作成直後は location を置いてから空間問合せ/driving の減速は speed を直接下げる/書き出し検査はフレーム時点と処理順を合わせる | 関連: FL-20261025-02
- [LS-20261026-01] lessons | 分割モデルでは断片で相対パスを使わず本体で `folder("..").path` から絶対パスを一度作る(GUI は式のあるファイル基準で解決、ヘッドレスは本体基準で再現しない)/検査は実際の場所で GUI experiment も XML 実行、XML 実行は必ずタイムアウトで包む/実行中の bash スクリプトを書き換えない/loop from:0 to:length-2 の 1 要素逆回り | 関連: LS-20261025-01, FL-20261025-02, LS-20261023-01
- [SC-20261027-01] successes | 実行中シミュレーションの保存→新 experiment(別 JVM 可)へ restore→続行を gama-server expression で実証。SnapTest は素の restore で40 cycle一致、Temma は13:00で保存(48.8 MB/12〜19 s)、事前作成+restore(約20 s)で14000 cycle 一致、配置B切替の枝も別JVM 2回で一致 | 関連: LS-20261027-01, LS-20261020-03, FL-20261021-02
- [LS-20261027-01] lessons | restore は属性・参照・graph・RNG・cycle は戻すが population の並び順と index カウンタを戻さない→各 species を保存時 max index まで昇順 create してから restore。format: は無視(FST)、record:true+back は不可、expression 末尾に write "ok"、停止後も2.3 GB 残る→restore は JVM ごとに1回、pkill は java 側で | 関連: SC-20261027-01, LS-20261020-04, FL-20261015-03
- [FL-20261027-01] failures | 茨木 Phase 4 修正: ハック撤去・検査巻き戻し後、9 seed で check_layout 全 0、check_traj 3 本全合格、L2 は seed 3 のみ全合格。交差点領域内停止と自転車の相互待ち(主に駅前3号線)が残る | 関連: FL-20261025-02, LS-20261027-02
- [LS-20261027-02] lessons | IDM を殺すには max_deceleration=1e6(a 小だけでは s* 項が残る)/加減速は書き出す点で exp_at+二分法、横ずれは進んだ距離比例/相互待ちは「近づく動きだけ止める」+待たせている相手を記録/中心回転の車体は後端が外へ振れる | 関連: FL-20261027-01, LS-20261025-02
- [SC-20261029-01] successes | temma 商店街の元からある店に入った人が消えていた→店にも inner(3 m 内側)を作り browse 条件を dest.inner != nil に、店内の人は facilities の properties.street_occupants で送り cityscopeJS が施設内の人と同じく描く(data に足すと runs.py/TV の配置キーが汚れる)。L2 6 実験 FAIL 0 | 関連: LS-20261022-03
- [SC-20261029-02] successes | temma の施設内の人を歩き回り→席に整列して静止に(2.5 m 格子・粗→細の席順で少人数でも全体に散る。北西から行順だとモール北端に一列に固まった)、絵は passenger.sprite を送って固定。L2 6 実験 PASS。run_gaml.sh は先頭 40 行しか見せないので最終 PASS/FAIL 行で判定 | 関連: SC-20261029-01
