/**
* bicycle_minimal: cyclists riding OD trips on a bike-specific directed network.
* - Route choice: generalized (perceived) cost  = length x infra penalty x slope/traffic penalty
* - Physical motion: follow path ... move_weights: length / speed_factor (infra + slope)
*   (graph weights act as travel-time multipliers for the moving skill; verified by
*    workspace/bike_weight_probe.gaml, so route cost and motion cost are kept separate)
* A synthetic grid replaces GIS so the model is self-contained; see the GIS block in init.
* Verification target: GAMA 2025.6.4
*/
model bicycle_minimal

global {
	float seed <- 42.0;
	bool headless_mode <- false;
	float step <- 2 #s;
	date starting_date <- date("2026-10-21 07:00:00");

	// synthetic grid (replace with GIS)
	int grid_n <- 6;
	float spacing <- 200.0 #m;
	geometry shape <- square((grid_n - 1) * spacing);

	// cyclists
	int nb_cyclists <- 200;
	float mean_speed <- 15.0 #km / #h;	// placeholder, calibrate locally
	float sd_speed <- 3.0 #km / #h;

	// physical speed factors per infrastructure (placeholders)
	map<string, float> infra_speed <- ["cycle_track"::1.0, "painted_lane"::1.0, "mixed"::0.95, "sidewalk"::0.6];
	// perceived route penalties per infrastructure (placeholders)
	map<string, float> infra_penalty <- ["cycle_track"::1.0, "painted_lane"::1.2, "mixed"::1.5, "sidewalk"::1.3];
	float beta_car <- 0.5;			// extra penalty per 1000 veh/h on mixed roads
	float up_speed_coeff <- 5.7;	// speed loss ratio per unit uphill grade
	float down_speed_coeff <- 2.9;	// speed gain ratio per unit downhill grade
	float up_penalty_coeff <- 10.0;	// perceived penalty per unit uphill grade

	graph bike_graph;
	map<road, float> move_w;
	list<point> nodes;

	// observation
	int path_failures <- 0;
	int trips_done <- 0;
	float sum_speed_ratio <- 0.0;
	map<string, int> steps_on_infra <- ["cycle_track"::0, "painted_lane"::0, "mixed"::0, "sidewalk"::0];

	init {
		/* GIS version (attribute names depend on your data):
		create road from: shape_file("../includes/roads.shp")
			with: [infra::string(read("bike_infra")), grade::float(read("grade")),
			       car_volume::float(read("car_vol")), oneway::bool(read("oneway"))] {
			if (!oneway) {
				create road {
					shape <- polyline(reverse(myself.shape.points));
					infra <- myself.infra; grade <- -myself.grade; car_volume <- myself.car_volume;
				}
			}
		}
		*/
		loop i from: 0 to: grid_n - 1 {
			loop j from: 0 to: grid_n - 1 {
				point a <- {i * spacing, j * spacing};
				if (i < grid_n - 1) { do make_two_way(a, {(i + 1) * spacing, j * spacing}, i, j, true); }
				if (j < grid_n - 1) { do make_two_way(a, {i * spacing, (j + 1) * spacing}, i, j, false); }
			}
		}
		list<road> bike_roads <- road where (each.infra != "no_bike");
		map<road, float> route_w <- bike_roads as_map (each::each.route_cost());
		move_w <- bike_roads as_map (each::each.shape.perimeter / each.speed_factor());
		bike_graph <- directed(as_edge_graph(bike_roads)) with_weights route_w;
		nodes <- list<point>(bike_graph.vertices);

		create cyclist number: nb_cyclists {
			desired_speed <- max(6.0 #km / #h, min(30.0 #km / #h, gauss(mean_speed, sd_speed)));
			location <- one_of(nodes);
			wait_until <- time + rnd(0.0, 600.0);
		}
	}

	// elevation: flat in the west, 4 % slope in the east
	float elevation (point p) {
		return 0.04 * max(0.0, p.x - 400.0);
	}

	action make_two_way (point a, point b, int i, int j, bool horizontal) {
		string inf <- "mixed";
		float vol <- 600.0;
		if (horizontal and j = 2) { inf <- "cycle_track"; vol <- 0.0; }
		else if (!horizontal and i = 1) { inf <- "painted_lane"; vol <- 400.0; }
		else if (horizontal and j = 4) { inf <- "sidewalk"; vol <- 0.0; }
		float len <- a distance_to b;
		float g <- (elevation(b) - elevation(a)) / len;
		create road with: [shape::line([a, b]), infra::inf, grade::g, car_volume::vol];
		create road with: [shape::line([b, a]), infra::inf, grade::-g, car_volume::vol];
	}

	reflex headless_report when: headless_mode and every(300 #cycle) {
		write "[L2] cycle=" + cycle + " riding=" + (cyclist count (each.my_path != nil))
			+ " trips_done=" + trips_done + " path_failures=" + path_failures
			+ " steps_on_infra=" + steps_on_infra;
	}

	abort {
		if (headless_mode) {
			if (path_failures = 0) { write "L2-ASSERT-OK: no unreachable OD"; }
			else { write "L2-ASSERT-FAIL: path_failures=" + path_failures; }
			if (trips_done > nb_cyclists) { write "L2-ASSERT-OK: trips_done=" + trips_done; }
			else { write "L2-ASSERT-FAIL: too few trips " + trips_done; }
			float mean_ratio <- trips_done = 0 ? 0.0 : sum_speed_ratio / trips_done;
			if (mean_ratio > 0.5 and mean_ratio < 1.2) { write "L2-ASSERT-OK: realized/desired speed=" + mean_ratio; }
			else { write "L2-ASSERT-FAIL: realized/desired speed=" + mean_ratio; }
			float max_off <- 0.0;
			ask cyclist {
				float d <- self distance_to (road closest_to self);
				if (d > max_off) { max_off <- d; }
			}
			if (max_off < 0.1) { write "L2-ASSERT-OK: max distance to network=" + max_off; }
			else { write "L2-ASSERT-FAIL: cyclist off network by " + max_off; }
			// infrastructure preference: cycle_track carries > 2x its length share
			// (neutral-penalty control run gave 0.090 vs length share 0.083)
			float ct_len <- (road where (each.infra = "cycle_track")) sum_of each.shape.perimeter;
			float all_len <- (road where (each.infra != "no_bike")) sum_of each.shape.perimeter;
			int all_steps <- sum(steps_on_infra.values);
			float ct_share <- all_steps = 0 ? 0.0 : steps_on_infra["cycle_track"] / all_steps;
			if (ct_share > 2.0 * ct_len / all_len) { write "L2-ASSERT-OK: cycle_track step share " + ct_share + " > 2 x length share " + (ct_len / all_len); }
			else { write "L2-ASSERT-FAIL: cycle_track step share " + ct_share + " <= 2 x length share " + (ct_len / all_len); }
		}
	}
}

species road {
	string infra <- "mixed";	// cycle_track / painted_lane / mixed / sidewalk / no_bike
	float grade <- 0.0;			// signed, along the digitized direction
	float car_volume <- 0.0;	// veh/h, used only as a perceived penalty here
	bool oneway <- false;		// read from GIS; reverse edge is created when false

	float speed_factor {
		float f <- infra_speed[infra];
		if (grade > 0) { f <- f * max(0.3, 1.0 - up_speed_coeff * grade); }
		else { f <- f * min(1.3, 1.0 - down_speed_coeff * grade); }
		return f;
	}

	float route_cost {
		float pen <- infra_penalty[infra] * (1.0 + up_penalty_coeff * max(0.0, grade));
		if (infra = "mixed") { pen <- pen * (1.0 + beta_car * car_volume / 1000.0); }
		return shape.perimeter * pen;
	}

	aspect default {
		rgb c <- #gray;
		if (infra = "cycle_track") { c <- #green; }
		else if (infra = "painted_lane") { c <- #blue; }
		else if (infra = "sidewalk") { c <- #orange; }
		draw shape color: c;
	}
}

species cyclist skills: [moving] {
	float desired_speed;
	point dest;
	path my_path;
	float trip_start;
	float trip_length;
	float wait_until;

	reflex start_trip when: my_path = nil and time >= wait_until {
		dest <- one_of(nodes - location);
		my_path <- path_between(bike_graph, location, dest);
		if (my_path = nil) {
			path_failures <- path_failures + 1;
			wait_until <- time + 60.0;
		} else {
			trip_start <- time;
			trip_length <- my_path.shape.perimeter;
		}
	}

	reflex ride when: my_path != nil {
		do follow path: my_path speed: desired_speed move_weights: move_w;
		if (current_edge != nil) {
			string inf <- road(current_edge).infra;
			steps_on_infra[inf] <- steps_on_infra[inf] + 1;
		}
		if (location distance_to dest < 0.5) {
			float dur <- time - trip_start + step;
			trips_done <- trips_done + 1;
			sum_speed_ratio <- sum_speed_ratio + (trip_length / dur) / desired_speed;
			my_path <- nil;
			wait_until <- time + rnd(60.0, 600.0);
		}
	}

	aspect default {
		draw circle(8.0) color: (my_path = nil) ? #lightgray : #red;
	}
}

experiment bicycle_gui type: gui {
	float minimum_cycle_duration <- 0.02;
	output {
		display map type: 2d {
			species road;
			species cyclist;
		}
	}
}

experiment headless_check type: batch keep_seed: true until: (cycle >= 1800) {
	init { headless_mode <- true; }
}
