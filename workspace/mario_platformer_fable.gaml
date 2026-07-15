/**
* Name: MarioPlatformerFable
* Author: GAMA Agent (adjustments driven by claude-fable-5)
* Note: claude-sonnet-5との出力比較用に保存したスナップショット。
*   以降のSonnetによる調整は mario_platformer.gaml 側にのみ加える。
* Description: 横スクロール2Dプラットフォーマー風の簡易ゲーム。
*   矢印キーで左右移動（押している間だけ進む: キーイベント毎に保持タイマーを充填し、
*   タイマー有効中は目標速度へイージング=速度が脈動しない方式）、
*   スペースキーでジャンプ（重力・地面判定・壁判定あり）。
*   クリボーは落下中に上から踏むと倒せる（スコア+1・小バウンド）。横/下から接触はゲームオーバー。
*   ワールド幅210の本家1-1風コース: 段差・穴・土管・足場・コイン列・クリボー9体・ゴール旗。
*   マリオ/クリボーは16x16ピクセル行列によるドット絵（マリオ: 立ち/歩行2F/ジャンプ、クリボー: 歩行2F）。
*   カメラはプレイヤーに追従（横スクロール）。
* Tags: game, platformer, keyboard, camera
*/
model MarioPlatformerFable

global {
	// ワールドサイズ（マス単位。1マス=1m相当）
	int world_width <- 210;
	int world_height <- 20;
	geometry shape <- rectangle(world_width, world_height);

	// 物理パラメータ（本家風: 身長の3.5倍ジャンプ・滞空約22サイクル）
	float gravity <- 0.055;
	float jump_speed <- 0.62;
	float max_vx <- 0.20;
	// 「保持タイマー」方式: キーイベント毎にタイマーを満充填し、有効中は目標速度へイージング。
	// OSオートリピートの発火間隔の隙間でも目標速度が維持され、速度が脈動しない（LS-20260706-10）。
	// HOLD_CYCLES=25(0.5秒相当)はOSの初回オートリピート遅延(約0.3-0.5秒)も吸収する長さ
	int HOLD_CYCLES <- 25;
	float accel_ground <- 0.30;   // 地上イージング率（速い加減速。離して約0.15秒で停止）
	float accel_air <- 0.05;      // 空中イージング率（慣性を保つ・空中制御は弱め）
	float stomp_bounce <- 0.30;   // 踏みつけ後の小バウンド初速
	float max_fall <- 0.9;         // 落下端末速度（薄い足場のすり抜け防止）
	float fall_death_y <- 19.7;    // 穴に落ちた判定（y軸は下向き: LS-20260706-09）

	bool game_running <- false;
	bool game_over_flag <- false;
	bool game_clear_flag <- false;
	int score <- 0;

	// カメラ（プレイヤーを画面中央やや左に置く横スクロール）
	float cam_x <- 11.0;
	float cam_half_view <- 11.0;

	// L2検証用: シード固定・ヘッドレスモードフラグ
	float seed <- 42.0;
	bool headless_mode <- false;
	bool ever_on_ground <- false;
	bool ever_ran <- false;
	bool release_stop_ok <- false;
	float max_jump_peak <- 0.0;
	bool in_flight <- false;
	float takeoff_y <- 0.0;
	float flight_min_y <- 0.0;
	float last_ground_y <- 18.4;
	// L2: 踏みつけ/横接触のスクリプトテスト（コース走行の前に実施。test_phase中はgame_overで停止しない）
	bool test_phase <- false;
	bool stomp_ok <- false;
	bool side_hit_ok <- false;
	int enemies_before <- 0;
	int score_before <- 0;
	int run_start <- 100;          // スクリプトテスト終了後、コース走行を開始するcycle
	// L2: ぬるぬる移動の無脈動検査（定常走行中のvx標本。stddevが小さい=脈動なし）
	list<float> vx_samples <- [];

	player the_player;

	// ---- ドット絵スプライト定義（16x16ピクセル行列） ----
	// マリオ: R=赤(帽子/オーバーオール) S=肌 B=茶(髪/ヒゲ/シャツ/靴) .=透明
	list<string> MARIO_ROWS <- [
		"....RRRRR.......",
		"...RRRRRRRRR....",
		"...BBBSSBS......",
		"..BSBSSSBSS.....",
		"..BSBBSSSBSSS...",
		"..BBSSSSBBBB....",
		"....SSSSSSS.....",
		"...BBRBBB.......",
		"..BBBRBBRBBB....",
		".BBBBRRRRBBBB...",
		".SSBRSRRSRBSS...",
		".SSSRRRRRRSSS...",
		".SSRRRRRRRRSS...",
		"...RRR..RRR.....",
		"..BBB....BBB....",
		".BBBB....BBBB..."];
	// クリボー: D=濃茶(傘) C=クリーム(顔下半分/白目) K=黒(眉/黒目/足) .=透明
	list<string> GOOMBA_ROWS <- [
		"......DDDD......",
		"....DDDDDDDD....",
		"...DDDDDDDDDD...",
		"..DDDKDDDDKDDD..",
		".DDDDKKDDKKDDDD.",
		".DDKKCCDDCCKKDD.",
		"DDDCCKCDDCKCCDDD",
		"DDDCCCCDDCCCCDDD",
		"DDDDCCDDDDCCDDDD",
		"DDDDDDDDDDDDDDDD",
		".DDDDDDDDDDDDDD.",
		".DCCCCCCCCCCCCD.",
		"..CCCCCCCCCCCC..",
		"..KKCCCCCCCCKK..",
		".KKKKCC..CCKKKK.",
		"KKKKK......KKKKK"];
	// ---- アニメーションフレーム（頭部・胴体は共通行を再利用し、差分行のみ定義） ----
	// 歩行1: 足を閉じた通過ポーズ
	list<string> MARIO_WALK1_ROWS <- copy_between(MARIO_ROWS, 0, 13) + [
		"....RRRR........",
		"....BBBB........",
		"...BBBBB........"];
	// 歩行2: 足を大きく開いたストライド（腕も少し引く）
	list<string> MARIO_WALK2_ROWS <- copy_between(MARIO_ROWS, 0, 10) + [
		"..SBRSRRSRBS....",
		".SSSRRRRRRSSS...",
		".SSRRRRRRRRSS...",
		"..RRR....RRR....",
		".BBB......BBB...",
		"BBB........BBB.."];
	// ジャンプ: 腕を上げ、足をたたんだポーズ
	list<string> MARIO_JUMP_ROWS <- copy_between(MARIO_ROWS, 0, 7) + [
		".SS..BBRBBB..SS.",
		".SS.BBBRBBRB.SS.",
		"..BBBBRRRRBBBB..",
		"...BRSRRSRB.....",
		"...RRRRRRRR.....",
		"..RRRRRRRRRR....",
		"..RRBB..BBRR....",
		"..BBBB..BBBB....",
		"................"];
	// クリボー歩行2: 足の開きを入れ替え
	list<string> GOOMBA2_ROWS <- copy_between(GOOMBA_ROWS, 0, 14) + [
		"..KKKCC..CCKKK..",
		".KKKK......KKKK."];
	rgb COL_RED <- rgb(229, 37, 33);
	rgb COL_SKIN <- rgb(248, 184, 120);
	rgb COL_BROWN <- rgb(140, 90, 40);
	rgb COL_CREAM <- rgb(248, 216, 176);
	map<string, rgb> PALETTE <- ["R"::COL_RED, "S"::COL_SKIN, "B"::COL_BROWN,
		"D"::COL_BROWN, "C"::COL_CREAM, "K"::#black];
	// initで全フレームを1回だけ解析してオフセット+色のリストに変換（毎フレームの文字列解析を回避）。
	// spr_pts のキーは "<フレーム名>_r"（右向き） / "<フレーム名>_l"（水平反転）
	map<string, list<point>> spr_pts <- map([]);
	map<string, list<rgb>> spr_cols <- map([]);

	// ---- コースデータ ----
	// コイン位置（リスタート時の再生成にも使用）
	list<point> coin_spots <- [
		{6.0, 18.2}, {10.0, 18.2}, {30.0, 18.2}, {66.0, 18.2}, {68.0, 18.2}, {70.0, 18.2},
		{120.0, 18.2}, {174.0, 18.2},
		{15.0, 15.2}, {16.0, 15.2}, {17.0, 15.2},
		{34.0, 15.2}, {39.0, 12.2}, {40.0, 12.2}, {41.0, 12.2},
		{77.0, 15.2}, {97.0, 15.2}, {103.0, 12.2}, {123.0, 15.2}, {143.0, 15.2},
		{131.25, 16.0}, {169.25, 15.2}, {156.0, 15.2}];
	// クリボー配置: [初期x, patrol_min, patrol_max]
	list<list<float>> enemy_specs <- [
		[29.0, 26.0, 32.0], [41.0, 38.0, 44.0], [68.0, 64.0, 72.0], [88.0, 87.5, 90.0],
		[99.0, 97.0, 105.0], [116.0, 113.0, 120.0], [139.0, 137.0, 142.0],
		[146.0, 143.0, 149.0], [180.0, 176.0, 184.0]];

	init {
		do build_sprites;

		// ---- 地形（y軸は下向き: 地面上面はy=19。LS-20260706-09） ----
		// 基礎地面（穴=ゲームオーバーの隙間を4か所、序盤2.0→後半2.5と徐々に広く）
		create ground with: (shape: rectangle(47.0, 1), location: {23.5, world_height - 0.5});   // x 0-47
		create ground with: (shape: rectangle(41.0, 1), location: {69.5, world_height - 0.5});   // x 49-90 (穴2.0)
		create ground with: (shape: rectangle(37.8, 1), location: {110.9, world_height - 0.5});  // x 92.2-130 (穴2.2)
		create ground with: (shape: rectangle(35.5, 1), location: {150.25, world_height - 0.5}); // x 132.5-168 (穴2.5)
		create ground with: (shape: rectangle(39.5, 1), location: {189.75, world_height - 0.5}); // x 170.5-210 (穴2.5)

		// 浮き足場（レンガ。上面y=16=地面から3上、y=13の高段は足場から乗り継ぎ）
		create ground with: (shape: rectangle(4, 1), location: {16.0, 16.5}, kind: 2);
		create ground with: (shape: rectangle(4, 1), location: {34.0, 16.5}, kind: 2);
		create ground with: (shape: rectangle(4, 1), location: {40.0, 13.5}, kind: 2);
		create ground with: (shape: rectangle(4, 1), location: {77.0, 16.5}, kind: 2);
		create ground with: (shape: rectangle(4, 1), location: {97.0, 16.5}, kind: 2);
		create ground with: (shape: rectangle(4, 1), location: {103.0, 13.5}, kind: 2);
		create ground with: (shape: rectangle(3, 1), location: {123.0, 16.5}, kind: 2);
		create ground with: (shape: rectangle(4, 1), location: {143.0, 16.5}, kind: 2);

		// 土管（緑・高さ2〜3。横からは壁として通れない）
		create ground with: (shape: rectangle(2, 2), location: {22.0, 18.0}, kind: 1);
		create ground with: (shape: rectangle(2, 3), location: {54.0, 17.5}, kind: 1);
		create ground with: (shape: rectangle(2, 3), location: {84.0, 17.5}, kind: 1);
		create ground with: (shape: rectangle(2, 3), location: {110.0, 17.5}, kind: 1);
		create ground with: (shape: rectangle(2, 3), location: {156.0, 17.5}, kind: 1);
		create ground with: (shape: rectangle(2, 2), location: {160.0, 18.0}, kind: 1);

		// 階段A（土管2の先、1段=1マス）
		create ground with: (shape: rectangle(1, 1), location: {58.5, 18.5}, kind: 2);
		create ground with: (shape: rectangle(1, 2), location: {59.5, 18.0}, kind: 2);
		create ground with: (shape: rectangle(1, 3), location: {60.5, 17.5}, kind: 2);
		// 階段B（ゴール前、1-1の締めの大階段風）
		create ground with: (shape: rectangle(1, 1), location: {192.5, 18.5}, kind: 2);
		create ground with: (shape: rectangle(1, 2), location: {193.5, 18.0}, kind: 2);
		create ground with: (shape: rectangle(1, 3), location: {194.5, 17.5}, kind: 2);
		create ground with: (shape: rectangle(1, 4), location: {195.5, 17.0}, kind: 2);

		// ゴール旗
		create goal with: (location: {202.0, 17.5});

		do build_entities;
		create HUD;

		if headless_mode {
			game_running <- true;
			test_phase <- true; // まず踏みつけ/横接触のスクリプトテスト、その後コース走行
		}
	}

	// ピクセル行列を1回だけ解析して描画用オフセット+色のリストを作る（左右反転も事前生成）
	action parse_sprite (string key, list<string> rows, float cx) {
		list<point> pr <- [];
		list<point> pl <- [];
		list<rgb> cl <- [];
		loop r from: 0 to: 15 {
			string line <- rows[r];
			loop c from: 0 to: 15 {
				string ch <- copy_between(line, c, c + 1);
				if (ch != ".") {
					pr <+ {c - cx, r - 7.5};   // cx=スプライト本体の中心列
					pl <+ {cx - c, r - 7.5};   // 左向きは水平反転
					cl <+ PALETTE[ch];
				}
			}
		}
		spr_pts[key + "_r"] <- pr;
		spr_pts[key + "_l"] <- pl;
		spr_cols[key] <- cl;
	}

	action build_sprites {
		do parse_sprite key: "mario_idle" rows: MARIO_ROWS cx: 6.5;
		do parse_sprite key: "mario_walk1" rows: MARIO_WALK1_ROWS cx: 6.5;
		do parse_sprite key: "mario_walk2" rows: MARIO_WALK2_ROWS cx: 6.5;
		do parse_sprite key: "mario_jump" rows: MARIO_JUMP_ROWS cx: 6.5;
		do parse_sprite key: "goomba1" rows: GOOMBA_ROWS cx: 7.5;
		do parse_sprite key: "goomba2" rows: GOOMBA2_ROWS cx: 7.5;
	}

	// コイン・敵・プレイヤー（リスタートで再生成する動的エンティティ）
	action build_entities {
		loop p over: coin_spots {
			create coin with: (location: p);
		}
		loop s over: enemy_specs {
			create enemy with: (location: {s[0], world_height - 1.4}, patrol_min: s[1], patrol_max: s[2]);
		}
		create player with: (location: {2.0, 18.4});
		the_player <- first(player);
	}

	// カメラ追従: プレイヤーを画面中央やや左（+5）に置き、ワールド端でクランプ
	reflex update_camera {
		if (the_player != nil and not dead(the_player)) {
			cam_x <- max(cam_half_view, min(world_width - cam_half_view, the_player.location.x + 5.0));
		}
	}

	// ---- L2スクリプトテスト（cycle 0-99、コース走行前に実施） ----
	// T1(cycle 2-39): クリボーの真上3マスからプレイヤーを落下させ、踏みつけで敵が死に
	//   スコアが増え、ゲームオーバーにならないことを確認
	// T2(cycle 40-99): 残った敵の左2.5マス（地上）から右へ歩かせ、横接触でゲームオーバーに
	//   なることを確認。until条件はtest_phase中のgame_overを無視する
	reflex scripted_tests when: headless_mode and test_phase and the_player != nil {
		if (cycle = 2) {
			enemy e0 <- first(enemy);
			ask the_player {
				location <- {e0.location.x, e0.location.y - 3.0};
				vx <- 0.0;
				vy <- 0.0;
				held_timer <- 0;
			}
			enemies_before <- length(enemy);
			score_before <- score;
		}
		if (cycle = 40) {
			stomp_ok <- (length(enemy) = enemies_before - 1) and (score >= score_before + 1) and not game_over_flag;
			enemy e1 <- first(enemy);
			ask the_player {
				location <- {e1.location.x - 2.5, 18.4};
				vx <- 0.0;
				vy <- 0.0;
				held_timer <- 0;
			}
		}
		if (cycle > 40 and cycle < 99 and game_running) {
			do move_right;
		}
		if (cycle > 40 and game_over_flag) {
			side_hit_ok <- true;
		}
		if (cycle = run_start - 1) {
			// テスト終了: 状態を復元してコース走行を開始
			test_phase <- false;
			game_over_flag <- false;
			game_running <- true;
			ask the_player {
				location <- {2.0, 18.4};
				vx <- 0.0;
				vy <- 0.0;
				held_timer <- 0;
				held_dir <- 0;
			}
		}
	}

	// ---- L2検証用オートプレイ（rc = cycle - run_start） ----
	// 入力はOSオートリピートを模擬して3サイクルおきに発火（保持タイマー方式の無脈動を実測）。
	// phase A(rc 0-39): 右入力→走行速度が出るか + 定常域(rc 20-39)のvx標本採取
	// phase B(rc 40-79): 無入力→保持タイマー切れ+イージングで停止するか
	// phase C(rc 80-): 右入力+ヒューリスティックジャンプ（壁・穴・敵）でクリアを目指す
	reflex auto_play when: headless_mode and not test_phase and game_running and the_player != nil {
		int rc <- cycle - run_start;
		bool push <- not (rc >= 40 and rc < 80);
		if (push and every(3 #cycle)) {
			do move_right;
		}
		if (rc < 40 and the_player.vx > 0.1) {
			ever_ran <- true;
		}
		if (rc >= 20 and rc < 40) {
			vx_samples <+ the_player.vx;
		}
		if (rc = 79) {
			release_stop_ok <- (abs(the_player.vx) < 0.02) and the_player.on_ground;
		}
		if (the_player.on_ground) {
			ever_on_ground <- true;
		}
		// ジャンプ頂点の計測（滞空中の最小y=最高到達点。離陸元は直近の接地y）
		if (the_player.on_ground) {
			last_ground_y <- the_player.location.y;
			if in_flight {
				float peak <- takeoff_y - flight_min_y;
				if (peak > max_jump_peak) {
					max_jump_peak <- peak;
				}
				in_flight <- false;
			}
		} else {
			if not in_flight {
				in_flight <- true;
				takeoff_y <- last_ground_y;
				flight_min_y <- the_player.location.y;
			}
			flight_min_y <- min(flight_min_y, the_player.location.y);
		}
		// ジャンプ判断
		if (rc >= 80 and the_player.on_ground) {
			bool need_jump <- false;
			float px <- the_player.location.x;
			float py <- the_player.location.y;
			// 進行方向の壁（土管・段差）
			geometry wall_probe <- rectangle(0.6, 0.8) at_location {px + 1.0, py};
			if not empty(ground overlapping wall_probe) {
				need_jump <- true;
			}
			// 基礎地面の穴
			geometry gap_probe <- rectangle(1.0, 0.8) at_location {px + 1.3, world_height - 0.5};
			if empty(ground overlapping gap_probe) {
				need_jump <- true;
			}
			// 前方の敵（向かってくる敵は早め、逃げる敵は追いついてから跳ぶ）
			loop e over: enemy {
				float dx <- e.location.x - px;
				if (dx > 0.2 and abs(e.location.y - py) < 1.3) {
					float thr <- (e.dir < 0) ? 2.4 : 1.2;
					if (dx < thr) {
						need_jump <- true;
					}
				}
			}
			if need_jump {
				ask the_player {
					do jump;
				}
			}
		}
	}

	reflex headless_report when: headless_mode and every(100 #cycle) {
		write "[L2] cycle=" + cycle + " player_x=" + (the_player != nil ? the_player.location.x with_precision 1 : -1)
			+ " vx=" + (the_player != nil ? the_player.vx with_precision 3 : 0) + " score=" + score
			+ " peak=" + (max_jump_peak with_precision 2)
			+ " over=" + game_over_flag + " clear=" + game_clear_flag;
	}

	abort {
		if headless_mode {
			if ever_ran {
				write "L2-ASSERT-OK: run speed built up by held-timer easing (vx > 0.1)";
			} else {
				write "L2-ASSERT-FAIL: player never reached running speed in phase A";
			}
			// 無脈動検査: 3サイクルおきの模擬オートリピート入力でも定常走行のvxがほぼ一定
			if (length(vx_samples) >= 15) {
				float sd <- standard_deviation(vx_samples);
				float mn <- mean(vx_samples);
				if (sd < 0.01 and mn > 0.15) {
					write "L2-ASSERT-OK: smooth run, no pulsation (vx mean=" + (mn with_precision 3)
						+ " stddev=" + (sd with_precision 4) + " over " + length(vx_samples) + " samples)";
				} else {
					write "L2-ASSERT-FAIL: vx pulsates or too slow (mean=" + (mn with_precision 3)
						+ " stddev=" + (sd with_precision 4) + ")";
				}
			} else {
				write "L2-ASSERT-FAIL: too few vx samples collected: " + length(vx_samples);
			}
			if release_stop_ok {
				write "L2-ASSERT-OK: player eased to stop after hold timer expired (|vx| < 0.02)";
			} else {
				write "L2-ASSERT-FAIL: player did not stop after input released in phase B";
			}
			if stomp_ok {
				write "L2-ASSERT-OK: stomp from above killed the enemy (+1 score, no game over)";
			} else {
				write "L2-ASSERT-FAIL: stomp test failed (enemy not killed or game over triggered)";
			}
			if side_hit_ok {
				write "L2-ASSERT-OK: side contact with enemy caused game over";
			} else {
				write "L2-ASSERT-FAIL: side contact did not cause game over";
			}
			if (max_jump_peak >= 2.8 and max_jump_peak <= 4.2) {
				write "L2-ASSERT-OK: jump peak is mario-like (" + (max_jump_peak with_precision 2) + " tiles, target 3-4)";
			} else {
				write "L2-ASSERT-FAIL: jump peak out of range: " + (max_jump_peak with_precision 2);
			}
			if ever_on_ground {
				write "L2-ASSERT-OK: player landed on ground";
			} else {
				write "L2-ASSERT-FAIL: player never on ground";
			}
			if game_clear_flag {
				write "L2-ASSERT-OK: course cleared (goal reached) at cycle " + cycle;
			} else {
				write "L2-ASSERT-FAIL: course not cleared. x=" + (the_player != nil ? the_player.location.x : -1)
					+ " over=" + game_over_flag + " cycle=" + cycle;
			}
			if (score >= 5) {
				write "L2-ASSERT-OK: coins collected on the way, score=" + score;
			} else {
				write "L2-ASSERT-FAIL: too few coins collected, score=" + score;
			}
		}
	}

	action start_game {
		game_running <- true;
		game_over_flag <- false;
		game_clear_flag <- false;
	}

	action reset_game {
		score <- 0;
		game_running <- false;
		game_over_flag <- false;
		game_clear_flag <- false;
		ask player {
			do die;
		}
		ask coin {
			do die;
		}
		ask enemy {
			do die;
		}
		do build_entities;
	}

	// キーイベント1回ごとに保持タイマーを満充填する（押している間はOSオートリピートで
	// 連続発火しタイマーが維持される。離すと充填が止まり、タイマー切れでイージング減速停止。
	// イベント間隔の隙間でも目標速度が保たれるため速度が脈動しない）。
	// 逆方向キーを押すと held_dir が即座に切り替わり、ブレーキ→反転が自然に出る
	action move_left {
		if (game_running and the_player != nil) {
			the_player.facing <- -1;
			the_player.held_dir <- -1;
			the_player.held_timer <- HOLD_CYCLES;
		}
	}
	action move_right {
		if (game_running and the_player != nil) {
			the_player.facing <- 1;
			the_player.held_dir <- 1;
			the_player.held_timer <- HOLD_CYCLES;
		}
	}
	action do_jump {
		if game_running {
			ask the_player {
				do jump;
			}
		}
	}
	action space_pressed {
		if game_running {
			do do_jump;
		} else {
			do start_game;
		}
	}
}

// 地形ブロック。kind: 0=地面(茶) 1=土管(緑) 2=レンガ足場
species ground {
	int kind <- 0;
	aspect default {
		draw shape color: (kind = 1 ? #green : (kind = 2 ? rgb(181, 101, 29) : #sienna)) border: #black;
	}
}

species coin {
	geometry shape <- circle(0.35);
	aspect default {
		// 3d(OpenGL)ではz同一平面の重なりがチラつくため、レイヤ毎にzを微小オフセット
		draw circle(0.35) at: {location.x, location.y, 0.1} color: #gold border: #orange;
	}
}

species goal {
	geometry shape <- rectangle(0.8, 3);
	aspect default {
		draw rectangle(0.15, 3) at: {location.x, location.y - 1.0, 0.1} color: #black;
		draw triangle(0.8) at: {location.x + 0.4, location.y - 2.2, 0.1} color: #green rotate: -90;
	}
}

species enemy {
	float patrol_min;
	float patrol_max;
	int dir <- 1;
	float speed_e <- 0.06;
	geometry shape <- square(0.8); // 当たり判定用に明示宣言（LS-20260706-08）

	reflex patrol when: game_running {
		location <- location + {dir * speed_e, 0};
		if (location.x >= patrol_max) {
			dir <- -1;
		} else if (location.x <= patrol_min) {
			dir <- 1;
		}
	}

	aspect default {
		// 16x16ドット絵クリボー、8サイクル毎に足を入れ替える2フレーム歩行
		// （1ピクセル=小正方形。z=0.2で地形より手前）
		float ps <- 0.85 / 16;
		string key <- (int(cycle / 8) mod 2 = 0) ? "goomba1" : "goomba2";
		list<point> pts <- spr_pts[key + (dir >= 0 ? "_r" : "_l")];
		list<rgb> cols <- spr_cols[key];
		loop i from: 0 to: length(pts) - 1 {
			draw square(ps) at: location + (pts[i] * ps) + {0, 0, 0.2} color: cols[i];
		}
	}
}

species player {
	float vx <- 0.0;
	float vy <- 0.0;
	int facing <- 1;
	bool on_ground <- false;
	int held_dir <- 0;    // 保持中の移動方向（-1/0/+1。キーイベントで即時切替）
	int held_timer <- 0;  // 保持タイマー残（キーイベント毎にHOLD_CYCLESへ満充填）
	float half_w <- 0.4;
	float half_h <- 0.5;
	geometry shape <- rectangle(0.8, 1.0); // 当たり判定用に明示宣言（LS-20260706-08）

	action jump {
		if on_ground {
			// y軸は下向きなので上に跳ぶ＝vyを負にする（LS-20260706-09）
			vy <- -jump_speed;
			on_ground <- false;
		}
	}

	reflex physics when: game_running {
		// 保持タイマー方式: タイマー有効中は目標速度=held_dir*max_vx、切れたら目標0。
		// vxは目標へイージング（地上は速く、空中は遅く=慣性維持）→速度が脈動しない
		float target_vx <- 0.0;
		if (held_timer > 0) {
			target_vx <- held_dir * max_vx;
			held_timer <- held_timer - 1;
		}
		vx <- vx + (target_vx - vx) * (on_ground ? accel_ground : accel_air);
		if (target_vx = 0.0 and abs(vx) < 0.005) {
			vx <- 0.0;
		}
		float new_x <- location.x + vx;
		new_x <- max(0.5, min(world_width - 0.5, new_x));

		// 横方向の壁判定（上面が足元より高いブロックには横から入れない）
		geometry probe_h <- rectangle(half_w * 2, half_h * 2 - 0.2) at_location {new_x, location.y};
		bool blocked <- false;
		loop w over: (ground overlapping probe_h) {
			float w_top <- w.location.y - (w.shape.height / 2);
			if (w_top < location.y + half_h - 0.15) {
				blocked <- true;
			}
		}
		if blocked {
			new_x <- location.x;
			vx <- 0.0;
		}

		// 重力（下向き加速）と端末速度
		vy <- min(vy + gravity, max_fall);
		float new_y <- location.y + vy;
		// 踏みつけ判定用に、着地スナップ前の落下速度と移動前の足位置を保存
		float fall_vy <- vy;
		float prev_feet <- location.y + half_h;

		// 着地判定（落下中のみ、上から来た場合のみ上面にスナップ）
		on_ground <- false;
		if (vy >= 0) {
			geometry probe_v <- rectangle(half_w * 2, half_h * 2) at_location {new_x, new_y};
			float best_top <- 1000.0;
			loop h over: (ground overlapping probe_v) {
				float t <- h.location.y - (h.shape.height / 2);
				if (prev_feet <= t + 0.3 and t < best_top) {
					best_top <- t;
				}
			}
			if (best_top < 1000.0) {
				new_y <- best_top - half_h;
				vy <- 0.0;
				on_ground <- true;
			}
		}

		location <- {new_x, new_y};

		// コイン取得
		list<coin> got <- coin overlapping self;
		if not empty(got) {
			score <- score + length(got);
			ask got {
				do die;
			}
		}

		// 敵との接触: 落下中に上から踏んだ場合のみ倒せる（本家の踏みつけ）。
		// 「上から」= 移動前の足位置が敵の上面+許容0.3より上（地面着地と同じ判定思想。
		// 落下1サイクル分のすり抜けに強い）。それ以外（横・下から）はゲームオーバー
		list<enemy> hit <- enemy overlapping self;
		if not empty(hit) {
			list<enemy> stomped <- (fall_vy > 0) ? (hit where (prev_feet <= (each.location.y - 0.4) + 0.3)) : [];
			if not empty(stomped) {
				score <- score + length(stomped);
				ask stomped {
					do die;
				}
				// 小バウンド（y軸下向き: 上向き=負。LS-20260706-09）
				vy <- -stomp_bounce;
				on_ground <- false;
			}
			if (length(stomped) < length(hit)) {
				game_running <- false;
				game_over_flag <- true;
			}
		}

		// ゴール到達 → クリア
		if not empty(goal overlapping self) {
			game_running <- false;
			game_clear_flag <- true;
		}

		// 穴に落ちた → ゲームオーバー（y軸下向き）
		if (location.y > fall_death_y) {
			game_running <- false;
			game_over_flag <- true;
		}
	}

	aspect default {
		// 16x16ドット絵マリオ、状態でフレーム選択:
		// 空中=ジャンプポーズ / 地上移動中=歩行2フレームを6サイクル毎に切替 / それ以外=立ち
		// （1ピクセル=小正方形、進行方向で左右反転。z=0.3で最前面近く）
		float ps <- 1.0 / 16;
		string key <- "mario_idle";
		if (not on_ground) {
			key <- "mario_jump";
		} else if (abs(vx) > 0.03) {
			key <- (int(cycle / 6) mod 2 = 0) ? "mario_walk1" : "mario_walk2";
		}
		list<point> pts <- spr_pts[key + (facing >= 0 ? "_r" : "_l")];
		list<rgb> cols <- spr_cols[key];
		loop i from: 0 to: length(pts) - 1 {
			draw square(ps) at: location + (pts[i] * ps) + {0, 0, 0.3} color: cols[i];
		}
	}
}

species HUD {
	font hud_font <- font("Helvetica", 22, #bold);
	font msg_font <- font("Helvetica", 36, #bold);

	// HUDはカメラ位置(cam_x)基準で毎サイクル描画位置を決め、常に画面内に見せる。
	// カメラ表示範囲は y≈5〜20（target y=12.5, z=18）なのでテキストはその帯内に置く。
	// perspective: false でフォントを画面ピクセルサイズ描画（公式Play Pool.gamlのパターン）
	aspect default {
		float lx <- cam_x - 8.0;
		draw "SCORE " + score at: {lx, 6.0, 0.5} color: #white font: hud_font perspective: false;
		if (not game_running and not game_over_flag and not game_clear_flag) {
			draw "PRESS SPACE TO START" at: {cam_x, 9.0, 0.5} color: #blue font: msg_font perspective: false anchor: #center;
			draw "Arrows = move (hold), Space = jump" at: {cam_x, 11.0, 0.5} color: #black font: hud_font perspective: false anchor: #center;
		}
		if game_over_flag {
			draw "GAME OVER - press R to restart" at: {cam_x, 9.0, 0.5} color: #red font: msg_font perspective: false anchor: #center;
		}
		if game_clear_flag {
			draw "GOAL! CLEAR! - press R to restart" at: {cam_x, 9.0, 0.5} color: #green font: msg_font perspective: false anchor: #center;
		}
	}
}

experiment mario_game type: gui autorun: true {
	float minimum_cycle_duration <- 0.02;
	// カメラ追従用（公式Camera Definitions.gamlのdynamic cameraパターン）
	float cx -> simulation.cam_x;
	output {
		// camera文はOpenGLレンダラ専用のため type: 3d 必須（type: 2dでは無視される。
		// 公式コーパスのcamera文88件は全て3d/opengl display内。FL-20260706-07）
		display game_display type: 3d axes: false antialias: false background: rgb(107, 140, 255) {
			species ground;
			species goal;
			species coin;
			species enemy;
			species player;
			species HUD;

			// 横スクロール: プレイヤー追従の固定正対カメラ（真上=+zから見下ろし、
			// locked:trueでマウス操作等によるカメラ移動を無効化。
			// z=18で縦約15マス・横約22マス（ウィンドウ比1.5時）の表示範囲）
			camera #default locked: true dynamic: true
				location: {cx, 12.5, 18.0} target: {cx, 12.5, 0.0};

			// event内はaction呼び出しのみ（if/else直書きはNPE: LS-20260706-07）
			event #arrow_left {ask simulation {do move_left;}}
			event #arrow_right {ask simulation {do move_right;}}
			event " " {ask simulation {do space_pressed;}}
			event "r" {ask simulation {do reset_game;}}
		}
	}
}

// L2検証用: displayなし。まずスクリプトテスト（踏みつけ/横接触）を行い、その後
// auto_playで自動プレイして新物理（保持タイマー+イージング、マリオ相当ジャンプ）と
// コースのクリア可能性を検査する。test_phase中のgame_overは意図的なので停止条件から除外。
experiment headless_check type: batch keep_seed: true
	until: (game_over_flag and not test_phase) or game_clear_flag or (cycle >= 4300) {
	init {
		headless_mode <- true;
	}
}
