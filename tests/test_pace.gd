extends "res://tests/bot.gd"
## The pace (Settings): Real cooks in real time (electric decks twice as quick) and runs an eight-hour shift on a
## clock 16 times as fast in the van (30 minutes) to 12 in the big rooms (40); Fast is twice as fast; five quick taps
## on Pace find the secret full shift, eight hours on a real clock.

var OV: GDScript
var PZ: GDScript

## the hub's Pace button (the hub is rebuilt after every tap)
func pace_btn() -> Button:
	for b in m.screen().find_children("*", "Button", true, false):
		if b.text.begins_with("Pace:"): return b
	return null

func tap() -> void:
	var b := pace_btn()
	if b != null: b.emit_signal("pressed")
	await frames(2)

## a wood oven lit two hours before opening, `secs` into service, at this pace
func wood_oven(tempo: float, secs: float) -> Object:
	var tier = null
	for x in D.UPG.oven.tiers:
		if x.type == "wood": tier = x; break
	var o = OV.new(tier)
	o.tempo = tempo
	o.start_day(120)
	for i in int(secs * 10.0): o.step(0.1, 1.0)
	return o

func pizza() -> Object:
	var p = PZ.new({"rec": D.REC["margherita"], "id": 1}, {"q": 70.0, "cost": 0.5, "g": 3.0})
	for j in 24:
		p.base.r[j] = p.base.R
		p.base.rim[j] = p.base.crust
	return p

## seconds to bake a pizza in the middle of the deck, turned a quarter every `turn` seconds
func bake_secs(tempo: float, turn: float) -> float:
	var o = wood_oven(tempo, 30.0)
	var p = pizza()
	o.load_pizza(p, 0, false, Vector2(241, 129))
	var t := 0.0
	var nxt := turn
	while t < 400.0 and p.bake_avg() < 1.0:
		o.step(0.1, 1.0)
		t += 0.1
		if t >= nxt:
			p.turn += PI / 2.0
			nxt += turn
	return snappedf(t, 0.1)

func run() -> void:
	OV = load("res://scripts/oven.gd")
	PZ = load("res://scripts/pizza.gd")
	G.new_game()
	G.s.view3d = false
	Dy.pace_override = ""
	await open_game()
	check(Dy.pace_id() == "real" and Dy.slow() == 7.5, "a new game plays at the real pace", [Dy.pace_id(), Dy.slow()])
	check(is_equal_approx(Dy.trading_secs(), 1800.0) and is_equal_approx(Dy.clock_x(), 16.0), "a day in the van lasts 30 minutes, the clock 16 times as fast",
		[Dy.trading_secs(), Dy.clock_x()])
	check(is_equal_approx(Dy.open_time(), Dy.close_time() - 480.0), "an eight-hour shift up to closing time (%s to %s)" % [D.hhmm(Dy.open_time()), D.hhmm(Dy.close_time())])
	check(Dy.bake_words(22.0, "electric").begins_with("About 85 seconds") and Dy.bake_words(10.0, "wood").begins_with("About 75 seconds")
		and Dy.bake_words(17.0, "gas").begins_with("About 2¼ minutes"),
		"the oven cards say how long a pizza takes at this pace (electric decks twice as quick)",
		[Dy.bake_words(22.0, "electric"), Dy.bake_words(10.0, "wood"), Dy.bake_words(17.0, "gas")])
	var real_customers: int = G.calc().customers
	G.s.venue = 4
	check(is_equal_approx(Dy.trading_secs(), 2400.0) and is_equal_approx(Dy.clock_x(), 12.0), "in the big restaurant 40 minutes, the clock 12 times as fast",
		[Dy.trading_secs(), Dy.clock_x()])
	G.s.venue = 0

	m.show_hub("home")
	await frames(5)
	check(pace_btn() != null and pace_btn().text == "Pace: Real", "Settings has the pace", pace_btn().text if pace_btn() else null)
	await tap()
	check(Dy.pace_id() == "fast" and Dy.slow() == 3.75 and is_equal_approx(Dy.trading_secs(), 900.0) and pace_btn().text == "Pace: Fast",
		"tapped: Fast, twice as quick (15 minutes in the van)", [Dy.pace_id(), Dy.trading_secs()])
	await shot("fast")
	Dy._taps.clear()
	await tap()
	check(Dy.pace_id() == "real", "tapped again: Real (the shift is a secret)", Dy.pace_id())
	Dy._taps.clear()
	for i in 5: await tap()
	check(G.s.get("shift_found", false) and Dy.pace_id() == "shift", "five quick taps find the full shift", Dy.pace_id())
	check(m.modal_root.visible and press_modal("OK"), "and say so")
	await frames(3)
	check(is_equal_approx(Dy.trading_secs(), 8.0 * 3600.0), "the shift is eight real hours", Dy.trading_secs())
	check(Dy.bake_words(22.0, "electric").begins_with("About 2¾ minutes"), "and the electric deck bakes at its true speed", Dy.bake_words(22.0, "electric"))
	check(G.calc().customers > real_customers * 10, "as busy a minute as the real pace: more people over the day", [G.calc().customers, real_customers])
	await shot("shift")

	# a shift's service: the clock runs in real time
	G.s.clock = int(Dy.open_time())
	oven_on()
	m.start_service()
	await frames(5)
	var svc = m.screen()
	check(is_equal_approx(svc.gm, 1.0 / 60.0), "in the shift the clock runs 1:1 (a minute a minute)", svc.gm)
	var m0: float = svc.minute()
	svc.step(60.0)
	check(is_equal_approx(svc.minute() - m0, 1.0), "a minute of play is a minute on the clock", svc.minute() - m0)
	svc.done = true
	m.show_hub("home")
	await frames(3)
	Dy._taps.clear()
	await tap()
	check(Dy.pace_id() == "real", "found, the shift is one of the paces: Real, Fast, Full shift", Dy.pace_id())

	# a real service: real cooking, real waits
	G.s.clock = int(Dy.open_time())
	oven_on()
	m.start_service()
	await frames(5)
	svc = m.screen()
	check(svc.k == 7.5 and svc.oven.tempo == 3.75, "in a real service the kitchen runs in real time (the electric deck twice as quick)", [svc.k, svc.oven.tempo])
	check(is_equal_approx(svc.gm, 16.0 / 60.0), "the clock runs 16 minutes a minute", svc.gm)
	var o = svc.oven
	var it := {"slot": 0, "at": o.pos[0], "owner": "staff", "tk": {}, "p": 0.0, "mult": 1.0, "auto": true}
	o.items.append(it)
	var secs := 0.0
	while it.p < 1.0 and secs < 600.0:
		o.step(0.5, 1.0)
		secs += 0.5
	check(secs >= 75.0 and secs <= 90.0, "the van's electric deck bakes a pizza in about a minute and a half", secs)
	o.items.erase(it)
	var p := {"max": 0.0, "pat": 0.0, "waits": []}
	svc.set_pat(p, 55)
	check(p.max > 300.0, "people in the queue wait minutes, not seconds", p.max)
	svc.done = true

	# the wood fire in real time
	var quick := bake_secs(1.0, 2.0)
	var real := bake_secs(7.5, 15.0)
	check(real >= 55.0 and real <= 100.0, "at the real pace a wood-fired pizza takes 60 to 90 seconds", [real, quick])
	var wo = wood_oven(7.5, 0.0)
	wo.logs.clear()
	wo.add_log(2.0)
	var lt := 0.0
	while wo.logs.size() > 0 and lt < 3600.0:
		wo.step(1.0, 1.0)
		lt += 1.0
	check(lt >= 7.0 * 60.0 and lt <= 15.0 * 60.0, "a log burns for minutes (%d)" % int(lt / 60.0), lt)
