extends "res://tests/bot.gd"
## A Delphinos Intergalactic shift as a level (scripts/level.gd): a fixed length on the wall clock, the level's own
## menu, a score that pizzas served add to and lost orders take from (never below nothing), the station's gravity
## failing as often as the level says, and the stars recorded at the end against your best.

func run() -> void:
	var Lv = load("res://scripts/level.gd")
	G.new_game()
	var lv = Lv.new("dock2", 1, 5)
	check(lv.valid() and lv.secs == 240.0 and lv.clock_text() == "4:00", "Docking Bay 2: a four-minute shift", [lv.secs, lv.clock_text()])
	var names: Array = lv.recipes().map(func(r): return r.name)
	check(names == ["Margherita", "Eruption", "Swamp Royale"], "on its own menu", names)
	check(lv.gravity.mean_gap == 120.0 and lv.gravity.slam_after == 12.0, "its gravity fails about every two minutes, the backup catching it in twelve seconds")
	check(lv.served(D.REC.margherita, 5.0, 3.0) == 27 and lv.score == 27 and lv.n_served == 1, "a Margherita served, five stars and a tip of 3: 27 points", lv.score)
	check(lv.lost() == -10 and lv.score == 17, "an order lost: ten off", lv.score)
	lv.lost()
	lv.lost()
	check(lv.score == 0 and lv.n_lost == 3, "never below nothing", lv.score)
	for i in 5: lv.served(D.REC.swamp_royale, 4.5, 2.0)
	check(lv.score == 5 * (int(round(28.0 * 0.9)) + 2) and lv.stars_now() == 1 and lv.next_target() == 140, "five Swamp Royales: a star, 140 for the next", [lv.score, lv.stars_now(), lv.next_target()])
	var fails := 0
	var was := "on"
	var dt := 1.0 / 30.0
	while not lv.done:
		lv.step(dt)
		if lv.gravity.state == "down" and was != "down": fails += 1
		was = lv.gravity.state
	check(lv.done and lv.t >= 240.0 and lv.clock_text() == "0:00", "the clock runs out and the shift ends", lv.t)
	check(fails >= 1, "the gravity failed during it", fails)
	check(lv.stars == 1 and load("res://scripts/stars.gd").best("dock2") == 1, "its star is recorded as your best on the level")
	check(lv.served(D.REC.margherita, 5.0, 0.0) == 0 and lv.score == 135, "after the end nothing more counts", lv.score)
	check(lv.summary().contains("Docking Bay 2: 135 points, 6 pizzas served, 3 orders lost. 1 star.") and lv.summary().contains("140 points for the next star."), "the results card", lv.summary())
	var two = Lv.new("dock2", 2, 5)
	for i in 5: two.served(D.REC.swamp_royale, 4.5, 2.0)
	check(two.stars_now() == 1 and two.next_target() == 210, "with two players the same score is still one star, the next at 210", [two.stars_now(), two.next_target()])
	G.s.assist = true
	var easy = Lv.new("dock2", 1, 5)
	check(easy.secs == 300.0 and easy.patience_mult() == 1.5 and easy.served(D.REC.margherita, 5.0, 0.0) == 30, "assist: five minutes, patient customers, more for each pizza", [easy.secs, easy.patience_mult()])
	G.s.assist = false
	var snap: Dictionary = lv.net_snapshot()
	check(snap.score == 135 and snap.done and snap.has("g") and snap.has("gstate"), "what the host sends the other players", snap)
