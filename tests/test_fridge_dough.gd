extends "res://tests/bot.gd"
## Dough in a warm fridge. The dough proves at about 3 °C and its days are counted at that; a fridge running over
## 5 °C warms it, and the yeast works about twice as fast for every 10 °C: each night it gains the days' worth it has
## proved beyond its age, and past a whole day it is a day further on (ready sooner, over-proved and binned sooner).
## A ball taken out of a warm fridge starts warmer and tempers sooner. The morning's notes say so.

func run() -> void:
	G.new_game()
	G.s.upg.fridge = 1
	G.s.dough = []
	var n: int = S.add_dough("neapolitan", 10, 70.0, 0, 2.0, 0.3)
	var lot: Dictionary = G.s.dough[0]
	check(n == 10 and S.fridge_temp() <= S.FRIDGE_OK and S.fridge_dough_c() == S.FRIDGE_C and S.fridge_proof() == 1.0,
		"a fridge running as it should: the dough at 3 °C, proving at its usual pace", [n, snappedf(S.fridge_temp(), 0.1), S.fridge_dough_c()])
	var notes: Array = S.night().notes
	check(float(lot.get("fx", 0.0)) == 0.0 and S.dough_age(lot, G.s.day + 1) == 1, "a night in it: a day old, nothing more", [lot.get("fx"), S.dough_age(lot, G.s.day + 1)])

	# the compressor stops
	G.s.upkeep = load("res://scripts/upkeep.gd").fresh(int(G.s.day))
	G.s.upkeep.broken["fridge"] = {"id": "compressor", "name": "the compressor", "cost": 180.0}
	var ft: float = S.fridge_temp()
	var dc: float = S.fridge_dough_c()
	check(ft > 10.0 and absf(dc - (S.FRIDGE_C + ft - S.FRIDGE_OK)) < 0.01 and S.fridge_proof() > 1.5, "the compressor gone, the fridge at %d °C: the dough at %d °C, proving %.1f times as fast" % [roundi(ft), roundi(dc), S.fridge_proof()],
		[snappedf(ft, 0.1), snappedf(dc, 0.1), snappedf(S.fridge_proof(), 0.01)])
	check(absf(S.fridge_proof() - pow(2.0, (dc - S.FRIDGE_C) / 10.0)) < 0.001, "(twice as fast for every 10 °C)", S.fridge_proof())
	var age0: int = S.dough_age(lot)
	notes = S.night().notes
	var fx1: float = float(lot.get("fx", 0.0))
	check(absf(fx1 - (S.fridge_proof() - 1.0)) < 0.01 and S.dough_age(lot) == age0, "a night in the warm fridge: it gains %.2f of a day, not a whole one yet" % fx1, [snappedf(fx1, 0.01), S.dough_age(lot)])
	notes = S.night().notes
	check(float(lot.fx) >= 1.0 and S.dough_age(lot) == age0 + 1, "a second night: a whole day ahead", [snappedf(float(lot.fx), 0.01), S.dough_age(lot), age0])
	check(notes.any(func(t): return String(t).contains("proved faster") and String(t).contains("10 balls")), "and the morning's notes say so", notes)
	var w: Array = S.dough_window(lot)
	check(S.dough_age(lot, int(lot.d) + int(w[1]) - 1) == int(w[1]), "so it reaches its last day a day early", [S.dough_age(lot, int(lot.d) + int(w[1]) - 1), w])

	# out of the warm fridge it starts warmer
	var t_cold: float = S.temper_minutes("neapolitan")
	var t0: float = S.abs_min()
	var got: int = S.temper("neapolitan", 2, t0)
	var out_lot: Dictionary = G.s.dough.filter(func(l): return l.has("out"))[0] if got > 0 else {}
	check(got == 2 and absf(float(out_lot.get("fc", 0.0)) - snappedf(dc, 0.1)) < 0.11 and absf(S.dough_temp(out_lot, t0) - dc) < 0.2, "taken out to temper, the balls start at the warm fridge's %d °C" % roundi(dc),
		[got, out_lot.get("fc"), snappedf(S.dough_temp(out_lot, t0), 0.1)])
	G.s.upkeep.broken.erase("fridge")
	var t_ok: float = S.temper_minutes("neapolitan")
	check(t_cold < t_ok - 10.0, "and come up to working heat sooner than balls from a cold fridge", [snappedf(t_cold, 1.0), snappedf(t_ok, 1.0)])
	check(S.dough_temp(G.s.dough.filter(func(l): return not l.has("out"))[0]) == S.FRIDGE_C, "the fridge mended, the dough in it is back at 3 °C", S.dough_temp(G.s.dough[0]))
	var fx_mended: float = float(lot.fx)
	S.night()
	check(float(lot.fx) == fx_mended, "and its extra day stays with it (the yeast does not give it back)", [lot.fx, fx_mended])

	# vents shut and packed: warm, not broken
	G.s.dough = []
	S.add_dough("neapolitan", 4, 70.0, 0, 2.0, 0.3)
	G.s.vent["fridge"] = 0
	check(S.fridge_temp() > S.FRIDGE_OK and S.fridge_proof() > 1.0, "with its vents shut the fridge runs warm too, and the dough proves faster", [snappedf(S.fridge_temp(), 0.1), snappedf(S.fridge_proof(), 0.01)])
	G.s.vent["fridge"] = 2
