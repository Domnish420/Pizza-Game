extends "res://tests/bot.gd"
## The kitchen warms through service. A working oven heats the kitchen: from opening it climbs from the morning's
## temperature toward that plus the oven's share (a wood oven about 6 °C, an electric deck 3), 63% of the way in 45
## minutes, and after close it falls back. The dough out on the side and the food in pans on an unchilled counter warm
## toward the kitchen as it is: by a wood oven a tray tempers sooner and over-proves sooner than by an electric deck.

func run() -> void:
	G.new_game()
	var day: int = G.s.day
	var base: float = S.kitchen_c()
	var open: float = float(day) * 1440.0 + Dy.open_time()
	var close: float = float(day) * 1440.0 + Dy.close_time()

	G.s.upg.oven = 3
	check(S.oven_warms() == 6.0, "a wood oven warms the kitchen about 6 °C", S.oven_warms())
	check(S.kitchen_at(open - 60.0) == base and S.kitchen_at(open) == base, "before opening the kitchen is the morning's %d °C" % roundi(base), [S.kitchen_at(open - 60.0), base])
	var h1: float = S.kitchen_at(open + 60.0)
	check(absf(h1 - (base + 6.0 * (1.0 - exp(-60.0 / 45.0)))) < 0.01 and h1 > base + 4.0, "an hour into service it is over 4 °C warmer", snappedf(h1 - base, 0.01))
	var shut: float = S.kitchen_at(close)
	check(shut > base + 5.0 and shut < base + 6.0, "by close nearly 6 °C warmer", snappedf(shut - base, 0.01))
	check(absf(S.kitchen_at(close + 60.0) - (base + (shut - base) * exp(-1.0))) < 0.01, "an hour after close it has fallen back most of the way", snappedf(S.kitchen_at(close + 60.0) - base, 0.01))
	G.s.upg.oven = 0
	check(S.oven_warms() == 3.0 and S.kitchen_at(close) < base + 3.0, "an electric deck warms it about 3 °C", snappedf(S.kitchen_at(close) - base, 0.01))

	# steady, the stepped warming is Newton's law exactly
	var exact: float = base - (base - S.FRIDGE_C) * exp(-90.0 / 90.0)
	check(absf(S.warm_to(S.FRIDGE_C, open - 200.0, open - 110.0, 90.0) - exact) < 0.001, "(in a steady kitchen the warming is Newton's law)", [S.warm_to(S.FRIDGE_C, open - 200.0, open - 110.0, 90.0), exact])

	# the dough on the side: by the wood oven and by the electric deck
	var lot := {"style": "neapolitan", "n": 6, "q": 70, "d": day - 1, "speed": 0, "g": 2.0, "c": 0.3, "out": open}
	G.s.upg.oven = 0
	var t_el: float = S.dough_temp(lot, open + 120.0)
	G.s.upg.oven = 3
	var t_wd: float = S.dough_temp(lot, open + 120.0)
	var at := open + 60.0                     # (when the ball by the wood oven starts to over-prove: it depends on the day's weather)
	while S.dough_over(lot, at) <= 0.0 and at < open + 1440.0: at += 15.0
	var o_wd: float = S.dough_over(lot, at + 60.0)
	G.s.upg.oven = 0
	var o_el: float = S.dough_over(lot, at + 60.0)
	G.s.upg.oven = 3
	var still: float = base - (base - S.FRIDGE_C) * exp(-120.0 / S.temper_tau("neapolitan"))
	check(t_wd > t_el + 1.0 and t_el > still + 0.5, "out at opening, two hours on a ball by the wood oven is warmer (%.1f °C) than by the electric deck (%.1f), both warmer than in a still kitchen (%.1f)" % [t_wd, t_el, still],
		[snappedf(t_wd, 0.1), snappedf(t_el, 0.1), snappedf(still, 0.1)])
	check(o_wd > o_el and at < open + 1440.0, "and it over-proves sooner", [snappedf(o_wd, 0.01), snappedf(o_el, 0.01), snappedf((at - open) / 60.0, 0.1)])

	# a pan on an unchilled counter
	G.s.upg.oven = 3
	S.live_min = open + 180.0
	var pan := {"ing": "ham", "q": 400.0, "g": 2.0, "c": 0.01, "x": day + 3, "out": open}
	var warm: float = S.pan_temp(pan)
	var then: float = base - (base - S.FRIDGE_C) * exp(-180.0 / S.PAN_TAU)
	S.live_min = -1.0
	check(S.rail_chilled() or warm > then + 2.0, "three hours on the counter a pan of ham is at %.1f °C, warmer than the morning's kitchen would make it (%.1f)" % [warm, then], [snappedf(warm, 0.1), snappedf(then, 0.1)])
