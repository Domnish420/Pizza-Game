extends "res://tests/bot.gd"
## Toppings out of the fridge. On a counter with no chilled rail the pans sit at the kitchen's temperature: cold food may
## be out four hours, all told, then what is left is binned. The oldest food in a pan sets its clock (a top-up keeps it),
## the time adds up when it goes back in the fridge overnight and out again, and pans filled before service wait in the
## cool box till opening. Such a pan gets about three hours' trade, not a full pan. Hard cheese, cured pepperoni and the
## like keep at room temperature; a chilled rail keeps everything cold and none of it applies.

func pan_of(id: String) -> Dictionary:
	var sl: int = S.rail_slot(id)
	return S.rail()[sl] if sl >= 0 else {}

## a tub of it prepped this morning in the fridge
func tub(id: String, g: float) -> void:
	S.prepped_lots(id).append({"q": g, "x": G.s.day + 5.0, "g": 2.0, "c": 0.012, "size": 4, "made": G.s.day, "pq": 0.8, "lab": true, "at": -1e9})

func run() -> void:
	G.new_game()
	S.live_min = -1.0
	tub("mozz", 3000.0)
	tub("ham", 2000.0)
	check(not S.rail_chilled(), "the van's folding table has no chilled rail", G.tier("prep").n)
	check(not S.keeps_out("mozz") and not S.keeps_out("ham") and S.keeps_out("parmesan") and S.keeps_out("pepperoni") and S.keeps_out("olive"),
		"mozzarella and ham count their time out; parmesan, pepperoni and olives keep at room temperature")
	check(S.fill_to("mozz") < S.pan_cap("mozz") - 1.0 and S.fill_to("mozz") > 0.0 and S.fill_to("parmesan") == S.pan_cap("parmesan"),
		"an unchilled pan of mozzarella gets about three hours' trade, not a full pan; parmesan fills the pan", [roundi(S.fill_to("mozz")), roundi(S.pan_cap("mozz"))])

	# the morning: the counter is set up, the pans wait in the cool box
	var res: Dictionary = Dy.set_up_counter()
	var mz: Dictionary = pan_of("mozz")
	check(res.filled > 0 and not mz.is_empty() and mz.q > 0.5, "the counter is set up", [res.filled, mz.get("q", 0)])
	check(mz.q <= S.fill_to("mozz") + 1.0, "the mozzarella pan holds what three hours will take", [roundi(mz.q), roundi(S.fill_to("mozz"))])
	check(S.timed(mz) and S.out_mins(mz) == 0.0 and S.pan_temp(mz) < 8.0, "before service it waits in the cool box: no time out yet, still cold", [S.out_mins(mz), S.pan_temp(mz)])

	# the service opens: out on the counter
	var open: float = G.s.day * 1440.0 + Dy.open_time()
	S.live_min = open
	S.rail_out()
	S.live_min = open + 60.0
	var t60: float = S.pan_temp(mz)
	check(absf(S.out_mins(mz) - 60.0) < 0.01 and t60 > 10.0 and t60 < S.kitchen_c(), "an hour on the counter: an hour out, and it has warmed", [S.out_mins(mz), snappedf(t60, 0.1)])
	S.live_min = open + 180.0
	check(S.pan_temp(mz) > t60 and S.rail_expire().is_empty(), "three hours: warmer still, but it can stay", snappedf(S.pan_temp(mz), 0.1))

	# a top-up keeps the old food's clock; a pan run empty starts fresh
	mz.q = 100.0
	S.refill(S.rail_slot("mozz"))
	check(S.out_mins(mz) >= 179.9 and mz.q > 100.0, "topped up with fresh mozzarella, the pan still counts the old food's three hours", [S.out_mins(mz), roundi(mz.q)])
	var waste0: float = G.s.book.cost_waste
	S.live_min = open + 241.0
	var gone: Array = S.rail_expire()
	check(gone.size() == 1 and String(gone[0]).contains("mozzarella") and mz.q == 0.0 and G.s.book.cost_waste > waste0 and G.s.book.why.has("four hours out"),
		"four hours: what is left (the fresh top-up too) goes in the bin, and in the waste log", [gone, G.s.book.get("why", {})])
	S.refill(S.rail_slot("mozz"))
	check(mz.q > 0.5 and S.out_mins(mz) < 0.01, "a pan run empty and filled fresh starts its clock again", [roundi(mz.q), S.out_mins(mz)])

	# a prep cook bins the last spoonfuls of an old pan rather than top them up
	mz.been = 150.0
	mz.out = S.live_min
	var fresh_q: float = mz.q
	mz.q = 20.0
	S.dregs("mozz")
	check(mz.q == 0.0 and G.s.book.why.has("old pan"), "a prep cook bins the last spoonfuls of a pan out two and a half hours rather than top them up", G.s.book.why)
	S.refill(S.rail_slot("mozz"))
	check(absf(mz.q - fresh_q) < 1.0 and S.out_mins(mz) < 0.01, "and fills it fresh", [roundi(mz.q), S.out_mins(mz)])

	# ambient food keeps all day
	var pep := {"ing": "pepperoni", "q": 200.0, "x": G.s.day + 10.0, "g": 2.0, "c": 0.01, "pq": 0.8, "out": open, "been": 0.0}
	check(not S.timed(pep) and S.out_mins(pep, open + 600.0) == 0.0, "a pan of pepperoni can sit out all day")

	# close: back in the fridge, and the time it has had goes with it
	S.live_min = open + 300.0                               # (the fresh mozzarella has been out an hour)
	var ham: Dictionary = pan_of("ham")
	var ham_was := 0.0
	if not ham.is_empty() and ham.q > 0.5:
		ham.been = 0.0
		ham.out = open                                       # (out since opening: five hours)
		ham_was = ham.q
	var mz_q: float = mz.q
	S.live_min = -1.0
	G.s.clock = int(open - G.s.day * 1440.0 + 300.0)
	var notes: Array = S.close_rail()
	var lots: Array = S.prepped_lots("mozz")
	var back: Array = lots.filter(func(l): return l.has("been"))
	check(back.size() == 1 and absf(back[0].q - mz_q) < 0.5 and absf(float(back[0].been) - 60.0) < 1.5, "at close the mozzarella goes back in a tub with its hour out written on it", back.map(func(l): return [roundi(l.q), l.get("been")]))
	if ham_was > 0.0:
		check(notes.any(func(n): return String(n).contains("ham") and String(n).contains("binned")), "the ham, out five hours, is binned at close", notes)
	else:
		note("no ham on today's menu")

	# the next morning, the tub's hour counts
	G.s.day += 1
	S.prepped_lots("mozz").sort_custom(func(a, b): return a.has("been") and not b.has("been"))     # (the tub back from the counter first)
	S.refill(S.rail_slot("mozz"))
	check(absf(S.out_mins(mz) - 60.0) < 1.5, "filled from that tub the next morning, the pan starts with its hour already gone", S.out_mins(mz))

	# a chilled rail: none of it
	G.s.upg.prep = 2
	check(S.rail_chilled() and S.fill_to("mozz") == S.pan_cap("mozz") and not S.timed(mz), "a refrigerated prep counter keeps it cold: full pans, no clock", G.tier("prep").n)
	S.live_min = G.s.day * 1440.0 + Dy.open_time() + 900.0
	check(S.rail_expire().is_empty() and S.pan_temp(mz) < 6.0, "fifteen hours on, nothing binned and it is still cold", S.pan_temp(mz))
	G.s.upg.prep = 0
	S.live_min = -1.0

	# in a service: the pans come out at opening, the Prep tab shows the time, and at four hours the pan is binned
	G.new_game()
	oven_on()
	tub("mozz", 3000.0)
	Dy.set_up_counter()
	await open_game()
	m.show_hub("home")
	await frames(5)
	m.screen()._go_open()
	await frames(5)
	m.close_modal()
	await frames(5)
	var svc = m.screen()
	svc.speed = 0
	mz = pan_of("mozz")
	var opened: float = G.s.day * 1440.0 + svc.c.open
	check(absf(float(mz.get("out", -1.0)) - opened) < 0.5, "at opening the pans come out of the cool box onto the counter", [mz.get("out"), opened])
	mz.out = svc.abs_now() - 220.0
	svc.set_view("prep")
	await frames(8)
	var txt := ""
	for l in m.find_children("*", "Label", true, false):
		if l.is_visible_in_tree() and l.text.contains("binned at 4 h"): txt += l.text + " | "
	check(txt.contains("out 3 h 40 min"), "the Prep tab shows how long the mozzarella has been out, and how warm it is", txt)
	await shot("prep_tab")
	mz.out = svc.abs_now() - 241.0
	svc.step(0.001)
	check(mz.q == 0.0 and svc.r.notes.any(func(n): return String(n).contains("four hours out of the fridge")), "in service, at four hours the pan is binned and the night's notes say so", svc.r.notes.slice(-2))
