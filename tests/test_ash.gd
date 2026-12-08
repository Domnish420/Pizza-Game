extends "res://tests/bot.gd"
## Ash in the wood oven: every log burns down to about 15 g of it; a day's ash does no harm, but a deep bed chokes the
## fire (lower flames, a slower morning); it is raked out cold first thing (a tap on the oven before lighting it, the
## Jobs page, the checklist), and the fire draws again.

var Ov

func wood():
	var ov = Ov.new(D.UPG.oven.tiers[3])
	ov.tempo = 1.0
	return ov

func run() -> void:
	Ov = load("res://scripts/oven.gd")
	G.new_game()

	# a log burns down to its ash
	var ov = wood()
	ov.start_day(120.0)
	ov.logs.clear()
	var ash0: float = ov.ash
	ov.add_log(2.0)
	for i in 3000: ov.step(0.1, 1.0)
	var left: float = ov.logs.size()
	check(left == 0 and absf(ov.ash - ash0 - 0.015) < 0.002, "a log burns down to about 15 g of ash", [left, snappedf(ov.ash - ash0, 0.001)])

	# a deep bed chokes it
	check(Ov.draught_of(0.0) == 1.0 and Ov.draught_of(0.35) == 1.0, "a day's ash does no harm", Ov.draught_of(0.35))
	check(Ov.draught_of(1.5) < 0.7 and Ov.draught_of(1.5) >= 0.65, "four days' ash chokes the fire by a third", Ov.draught_of(1.5))
	var clean = wood()
	clean.start_day(120.0)
	var choked = wood()
	choked.ash = 1.5
	choked.start_day(120.0)
	check(choked.dome < clean.dome - 25.0, "lit over it, the oven comes up slower", [snappedf(choked.dome, 1.0), snappedf(clean.dome, 1.0)])
	for o in [clean, choked]:
		o.logs.clear()
		o.add_log(2.0)
		o.add_log(2.0)
		for i in 300: o.step(0.1, 1.0)
	check(choked.flame() < clean.flame() * 0.75, "and the same logs burn lower on it", [snappedf(choked.flame(), 0.01), snappedf(clean.flame(), 0.01)])
	check(Ov.warm_dome(60.0, 1.5) < Ov.warm_dome(60.0, 0.0) - 25.0, "(the kitchen's reading of a morning oven knows it too)", [Ov.warm_dome(60.0, 1.5), Ov.warm_dome(60.0, 0.0)])

	# the morning: rake it out, then light it
	G.s.upg.oven = 3
	S.add("wood", 40, 2, 0.9)
	G.s.oven_ash = 0.9
	await open_game()
	m.show_hub("home")
	await frames(10)
	var k = m.screen()
	var fw = k.world
	fw._sync_jobs()
	check(fw.ash_heap != null and fw.ash_heap.visible and fw.ash_heap.scale.x > 1.3, "a heap of ash on the cold oven's fire bed (0.9 kg)", [fw.ash_heap != null and fw.ash_heap.visible, fw.ash_heap.scale.x if fw.ash_heap != null else null])
	var item = root.get_node("Checks").items("open").filter(func(it): return it.id == "ash")
	check(item.size() == 1 and not item[0].done, "raking out the ash is on the opening checklist", item)
	var clock0: float = G.s.clock
	var wood0: float = S.have("wood")
	k._oven_job()
	await frames(2)
	check(G.s.oven_ash == 0.0 and G.s.clock >= clock0 + 5.0 and S.have("wood") == wood0 and int(G.s.get("oven_lit", {}).get("day", -1)) != G.s.day,
		"a tap rakes it out (five minutes), and does not light it yet", [G.s.oven_ash, G.s.clock - clock0])
	item = root.get_node("Checks").items("open").filter(func(it): return it.id == "ash")
	check(item.size() == 1 and item[0].done, "ticked off", item)
	fw._sync_jobs()
	check(not fw.ash_heap.visible and fw.oven_door.visible, "now the bed is clean, the door shut on a cold oven", [fw.ash_heap.visible, fw.oven_door.visible])
	k._oven_job()
	await frames(2)
	check(int(G.s.get("oven_lit", {}).get("day", -1)) == G.s.day and S.have("wood") == wood0 - 3.0, "the next tap lights it (three logs)", [G.s.get("oven_lit"), S.have("wood")])
	Dy.spend(60)
	fw._sync_jobs()
	var dm: float = Ov.warm_dome(float(G.s.clock) - float(G.s.oven_lit.at))
	check(fw.oven_needle != null and absf(fw.oven_needle.rotation_degrees.x - (-135.0 + 270.0 * dm / 500.0)) < 0.5, "an hour on, the dial over the mouth reads the dome's heat", [snappedf(dm, 1.0), fw.oven_needle.rotation_degrees.x if fw.oven_needle != null else null])
	fw.goto("oven")
	await wait(1.2)
	await shot("dial")

	# the day's fire leaves its ash for tomorrow
	Dy.spend(60)
	for row in Dy.prep_list(): Dy.do_prep(row.id, row.raw)
	Dy.set_up_counter()
	k._go_open()
	await frames(5)
	m.close_modal()
	await frames(5)
	var svc = m.screen()
	svc.speed = 0
	check(svc.oven.ash > 0.05 and svc.oven.ash < 0.2, "the morning's logs have left their ash in it at opening", snappedf(svc.oven.ash, 0.001))
	svc.finish(false)
	await frames(3)
	check(G.s.oven_ash > 0.05, "and at close it is still there for tomorrow", G.s.oven_ash)
