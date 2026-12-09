extends "res://tests/bot.gd"
## Co-op over the Wi-Fi (scripts/coop.gd): a host and a player in one process, each with its own multiplayer, over
## ENet on this machine. The player finds the host by its beacon, joins, and is on the roster; the host sends the
## kitchen's state; the player's hands act on the host's rules (only the calls allowed), as that player; a fifth
## player is turned away; the player leaving comes off the roster; the host leaving tells the player.

const P := 47110
const Co := preload("res://scripts/coop.gd")

## the host's rules, as far as the network sees them
class Rules:
	extends RefCounted
	var tickets := [{"id": 1, "owner": ""}, {"id": 2, "owner": ""}]
	var gr = load("res://scripts/gravity.gd").new(3)
	var cash := 100.0

	func claim_id(peer: int, id: int) -> void:
		for tk in tickets:
			if tk.id == id and tk.owner == "": tk.owner = "p%d" % peer

	func pull_lever(_peer: int) -> void:
		gr.pull_lever()

	func spend(_peer: int) -> void:
		cash = 0.0

	func net_snapshot() -> Dictionary:
		return {"tickets": tickets.duplicate(true), "g": gr.g, "state": gr.state}

func wait_for(cond: Callable, sec: float = 3.0) -> bool:
	var end := Time.get_ticks_msec() + int(sec * 1000.0)
	while Time.get_ticks_msec() < end:
		if cond.call(): return true
		await process_frame
	return cond.call()

func make(n: String) -> Node:
	var c = Co.new()
	c.name = n
	root.add_child(c)
	return c

func run() -> void:
	G.new_game()
	var host = make("Host")
	var rules := Rules.new()
	host.target = rules
	host.beacon_to = "127.0.0.1"
	host.beacon_port = P + 1
	check(host.host("Delphino", P) == OK and host.hosting() and host.count() == 1, "a host opens its kitchen", host.players)

	# ---------- finding it ----------
	var finder = Co.Finder.new()
	check(finder.start(P + 1) == OK, "a player listens for hosts on the Wi-Fi")
	var seen: bool = await wait_for(func():
		finder.poll()
		return finder.found.size() > 0, 3.0)
	var f: Dictionary = finder.found.values()[0] if seen else {}
	check(seen and f.name == "Delphino" and f.port == P and f.players == 1 and f.max == 4, "and hears its beacon: its name, its port, one player of four", f)
	finder.stop()

	# ---------- joining ----------
	var pl = make("Player")
	check(pl.join("127.0.0.1", "Sofia", P) == OK, "the player joins")
	var in_: bool = await wait_for(func(): return pl.count() == 2 and host.count() == 2)
	var names := []
	for id in host.players: names.append(host.players[id].name)
	check(in_ and names.has("Sofia") and names.has("Delphino") and pl.players.size() == 2, "both are on the roster, on both", names)
	var slots := []
	for id in host.players: slots.append(int(host.players[id].slot))
	slots.sort()
	check(slots == [0, 1], "each with a place in the kitchen", slots)
	var got: bool = await wait_for(func(): return pl.state.has("tickets"))
	check(got and pl.state.tickets.size() == 2, "the host sends the kitchen's state", pl.state)

	# ---------- acting ----------
	pl.act("claim_id", [2])
	var claimed: bool = await wait_for(func(): return rules.tickets[1].owner != "")
	var pid: int = pl.me()
	check(claimed and rules.tickets[1].owner == "p%d" % pid, "the player's hands claim a ticket on the host's rules, as that player", rules.tickets[1])
	var mirrored: bool = await wait_for(func(): return pl.state.tickets[1].owner != "")
	check(mirrored, "and the player sees it", pl.state.tickets[1])
	host.act("claim_id", [1])
	check(rules.tickets[0].owner == "p1", "the host's own hands act straight away", rules.tickets[0])
	pl._act.rpc_id(1, "spend", [])          # (straight past act(), as a tampered game would)
	await wait_for(func(): return false, 0.3)
	check(rules.cash == 100.0, "a call that is not one of the hands' is not taken from the network", rules.cash)
	rules.gr.mean_gap = 0.0
	rules.gr.fail()
	for i in 90: rules.gr.step(1.0 / 60.0)
	var off: bool = await wait_for(func(): return pl.state.get("state", "") == "off")
	check(off, "gravity goes: the player sees it", pl.state.get("state", ""))
	pl.act("pull_lever", [])
	var back: bool = await wait_for(func(): return rules.gr.state == "soft")
	check(back, "the player pulls the lever, and the host's gravity comes back", rules.gr.state)

	# ---------- a full kitchen ----------
	var more := []
	for i in 3:
		var x = make("Extra%d" % i)
		x.join("127.0.0.1", "Extra%d" % i, P)
		more.append(x)
	var refused := [""]
	more[2].left.connect(func(why): refused[0] = why)
	await wait_for(func(): return host.count() == 4 and refused[0] != "", 4.0)
	check(host.count() == 4 and refused[0].contains("full"), "four in the kitchen; a fifth is told it is full", [host.count(), refused[0]])
	for x in more:
		x.leave()
		x.queue_free()
	await wait_for(func(): return host.count() == 2, 4.0)

	# ---------- leaving ----------
	pl.leave()
	var gone: bool = await wait_for(func(): return host.count() == 1, 4.0)
	check(gone, "the player leaves and comes off the host's roster", host.count())
	var pl2 = make("Player2")
	pl2.join("127.0.0.1", "Tom", P)
	await wait_for(func(): return host.count() == 2)
	var why := [""]
	pl2.left.connect(func(w): why[0] = w)
	host.leave()
	var told: bool = await wait_for(func(): return why[0] != "", 4.0)
	check(told and not pl2.playing(), "the host closing tells the players", why[0])
	pl.queue_free()
	pl2.queue_free()
	host.queue_free()
	await frames(2)
