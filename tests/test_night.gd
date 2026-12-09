extends "res://tests/bot.gd"
## The wood oven overnight: its masonry keeps the heat. At close the chamber's heat is written down; left open, the
## mouth and flue cool it to barely warm by morning, while the iron door shut on the embers keeps it at 200-300 °C.
## Lit warm the next morning, it is hot in about an hour instead of an hour and a half. Shutting it is on the closing
## checklist (a tap on the oven, or the Jobs page); a fornaio or pizzaiolo on the staff does it at close. In 3D the
## embers glow on the open hearth after close, and the dial over the mouth reads what is left.

var Ov
const MID := Vector2(220, 110)

func wood():
	var ov = Ov.new(D.UPG.oven.tiers[3])
	ov.tempo = 1.0
	return ov

func run() -> void:
	Ov = load("res://scripts/oven.gd")
	G.new_game()

	# a night's cooling (Newton's): closed at 23:00 at 460 °C, read at seven the next morning
	var close := 23.0 * 60.0
	var seven := 24.0 * 60.0 + 7.0 * 60.0
	var shut: float = Ov.residual({"at": close, "t": 460.0, "shut": close + 15.0}, seven)
	var open: float = Ov.residual({"at": close, "t": 460.0, "shut": -1.0}, seven)
	check(shut > 220.0 and shut < 300.0, "its door shut at close, the oven is still at 220-300 °C at seven the next morning", snappedf(shut, 1.0))
	check(open > 40.0 and open < 110.0, "left open all night, it is barely warm", snappedf(open, 1.0))
	var late: float = Ov.residual({"at": close, "t": 460.0, "shut": close + 180.0}, seven)
	check(late < shut - 30.0 and late > open + 30.0, "shut three hours late, it is in between", [snappedf(open, 1.0), snappedf(late, 1.0), snappedf(shut, 1.0)])
	var two: float = Ov.residual({"at": close, "t": 460.0, "shut": close + 15.0}, seven + 1440.0)
	check(two < shut - 80.0 and two > 60.0, "a day shut on top of that, cooler still but warm", snappedf(two, 1.0))
	check(Ov.residual({}, seven) == Ov.ROOM, "no fire the night before: the room's heat", Ov.residual({}, seven))
	check(absf(Ov.residual({"at": close, "t": 460.0, "shut": -1.0}, close) - 460.0) < 0.01, "(at close, what it held)", Ov.residual({"at": close, "t": 460.0, "shut": -1.0}, close))

	# what a working oven holds at close
	var ov = wood()
	ov.start_day(120.0)
	for i in 600: ov.step(0.1, 1.0)
	check(ov.held() > 380.0 and ov.held() < 480.0, "at close a working oven's dome and floor hold some 400-450 °C", snappedf(ov.held(), 1.0))

	# lit warm, it comes up sooner
	var cold = wood()
	cold.start_day(60.0)
	var warm = wood()
	warm.start_day(60.0, 2.0, 250.0)
	check(warm.dome > cold.dome + 40.0 and warm.deck_at(MID) > cold.deck_at(MID) + 50.0, "lit on last night's 250 °C, an hour later its dome and floor are well ahead of a cold one's",
		[snappedf(cold.dome, 1.0), snappedf(warm.dome, 1.0), snappedf(cold.deck_at(MID), 1.0), snappedf(warm.deck_at(MID), 1.0)])
	var r_cold: float = Ov.ready_minutes(Ov.ROOM)
	var r_warm: float = Ov.ready_minutes(250.0)
	check(r_cold > 90.0 and r_cold < 110.0 and r_warm > 55.0 and r_warm < 75.0, "hot enough for pizza (430 °C) about 100 minutes after lighting it cold, about an hour lit at 250 °C", [snappedf(r_cold, 1.0), snappedf(r_warm, 1.0)])
	check(absf(Ov.warm_dome(r_warm, 0.0, 250.0) - Ov.READY) < 1.0 and Ov.ready_minutes(Ov.ROOM, 1.5) > r_cold + 25.0, "(the same reckoning as the dome's; over a deep ash bed, slower)", [Ov.warm_dome(r_warm, 0.0, 250.0), Ov.ready_minutes(Ov.ROOM, 1.5)])
	var unlit = wood()
	unlit.start_day(-1.0, 2.0, 200.0)
	check(unlit.dome == 200.0 and unlit.deck_at(MID) == 200.0 and unlit.flame() == 0.0 and not unlit.lit, "not lit, it opens with only last night's heat in it and no fire", [unlit.dome, unlit.deck_at(MID), unlit.lit])

	# a day: lit in the morning, service, close
	G.s.upg.oven = 3
	S.add("wood", 60, 2, 0.9)
	oven_on()
	await open_game()
	m.show_hub("home")
	await frames(10)
	var k = m.screen()
	for row in Dy.prep_list(): Dy.do_prep(row.id, row.raw)
	Dy.set_up_counter()
	k._go_open()
	await frames(5)
	m.close_modal()
	await frames(5)
	var svc = m.screen()
	svc.speed = 0
	svc.finish(false)
	await frames(10)
	m.close_modal()
	var night: Dictionary = G.s.get("oven_night", {})
	check(int(night.get("day", -1)) == G.s.day and float(night.get("t", 0.0)) > 350.0 and float(night.get("shut", 0.0)) < 0.0, "at close the oven's heat is written down, its door still open", night)
	k = m.screen()
	var fw = k.world
	await frames(5)
	check(not fw.oven_door.visible and fw.embers != null and fw.embers.visible and not fw.flames.any(func(f): return f.node.visible), "after close the door is off and the embers glow on the hearth, no flames", [fw.oven_door.visible, fw.embers.visible if fw.embers != null else null])
	var item = root.get_node("Checks").items("close").filter(func(it): return it.id == "oven_door")
	check(item.size() == 1 and not item[0].done, "shutting the oven door is on the closing checklist", item)
	fw._sync_jobs()
	var left: float = Ov.left_at()
	check(fw.oven_needle != null and absf(fw.oven_needle.rotation_degrees.x - (-135.0 + 270.0 * clampf(left, 0.0, 500.0) / 500.0)) < 0.5 and left > 300.0, "the dial over the mouth reads its heat as it cools", [snappedf(left, 1.0), fw.oven_needle.rotation_degrees.x if fw.oven_needle != null else null])
	fw.goto("oven")
	await wait(1.2)
	await shot("embers")
	var open_t: float = Ov.by_morning()
	var shut_t: float = Ov.by_morning(true)
	check(shut_t > open_t + 100.0 and shut_t > 180.0, "shut now it will be well over 100 °C warmer in the morning than left open", [snappedf(open_t, 1.0), snappedf(shut_t, 1.0)])
	var clock0: float = G.s.clock
	k._oven_job()
	await frames(5)
	check(Ov.shut_tonight() and G.s.clock >= clock0 + 2.0 and fw.oven_door.visible and not fw.embers.visible, "a tap on the oven shuts its iron door on the embers (two minutes)", [Ov.shut_tonight(), G.s.clock - clock0, fw.oven_door.visible])
	item = root.get_node("Checks").items("close").filter(func(it): return it.id == "oven_door")
	check(item.size() == 1 and item[0].done, "ticked off", item)
	await wait(0.5)
	await shot("shut")

	# the next morning: still warm, and it is lit warm
	var day0: int = G.s.day
	k._do_sleep()
	await frames(5)
	m.close_modal()
	await frames(5)
	check(G.s.day == day0 + 1 and G.s.phase == "morning", "the next morning", [G.s.day, G.s.phase])
	var t7: float = Ov.left_at()
	check(t7 > 180.0 and t7 < 320.0, "at seven the shut oven is still at %d °C" % roundi(t7), snappedf(t7, 1.0))
	k = m.screen()
	fw = k.world
	await frames(5)
	fw._sync_jobs()
	check(fw.oven_door.visible and absf(fw.oven_needle.rotation_degrees.x - (-135.0 + 270.0 * t7 / 500.0)) < 1.0, "its door still shut, the dial reads last night's heat", fw.oven_needle.rotation_degrees.x)
	item = root.get_node("Checks").items("open").filter(func(it): return it.id == "oven")
	check(item.size() == 1 and String(item[0].text).contains("an hour and a half"), "the checklist: light it an hour and a half before opening", item)
	G.s.oven_ash = 0.0
	k._oven_job()
	await frames(2)
	var L: Dictionary = G.s.get("oven_lit", {})
	check(int(L.get("day", -1)) == G.s.day and absf(Ov.lit_from(L) - t7) < 2.0, "a tap lights it on its warm hearth", [L, snappedf(Ov.lit_from(L), 1.0)])
	Dy.spend(60)
	var dm: float = Ov.morning_dome()
	check(dm > Ov.warm_dome(70.0) + 30.0 and dm > Ov.READY - 25.0, "an hour on it is nearly hot, well ahead of a cold oven lit as long ago", [snappedf(dm, 1.0), snappedf(Ov.warm_dome(70.0), 1.0)])
	for row in Dy.prep_list(): Dy.do_prep(row.id, row.raw)
	Dy.set_up_counter()
	G.s.oven_lit.at = Dy.open_time() - 45.0             # (say it was lit only three quarters of an hour before opening)
	var t_lit: float = Ov.lit_from(G.s.oven_lit)
	k._go_open()
	await frames(5)
	m.close_modal()
	await frames(5)
	svc = m.screen()
	svc.speed = 0
	var want: float = Ov.warm_dome(float(G.s.clock) - float(G.s.oven_lit.at), svc.oven.ash, t_lit)
	var cold_d: float = Ov.warm_dome(float(G.s.clock) - float(G.s.oven_lit.at), svc.oven.ash)
	check(t_lit > 150.0 and absf(svc.oven.dome - want) < 8.0 and svc.oven.dome > cold_d + 50.0, "lit three quarters of an hour before opening on the warm hearth, it opens far hotter than a cold one would",
		[snappedf(t_lit, 1.0), snappedf(svc.oven.dome, 1.0), snappedf(want, 1.0), snappedf(cold_d, 1.0)])
	svc.finish(false)
	await frames(10)
	m.close_modal()

	# left open: barely warm in the morning, and its door is still off
	k = m.screen()
	k._do_sleep()
	await frames(5)
	m.close_modal()
	await frames(5)
	var t_open: float = Ov.left_at()
	check(t_open < 120.0 and t_open > Ov.ROOM, "left open all night it is barely warm at seven", snappedf(t_open, 1.0))
	k = m.screen()
	fw = k.world
	await frames(5)
	check(not fw.oven_door.visible, "and its door is still off", fw.oven_door.visible)
	check(fw.fire_oven.power() == 0.0, "no fire in it to hear", fw.fire_oven.power())
	item = root.get_node("Checks").items("open").filter(func(it): return it.id == "oven")
	check(item.size() == 1 and String(item[0].text).contains("two hours"), "the checklist: two hours before opening", item)

	# a fornaio shuts it at close
	G.s.staff.append({"role": "fornaio", "name": "Enzo", "skill": 2, "wage": 12})
	G.s.oven_night = {"day": G.s.day, "at": float(G.s.day) * 1440.0 + Dy.close_time(), "t": 450.0, "shut": -1.0}
	G.s.phase = "evening"
	var notes: Array = Dy.start_evening()
	check(Ov.shut_tonight() and notes.any(func(n): return String(n).contains("shut the oven door")), "a fornaio on the staff shuts the door on the embers at close", notes)
