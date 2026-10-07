/**
* Name: op_check_join
* Purpose: verify string join / rounding operators on GAMA 2025.6.4
*/
model op_check_join

global {
	float seed <- 42.0;
	init {
		list<string> parts <- ["aa", "bb", "cc"];
		// candidate 1: concatenate
		write "[L2] concatenate: " + string(concatenate(parts));
		// candidate 2: sum on list of strings
		write "[L2] sum: " + string(sum(parts));
		// rounding check
		float v <- 139.76543219876;
		write "[L2] with_precision: " + string(v with_precision 6);
	}
}

experiment headless_check type: batch keep_seed: true until: cycle >= 1 {
	abort { }
}
