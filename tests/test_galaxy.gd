extends "res://tests/bot.gd"
## Operation Pizza (scripts/galaxy.gd, scripts/stars.gd, data/galaxy.json). A week after the Flagship Trattoria
## opens the galaxy hears of your pizza; a race visits every five days, its crate of ingredients arrives the night
## before, its envoy orders the pizza it came for, and once served its trading post opens as a tab of its own. When
## all five races have been, Earth is crowded and Delphinos Intergalactic opens: shifts scored in stars, the targets
## going up with more players, assist mode gentler and able to skip a level.

var Gx
var Sr

## a night, as Game.nightfall runs it: the galaxy's part, then the next day
func night() -> Array:
	var notes: Array = Gx.night()
	G.s.day += 1
	return notes

func run() -> void:
	Gx = load("res://scripts/galaxy.gd")
	Sr = load("res://scripts/stars.gd")
	G.new_game()

	# ---------- the data ----------
	var ok := true
	for r in Gx.races():
		ok = ok and D.REC.has(r.pizza) and D.SUP.has(r.supplier) and D.SUP[r.supplier].race == r.id
		for id in r.gift: ok = ok and D.ING.has(id) and D.ING[id].cat == "alien" and D.SUP[r.supplier].only.has(id)
		for id in D.REC[r.pizza].spec: ok = ok and D.ING.has(id)
	check(ok and Gx.races().size() == 5, "five races, each with its pizza, its gifts (alien ingredients) and its trading post selling them")
	var earth := true
	for sp in D.SUPPLIERS:
		if not sp.has("race"): earth = earth and not sp.get("cats", []).has("alien")
	check(earth, "no supplier on Earth sells alien ingredients")

	# ---------- before the flagship ----------
	G.s.venue = 4
	for i in 10: night()
	check(not Gx.started() and Gx.st().since == -1 and Gx.st().today == "", "with no flagship yet, nobody comes")
	check(not Gx.supplier_open(D.SUP.bogpost) and not M.open_suppliers().any(func(sp): return sp.has("race")), "and no trading post is open")

	# ---------- the first visit ----------
	G.s.venue = 5
	var opened: int = G.s.day
	var notes := []
	var day_of := -1
	for i in 9:
		var n := night()
		notes.append_array(n)
		if Gx.st().today != "" and day_of < 0: day_of = G.s.day
	check(day_of == opened + 7 and Gx.st().today == "glorbak", "a week after the flagship opens, the Glorbak come down", [day_of - opened, Gx.st().today])
	var said := " ".join(notes)
	check(said.contains("LIGHTS OVER THE TRATTORIA") and said.contains("Swamp Royale") and said.contains("bog truffle"), "the paper says so, and the notes say what their envoy wants and what they sent ahead", said.substr(0, 160))
	check(S.have("bogtruffle") >= 600.0 and S.have("lumenmoss") >= 150.0, "their crate is in the kitchen", [S.have("bogtruffle"), S.have("lumenmoss")])
	check(not Gx.supplier_open(D.SUP.bogpost), "their trading post is not open until their envoy has eaten")
	# the day goes by without them being served: they come back
	var n2 := night()
	check(" ".join(n2).contains("left without eating") and not Gx.visited("glorbak") and Gx.st().next == G.s.day + 1, "not served, they try again the day after next", n2)
	night()
	check(Gx.st().today == "glorbak", "and come back", Gx.st().today)
	var p := {"id": 1, "n": 4}
	check(Gx.envoy_party(p) and p.race == "glorbak" and p.n == 2, "the envoy and an aide come in with the day's customers", p)
	check(not Gx.envoy_party({"n": 3}), "once a visit")
	Gx.served(p, 4.6)
	var n3 := night()
	check(Gx.visited("glorbak") and Gx.supplier_open(D.SUP.bogpost) and M.open_suppliers().any(func(sp): return sp.id == "bogpost"),
		"served, they thank you and their trading post opens on the suppliers page", n3)
	check(" ".join(n3).contains("Moss-Prime Trading Post"), "the notes say where to buy more", n3)

	# ---------- the rest, and the swarm ----------
	var guard := 0
	while not Gx.swarmed() and guard < 80:
		if Gx.st().today != "":
			var pp := {"id": 9, "n": 3}
			Gx.envoy_party(pp)
			Gx.served(pp, 4.0)
		notes = night()
		guard += 1
	check(Gx.swarmed() and Gx.st().visited == ["glorbak", "krett", "vessari", "pollin", "mek"], "every five days another race, in order, until all five have been", Gx.st().visited)
	check(" ".join(notes).contains("Delphinos Intergalactic"), "Earth is crowded with ships: the Planetary Council asks you to open in orbit", notes)
	var posts := 0
	for sp in M.open_suppliers(): posts += 1 if sp.has("race") else 0
	check(posts == 5, "five trading posts open", posts)
	check(night().is_empty() and Gx.st().today == "", "after that no more ships come down")

	# ---------- stars ----------
	var lv: Dictionary = Sr.level("dock1")
	check(Sr.targets(lv, 1) == [60, 120, 180, 240] and Sr.targets(lv, 4)[2] == 415, "the targets are for one player, and go up with four (not four times)", [Sr.targets(lv, 1), Sr.targets(lv, 4)])
	check(Sr.rate(0, lv) == 0 and Sr.rate(120, lv) == 2 and Sr.rate(500, lv) == 4 and Sr.rate(200, lv, 3) == 1, "a score earns its stars, fewer for the same score with more players", [Sr.rate(120, lv), Sr.rate(200, lv, 3)])
	var marg: Dictionary = D.REC.margherita
	check(Sr.pizza_points(marg, 5.0, 3.0) == 27 and Sr.pizza_points(marg, 1.0, 0.0) == 10 and Sr.lost_points() == -10, "a pizza scores 20 and 4 a topping, scaled by the customer's stars, plus its tip; a lost order costs 10",
		[Sr.pizza_points(marg, 5.0, 3.0), Sr.pizza_points(marg, 1.0, 0.0)])
	check(Sr.open("dock1") and not Sr.open("dock2"), "the first level is open, the second needs a star")
	check(Sr.record("dock1", 130) == 2 and Sr.best("dock1") == 2 and Sr.record("dock1", 70) == 1 and Sr.best("dock1") == 2, "your best on a level is kept")
	check(Sr.open("dock2") and not Sr.open("hyrr"), "two stars open the second level, not the third (four)", Sr.total())
	check(not Sr.skip("dock2"), "without assist mode a level cannot be skipped")
	G.s.assist = true
	check(Sr.patience_mult() == 1.5 and Sr.shift_secs(lv) == 300.0 and Sr.pizza_points(marg, 5.0, 0.0) == 30, "assist: customers wait half as long again, the shift runs longer, a pizza scores more", [Sr.shift_secs(lv), Sr.pizza_points(marg, 5.0, 0.0)])
	check(Sr.targets(lv, 1) == [60, 120, 180, 240], "and the targets stay the same")
	check(Sr.skip("dock2") and Sr.open("hyrr") and not Sr.open("aerion"), "stuck on a level, assist mode skips it and the next one opens")
	G.s.assist = false

	# ---------- the envoy in service ----------
	G.new_game()
	Gx.st().today = "glorbak"
	S.add("bogtruffle", 600.0, 3, 0.0)
	S.add("lumenmoss", 150.0, 3, 0.0)
	Dy.set_up_counter()
	check(S.rail_slot("bogtruffle") >= 0 and S.rail_slot("lumenmoss") >= 0, "a ship is down: the envoy's toppings get pans on the rail", [S.rail_slot("bogtruffle"), S.rail_slot("lumenmoss")])
	await open_game()
	m.show_hub("home")
	await frames(5)
	m.screen()._go_open()
	await frames(5)
	m.close_modal()
	await frames(5)
	var svc = m.screen()
	svc.speed = 0
	check(svc.envoy_at >= 0.0, "the envoy is due in today's service", svc.envoy_at)
	svc.t = svc.envoy_at
	var envoy = null
	for i in 30:
		svc.spawn_party()
		for q in svc.parties:
			if q.get("race", "") == "glorbak": envoy = q
		if envoy != null: break
	check(envoy != null and envoy.n == 2, "the envoy and an aide come in", envoy.n if envoy != null else null)
	var theirs := 0
	if envoy != null and envoy.tks.is_empty(): svc.order(envoy)       # (at the counter, you take their order)
	if envoy != null:
		for tk in envoy.tks: theirs += 1 if tk.rec.id.begins_with("swamp_royale") or tk.rec.get("name", "") == "Swamp Royale" else 0
	check(theirs == 2, "and order the Swamp Royale they came for", envoy.tks.map(func(tk): return tk.rec.get("name", "")) if envoy != null else [])
	var more := 0
	for i in 30:
		svc.spawn_party()
	for q in svc.parties: more += 1 if q.get("race", "") != "" else 0
	check(more == 1, "only once", more)
