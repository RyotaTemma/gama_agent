/**
* Name: SeedReset
* Description: Does assigning `seed` during a run restart the random
*   sequence? Draws the same calls twice after `seed <- 42.0` (rnd,
*   flip, one_of, shuffle) and once after `seed <- 7.0`, with other
*   draws in between.
*/
model SeedReset

global {
	list<float> draw {
		list<float> out <- [];
		loop times: 5 {
			out << rnd(1000.0);
		}
		out << (flip(0.5) ? 1.0 : 0.0);
		out << float(one_of([1, 2, 3, 4, 5, 6, 7, 8, 9]));
		out << float(first(shuffle([1, 2, 3, 4, 5, 6, 7, 8, 9])));
		return out;
	}

	reflex check when: cycle = 3 {
		seed <- 42.0;
		list<float> a <- draw();
		loop times: 17 {
			float noise <- rnd(1.0);
		}
		seed <- 42.0;
		list<float> b <- draw();
		seed <- 7.0;
		list<float> c <- draw();
		write "first  " + a;
		write "second " + b;
		write "other  " + c;
		if (a = b and a != c) {
			write "L2-ASSERT-OK: seed <- 42.0 during a run repeats the random sequence";
		} else {
			write "L2-ASSERT-FAIL: seed reset does not repeat the sequence (same=" + (a = b) + ", differs from seed 7=" + (a != c) + ")";
		}
	}
}

experiment headless_check type: batch keep_seed: true until: (cycle >= 5) {
}
