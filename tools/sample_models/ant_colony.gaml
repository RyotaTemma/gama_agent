/**
* これは gama_agent の Indexer/検索CLI 動作確認用のフィクスチャです。
* 公式モデルではなく、テスト用に作成したサンプルGAMLコードです。
* Name: AntColony (sample fixture)
* Description: grid + diffuse を使う蟻モデル風のサンプル。GAML文法に
*              忠実だが、あくまで tools/index_gaml.py / tools/search_index.py
*              の動作確認のために書かれたダミーモデルである。
*/

model AntColony

global {
	int nb_ants <- 100;
	float evaporation_rate <- 0.05;
	float diffusion_rate <- 0.8;
	geometry nest_shape <- circle(5);

	init {
		create ant number: nb_ants;
		ask nest_grid {
			food <- 0.0;
			pheromone <- 0.0;
		}
	}

	reflex diffuse_pheromone {
		diffuse var: pheromone on: nest_grid proportion: diffusion_rate;
	}
}

grid nest_grid width: 50 height: 50 neighbors: 8 {
	float food <- 0.0;
	float pheromone <- 0.0;

	reflex evaporate {
		pheromone <- pheromone * (1 - evaporation_rate);
	}
}

species ant skills: [moving] {
	bool has_food <- false;
	point target;

	reflex wander when: !has_food {
		do wander;
		if (nest_grid(location).food > 0) {
			has_food <- true;
		}
	}

	reflex carry_food when: has_food {
		do goto target: target;
		nest_grid(location).pheromone <- nest_grid(location).pheromone + 1.0;
	}

	action drop_pheromone {
		ask nest_grid(location) {
			pheromone <- pheromone + 1.0;
		}
	}

	aspect default {
		draw circle(0.5) color: has_food ? #orange : #black;
	}
}

experiment ant_colony_gui type: gui {
	output {
		display main_display {
			grid nest_grid;
			species ant aspect: default;
		}
	}
}
