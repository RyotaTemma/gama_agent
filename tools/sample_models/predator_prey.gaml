/**
* これは gama_agent の Indexer/検索CLI 動作確認用のフィクスチャです。
* 公式モデルではなく、テスト用に作成したサンプルGAMLコードです。
* Name: PredatorPrey (sample fixture)
* Description: 捕食者-被食者モデル風のサンプル。GAML文法に忠実だが、
*              あくまで tools/index_gaml.py / tools/search_index.py の
*              動作確認のために書かれたダミーモデルである。
*/

model PredatorPrey

import "shared_definitions.gaml"

global {
	int nb_preys_init <- 200;
	int nb_predators_init <- 20;
	float prey_max_energy <- 1.0;
	float predator_max_energy <- 1.0;
	float energy_consume <- 0.05;

	init {
		create prey number: nb_preys_init;
		create predator number: nb_predators_init;
	}

	reflex halt when: (empty(prey) and empty(predator)) {
		do pause;
	}
}

species generic_creature skills: [moving] {
	float energy <- 1.0 max: 1.0;
	rgb color <- #gray;

	reflex basic_move {
		do wander;
	}

	reflex lose_energy {
		energy <- energy - energy_consume;
	}

	aspect default {
		draw circle(1.0) color: color;
	}
}

species prey parent: generic_creature skills: [moving] {
	rgb color <- #green;

	reflex avoid_predator when: !empty(predator at_distance 5) {
		do wander;
	}

	action reproduce {
		create prey number: 1;
	}

	aspect default {
		draw circle(1.0) color: color;
	}
}

species predator parent: generic_creature skills: [moving] {
	rgb color <- #red;

	reflex hunt when: !empty(prey at_distance 3) {
		ask prey at_distance 3 {
			do die;
		}
		energy <- energy + 0.2;
	}

	action reproduce {
		create predator number: 1;
	}

	aspect default {
		draw triangle(1.0) color: color;
	}
}

experiment predator_prey_gui type: gui {
	output {
		display main_display {
			species prey aspect: default;
			species predator aspect: default;
		}
	}
}

experiment predator_prey_batch type: batch until: cycle >= 100 {
	parameter "Initial preys" var: nb_preys_init min: 50 max: 500;
}
