extends "res://tests/bot.gd"
## Wet firewood. A log is part water: kiln-dried about 14% of its weight, air-dried logs off a yard about 25. Burning,
## the water has to boil off first, so a damp log gives less heat (18.5 MJ a kilo of dry wood, less the water's share
## and what boiling it takes), is slow to catch and smokes: an oven lit with damp logs takes longer to come up, runs
## cooler fed with them, and its dome stays grey however hot it gets (soaking wet, black). The cheapest logs on the
## catalogue are air-dried; logs stacked in the dry store drift toward what its air holds, slowly (weeks).

var Ov

func wood_oven():
	var ov = Ov.new(D.UPG.oven.tiers[3])
	ov.tempo = 1.0
	return ov

## the oven run on for `sec` of its seconds, fed a log of this moisture whenever its fire is low; the logs it took
func run_for(ov, sec: float, w: float) -> int:
	var t := 0.0
	var n := 0
	while t < sec:
		if ov.power_soon() < 0.9:
			ov.add_log(2.0, w)
			n += 1
		ov.step(0.1, 1.0)
		t += 0.1
	return n

func run() -> void:
	Ov = load("res://scripts/oven.gd")
	G.new_game()

	# ---------- the physics ----------
	check(absf(Ov.lhv(0.0) - 18.5) < 0.01 and absf(Ov.lhv(0.14) - 15.57) < 0.05 and absf(Ov.lhv(0.25) - 13.27) < 0.05,
		"a kilo of bone-dry wood gives 18.5 MJ; kiln-dried (14% water) 15.6, air-dried (25%) 13.3", [Ov.lhv(0.0), snappedf(Ov.lhv(0.14), 0.01), snappedf(Ov.lhv(0.25), 0.01)])
	check(Ov.wet_heat(0.14) == 1.0 and Ov.wet_heat(0.25) > 0.74 and Ov.wet_heat(0.25) < 0.82 and Ov.wet_heat(0.12) > 1.0,
		"a damp log's fire gives about four fifths of a kiln-dried one's heat (a drier one more)", [snappedf(Ov.wet_heat(0.25), 0.01), snappedf(Ov.wet_heat(0.12), 0.01)])
	var r_dry: float = Ov.ready_minutes()
	var r_wet: float = Ov.ready_minutes(Ov.ROOM, 0.0, 0.25)
	check(r_wet > r_dry * 1.2 and r_wet < r_dry * 1.4, "lit cold with damp logs it takes about a quarter longer to come up to heat", [snappedf(r_dry, 1.0), snappedf(r_wet, 1.0)])
	check(Ov.wet_catch(0.14) == 1.0 and Ov.wet_catch(0.25) > 1.8, "and the logs take nearly twice as long to catch", Ov.wet_catch(0.25))
	check(Ov.soot_at(150.0) == 0.0 and Ov.soot_at(150.0, 0.0, Ov.ROOM, 0.25) > 0.4 and Ov.soot_at(150.0, 0.0, Ov.ROOM, 0.3) > 0.95,
		"two and a half hours after lighting, a dome fired with damp logs is still grey (soaking wet, black)", [snappedf(Ov.soot_at(150.0, 0.0, Ov.ROOM, 0.25), 0.01), Ov.soot_at(150.0, 0.0, Ov.ROOM, 0.3)])

	# ---------- an oven run on them ----------
	var dry = wood_oven()
	dry.start_day(90.0)
	var wet = wood_oven()
	wet.start_day(90.0, 2.0, Ov.ROOM, 0.25)
	check(wet.dome < dry.dome - 15.0, "lit an hour and a half before opening with damp logs, it opens cooler", [snappedf(wet.dome, 1.0), snappedf(dry.dome, 1.0)])
	check(wet.dome_soot > 0.4 and wet.dome_word() == "grey with smoke" and dry.dome_word() == "white", "and grey with smoke", [snappedf(wet.dome_soot, 0.01), wet.dome_word(), dry.dome_word()])
	var n_dry := run_for(dry, 60.0 * Ov.MIN_S, Ov.DRY_W)
	var n_wet := run_for(wet, 60.0 * Ov.MIN_S, 0.25)
	check(n_wet >= n_dry and wet.dome < dry.dome - 10.0 and wet.dome_soot > 0.3 and dry.dome_soot == 0.0,
		"fed through an hour of service, damp logs burn down as fast as dry ones but give less: it runs cooler and the dome stays grey",
		[n_wet, n_dry, snappedf(wet.dome, 1.0), snappedf(dry.dome, 1.0), snappedf(wet.dome_soot, 0.01)])
	var a = wood_oven()
	a.start_day(120.0)
	var b = wood_oven()
	b.start_day(120.0)
	a.add_log(2.0, Ov.DRY_W)
	b.add_log(2.0, 0.25)
	var ta := -1.0
	var tb := -1.0
	for i in int(40.0 * Ov.MIN_S / 0.1):
		a.step(0.1, 1.0)
		b.step(0.1, 1.0)
		if ta < 0.0 and a.catching() == 0: ta = (i + 1) * 0.1 / Ov.MIN_S
		if tb < 0.0 and b.catching() == 0: tb = (i + 1) * 0.1 / Ov.MIN_S
	check(ta > 0.0 and tb > ta * 1.6, "on a hot bed of coals a damp log takes nearly twice as long as a kiln-dried one to catch", [snappedf(ta, 0.1), snappedf(tb, 0.1)])
	run_for(a, 30.0 * Ov.MIN_S, 0.25)
	check(a.dome > 400.0 and a.dome_soot > 0.3 and a.dome_word() == "grey with smoke", "a hot white dome fed damp logs for half an hour goes grey", [snappedf(a.dome, 1.0), snappedf(a.dome_soot, 0.01), a.dome_word()])
	run_for(a, 60.0 * Ov.MIN_S, Ov.DRY_W)
	check(a.dome_soot < 0.05 and a.dome_word() == "white", "back on dry logs, it burns white again", [snappedf(a.dome_soot, 0.01), a.dome_word(), snappedf(a.logs_w(), 0.01)])

	# ---------- the logs in the store ----------
	G.s.stock["wood"] = []
	S.add("wood", 8, 1, 0.6)
	check(absf(float(S.lots("wood")[0].w) - 0.25) < 0.001 and S.wood_word(S.wood_w()) == "damp", "air-dried logs come in at about 25% water: damp", [S.lots("wood")[0].get("w"), S.wood_word(S.wood_w())])
	var lg: Dictionary = S.take("wood", 1.0)
	check(absf(float(lg.get("w", -1.0)) - 0.25) < 0.001, "a log taken carries its water", lg)
	S.dry_wood(50.0, 40.0)
	check(S.wood_w() > 0.13 and S.wood_w() < 0.16 and S.wood_word(S.wood_w()) == "dry", "stacked forty days in a dry store at 50% humidity they are down to about 15%: dry", snappedf(S.wood_w(), 0.001))
	G.s.stock["wood"] = []
	S.add("wood", 8, 2, 0.9)
	S.dry_wood(95.0, 60.0)
	check(S.wood_w() > 0.2, "kiln-dried logs in a store with its vents shut (95%) take up water: two months on they are damp", snappedf(S.wood_w(), 0.001))
	G.s.stock["wood"] = [{"q": 5.0, "x": 99999.0, "g": 2, "c": 0.9, "f": false}]
	check(S.wood_w() == Ov.DRY_W and not S.take("wood", 1.0).has("w"), "an old save's logs (no water recorded) count as kiln-dried", S.wood_w())
	G.s.stock["wood"] = []
	S.add("wood", 8, 1, 0.6)
	S.night()
	check(float(S.lots("wood")[0].w) < 0.25, "each night they drift toward the store's air", S.lots("wood")[0].w)
	var kiln: Dictionary = D.SUP.kiln
	var ch1: Dictionary = M.choose(kiln, "wood", 8.0, 1)
	var ch2: Dictionary = M.choose(kiln, "wood", 8.0, 2)
	check(int(ch1.get("g", 0)) == 1 and int(ch2.get("g", 0)) == 2, "buying at the value standard gets the air-dried logs, at the standard grade kiln-dried", [ch1.get("g"), ch2.get("g")])

	# ---------- a morning lit with them ----------
	G.s.upg.oven = 3
	S.add("wood", 40, 2, 0.9)
	G.s.oven_ash = 0.0
	await open_game()
	m.show_hub("home")
	await frames(10)
	G.s.stock["wood"] = []
	S.add("wood", 20, 1, 0.6)
	G.s.oven_ash = 0.0
	var k = m.screen()
	k._oven_job()
	await frames(2)
	var L: Dictionary = G.s.get("oven_lit", {})
	check(int(L.get("day", -1)) == G.s.day and absf(float(L.get("w", 0.0)) - 0.25) < 0.01, "lit with the air-dried logs, the morning's fire records their water", L)
	Dy.spend(60)
	check(Ov.morning_dome() < Ov.warm_dome(60.0) - 10.0, "an hour on, the dome is cooler than dry logs would have it", [snappedf(Ov.morning_dome(), 1.0), snappedf(Ov.warm_dome(60.0), 1.0)])
	for row in Dy.prep_list(): Dy.do_prep(row.id, row.raw)
	Dy.set_up_counter()
	k._go_open()
	await frames(5)
	m.close_modal()
	await frames(5)
	var svc = m.screen()
	svc.speed = 0
	var want: float = Ov.warm_dome(float(G.s.clock) - float(L.at), svc.oven.ash, Ov.lit_from(L), 0.25)
	check(absf(svc.oven.dome - want) < 8.0 and svc.oven.logs.size() > 0 and absf(float(svc.oven.logs[0].w) - 0.25) < 0.01, "service opens on the damp fire", [snappedf(svc.oven.dome, 1.0), snappedf(want, 1.0)])
	svc.add_log()
	await frames(2)
	check(m.toast_label.text.contains("hisses"), "a damp log thrown on hisses and steams", m.toast_label.text)
	check(svc.oven.dome_word() == "grey with smoke", "the dome is grey with smoke", svc.oven.dome_word())
	await shot("damp")
	svc.finish(false)
	await frames(10)
	m.close_modal()
