extends "res://tests/bot.gd"
## Deliveries cool on the road (Newton's law): out of the oven at about 85 °C, a pizza in a closed hot bag holds its
## heat for the whole drive; a box alone on the seat is lukewarm (under 55 °C) after a long drive and cold (under 45)
## after a longer one, quicker out in the cold. The weather sets the air outside and how slow the roads are. The review
## says how it arrived, and the taste goes down with it; drinks and cold food do not mind.

var SV

## a delivery of one pizza that tasted `taste`, `trip` minutes away, in a bag or not
func party(trip: float, bag: bool, hot: bool = true) -> Dictionary:
	return {"type": "deliv", "n": 1, "trip": trip, "bag": bag, "waits": [], "pat": 1.0, "max": 1.0, "nobox": false, "drinks": [], "xitems": [],
		"items": [{"taste": 80.0, "look": 80.0, "grade": 2.0, "price": 10.0, "notes": [], "logged": true, "hot": hot}]}

func run() -> void:
	SV = load("res://scripts/service.gd")
	var W = load("res://scripts/weather.gd")
	G.new_game()

	# the physics
	check(absf(SV.arrive_temp(0.0, true) - 85.0) < 0.01 and absf(SV.arrive_temp(0.0, false) - 85.0) < 0.01, "straight out of the oven: 85 °C", SV.arrive_temp(0.0, false))
	var bag20: float = SV.arrive_temp(20.0, true, 18.0)
	var box20: float = SV.arrive_temp(20.0, false, 18.0)
	check(bag20 > 60.0 and box20 < 50.0 and box20 > 40.0, "twenty minutes away: hot in a bag, lukewarm in a bare box", [snappedf(bag20, 0.1), snappedf(box20, 0.1)])
	check(SV.arrive_temp(8.0, false, 18.0) > 60.0, "round the corner, a box alone is fine", snappedf(SV.arrive_temp(8.0, false, 18.0), 0.1))
	check(SV.arrive_temp(30.0, false, 18.0) < 45.0, "half an hour in a bare box: cold", snappedf(SV.arrive_temp(30.0, false, 18.0), 0.1))
	check(SV.arrive_temp(20.0, false, 0.0) < box20 - 8.0 and SV.arrive_temp(20.0, true, 0.0) < bag20, "out in the frost both lose more, the box most", [snappedf(SV.arrive_temp(20.0, false, 0.0), 0.1), snappedf(SV.arrive_temp(20.0, true, 0.0), 0.1)])
	var mono := true
	for m in range(1, 60): mono = mono and SV.arrive_temp(float(m), false) < SV.arrive_temp(float(m - 1), false)
	check(mono and SV.arrive_temp(600.0, true, 18.0) < 18.5, "it only ever cools, toward the air", SV.arrive_temp(600.0, true, 18.0))

	# the weather outside
	W.test = {"kind": "heat", "event": ""}
	var hot_air: float = W.air(40)
	W.test = {"kind": "snow", "event": ""}
	var snow_air: float = W.air(90)
	var snow_road: float = W.road(90)
	W.test = {"kind": "cloud", "event": ""}
	check(hot_air > 28.0 and snow_air < 2.0 and snow_road > 1.3 and W.road(40) == 1.0, "a summer heatwave's air is over 28 °C, winter snow's under 2 °C, and snow slows the roads", [hot_air, snow_air, snow_road])
	W.test = null

	# the review
	G.s.upg.oven = 0
	oven_on()
	await open_game()
	m.show_hub("home")
	await frames(5)
	m.screen()._go_open()
	await frames(5)
	m.close_modal()
	await frames(5)
	var svc = m.screen()
	svc.speed = 0
	var near = svc._verdict(party(6.0, false), false)
	var far = svc._verdict(party(32.0, false), false)
	var bagged = svc._verdict(party(32.0, true), false)
	var luke = svc._verdict(party(15.0, false), false)
	var base: float = svc._verdict(party(40.0, false, false), false).taste      # (what it tastes of, hot)
	check(not near.notes.any(func(n): return String(n).begins_with("Arrived")) and near.taste >= base - 0.01, "six minutes away in a box: no complaint", [near.notes, near.taste])
	check(far.notes.any(func(n): return String(n).begins_with("Arrived cold")) and far.taste < near.taste - 12.0, "half an hour in a box: arrived cold, and it tastes of it", [far.notes, far.taste])
	check(not bagged.notes.any(func(n): return String(n).begins_with("Arrived")) and bagged.taste >= base - 0.01, "the same drive in a hot bag: fine", [bagged.notes, bagged.taste])
	check(luke.notes.any(func(n): return String(n).begins_with("Arrived lukewarm")) and luke.taste < near.taste and luke.taste > far.taste, "a quarter of an hour in a box: lukewarm, a little off", [luke.notes, luke.taste])
	var cold_food = svc._verdict(party(40.0, false, false), false)
	check(not cold_food.notes.any(func(n): return String(n).begins_with("Arrived")) and cold_food.taste >= base - 0.01, "drinks and cold food do not mind the ride", [cold_food.notes, cold_food.taste])
	check(near.has("arrived") and absf(float(far.arrived) - SV.arrive_temp(32.0, false, W.air())) < 0.01, "(what it arrived at is kept with the verdict)", far.get("arrived"))

	# a real delivery gets a drive and a bag
	var p := {}
	svc.c.delivery = maxi(1, int(svc.c.total))          # (say everyone orders in today)
	for i in 200:
		svc.spawn_party()
		var ds: Array = svc.parties.filter(func(q): return q.type == "deliv" and not q.get("app", false))
		if ds.size() > 0:
			p = ds[0]
			break
	if p.is_empty():
		note("(no delivery came in two hundred tries: this van has no delivery)")
	else:
		check(float(p.get("trip", 0.0)) >= 6.0 and float(p.trip) <= 24.0 * W.road() + 0.01, "a delivery is 6-24 minutes away", p.get("trip"))
