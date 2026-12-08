extends "res://tests/bot.gd"
## Looking after the kit: the fridge's condenser coil clogs in a month (warmer, and it may stop any night), the mixer
## wants a service every three months (overdue, it may give out after a night's batch); broken, the fridge warms and
## its food loses life, the mixer leaves you kneading by hand; the engineer comes three hours after you call (or first
## thing tomorrow) for the call-out and the part. The checklist, the Jobs page and the 3D fridge and mixer show it.

var U

## every label's and button's text under a node, one per line
func texts(n: Node) -> String:
	var s := ""
	if n is Label or n is Button: s += String(n.text) + "\n"
	for c in n.get_children(): s += texts(c)
	return s

func coil_item() -> Array:
	return root.get_node("Checks").items("open").filter(func(it): return it.id == "coil")

func run() -> void:
	U = load("res://scripts/upkeep.gd")
	G.new_game()

	# the van's ice cool box and bowl have nothing to look after
	G.s.upkeep.coil = G.s.day - 90
	check(not U.has("fridge") and not U.has("mixer") and U.risk("fridge") == 0.0 and U.fridge_warm() == 0.0 and coil_item().is_empty(),
		"the van's ice cool box and bowl: nothing to service, nothing to break", [U.has("fridge"), U.has("mixer")])

	# a fridge with a compressor: its coil
	G.s.upg.fridge = 1
	G.s.upg.mixer = 1
	G.s.upkeep.coil = G.s.day - 5
	var t0: float = S.fridge_temp()
	check(U.coil() < 0.2 and U.risk("fridge") == 0.0 and not U.due("fridge") and coil_item().is_empty(), "cleaned last week: no risk, nothing on the checklist", U.coil())
	G.s.upkeep.coil = G.s.day - 25
	check(not U.due("fridge") and U.risk("fridge") == 0.0 and absf(S.fridge_temp() - t0) < 0.01, "three and a half weeks on it still runs as it should", [U.risk("fridge"), S.fridge_temp() - t0])
	G.s.upkeep.coil = G.s.day - 60
	check(U.due("fridge") and absf(S.fridge_temp() - t0 - U.COIL_WARM) < 0.05, "two months uncleaned, it runs 1.5 °C warm", snappedf(S.fridge_temp() - t0, 0.01))
	check(U.risk("fridge") > 0.04 and U.risk("fridge") < 0.06, "and it may stop on any night (about one in twenty)", U.risk("fridge"))
	var item := coil_item()
	check(item.size() == 1 and not item[0].done, "cleaning the coil is on the opening checklist", item)
	check(U.status("fridge").contains("clogged"), "the Jobs page line says it is clogged", U.status("fridge"))

	# it stops in the night
	var lot: Dictionary = S.lots("mozz")[0]
	var x0: float = lot.x
	U.test_roll = 0.0
	var res: Dictionary = G.nightfall()
	U.test_roll = -1.0
	var said: String = "\n".join(res.notes)
	check(U.broken("fridge") and said.contains("stopped cooling") and said.contains(U.fault("fridge").name), "in the night it stops: the morning's notes say what gave", said)
	check(S.fridge_temp() > 10.0 and S.climate("fridge")[1] == "bad", "it warms toward the kitchen", snappedf(S.fridge_temp(), 0.1))
	check(float(lot.x) < x0 - 2.0 and said.contains("Get the engineer in"), "the cheese in it lost days of life", [x0, lot.x])
	check(U.risk("fridge") == 0.0 and coil_item().is_empty(), "(broken, the coil is the engineer's job now)", coil_item())

	# the engineer
	G.s.cash = 1000.0
	G.s.clock = 8 * 60
	var cost: int = int(U.fault("fridge").cost)
	var r: Dictionary = U.call_engineer("fridge")
	check(r.ok and G.s.cash == 1000.0 - cost and cost == U.CALLOUT + int(round(240 * float(U.FAULTS.fridge[0].part))), "calling him out: the call-out and the part, paid now", [r, cost])
	check(U.when("fridge") == "11:00" and U.status("fridge").contains("11:00"), "he comes three hours later", U.when("fridge"))
	check(not U.call_engineer("fridge").ok, "(and is not called twice)", G.s.cash)
	Dy.spend(120)
	check(U.broken("fridge"), "two hours on it is still broken", G.s.clock)
	var notes: Array = Dy.spend(65)
	check(not U.broken("fridge") and U.coil() == 0.0 and S.fridge_temp() < 6.0 and "\n".join(notes).contains("engineer has been"),
		"at eleven he has mended it and cleaned the coil", [notes, snappedf(S.fridge_temp(), 0.1)])

	# called late, he comes first thing tomorrow
	G.s.upkeep.coil = G.s.day - 60
	U.test_roll = 0.0
	U.night()
	U.test_roll = -1.0
	G.s.clock = 18 * 60
	U.call_engineer("fridge")
	check(U.when("fridge") == "tomorrow 08:30", "called at six in the evening: tomorrow at half past eight", U.when("fridge"))
	G.nightfall()
	check(U.broken("fridge") and U.when("fridge") == "08:30", "overnight it is still broken", [U.when("fridge"), G.s.clock])
	Dy.wait_until(8 * 60 + 30)
	check(not U.broken("fridge"), "and mended in the morning", G.s.clock)

	# the mixer
	var c: Dictionary = G.calc()
	check(c.batch == 3 and c.knead == 2, "the planetary mixer: 3 kg of flour a batch, kneading twice as fast", [c.batch, c.knead])
	G.s.upkeep.mix = G.s.day - 150
	check(U.due("mixer") and U.risk("mixer") == 0.0, "two months overdue for its service, it only risks it on a night it has worked", U.risk("mixer"))
	U.used_mixer()
	check(U.risk("mixer") > 0.08, "after a batch tonight: about one in ten", U.risk("mixer"))
	U.test_roll = 0.0
	var mnotes: Array = U.night()
	U.test_roll = -1.0
	c = G.calc()
	check(U.broken("mixer") and c.batch == 1 and c.knead == 1 and "\n".join(mnotes).contains("by hand"), "it gives out: you knead by hand, a kilo at a time", [c.batch, c.knead, mnotes])

	# the 3D kitchen: the mixer, the fridge's grille, the Jobs page
	G.s.upkeep.coil = G.s.day - 45
	G.s.clock = 8 * 60
	await open_game()
	m.show_hub("home")
	await frames(10)
	var k = m.screen()
	var fw = k.world
	var lamp := [false, false]                  # the mixer's fault lamp seen lit, and seen dark
	for i in 4:
		fw.time += 0.4
		fw._sync_jobs()
		lamp[0] = lamp[0] or fw.mixer_lamp.visible
		lamp[1] = lamp[1] or not fw.mixer_lamp.visible
	check(fw.mixer_lamp != null and lamp[0] and lamp[1], "the broken mixer's red fault lamp blinks", lamp)
	var dust: StandardMaterial3D = fw.coil_dust.material_override if fw.coil_dust != null else null
	check(fw.coil_dust != null and fw.coil_dust.visible and dust.albedo_color.a > 0.8, "a month and a half on: the fridge's condenser grille is furred with dust",
		[fw.coil_dust != null and fw.coil_dust.visible, dust.albedo_color.a if dust != null else null])
	var ft: float = root.get_node("Checks").temp_of("fridge")
	check(fw.fridge_led != null and fw.fridge_led.text == "%.1f" % ft and U.fridge_warm() > 0.5, "the fridge's display reads it running warm (%.1f °C, %.1f over)" % [ft, U.fridge_warm()],
		fw.fridge_led.text if fw.fridge_led != null else null)
	check(fw.thermo_needle != null and absf(fw.thermo_needle.rotation_degrees.z - (3.0 * (ft + 30.0) - 120.0)) < 0.1, "and the thermometer's needle on the door",
		fw.thermo_needle.rotation_degrees.z if fw.thermo_needle != null else null)
	fw.goto("stores")
	await wait(1.2)
	await shot("coil")
	var gd: Vector3 = fw.job_nodes.coil.global_position - fw.cam.global_position        # look up at the grille
	fw.t_yaw = rad_to_deg(atan2(-gd.x, -gd.z))
	fw.t_pitch = rad_to_deg(atan2(gd.y, Vector2(gd.x, gd.z).length()))
	await wait(1.2)
	await shot("coil_up")
	fw.goto("stores")
	k.open_phone("jobs")
	await frames(4)
	var page := texts(k)
	check(page.contains("Mixer: BROKEN") and page.contains("Call the engineer") and page.contains("Clean the condenser coil"), "the Jobs page: the kit card, the engineer and the coil", page.substr(page.find("The kit"), 300))
	k.close_phone()
	await frames(2)
	var clock0: int = G.s.clock
	k.job("coil", {})
	await frames(2)
	fw._sync_jobs()
	check(U.coil() == 0.0 and G.s.clock >= clock0 + U.COIL_MIN and not fw.coil_dust.visible, "a tap on the grille cleans the coil (a quarter of an hour): the dust is gone", [G.s.clock - clock0, fw.coil_dust.visible])
	U.call_engineer("mixer")
	G.s.upkeep.broken.fridge = {"id": "compressor", "name": "compressor", "cost": 300.0, "day": int(G.s.day)}
	var hi := [false, false]                    # the fridge's display: HI, and its reading, by turns
	for i in 4:
		fw.time += 0.4
		fw._sync_jobs()
		hi[0] = hi[0] or fw.fridge_led.text == "HI"
		hi[1] = hi[1] or float(fw.fridge_led.text) > 8.0
	check(hi[0] and hi[1], "a fridge that has stopped cooling: its display blinks HI with the reading (%.1f °C)" % root.get_node("Checks").temp_of("fridge"), hi)
	fw.goto("stores")
	await wait(1.0)
	await shot("fridge_hi")
	G.s.upkeep.broken.erase("fridge")
	item = coil_item()
	check(item.size() == 1 and item[0].done, "ticked off the checklist", item)
	Dy.spend(U.COMES)
	check(not U.broken("mixer") and U.service() == 0.0 and G.calc().batch == 3, "the engineer mends the mixer (and services it)", G.calc().batch)

	# booking a service, then buying a new mixer instead
	var cash0: float = G.s.cash
	var r3: Dictionary = U.call_engineer("mixer")
	check(r3.ok and G.s.cash == cash0 - U.service_cost(), "a service booked", [r3, U.service_cost()])
	U.new_machine("mixer")
	check(not U.coming("mixer") and G.s.cash == cash0, "a new mixer instead: the booking cancelled, the money back", G.s.cash)

	# working for the boss: the boss's kit
	St.start()
	G.s.upkeep.coil = G.s.day - 90
	check(not U.has("fridge") and not U.has("mixer") and U.risk("fridge") == 0.0 and coil_item().is_empty(), "working for the boss, the kit is the boss's", [G.s.upg.fridge, U.has("fridge")])
