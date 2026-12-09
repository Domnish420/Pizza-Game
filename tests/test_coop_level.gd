extends "res://tests/bot.gd"
## Cooking a Delphinos Intergalactic shift together (Operation Pizza co-op): the Galaxy page's "Cook together" card
## finds a kitchen on the Wi-Fi and joins it; the host starts a shift and this kitchen starts it too, following the
## host (its clock, score and gravity; the orders on its rail mirrored here, which only the host loses); taking an
## order, a pizza for it, the lever, an order another cook took first, the host ending the shift and the host's
## headset going dark mid-shift. Then this kitchen hosts: a cook joins, Play starts the shift for both, the cook
## takes an order and serves it (it scores here), serves a spare, cannot serve an order someone else took, pulls the
## lever for everyone, and hears the end of the shift.

const Co := preload("res://scripts/coop.gd")
const P := 47210                  # (the other kitchen's port, in this test)

## another kitchen's rules, as far as the network sees them: the level and its orders, and the calls it is sent
class Boss:
	extends RefCounted
	var lv := {"id": "dock1", "t": 0.0, "secs": 240.0, "score": 0, "stars": 0, "next": 60, "g": 1.0, "gstate": "on", "gt": 0.0,
		"fire": 1.0, "done": false, "served": 0, "lost": 0, "pulled": 0, "slams": 0}
	var orders := []
	var calls := []

	func net_call(peer: int, method: String, args: Array) -> void:
		calls.append([peer, method, args])

	func net_snapshot() -> Dictionary:
		return {"lv": lv.duplicate(), "orders": orders.duplicate(true)}

	func called(method: String, arg0 = null) -> Array:
		for c in calls:
			if c[1] == method and (arg0 == null or (c[2].size() > 0 and c[2][0] == arg0)): return c
		return []

func wait_for(cond: Callable, sec: float = 8.0) -> bool:     # (generous: the kitchen behind the phone is slow to draw on a software renderer)
	var end := Time.get_ticks_msec() + int(sec * 1000.0)
	while Time.get_ticks_msec() < end:
		if cond.call(): return true
		await process_frame
	return cond.call()

func buttons(text: String) -> Array:
	return m.screen().find_children("*", "Button", true, false).filter(func(b): return b.text == text and b.is_visible_in_tree())

func labels() -> Array:
	return m.screen().find_children("*", "Label", true, false).map(func(l): return l.text)

## a ticket, to print (not the whole of it: it holds its customer, who holds it)
func brief(tk) -> Variant:
	return null if tk == null else {"id": tk.id, "net_id": tk.get("net_id"), "rec": tk.rec.id, "state": tk.state, "owner": tk.owner, "gone": tk.gone}

func net_tk(svc, id: int):
	for tk in svc.tickets:
		if int(tk.get("net_id", -1)) == id: return tk
	return null

func run() -> void:
	var Gx = load("res://scripts/galaxy.gd")
	var mine = Co.shared()            # the game's own co-op node (at /root/Coop)
	G.new_game()
	G.s.venue = 5
	G.s.tables = 48
	for r in Gx.races(): Gx.st().visited.append(r.id)
	var cash: float = G.s.cash
	await open_game()

	# ---------- the lobby: a kitchen on the Wi-Fi ----------
	m.show_hub("galaxy")
	await frames(5)
	check(labels().has("Cook together") and buttons("Host a kitchen").size() == 1 and labels().has("Looking for kitchens on this Wi-Fi…"),
		"the Galaxy page has a card for cooking together, listening for kitchens", labels().slice(0, 12))
	var ana = Co.new()
	ana.name = "Ana"
	root.add_child(ana)
	var boss := Boss.new()
	ana.target = boss
	ana.beacon_to = "127.0.0.1"                              # (its beacon, to where the page listens)
	check(ana.host("Ana", P) == OK, "another cook hosts a kitchen")
	var listed: bool = await wait_for(func(): return buttons("Join").size() == 1, 12.0)
	check(listed and labels().has("Ana's kitchen · 1 of 4 cooks"), "the page finds it on the Wi-Fi, to join", labels().filter(func(t): return t.contains("kitchen")))
	await shot("a-lobby")
	if listed: buttons("Join")[0].pressed.emit()
	var in_: bool = await wait_for(func(): return ana.count() == 2 and mine.players.size() == 2)
	await frames(3)
	check(in_ and mine.playing() and not mine.hosting() and mine.my_name == "Chef 2", "joined, as Chef 2 (a cook without a name goes by their place)", [mine.role, mine.my_name])
	check(labels().has("Ana's kitchen: Ana, Chef 2 (you)") and buttons("Leave").size() == 1, "the card says whose kitchen and who is in it", labels().filter(func(t): return t.contains("kitchen")))
	check(buttons("Play").is_empty() and labels().has("The host picks the shift"), "a cook who joined does not pick the shift")
	await shot("b-joined")

	# ---------- the host starts a shift: this kitchen follows it ----------
	ana.start_level("dock1", 2, 4242)
	var started: bool = await wait_for(func(): return G.level != null)
	await frames(5)
	var svc = m.screen()
	svc.speed = 0
	var lv = G.level
	check(started and lv.net == "player" and lv.seed_n == 4242 and lv.players == 2 and svc.has_method("net_snapshot"),
		"the host's shift starts here too: the same level, the same random numbers, for two", [lv.net if lv != null else null, lv.seed_n if lv != null else null])
	if lv == null: return
	check(lv != null and lv.gravity.mean_gap == 0.0, "this kitchen's gravity does not fail by itself: it follows the host's")
	boss.lv.t = 12.0
	boss.orders = [{"id": 7, "rec": "margherita", "by": "", "wait": 0.01}]
	var got: bool = await wait_for(func(): return net_tk(svc, 7) != null)
	var tk = net_tk(svc, 7)
	check(got and tk.id == 7 and tk.owner == "" and tk.state == "new" and tk.p.ship and tk.p.net and absf(lv.t - 12.0) < 0.5,
		"the host's order is on this rail, by the host's number, with the host's clock", [brief(tk), lv.t])
	for i in 50: svc.step(0.1)
	check(tk != null and not tk.gone and svc.tickets.has(tk), "only the host loses an order: its courier's patience does not run out here")
	check(svc.tickets.all(func(x): return x.has("net_id")), "and only the host takes orders over the comms", svc.tickets.size())
	check(lv.t > 12.0 and not lv.done, "the clock runs on between the host's updates, but only the host ends the shift", lv.t)

	# taking it, and a pizza for it
	svc.claim(tk)
	var heard: bool = await wait_for(func(): return boss.called("claim_id", 7).size() > 0)
	check(heard and tk.owner == "me" and boss.called("claim_id", 7)[0] == mine.me(), "taking an order tells the host it is this cook's", boss.calls)
	tk.made = svc.staff_make({"skill": 4}, tk.rec)
	svc.to_pass(tk, svc.staff_result(tk))
	heard = await wait_for(func(): return boss.called("serve_id", 7).size() > 0)
	var res = boss.called("serve_id", 7)[2][1] if heard else null
	check(heard and res is Dictionary and float(res.look) > 0.0 and float(res.taste) > 0.0 and res.use is Dictionary,
		"the pizza goes to the host's pass, as plain data (how it looks and tastes, what went on it)", res)
	boss.orders = []
	boss.lv.served = 1
	boss.lv.score = 40
	var gone: bool = await wait_for(func(): return net_tk(svc, 7) == null)
	check(gone and lv.score == 40 and lv.n_served == 1, "the host scores it: the order comes off this rail, and the score is the host's", [lv.score, lv.n_served])

	# an order another cook took, and one taken by two at once
	boss.orders = [{"id": 8, "rec": "pepperoni", "by": "Ana", "wait": 0.9}, {"id": 9, "rec": "margherita", "by": "", "wait": 0.9}]
	got = await wait_for(func(): return net_tk(svc, 8) != null and net_tk(svc, 9) != null)
	var t8 = net_tk(svc, 8)
	check(got and t8.owner == "Ana" and t8.state == "remote", "an order another cook took is theirs on this rail too", brief(t8))
	var t9 = net_tk(svc, 9)
	svc.bench = null
	svc.claim(t9)
	check(t9.owner == "me", "this cook takes the other one…")
	boss.orders[1].by = "Ana"
	var lost: bool = await wait_for(func(): return t9.gone)
	check(lost, "…but the host says Ana took it first: the pizza for it is a spare", brief(t9))

	# the gravity: the host's fails, and the lever here pulls the host's
	boss.lv.gstate = "down"
	got = await wait_for(func(): return lv.gravity.state == "down")
	svc.step(0.1)
	check(got and svc.lv_gstate == "down", "the host's gravity fails: it fails here too", lv.gravity.state)
	svc.pull_lever()
	heard = await wait_for(func(): return boss.called("pull_lever").size() > 0)
	check(heard, "pulling the lever here pulls the host's", boss.calls.map(func(c): return c[1]))
	boss.lv.gstate = "soft"
	boss.lv.pulled = 1
	got = await wait_for(func(): return lv.gravity.state == "soft" and lv.gravity.pulled == 1)
	check(got, "and the gravity comes back gently here too", [lv.gravity.state, lv.gravity.pulled])
	await shot("c-player-shift")

	# the host ends the shift
	boss.lv.done = true
	var ended: bool = await wait_for(func(): return G.level == null)
	await frames(5)
	var card: Array = m.modal_center.find_children("*", "Label", true, false).map(func(l): return l.text)
	check(ended and not G.s.has("level_snap") and card.any(func(t): return t.begins_with("Docking Bay 1: 40 points, 1 pizza served")),
		"the host ends the shift: the results with the shift's score, and the restaurant's day back", card)
	var again: Array = m.modal_center.find_children("*", "Button", true, false).filter(func(b): return b.text == "Play again")
	check(again.is_empty() and card.has("The host picks the next shift") and card.any(func(t): return t.contains("the brigade pulled the lever")),
		"no Play again for a cook who joined: the host picks; and the lever was the brigade's", card)
	await shot("d-player-results")
	m.close_modal()
	await frames(3)
	check(mine.playing() and labels().has("Ana's kitchen: Ana, Chef 2 (you)"), "still in Ana's kitchen for the next one")

	# the host's headset goes dark mid-shift
	boss.lv.done = false
	boss.orders = []
	ana.start_level("dock1", 2, 77)
	started = await wait_for(func(): return G.level != null)
	await frames(3)
	ana.leave()
	ended = await wait_for(func(): return G.level == null)
	await frames(3)
	check(started and ended and not mine.playing(), "the host goes: the shift ends here with the score it had, and the cook is on their own again")
	check(labels().has("Looking for kitchens on this Wi-Fi…"), "the card is back to looking for a kitchen")
	ana.queue_free()
	m.close_modal()
	await frames(3)

	# ---------- this kitchen hosts ----------
	mine.beacon_to = "127.0.0.1"
	mine.beacon_port = P + 1
	buttons("Host a kitchen")[0].pressed.emit()
	await frames(3)
	check(mine.hosting() and mine.my_name == "Chef 1" and labels().has("Your kitchen: Chef 1 (you)") and buttons("Stop hosting").size() == 1,
		"hosting a kitchen: the card says so", labels().filter(func(t): return t.contains("kitchen")))
	var sofia = Co.new()
	sofia.name = "Sofia"
	root.add_child(sofia)
	var said := []
	sofia.level_started.connect(func(id, n, sd): said.append([id, n, sd]))
	check(sofia.join("127.0.0.1", "Sofia", mine.port) == OK, "a cook joins")
	in_ = await wait_for(func(): return mine.count() == 2 and sofia.players.size() == 2)
	await frames(3)
	check(in_ and labels().has("Your kitchen: Chef 1 (you), Sofia"), "and is on the card", labels().filter(func(t): return t.contains("kitchen")))
	await shot("e-hosting")
	var play := buttons("Play")
	check(play.size() == 1, "the host picks the shift")
	if play.size() == 1: play[0].pressed.emit()
	await frames(5)
	svc = m.screen()
	svc.speed = 0
	lv = G.level
	got = await wait_for(func(): return said.size() == 1)
	check(lv != null and lv.net == "host" and lv.players == 2 and mine.target == svc, "a shift for two, run here", [lv.net if lv != null else null, lv.players if lv != null else null])
	if lv == null: return
	check(got and said[0] == ["dock1", 2, lv.seed_n], "the cook's kitchen is told to start the same shift", said)
	for i in 30: svc.step(0.1)
	got = await wait_for(func(): return sofia.state.get("orders", []).size() > 0 and String(sofia.state.lv.get("id", "")) == "dock1")
	check(got and sofia.state.orders.size() == svc.tickets.filter(func(x): return x.p.get("ship", false)).size(), "the orders on the rail go to the cook", sofia.state.get("orders"))
	var o1: Dictionary = sofia.state.orders[0] if got else {}
	var k1 = svc._tk_by_id(int(o1.get("id", -1)))
	sofia.act("claim_id", [int(o1.get("id", -1))])
	got = await wait_for(func(): return k1 != null and k1.owner == "Sofia")
	check(got and k1.state == "remote", "the cook takes one: it is Sofia's on this rail", brief(k1))
	got = await wait_for(func(): return sofia.state.orders.any(func(o): return int(o.id) == int(k1.id) and o.by == "Sofia"))
	check(got, "and on hers")
	svc.claim(k1)
	check(k1.owner == "Sofia", "the host cannot take it from her")
	var tmp: Dictionary = k1.duplicate()
	tmp.made = svc.staff_make({"skill": 4}, k1.rec)
	var plain = svc._plain(svc.staff_result(tmp))
	var before: int = lv.score
	sofia.act("serve_id", [int(k1.id), plain])
	got = await wait_for(func(): return k1.state == "pass")
	svc.step(0.1)
	check(got and lv.n_served == 1 and lv.score > before, "her pizza reaches this pass, goes up to its ship and scores", [k1.state, lv.n_served, lv.score])
	got = await wait_for(func(): return int(sofia.state.lv.served) == 1 and not sofia.state.orders.any(func(o): return int(o.id) == int(k1.id)))
	check(got, "she sees it served", sofia.state.lv)
	# a spare, for an order nobody had taken; and one that is someone else's
	var waited := 0
	while svc.tickets.filter(func(x): return x.state == "new" and x.owner == "").size() < 2 and waited < 600:
		svc.step(0.1)
		waited += 1
	var free: Array = svc.tickets.filter(func(x): return x.state == "new" and x.owner == "")
	check(free.size() >= 2, "more orders come in", free.size())
	if free.size() >= 2:
		var k2 = free[0]
		var k3 = free[1]
		sofia.act("serve_id", [int(k2.id), plain.duplicate(true)])
		got = await wait_for(func(): return k2.state == "pass")
		check(got, "a pizza she made for an order nobody had taken goes out for it", k2.state)
		svc.bench = null
		svc.claim(k3)
		sofia.act("serve_id", [int(k3.id), plain.duplicate(true)])
		sofia.act("serve_id", [int(k3.id)])
		await frames(10)
		check(k3.owner == "me" and k3.state == "make", "but not for one the host is making", [k3.owner, k3.state])
	svc.step(0.1)
	# the lever, for everyone
	lv.gravity.fail()
	svc.step(0.1)
	sofia.act("pull_lever")
	got = await wait_for(func(): return lv.gravity.pulled == 1)
	check(got and lv.gravity.state == "soft", "she pulls the lever: the gravity comes back here", [lv.gravity.state, lv.gravity.pulled])
	got = await wait_for(func(): return int(sofia.state.lv.pulled) == 1)
	check(got, "and she sees it")
	await shot("f-host-shift")
	# the end of the shift
	var n := 0
	while G.level != null and n < 4000:
		svc.step(0.5)
		n += 1
	got = await wait_for(func(): return bool(sofia.state.get("lv", {}).get("done", false)))
	check(G.level == null and got, "the clock runs out: the cook hears the shift is over, with its score", sofia.state.get("lv"))
	check(mine.target == null and mine.hosting(), "the kitchen stays open for the next shift")
	await frames(5)
	await shot("g-host-results")
	m.close_modal()
	await frames(3)
	var stop := buttons("Stop hosting")
	if stop.size() > 0: stop[0].pressed.emit()
	var told: bool = await wait_for(func(): return not sofia.playing())
	check(not mine.playing() and told, "stopping hosting closes the kitchen, and the cook is told")
	check(absf(G.s.cash - cash) < 0.01, "the restaurant's money is as it was", [cash, G.s.cash])
	sofia.queue_free()
