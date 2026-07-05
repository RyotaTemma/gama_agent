/**
* Name: Dorokei
* Description: ドロケイ(ケイドロ)のシミュレーション。
*   泥棒(thief)は警察(cop)から逃げ、警察は最寄りの自由な泥棒を追跡して逮捕する。
*   逮捕された泥棒は牢屋(jail)に入る。自由な泥棒が牢屋にタッチすると全員脱獄する。
*   全泥棒が捕まるとゲーム終了。
* Author: gama_agent (generated 2026-07-06)
* Tags: dorokei, pursuit, toy model
*
* 検証状況: L2 PASS (2026-07-06, GAMA 2025.6.4ヘッドレス、experiment headless_check)。
*   300サイクル完走・実行時エラーなし。[L2]出力で逮捕(5件)・収監・全員脱獄(2回)の
*   3挙動すべてを確認済み(L3相当の根拠あり)。GUI displayの見た目のみ未確認。
*   検証コマンド: bash tools/validate_gaml.sh workspace/Dorokei.gaml
*                bash tools/run_gaml.sh workspace/Dorokei.gaml headless_check
*   初版からの修正: (1) reflex catch→arrest (catchは予約語, FL-20260706-03)
*                  (2) cop_speed 1.0→1.5 (泥棒より遅いと永遠に捕まらない, FL-20260706-04)
*/
model Dorokei

global {
	// 乱数シード固定(再現性のため。公式イディオム: Drive Random.gaml)。GUIのparameterで変更可
	float seed <- 42.0;

	// --- パラメータ (experimentから操作可能) ---
	int nb_thieves_init <- 10;
	int nb_cops_init <- 4;
	// 警察は泥棒よりわずかに速くする(逆だと永遠に捕まらないことをL2検証で確認済み)
	float thief_speed <- 1.2 #m;
	float cop_speed <- 1.5 #m;
	float perception_distance <- 20.0 #m;  // 互いを視認できる距離
	float catch_distance <- 1.5 #m;        // 逮捕が成立する距離
	float rescue_distance <- 3.0 #m;       // 牢屋タッチ(脱獄)が成立する距離
	float rescue_proba <- 0.02;            // 自由な泥棒が1ステップで救出に向かう確率

	// --- 環境 ---
	geometry shape <- envelope(square(100 #m));
	point jail_center <- {90.0, 90.0};
	float jail_radius <- 8.0 #m;

	// --- 集計 (update: で毎ステップ自動更新) ---
	int nb_jailed <- 0 update: thief count (each.jailed);
	int nb_free <- nb_thieves_init update: thief count (!each.jailed);
	int total_catches <- 0;   // 逮捕の累計
	int total_jailbreaks <- 0; // 脱獄イベントの累計

	// ヘッドレス(L2検証)モード: trueのとき進捗をコンソールに出し、pauseしない
	bool headless_mode <- false;

	init {
		create jail_area number: 1 {
			shape <- circle(jail_radius) at_location jail_center;
		}
		create thief number: nb_thieves_init;
		create cop number: nb_cops_init;
	}

	// ヘッドレス検証用: 50サイクルごとに状態を出力(L2の観測点)
	reflex headless_report when: headless_mode and every(50 #cycle) {
		write "[L2] cycle=" + cycle + " jailed=" + nb_jailed + " free=" + nb_free
			+ " catches=" + total_catches + " jailbreaks=" + total_jailbreaks;
	}

	// 全員捕まったらゲーム終了
	reflex end_game when: nb_jailed = nb_thieves_init {
		write "ゲーム終了: 全泥棒逮捕 (cycle " + cycle + ", 逮捕累計 " + total_catches
			+ ", 脱獄 " + total_jailbreaks + "回)";
		// batch/ヘッドレス実行中のpauseはハング要因になるためGUI時のみ (LS-20260706-04)
		if (!headless_mode) {
			do pause;
		}
	}

	// L2機械判定: シミュレーション終了時に必ず実行される abort ブロック(公式機能:
	// Issue 3649.gaml)で自己検査する。run_gaml.sh は L2-ASSERT-FAIL 行を検出するとFAILを返す
	abort {
		if (headless_mode) {
			if (total_catches > 0) {
				write "L2-ASSERT-OK: 逮捕が発生している (catches=" + total_catches + ")";
			} else {
				write "L2-ASSERT-FAIL: 逮捕が1件も発生していない(追跡が成立していない疑い)";
			}
			if (nb_jailed + nb_free = nb_thieves_init) {
				write "L2-ASSERT-OK: 人数保存則 (jailed+free=" + nb_thieves_init + ")";
			} else {
				write "L2-ASSERT-FAIL: 人数保存則違反 (jailed=" + nb_jailed + " free=" + nb_free + ")";
			}
			if (total_jailbreaks = 0 or total_catches >= total_jailbreaks) {
				write "L2-ASSERT-OK: 脱獄回数が逮捕数を超えていない";
			} else {
				write "L2-ASSERT-FAIL: 脱獄回数(" + total_jailbreaks + ")が逮捕数(" + total_catches + ")を超過";
			}
		}
	}
}

// 牢屋: 描画専用の静的エージェント
species jail_area {
	aspect default {
		draw shape color: #lightgray border: #black;
	}
}

species thief skills: [moving] {
	bool jailed <- false;
	point goal <- nil;
	rgb color <- #green;

	// 逃走: 知覚範囲内の最寄り警察から離れる方向へ (KC-004のflee + goto到達判定パターン)
	reflex flee when: !jailed {
		cop nearest_cop <- cop closest_to self;
		if (nearest_cop != nil and nearest_cop distance_to self < perception_distance) {
			// 警察と自分を結ぶ直線の延長方向へ逃げる
			goal <- location + (location - nearest_cop.location);
			color <- #lime;
		} else {
			color <- #green;
			// 仲間が捕まっていて手が空いていれば、確率的に救出へ向かう
			if (goal = nil and nb_jailed > 0 and flip(rescue_proba)) {
				goal <- jail_center;
			}
		}
		if (goal != nil) {
			do goto target: goal speed: thief_speed;
			if (self.location distance_to goal < 1.0) {
				goal <- nil;
			}
		} else {
			do wander speed: thief_speed;
		}
	}

	// 脱獄: 自由な泥棒が牢屋に触れたら、収監中の全員を解放
	// 注意: nb_jailed(update:はサイクル1回更新)ではなく実時点のcountで判定する。
	// 同一サイクル内で2人が牢屋に触れると、キャッシュ値では脱獄を二重カウントするため
	// (L2アサーションが検出した実バグ: FL-20260706-05)
	reflex jailbreak when: !jailed and (self.location distance_to jail_center < rescue_distance)
			and !empty(thief where (each.jailed)) {
		ask thief where (each.jailed) {
			jailed <- false;
			// 牢屋の外へ散る
			goal <- any_location_in(world);
		}
		total_jailbreaks <- total_jailbreaks + 1;
		goal <- nil; // 救出者は牢屋から離れる行動に戻る
	}

	aspect default {
		if (jailed) {
			draw circle(1.0) color: #gray border: #black;
		} else {
			draw circle(1.0) color: color border: #black;
		}
	}
}

species cop skills: [moving] {
	thief target_thief <- nil;

	// 追跡: 知覚範囲内で最寄りの自由な泥棒を追う (closest_toの公式パターン)
	reflex chase {
		target_thief <- (thief where (!each.jailed)) closest_to self;
		if (target_thief != nil and target_thief distance_to self < perception_distance) {
			do goto target: target_thief.location speed: cop_speed;
		} else {
			target_thief <- nil;
			do wander speed: cop_speed;
		}
	}

	// 逮捕: 十分近づいたら泥棒を牢屋へ送る
	reflex arrest when: target_thief != nil and (target_thief distance_to self < catch_distance) {
		ask target_thief {
			jailed <- true;
			goal <- nil;
			location <- any_location_in(first(jail_area).shape);
		}
		total_catches <- total_catches + 1;
		target_thief <- nil;
	}

	aspect default {
		draw triangle(2.0) color: #blue border: #black;
	}
}

// ヘッドレスL2検証用: displayを持たないbatch experiment。
// 300サイクル(または全員逮捕)まで1回だけ実行し、[L2]行をコンソールに出す。
// 実行: bash tools/run_gaml.sh workspace/Dorokei.gaml headless_check
// keep_seed: true でglobalのseed(42.0)を尊重し、実行ごとの再現性を確保する
experiment headless_check type: batch keep_seed: true until: (cycle >= 300) or (nb_jailed = nb_thieves_init) {
	init {
		headless_mode <- true;
	}
}

experiment dorokei type: gui {
	parameter "泥棒の人数" var: nb_thieves_init min: 1 max: 50 category: "初期設定";
	parameter "警察の人数" var: nb_cops_init min: 1 max: 20 category: "初期設定";
	parameter "泥棒の速さ" var: thief_speed min: 0.5 max: 3.0 category: "能力";
	parameter "警察の速さ" var: cop_speed min: 0.5 max: 3.0 category: "能力";
	parameter "視認距離" var: perception_distance min: 5.0 max: 50.0 category: "能力";
	parameter "逮捕距離" var: catch_distance min: 0.5 max: 5.0 category: "ルール";
	parameter "脱獄タッチ距離" var: rescue_distance min: 1.0 max: 10.0 category: "ルール";
	parameter "救出に向かう確率/step" var: rescue_proba min: 0.0 max: 0.2 category: "ルール";
	parameter "乱数シード(再現用)" var: seed category: "初期設定";

	output {
		// KC-003: species描画用とchart用でdisplayを分けるのが公式の通例
		display main_display type: 2d {
			species jail_area aspect: default;
			species thief aspect: default;
			species cop aspect: default;
		}

		display population_chart refresh: every(5#cycles) type: 2d {
			chart "牢屋の中と外" type: series size: {1, 0.5} position: {0, 0} {
				data "捕まっている泥棒" value: nb_jailed color: #gray;
				data "自由な泥棒" value: nb_free color: #green;
			}
			chart "累計イベント" type: series size: {1, 0.5} position: {0, 0.5} {
				data "逮捕累計" value: total_catches color: #blue;
				data "脱獄回数" value: total_jailbreaks color: #red;
			}
		}

		monitor "牢屋の中の泥棒" value: nb_jailed;
		monitor "自由な泥棒" value: nb_free;
		monitor "逮捕累計" value: total_catches;
		monitor "脱獄回数" value: total_jailbreaks;
	}
}
