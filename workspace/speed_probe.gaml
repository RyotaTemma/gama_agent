/**
* speed_probe: gama-server (socket) 経由で実行速度を動的変更できるかの実測プローブ.
* - experiment server_a: plain. Method (a) = client sends expression
*   `minimum_cycle_duration <- 0.5;` evaluated in experiment scope.
* - experiment server_b: Method (b) = client writes global `target_cycle_duration`,
*   an experiment reflex mirrors it into the built-in `minimum_cycle_duration`.
* Verification target: GAMA 2025.6.4, gama-headless.sh -socket 8100
*/
model speed_probe

global {
	float seed <- 42.0;
	// Method (b): written from the client via the "expression" command.
	float target_cycle_duration <- 0.0;

	reflex heartbeat when: every(5000 #cycle) {
		write "cycle=" + cycle;
	}
}

// Method (a) target: no reflex, minimum_cycle_duration is only touched by the client.
experiment server_a type: gui {
}

// Method (b) target: mirror the global request into the experiment attribute.
experiment server_b type: gui {
	reflex apply_speed when: minimum_cycle_duration != simulation.target_cycle_duration {
		minimum_cycle_duration <- simulation.target_cycle_duration;
	}
}
