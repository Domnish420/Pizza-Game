extends "res://tests/bot.gd"
## The dome's soot: a fire burning in a cool chamber smokes and blackens the dome within a few minutes of lighting;
## once the dome passes about 370 °C the soot burns off and it turns white (about an hour after lighting it cold,
## sooner lit warm), and it stays white while the oven is kept hot. Let the fire die and throw fresh logs on a cooled
## dome and it smokes black again until it is back up. The fire's line says how the dome looks; in 3D the lining of
## the chamber darkens with it.

var Ov

func wood():
	var ov = Ov.new(D.UPG.oven.tiers[3])
	ov.tempo = 1.0
	return ov

## the oven run on for `sec` of its seconds, a tenth at a time, fed a log whenever its fire is low when `feed`
func run_for(ov, sec: float, feed: bool = false) -> void:
	var t := 0.0
	while t < sec:
		if feed and ov.power_soon() < 0.9: ov.add_log(2.0)
		ov.step(0.1, 1.0)
		t += 0.1

## the chamber's lining colour in 3D (1 white, the soot tint at black)
func lining(fw) -> float:
	return fw.chamber_mat.albedo_color.r if fw.chamber_mat != null else -1.0

func run() -> void:
	Ov = load("res://scripts/oven.gd")
	G.new_game()

	# a cold morning: black within minutes, white once the dome is hot through
	check(Ov.soot_at(-1.0) == 0.0 and Ov.soot_at(0.0) == 0.0, "before it is lit, last night's clean dome", Ov.soot_at(0.0))
	check(Ov.soot_at(5.0) > 0.95 and Ov.soot_at(30.0) > 0.95, "lit cold, the dome is black with soot five minutes on, and still half an hour on", [Ov.soot_at(5.0), Ov.soot_at(30.0)])
	var white_at := -1.0
	for m in range(0, 180):
		if Ov.soot_at(float(m)) < 0.15 and m > 10:
			white_at = float(m)
			break
	check(white_at > 55.0 and white_at < 85.0 and Ov.warm_dome(white_at) > 370.0, "it goes white about an hour after lighting, as the dome passes 370 °C", [white_at, snappedf(Ov.warm_dome(white_at), 1.0)])
	check(Ov.soot_at(120.0) == 0.0, "two hours on it is white", Ov.soot_at(120.0))
	check(Ov.soot_at(5.0, 0.0, 240.0) < 0.5 and Ov.soot_at(5.0, 0.0, 320.0) == 0.0, "lit on last night's heat it barely blackens", [snappedf(Ov.soot_at(5.0, 0.0, 240.0), 0.01), Ov.soot_at(5.0, 0.0, 320.0)])
	var warm_white := -1.0
	for m in range(0, 180):
		if Ov.soot_at(float(m), 0.0, 200.0) < 0.15 and m > 5:
			warm_white = float(m)
			break
	check(warm_white < white_at - 15.0, "and goes white sooner", [warm_white, white_at])
	check(Ov.soot_at(70.0, 1.5) > Ov.soot_at(70.0) + 0.3, "over a deep ash bed it takes longer", [snappedf(Ov.soot_at(70.0, 1.5), 0.01), snappedf(Ov.soot_at(70.0), 0.01)])

	var ov = wood()
	ov.start_day(20.0)
	check(ov.dome_soot > 0.95 and ov.dome_word() == "black with soot", "opened twenty minutes after lighting: black", [ov.dome_soot, ov.dome_word()])
	run_for(ov, 30.0 * ov.MIN_S, true)
	check(ov.dome > 420.0 and ov.dome_soot < 0.05 and ov.dome_word() == "white", "fed through service it comes up and burns white", [snappedf(ov.dome, 1.0), snappedf(ov.dome_soot, 0.01)])
	ov = wood()
	ov.start_day(120.0)
	check(ov.dome_soot == 0.0 and ov.dome_word() == "white", "lit two hours before opening: white", ov.dome_soot)
	run_for(ov, 20.0 * ov.MIN_S, true)
	check(ov.dome_soot == 0.0, "kept fed, it stays white", ov.dome_soot)

	# let it die and throw fresh logs on a cooled dome
	ov.logs.clear()
	var mins := 0
	while ov.dome > 180.0 and mins < 90:
		run_for(ov, ov.MIN_S)
		mins += 1
	check(ov.dome <= 180.0 and ov.dome_soot == 0.0, "let die, the dome cools (%d minutes to 180 °C), still white" % mins, [snappedf(ov.dome, 1.0), ov.dome_soot])
	ov.add_log(2.0)
	ov.add_log(2.0)
	var most := 0.0
	for i in 40:
		run_for(ov, 0.25 * ov.MIN_S)
		most = maxf(most, ov.dome_soot)
	check(most > 0.3, "fresh logs on it smoke it grey again", snappedf(most, 0.01))
	run_for(ov, 15.0 * ov.MIN_S, true)
	check(ov.dome_soot < 0.05 and ov.dome > 400.0, "back up to heat, it burns white again", [snappedf(ov.dome_soot, 0.01), snappedf(ov.dome, 1.0)])

	# in the kitchen: lit cold this morning, the lining is black, then white
	G.s.upg.oven = 3
	S.add("wood", 60, 2, 0.9)
	G.s.oven_lit = {"day": G.s.day, "at": G.s.clock - 15, "g": 2.0}
	await open_game()
	m.show_hub("home")
	await frames(10)
	var k = m.screen()
	var fw = k.world
	await frames(5)
	check(fw.chamber_mat != null and lining(fw) < 0.25, "lit a quarter of an hour ago, the chamber's lining is black in 3D", lining(fw))
	fw.goto("oven")
	await wait(1.2)
	await shot("black")
	Dy.spend(90)
	await frames(5)
	check(lining(fw) > 0.97, "an hour and three quarters on, white", lining(fw))
	await wait(0.5)
	await shot("white")

	# in service: the fire's line says how the dome looks, the lining follows it
	for row in Dy.prep_list(): Dy.do_prep(row.id, row.raw)
	Dy.set_up_counter()
	G.s.oven_lit.at = Dy.open_time() - 10.0               # (say it was lit only ten minutes before opening)
	k._go_open()
	await frames(5)
	m.close_modal()
	await frames(5)
	var svc = m.screen()
	svc.speed = 0
	check(svc.oven.dome_soot > 0.9, "lit ten minutes before opening, the dome is still black at opening", svc.oven.dome_soot)
	svc.set_view("oven")
	await frames(3)
	var line := ""
	for r in svc.info_rows:
		var got = r[1].call()
		if String(got[0]).begins_with("Fire:"): line = got[0]
	check(line.ends_with("the dome black with soot"), "the fire's line says so", line)
	fw = svc.fp.world
	await frames(3)
	check(lining(fw) < 0.25, "and in 3D the lining is black", lining(fw))
	await wait(1.0)
	await shot("service_black")
