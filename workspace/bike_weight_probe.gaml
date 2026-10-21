/**
* bike_weight_probe: does a graph edge weight change the physical travel speed
* of moving-skill agents (goto on: / follow path: / follow move_weights:)?
* Single 100 m edge, speed 10 m/s, step 1 s. Unweighted => arrival at cycle 10.
* Weighted edges carry weight 200 (= 2 x length).
* Verification target: GAMA 2025.6.4
*/
model bike_weight_probe

global {
	float seed <- 42.0;
	bool headless_mode <- false;
	float step <- 1 #s;
	geometry shape <- rectangle(200, 100);
	point src <- {0.0, 50.0};
	point dst <- {100.0, 50.0};
	graph g_plain;
	graph g_weighted;
	map<road, float> w2;
	map<road, float> w1;
	bool all_done <- false;

	init {
		create road with: [shape::line([src, dst])];
		g_plain <- as_edge_graph(road);
		w2 <- road as_map (each::2.0 * each.shape.perimeter);
		g_weighted <- as_edge_graph(road) with_weights w2;
		w1 <- road as_map (each::each.shape.perimeter);
		create probe with: [mode::"goto_plain"];
		create probe with: [mode::"goto_weighted"];
		create probe with: [mode::"follow_weighted_path"];
		create probe with: [mode::"follow_move_weights"];
		create probe with: [mode::"weighted_path_plain_move"];
	}

	reflex stop_all when: !all_done and (probe count (each.arrived_at < 0)) = 0 {
		ask probe { write "[L2] " + mode + " arrived_at=" + arrived_at; }
		all_done <- true;
	}

	abort {
		if (headless_mode) {
			ask probe {
				if (arrived_at > 0) { write "L2-ASSERT-OK: " + mode + " arrived_at=" + arrived_at; }
				else { write "L2-ASSERT-FAIL: " + mode + " did not arrive"; }
			}
		}
	}
}

species road { }

species probe skills: [moving] {
	string mode;
	int arrived_at <- -1;
	path p;

	init {
		location <- src;
		if (mode = "follow_weighted_path") { p <- path_between(g_weighted, src, dst); }
		if (mode = "follow_move_weights") { p <- path_between(g_plain, src, dst); }
		if (mode = "weighted_path_plain_move") { p <- path_between(g_weighted, src, dst); }
	}

	reflex move when: arrived_at < 0 {
		if (mode = "goto_plain") { do goto target: dst on: g_plain speed: 10.0; }
		if (mode = "goto_weighted") { do goto target: dst on: g_weighted speed: 10.0; }
		if (mode = "follow_weighted_path") { do follow path: p speed: 10.0; }
		if (mode = "follow_move_weights") { do follow path: p speed: 10.0 move_weights: w2; }
		if (mode = "weighted_path_plain_move") { do follow path: p speed: 10.0 move_weights: w1; }
		if (location distance_to dst < 0.01) { arrived_at <- cycle; }
	}
}

experiment headless_check type: batch keep_seed: true until: all_done or (cycle >= 100) {
	init { headless_mode <- true; }
}
