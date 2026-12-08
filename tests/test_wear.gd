extends "res://tests/bot.gd"
## More of the kit wearing out. A deck oven wants the engineer once a year (an electric one's elements and thermostat,
## a gas one's safety check); overdue, a top element burns out (dark elements, pale tops), a bottom one (the stone heated
## from above only: pale bases, the heat lamp never out), the contactor sticks (it runs hot), a gas deck's thermocouple
## lets the pilot go (the oven goes cold until you light it again) or its jets choke (lazy yellow flames, a cooler oven),
## a rotating hearth's motor stops (you turn the pizzas). A dishwasher's filters every night (three nights without, the
## pump may jam: the sink); the door seals wiped weekly (a fortnight on, one may split: a warmer fridge, a frostier
## freezer). The engineer mends them all. The Jobs page, the checklist and the 3D oven show it.

var U
var Ov
var Ck

## every label's and button's text under a node, one per line
func texts(n: Node) -> String:
	var s := ""
	if n is Label or n is Button: s += String(n.text) + "\n"
	for c in n.get_children(): s += texts(c)
	return s

func pizza(id: int):
	var p = load("res://scripts/pizza.gd").new({"id": id, "rec": D.REC.margherita, "gone": true, "state": "new"}, {"q": 80.0, "g": 3.0, "cost": 0.3})
	for j in p.base.NS:
		p.base.r[j] = p.base.R
		p.base.rim[j] = p.base.crust
	p.inside_n = -1
	p.sauce = "tomato"
	p.cheese = "mozz"
	p.bake.fill(0.2)
	p.floor = 0.2
	return p

## an oven of the tier `ti` at the test pace with `fault`, on `minutes` before opening
func oven(ti: int, fault: String, minutes: float):
	var ov = Ov.new(D.UPG.oven.tiers[ti])
	ov.tempo = 1.0
	ov.fault = fault
	ov.start_day(minutes)
	return ov

## how much a fresh pizza's top and floor bake in `secs` of oven time in slot 0: [top, floor]
func bake(ov, secs: float) -> Array:
	var pz = pizza(800)
	ov.load_pizza(pz, 0, false)
	var t := 0.0
	while t < secs:
		ov.step(0.1, 1.0)
		t += 0.1
	var top := 0.0
	for v in pz.bake: top += v - 0.2
	return [top / pz.bake.size(), pz.floor - 0.2]

## the gas deck's flame meshes in 3D
func flame_meshes(fw) -> Array:
	return fw.oven_flames.find_children("*", "MeshInstance3D", true, false) + ([fw.oven_flames] if fw.oven_flames is MeshInstance3D else [])

func closing(id: String) -> Array:
	return Ck.items("close").filter(func(it): return it.id == id)

func run() -> void:
	U = load("res://scripts/upkeep.gd")
	Ov = load("res://scripts/oven.gd")
	Ck = root.get_node("Checks")
	G.new_game()

	# ---------- the oven's heat with what has gone ----------
	var good = oven(0, "", 150.0)
	var e_set: float = D.OVENS.electric.set
	check(absf(good.deck_t - e_set) < 2.0, "a healthy electric deck is at its %d °C" % e_set, snappedf(good.deck_t, 0.1))
	var b0: Array = bake(good, 12.0)
	var bot = oven(0, "bottom", 400.0)
	check(absf(bot.deck_t - (20.0 + (e_set - 20.0) * 0.7)) < 3.0, "a bottom element gone: the stone, heated from above only, stops at about 240 °C", snappedf(bot.deck_t, 0.1))
	var bb: Array = bake(bot, 12.0)
	check(bb[1] < b0[1] * 0.75 and bb[0] > b0[0] * 0.8, "its bases bake pale and slow while the tops still bake (the top elements run flat out)",
		["floor", snappedf(bb[1] / b0[1], 0.01), "top", snappedf(bb[0] / b0[0], 0.01)])
	var top = oven(0, "top", 150.0)
	var tb: Array = bake(top, 12.0)
	check(tb[0] < b0[0] * 0.55 and tb[1] > b0[1] * 0.9, "a top element gone: the tops bake pale, the bases still bake on the stone",
		["top", snappedf(tb[0] / b0[0], 0.01), "floor", snappedf(tb[1] / b0[1], 0.01)])
	var hot = oven(0, "contactor", 400.0)
	check(hot.deck_t > e_set + 80.0, "the contactor stuck closed: the elements never switch off and the stone climbs 90 °C past its setting", snappedf(hot.deck_t, 0.1))
	var hb: Array = bake(hot, 12.0)
	check(hb[0] > b0[0] * 1.3, "and everything in it bakes fast", snappedf(hb[0] / b0[0], 0.01))
	var slow0: float = Ov.fault_tau("electric", "")
	check(Ov.fault_tau("electric", "bottom") > slow0 * 1.5 and Ov.fault_tau("electric", "top") > slow0 * 1.5, "with half its elements it is slow to come up", [slow0, Ov.fault_tau("electric", "bottom")])

	# gas: the thermocouple and the jets
	var gas = oven(2, "thermocouple", 120.0)
	var g_set: float = D.OVENS.gas.set
	var hold: float = gas.pilot / gas.MIN_S
	check(hold >= 10.0 and hold <= 40.0, "a worn thermocouple: lit this morning, the pilot holds for a while (%d minutes)" % hold, hold)
	var t := 0.0
	while gas.on and t < 400.0:
		gas.step(0.1, 1.0)
		t += 0.1
	check(not gas.on and gas.went_out, "then it goes out: the safety valve shuts the gas", [gas.on, snappedf(t / gas.MIN_S, 0.1)])
	for i in 600: gas.step(0.1, 1.0)
	check(gas.deck_t < g_set - 10.0, "and the deck cools (%d °C a minute on)" % gas.deck_t, snappedf(gas.deck_t, 0.1))
	gas.relight()
	check(gas.on and not gas.went_out and gas.pilot >= 20.0 * gas.MIN_S and gas.pilot <= 40.0 * gas.MIN_S, "lit again (the knob held in), it holds 20 to 40 minutes", snappedf(gas.pilot / gas.MIN_S, 0.1))
	var jets = oven(2, "jets", 400.0)
	check(absf(jets.deck_t - (g_set - 45.0)) < 3.0, "choked jets: lazy flames, the stone stops 45 °C short", snappedf(jets.deck_t, 0.1))
	var gas_ok = oven(2, "", 400.0)
	var back := Vector2(200, 60)
	check(jets.heat(back, -PI / 2.0) < gas_ok.heat(back, -PI / 2.0) * 0.8, "and the flames at the back reach the pizzas less", [snappedf(jets.heat(back, -PI / 2.0), 0.01), snappedf(gas_ok.heat(back, -PI / 2.0), 0.01)])
	var rot = oven(5, "motor", 200.0)
	var rp = pizza(801)
	var it = rot.load_pizza(rp, 0, false)
	var turn0: float = rp.turn
	for i in 50: rot.step(0.1, 1.0)
	check(rot.spin() == 0.0 and absf(rp.turn - turn0) < 0.001, "a rotating hearth whose motor has gone stands still: you turn the pizzas", [rot.spin(), rp.turn - turn0])
	check(oven(5, "", 200.0).spin() > 0.0 and it != null, "(a working one turns them)", D.OVENS.rotary.spin)

	# ---------- the oven's service and its faults ----------
	check(U.has("oven") and not U.has("dish") and U.status("oven").contains("serviced today"), "the van's compact electric deck: the engineer's yearly service", U.status("oven"))
	G.s.upkeep.oven = G.s.day - 100
	check(not U.due("oven") and U.risk("oven") == 0.0, "100 days on (the year is 112): nothing at risk", U.risk("oven"))
	G.s.upkeep.oven = G.s.day - 140
	check(U.due("oven") and U.risk("oven") > 0.03 and U.risk("oven") < 0.06 and U.status("oven").contains("overdue"), "a month overdue: about one night in twenty-five something may go",
		[U.risk("oven"), U.status("oven")])
	check(Ov.warm_deck("electric", 300.0) > e_set - 2.0, "(this morning it still comes up to heat)", Ov.warm_deck("electric", 300.0))
	U.test_roll = U.risk("oven") * 0.6                 # (the second of what can go: a bottom element)
	var notes: Array = U.night()
	U.test_roll = -1.0
	var said := "\n".join(notes)
	check(U.oven_fault() == "bottom" and said.contains("heat lamp never goes out") and said.contains("call the engineer"), "in the night a bottom element burns out: the morning's note says what you will see", said)
	check(absf(Ov.warm_deck("electric", 300.0) - (20.0 + (e_set - 20.0) * 0.7)) < 3.0, "switched on in the morning, the deck stops short", Ov.warm_deck("electric", 300.0))
	G.s.cash = 1000.0
	G.s.clock = 9 * 60
	var cost: int = int(U.fault("oven").cost)
	var r: Dictionary = U.call_engineer("oven")
	check(r.ok and cost == U.CALLOUT + 70 and G.s.cash == 1000.0 - cost and r.text.contains("12:00"), "the engineer: the call-out and the element (%d), at noon" % cost, r)
	notes = Dy.spend(U.COMES + 5)
	check(not U.broken("oven") and U.wear("oven") == 0.0 and "\n".join(notes).contains("replaced a bottom element"), "he fits a new element and services the oven", notes)
	var cash0: float = G.s.cash
	r = U.call_engineer("oven")
	check(r.ok and G.s.cash == cash0 - U.service_cost("oven") and r.text.contains("the oven's service"), "a service booked when it is working", r)
	U.new_machine("oven")
	check(not U.coming("oven") and G.s.cash == cash0, "(a new oven instead: the booking cancelled)", G.s.cash)
	G.s.upkeep.oven = G.s.day - 300
	U.test_roll = 0.0
	U.night()
	check(U.oven_fault() == "top", "long overdue, the first to go is a top element", U.oven_fault())
	G.s.upkeep.broken.erase("oven")
	U.test_roll = U.risk("oven") * 0.99
	U.night()
	U.test_roll = -1.0
	check(U.oven_fault() == "contactor", "and long overdue the contactor can stick too", U.oven_fault())
	G.s.upkeep.broken.erase("oven")

	# a gas deck: its gas safety check
	G.s.venue = 2
	G.s.upg.oven = 2
	G.s.upkeep.oven = G.s.day - 150
	check(U.service_name("oven") == "the gas safety check" and U.status("oven").contains("gas safety check"), "a gas deck's yearly service is its gas safety check", U.status("oven"))
	U.test_roll = 0.0
	said = "\n".join(U.night())
	U.test_roll = -1.0
	check(U.oven_fault() == "thermocouple" and said.contains("pilot will not stay lit"), "overdue, its pilot's thermocouple wears", said)

	# ---------- the dishwasher ----------
	G.s.upg.dish = 2
	G.s.upkeep.dish = G.s.day - 1
	check(U.has("dish") and closing("dish").size() == 1 and not closing("dish")[0].done, "an undercounter dishwasher: its filters on the closing list every night", closing("dish"))
	U.clean_dish()
	check(closing("dish")[0].done and U.status("dish").contains("cleaned today"), "cleaned out (five minutes): ticked off", U.status("dish"))
	G.s.upkeep.dish = G.s.day - 2
	check(U.risk("dish") == 0.0, "two nights without: no harm yet", U.risk("dish"))
	G.s.upkeep.dish = G.s.day - 4
	check(U.risk("dish") > 0.05 and U.status("dish").contains("scraps"), "four nights: the scraps get through toward the pump", [U.risk("dish"), U.status("dish")])
	var turn_ok: float = G.calc().turn
	var mins_ok: float = H.clean_minutes("boh")
	U.test_roll = 0.0
	said = "\n".join(U.night())
	U.test_roll = -1.0
	var c: Dictionary = G.calc()
	check(U.broken("dish") and said.contains("wash up in the sink") and c.turn == float(D.UPG.dish.tiers[1].turn) and turn_ok == float(D.UPG.dish.tiers[2].turn),
		"it jams: you wash up in the sink and the tables turn slower", [said, turn_ok, c.turn])
	check(H.clean_minutes("boh") > mins_ok, "and the night's clean-down takes longer", [mins_ok, H.clean_minutes("boh")])
	check(closing("dish").is_empty() and U.status("dish").contains("OUT OF ACTION"), "(out of action: its filters come off the list)", U.status("dish"))
	check(not U.call_engineer("seals").ok, "(the engineer is not called for whole seals)", G.s.cash)
	G.s.clock = 9 * 60
	U.call_engineer("dish")
	Dy.spend(U.COMES + 5)
	check(not U.broken("dish") and G.calc().turn == turn_ok and not U.call_engineer("dish").ok, "the engineer clears it; working, you clean it yourself", G.calc().turn)

	# ---------- the door seals ----------
	G.s.upg.fridge = 1
	G.s.upg.freezer = 1                                  # (a chest freezer)
	G.s.upkeep.seal = G.s.day - 5
	check(U.has("seals") and closing("seals").is_empty() and U.risk("seals") == 0.0, "the door seals wiped five days ago: nothing to do", U.status("seals"))
	G.s.upkeep.seal = G.s.day - 8
	check(closing("seals").size() == 1 and U.risk("seals") == 0.0, "a week on, wiping them is on the closing list", closing("seals"))
	G.s.upkeep.seal = G.s.day - 21
	check(U.risk("seals") > 0.03 and U.status("seals").contains("may split"), "three weeks: the grime hardens and they may split", [U.risk("seals"), U.status("seals")])
	var f0: float = S.fridge_temp()
	U.test_roll = 0.0
	said = "\n".join(U.night())
	U.test_roll = -1.0
	check(U.split_seal() == "fridge" and absf(S.fridge_temp() - f0 - U.SEAL_WARM) < 0.05 and said.contains("fridge door's seal has split"), "the fridge's door seal splits: it runs %.1f °C warmer" % U.SEAL_WARM,
		[said, snappedf(S.fridge_temp() - f0, 0.01)])
	U.call_engineer("seals")
	Dy.spend(U.COMES + 5)
	check(U.split_seal() == "" and absf(S.fridge_temp() - f0) < 0.05 and U.wear("seals") == 0.0, "a new seal fitted", snappedf(S.fridge_temp() - f0, 0.01))
	G.s.upkeep.seal = G.s.day - 21
	G.s.upkeep.frost = G.s.day - 20
	var z0: float = U.frost()
	var zt0: float = Ck.temp_of("freezer")
	U.test_roll = U.risk("seals") * 0.9
	said = "\n".join(U.night())
	U.test_roll = -1.0
	G.s.upkeep.broken.seals.day = G.s.day - 10
	var rate: float = U.FROST_MM * float(U.FROST_SEASON[G.season()])
	check(U.split_seal() == "freezer" and said.contains("three times as fast"), "the freezer's lid seal splits", said)
	check(absf(U.frost() - (20.0 * rate + 10.0 * rate * (U.SEAL_FROST - 1.0))) < 0.01 and U.frost() > z0 * 1.5, "ten days on, its ice has grown three times as fast since (%.1f mm, not %.1f)" % [U.frost(), z0],
		snappedf(U.frost(), 0.01))
	check(Ck.temp_of("freezer") > zt0 + 1.5, "and it runs warmer", [snappedf(zt0, 0.1), snappedf(Ck.temp_of("freezer"), 0.1)])
	U.new_machine("freezer")
	check(U.split_seal() == "", "a new freezer comes with a new seal", U.split_seal())

	# ---------- the 3D kitchen: a gas deck whose pilot keeps going out ----------
	G.s.upkeep.seal = G.s.day - 9
	G.s.upkeep.broken.oven = {"id": "thermocouple", "name": "the pilot's thermocouple", "cost": 70, "day": G.s.day}
	G.s.clock = 9 * 60
	await open_game()
	m.show_hub("home")
	await frames(10)
	var k = m.screen()
	k.open_phone("jobs")
	await frames(4)
	var page := texts(k)
	var kit := page.substr(page.find("The kit"), 900)
	check(kit.contains("Oven: FAULTY (the pilot's thermocouple)") and kit.contains("Dishwasher: filters") and kit.contains("Door seals") and kit.contains("Wipe the door seals")
		and kit.contains("Clean the filters"), "the Jobs page: the oven, the dishwasher, the seals", kit)
	k.close_phone()
	await frames(2)
	oven_on()
	for row in Dy.prep_list(): Dy.do_prep(row.id, row.raw)
	Dy.set_up_counter()
	k._go_open()
	await frames(5)
	m.close_modal()
	await frames(5)
	var svc = m.screen()
	svc.speed = 0
	var fw = svc.fp.world
	check(svc.oven.fault == "thermocouple" and svc.oven.on and svc.oven.pilot < INF, "in service the oven knows its pilot is worn", svc.oven.pilot)
	fw._sync_jobs()
	check(fw.oven_flames != null and fw.oven_flames.visible, "the burners are lit", fw.oven_flames.visible if fw.oven_flames != null else null)
	svc.oven.pilot = 0.01
	svc.step(0.1)
	check(not svc.oven.on and svc.pilot_outs == 1 and String(m.toast_label.text).contains("gone out"), "the pilot goes out: you are told", m.toast_label.text)
	fw._sync_jobs()
	check(not fw.oven_flames.visible, "and the flames are gone", fw.oven_flames.visible)
	var knob: StaticBody3D = null
	for n in fw.find_children("*", "StaticBody3D", true, false):
		if n.has_meta("act") and n.get_meta("act").kind == "pilot": knob = n
	check(knob != null and knob.get_parent().name == "pilot", "the pilot's knob under the landing is a thing you press", knob)
	# crouched in front of the gas panel under the landing: the knobs, the igniter, the flame window (dark now)
	var low := Camera3D.new()
	fw.add_child(low)
	low.fov = 50.0
	low.position = knob.global_position + Vector3(-0.75, 0.2, 0.05)
	low.look_at(knob.global_position + Vector3(0, 0.05, 0.12))
	low.current = true
	await wait(0.6)
	await shot("pilot_out")
	if knob != null: fw._tap(knob.get_meta("act"))
	await frames(2)
	fw._sync_jobs()
	check(svc.oven.on and fw.oven_flames.visible and String(m.toast_label.text).contains("pilot holds"), "you hold the knob in and light it: the flames are back", m.toast_label.text)
	await wait(0.6)
	await shot("pilot_lit")
	low.current = false
	fw.cam.current = true
	low.queue_free()
	fw.goto("oven")
	await wait(1.0)
	svc.oven.pilot = 0.01
	svc.step(0.1)
	await frames(2)
	var pal := texts(svc.palette)
	check(pal.contains("Light the pilot again"), "on the flat screen the oven's card offers to light it again too (the knob is down under the landing)", pal)
	await shot("pilot_card")
	svc.relight()
	await frames(2)
	check(texts(svc.palette).contains("Pilot lit") and svc.pilot_outs == 2, "(and it does)", texts(svc.palette))
	svc.oven.fault = "jets"
	fw._sync_jobs()
	var mats := flame_meshes(fw).map(func(mi): return mi.material_override)
	check(mats.size() > 0 and mats.all(func(x): return x != null and x.albedo_color.r > 0.9 and x.albedo_color.b < 0.4), "choked jets burn lazy and yellow", mats.size())
	await wait(1.0)
	await shot("flames_yellow")
	svc.oven.fault = ""
	fw._sync_jobs()
	check(mats.size() > 0 and flame_meshes(fw).all(func(x): return x.material_override == null), "(clean jets burn blue)", null)
