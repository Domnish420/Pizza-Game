extends "res://tests/bot.gd"
## The weather and what is on in town: each day's is fixed by the game's seed and comes in spells; the first week is
## fair and quiet; snow only in winter, heatwaves only in summer. Rain keeps people off the street and has them order
## in, a heatwave sells cold drinks, a market day fills the street. The phone shows today's and a forecast, and in the
## evening tomorrow's. In the 3D kitchen rain falls outside the hatch (and is heard), snow drifts down.

var W

## every label's text under a node
func texts(n: Node) -> String:
	var out := ""
	if n is Label: out += n.text + "\n"
	for c in n.get_children(): out += texts(c)
	return out

func days(from: int, to: int) -> Array:
	var out := []
	for d in range(from, to): out.append(W.kind(d) + "/" + String(W.event(d).get("id", "")))
	return out

## the phone at its Today app (in the 3D kitchen it opens at its home screen)
func today() -> void:
	var k = m.screen()
	if k != null and k.has_method("open_phone"): k.open_phone("home")
	await frames(4)

func run() -> void:
	W = load("res://scripts/weather.gd")
	G.new_game()
	W.test = null

	# fixed by the seed: the same days the same weather; another game, other weather
	G.s.seed = 1234
	var a := days(1, 200)
	check(a == days(1, 200), "each day's weather is fixed by the game's seed (a forecast holds)")
	G.s.seed = 4321
	check(a != days(1, 200), "another game has other weather")

	# the first week: fair, and nothing on
	var calm := true
	for sd in 20:
		G.s.seed = sd
		for d in range(1, W.CALM_DAYS + 1):
			if not W.kind(d) in ["sun", "cloud"] or not W.event(d).is_empty() or W.walk(d) != 1.0 or W.deliv(d) != 1.0: calm = false
	check(calm, "the first week is always fair and quiet (for learning the job)")

	# over a few games and years: snow only in winter, heat only in summer; spells; now and then something on
	var wrong := []
	var seen := {}
	var same := 0
	var events := 0
	var n := 0
	for sd in 6:
		G.s.seed = 100 + sd
		var prev := ""
		for d in range(W.CALM_DAYS + 1, W.CALM_DAYS + 1 + 336):
			var k: String = W.kind(d)
			seen[k] = seen.get(k, 0) + 1
			if k == "snow" and G.season(d) != 3: wrong.append([d, k])
			if k == "heat" and G.season(d) != 1: wrong.append([d, k])
			if k == prev: same += 1
			prev = k
			if not W.event(d).is_empty(): events += 1
			n += 1
	check(wrong.is_empty(), "snow only in winter, heatwaves only in summer", wrong.slice(0, 5))
	check(seen.size() == W.KINDS.size(), "every kind of weather comes up", seen)
	check(float(same) / n > 0.35, "weather comes in spells (often the same as the day before)", "%.2f" % (float(same) / n))
	check(float(events) / n > 0.06 and float(events) / n < 0.2, "something is on in town now and then", "%.2f" % (float(events) / n))

	# the forecast: the next three days, each with a line
	G.s.seed = 1234
	G.s.day = 40
	var fc: Array = W.forecast(3)
	check(fc.size() == 3 and fc[0][0] == 41 and fc[2][0] == 43 and fc[0][1] == W.line(41), "the forecast is the next three days", fc)

	# who comes: rain keeps them in and has them order in; a heatwave sells drinks; a market day fills the street
	G.s.day = 40
	G.s.app.on = true
	W.test = {"kind": "cloud"}
	var c0: int = G.covers()
	var walk0: int = G.calc().customers
	var app0: int = G.app_covers()
	var drink: Dictionary = {}
	for x in D.EXTRAS:
		if x.course == "drink":
			drink = x
			break
	var dr0: float = G.extra_rate(drink)
	W.test = {"kind": "rain"}
	var walk_r: int = G.calc().customers
	var app_r: int = G.app_covers()
	check(walk_r < walk0 and app_r > app0, "rain: fewer walk in, more order in on the app", [walk0, walk_r, app0, app_r])
	W.test = {"kind": "heat"}
	check(G.extra_rate(drink) > dr0 * 1.4, "a heatwave sells cold drinks", [dr0, G.extra_rate(drink)])
	W.test = {"kind": "cloud", "event": "market"}
	check(G.calc().customers > walk0 * 1.2, "a market day fills the street", [walk0, G.calc().customers])
	W.test = {"kind": "storm", "event": "match"}
	check(G.covers() != c0 and G.app_covers() > app0 * 2.0, "a storm on the night of the big match: the app is busy", [app0, G.app_covers()])
	G.s.app.on = false

	# the phone: today's and the forecast; in the evening, tomorrow's
	W.test = {"kind": "rain", "event": "market"}
	await open_game()
	m.show_hub("home")
	await frames(4)
	await today()
	var t := texts(m)
	check(t.contains("Today: Rain: fewer walking in") and t.contains("Market day"), "the phone says today's weather and what is on", t.substr(t.find("Today"), 120))
	check(t.contains("Forecast: "), "and the forecast for the next days")
	await shot("phone")
	G.s.phase = "evening"
	m.show_hub("home")
	await frames(4)
	await today()
	t = texts(m)
	check(t.contains("Tomorrow: Rain"), "in the evening, tomorrow's weather", t.substr(t.find("Tomorrow"), 80))
	G.s.phase = "morning"

	# the 3D kitchen: rain outside the hatch, heard; then snow
	W.test = {"kind": "rain"}
	G.new_game()
	m.show_hub("home")
	await frames(5)
	oven_on()
	m.screen()._go_open()
	await frames(5)
	m.close_modal()
	await frames(5)
	var svc = m.screen()
	svc.speed = 0
	var w = svc.fp.world
	svc.set_view("front")
	await wait(2.0)
	check(w.precip != null and w.precip.emitting and w.precip.amount > 300 and w.precip.visible, "rain falls outside the hatch", w.precip)
	check(loop_heard("rain"), "and you hear it")
	await shot("rain")
	w.precip.queue_free()
	W.test = {"kind": "snow"}
	w._weather_outside()
	await wait(1.5)
	check(w.precip != null and w.precip.lifetime > 2.0 and w.weather == "snow", "snow drifts down slowly", w.precip)
	check(not loop_heard("rain"), "and no rain is heard on a snowy day")
	await shot("snow")
	W.test = null

func loop_heard(n: String) -> bool:
	var A = m.get_node("/root/Art")
	var p = A._loops.get(n, null)
	return p != null and p.playing and p.volume_db > -30.0
