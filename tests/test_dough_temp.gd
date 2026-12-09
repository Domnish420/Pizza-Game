extends "res://tests/bot.gd"
## The dough's temperature off the mixer: a third of room + flour + water + the mixer's friction. Aimed at 23 °C; over
## 27 it races (ready and over a day early), under 19 it is slow (two nights). The water sets it: on a summer heatwave
## with a spiral mixer the cold tap is too warm and it wants iced water; a winter morning kneading by hand wants warm.

func run() -> void:
	var W = load("res://scripts/weather.gd")
	G.new_game()

	# the sum
	W.test = {"kind": "cloud", "event": ""}
	G.s.day = 40                     # (summer)
	G.s.upg.mixer = 2                # (a 30qt spiral)
	var summer: float = S.mix_temp(S.tap_c())
	check(summer > 24.0 and summer < S.MIX_HOT, "a summer day, the spiral mixer and the cold tap: a little warm but fine", snappedf(summer, 0.1))
	W.test = {"kind": "heat", "event": ""}
	var heat: float = S.mix_temp(S.tap_c())
	check(heat > S.MIX_HOT and S.mix_speed(heat) == 1, "in a heatwave the cold tap brings it off the mixer too warm: it races", snappedf(heat, 0.1))
	check(absf(S.mix_temp(S.water_for()) - S.DDT) < 0.01 and S.water_for() < 5.0, "the sum asks for water near freezing, and that brings it to 23 °C", snappedf(S.water_for(), 0.1))
	check(absf(S.mix_temp(S.ICED_C) - S.DDT) < 2.0, "iced water does it", snappedf(S.mix_temp(S.ICED_C), 0.1))
	W.test = {"kind": "cloud", "event": ""}
	G.s.day = 90                     # (winter)
	G.s.upg.mixer = 0                # (kneading by hand)
	var winter: float = S.mix_temp(S.tap_c())
	check(winter < S.MIX_COLD and S.mix_speed(winter) == -1, "a winter morning kneading by hand with the cold tap: too cold, slow", snappedf(winter, 0.1))
	check(S.water_for() > 25.0 and S.mix_speed(S.mix_temp(35.0)) == 0, "it wants warm water: hand-warm does it", [snappedf(S.water_for(), 0.1), snappedf(S.mix_temp(35.0), 0.1)])
	G.s.upg.mixer = 1
	var planetary: float = S.mix_temp(S.tap_c())
	check(planetary > winter + 2.5, "a mixer's friction warms it more than hands do", [snappedf(winter, 0.1), snappedf(planetary, 0.1)])

	# making it: a heatwave, the spiral mixer
	W.test = {"kind": "heat", "event": ""}
	G.s.day = 40
	G.s.upg.mixer = 2
	await open_game()
	m.show_hub("home")
	await frames(5)
	var style: String = G.menu_doughs(G.menu_now())[0]
	var lots := []
	for water in ["tap", "iced", "tepid"]:
		var dg = load("res://scripts/dough_game.gd").new(style)
		m.modal(dg, 1040)
		await frames(4)
		for e in dg.water_btns:
			if (water == "iced" and e[1] == S.ICED_C) or (water == "tepid" and e[1] == 25.0): e[0].emit_signal("pressed")
		await frames(2)
		if water == "tap":
			check(dg.water_c == S.tap_c() and String(dg.water_lbl.text).contains("Too warm"), "the dough card starts on the cold tap and says it will be too warm", dg.water_lbl.text)
			await shot("water_tap")
		if water == "iced":
			check(String(dg.water_lbl.text).contains("comes off at about 24"), "iced water: it says it will come off at about 24 °C", dg.water_lbl.text)
			await shot("water_iced")
		var tg: Dictionary = dg._targets()
		for k in tg: dg.added[k] = tg[k]
		dg._mix()
		dg.scores.knead = 100.0
		dg.cuts = [100.0, 100.0, 100.0]
		var n0: int = G.s.dough.size()
		dg._finish()
		await frames(3)
		if water == "iced": await shot("result_iced")
		lots.append(G.s.dough[n0] if G.s.dough.size() > n0 else {})
		m.close_modal()
		await frames(3)
	check(int(lots[0].get("speed", 0)) == 1 and float(lots[0].get("mt", 0)) > S.MIX_HOT, "made with the cold tap in a heatwave it races: ready tomorrow and over a day early", lots[0])
	check(int(lots[1].get("speed", 9)) == 0 and absf(float(lots[1].get("mt", 0)) - S.DDT) < 2.0, "made with iced water it comes off at 24 °C and proves as it should", lots[1])
	check(int(lots[2].get("speed", 0)) == 1 and int(lots[2].get("q", 100)) < int(lots[1].get("q", 0)), "tepid water in a heatwave: over 30 °C, racing, slack and sticky to ball", [lots[2].get("mt"), lots[2].get("q"), lots[1].get("q")])
	W.test = null
