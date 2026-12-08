extends "res://tests/bot.gd"
## A deck oven's heat: switched on, its stone comes up from the room to its thermostat as a real one does (an electric
## deck about 45 minutes, gas half an hour, the rotating hearth an hour); everything bakes at the deck's heat, so a cold
## oven barely colours a pizza; cold pizzas draw the deck down and it climbs back as it empties. Switching it on is a
## morning job (a tap on the oven, on the checklist, its label and the electric's display showing the heat); opening
## without it, you open cold.

var Ov

## an oven like the van's (a new game's compact electric deck), at the test pace
func electric():
	var ov = Ov.new(G.tier("oven"))
	ov.tempo = 1.0
	return ov

## a staff pizza put in cold, in slot i
func put_in(ov, i: int) -> void:
	ov.items.append({"slot": i, "at": ov.pos[i], "owner": "staff", "tk": {}, "p": 0.0, "mult": 1.0, "auto": true})

## the oven run on for `sec` of its seconds, a tenth at a time; staff pizzas that finish are put back in cold
## (a busy night) when `busy`
func run_for(ov, sec: float, busy: bool = false) -> void:
	var t := 0.0
	while t < sec:
		for o in ov.step(0.1, 1.0):
			if busy: put_in(ov, o.slot)
		t += 0.1

## where the dial's needle points for t °C: 0 at the lower left (-135°), 500 at the lower right (+135°)
func needle(t: float) -> float:
	return -135.0 + 270.0 * clampf(t, 0.0, 500.0) / 500.0

func run() -> void:
	Ov = load("res://scripts/oven.gd")
	G.new_game()

	# warming up, as a real deck oven does
	var e_set: float = D.OVENS.electric.set
	check(Ov.warm_deck("electric", -1.0) == 20.0 and Ov.warm_deck("electric", 0.0) == 20.0, "switched off, the deck is at the room's 20 °C", Ov.warm_deck("electric", 0.0))
	var wm := {"electric": Ov.warm_minutes("electric"), "gas": Ov.warm_minutes("gas"), "rotary": Ov.warm_minutes("rotary")}
	check(wm.electric > 40.0 and wm.electric < 50.0 and wm.gas > 28.0 and wm.gas < 38.0 and wm.rotary > 55.0 and wm.rotary < 75.0,
		"ready (within 15 °C) in about 45 minutes electric, half an hour gas, an hour the rotating hearth", wm)
	check(absf(Ov.warm_deck("electric", wm.electric) - (e_set - 15.0)) < 0.5 and Ov.warm_deck("electric", 15.0) > 200.0 and Ov.warm_deck("electric", 15.0) < 240.0,
		"a quarter of an hour in, an electric deck is a little over 200 °C", Ov.warm_deck("electric", 15.0))
	var ov = electric()
	ov.start_day(-1.0)
	check(ov.deck_t == 20.0 and ov.level() < 0.05, "never switched on, it opens stone cold and bakes nothing", [ov.deck_t, ov.level()])
	ov.start_day(90.0)
	check(ov.deck_t > e_set - 3.0 and absf(ov.level() - 1.0) < 0.02, "on an hour and a half, it is at its setting and bakes at its proper speed", [ov.deck_t, ov.level()])

	# switched on at opening, it comes up through service at the same rate
	ov = electric()
	ov.start_day(-1.0)
	run_for(ov, wm.electric * ov.MIN_S)
	check(absf(ov.deck_t - (e_set - 15.0)) < 3.0, "switched on at opening, it comes up in service just as fast", snappedf(ov.deck_t, 0.1))

	# cold pizzas draw it down, and it climbs back
	ov = electric()
	ov.start_day(120.0)
	put_in(ov, 0)
	put_in(ov, 1)
	run_for(ov, ov.MIN_S)
	var after_two: float = ov.deck_t
	check(after_two < e_set - 4.0 and after_two > e_set - 15.0, "two cold pizzas going in draw the deck down a few degrees in their first minute", snappedf(after_two, 0.1))
	run_for(ov, 120.0, true)
	check(ov.deck_t < e_set - 15.0 and ov.deck_t > e_set - 50.0, "kept full all night it runs some 30 °C under its setting", snappedf(ov.deck_t, 0.1))
	ov.items.clear()
	run_for(ov, ov.def.warm * ov.MIN_S * 3.0)
	check(ov.deck_t > e_set - 4.0, "emptied, it climbs back to its setting", snappedf(ov.deck_t, 0.1))

	# the bake goes with the heat
	var hot = electric()
	hot.start_day(120.0)
	var cool = electric()
	cool.start_day(10.0)
	put_in(hot, 0)
	put_in(cool, 0)
	hot.step(1.0, 1.0)
	cool.step(1.0, 1.0)
	var ratio: float = cool.items[0].p / hot.items[0].p
	check(cool.deck_t < 200.0 and ratio < 0.45 and absf(ratio - cool.level() / hot.level()) < 0.05, "ten minutes after switching on (under 200 °C) it bakes at about a third of the speed", [snappedf(cool.deck_t, 1.0), snappedf(ratio, 0.01)])

	# the morning job: tap the oven
	await open_game()
	await frames(10)
	m.show_hub("home")
	await frames(10)
	var k = m.screen()
	var fw = k.world
	var item = root.get_node("Checks").items("open").filter(func(it): return it.id == "oven")
	check(item.size() == 1 and not item[0].done and String(item[0].text).begins_with("Switch the oven on"), "switching the oven on is on the opening checklist", item)
	fw._sync_jobs()
	check(fw.oven_lamps.has("lamp_power") and not fw.oven_lamps.lamp_power.visible and not fw.oven_lamps.lamp_heat.visible, "it is off: its power and heat lamps are dark",
		[fw.oven_lamps.keys(), fw.oven_lamps.get("lamp_power").visible if fw.oven_lamps.has("lamp_power") else null])
	check(fw.oven_elements != null and fw.oven_elements.material_override == null, "and its elements cold", fw.oven_elements)
	check(fw.oven_display != null and fw.oven_display.text == "", "the electric's display is dark", fw.oven_display.text if fw.oven_display != null else null)
	check(fw.oven_needle != null and absf(fw.oven_needle.rotation_degrees.x - needle(Ov.ROOM)) < 0.5, "its dial's needle rests at room heat, at the bottom of the scale", fw.oven_needle.rotation_degrees.x if fw.oven_needle != null else null)
	var clock0: float = G.s.clock
	k._oven_job()
	await frames(2)
	check(int(G.s.oven_lit.get("day", -1)) == G.s.day and G.s.clock >= clock0 + 1.0, "a tap switches it on (a minute)", [G.s.get("oven_lit"), G.s.clock - clock0])
	item = root.get_node("Checks").items("open").filter(func(it): return it.id == "oven")
	check(item[0].done, "and ticks it off the checklist", item)
	Dy.spend(20)
	fw._sync_jobs()
	await frames(2)
	var shown := int(fw.oven_display.text)
	check(shown > 230 and shown < 280, "twenty minutes on, its display reads about 250 °C", fw.oven_display.text)
	check(fw.oven_lamps.lamp_power.visible and fw.oven_lamps.lamp_heat.visible and fw.oven_elements.material_override != null
		and fw.oven_elements.material_override.emission_energy_multiplier > 1.0, "its power lamp on, the heat lamp lit and the elements glowing: heating",
		[fw.oven_lamps.lamp_power.visible, fw.oven_lamps.lamp_heat.visible, fw.oven_elements.material_override])
	check(absf(fw.oven_needle.rotation_degrees.x - needle(shown)) < 1.0 and absf(fw.oven_needle.rotation_degrees.x) < 15.0, "and the dial's needle with it, near the top of the scale", snappedf(fw.oven_needle.rotation_degrees.x, 0.1))
	fw.goto("oven")
	await wait(1.2)
	await shot("display")
	Dy.spend(40)
	fw._sync_jobs()
	check(int(fw.oven_display.text) > int(e_set) - 15 and fw.oven_lamps.lamp_power.visible and not fw.oven_lamps.lamp_heat.visible,
		"an hour on, it is ready: up to heat, the heat lamp out", [fw.oven_display.text, fw.oven_lamps.lamp_heat.visible])

	# opening: the oven as it was left
	for row in Dy.prep_list(): Dy.do_prep(row.id, row.raw)
	Dy.set_up_counter()
	k._go_open()
	await frames(5)
	m.close_modal()
	await frames(5)
	var svc = m.screen()
	svc.speed = 0
	check(svc.oven.deck_t > e_set - 10.0, "service opens with the deck at its heat", snappedf(svc.oven.deck_t, 0.1))
	svc.fp.world._sync_oven()
	check(int(svc.fp.world.oven_display.text) == int(round(svc.oven.deck_t)), "the display shows the deck's heat in service", svc.fp.world.oven_display.text)
	check(absf(svc.fp.world.oven_needle.rotation_degrees.x - needle(svc.oven.deck_t)) < 0.5, "and so does the needle", snappedf(svc.fp.world.oven_needle.rotation_degrees.x, 0.1))
	m.close_modal()
	await frames(3)

	# another day: never switched on
	G.new_game()
	m.show_hub("home")
	await frames(10)
	k = m.screen()
	for row in Dy.prep_list(): Dy.do_prep(row.id, row.raw)
	Dy.set_up_counter()
	k._go_open()
	await frames(5)
	m.close_modal()
	await frames(5)
	svc = m.screen()
	svc.speed = 0
	check(svc.oven.deck_t < 30.0 and svc.r.notes.any(func(n): return String(n).contains("not switched on")), "never switched on, you open with it cold (and it is in the day's notes)", [svc.oven.deck_t, svc.r.notes])
