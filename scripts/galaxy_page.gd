class_name GalaxyPage
extends VBoxContainer
## The hub's Intergalactic page (Operation Pizza): the station's shifts as levels, the stars you have on each, Assist
## mode, and Play. Before the station opens it says how far the galaxy has got (`Galaxy.swarmed`). The rules are in
## `Stars` and `Level`; `Game.play_level` starts one. Cooking together (`Coop`) starts here too: host a kitchen on the
## Wi-Fi or join one, and the host picks the shift for everyone.

## kitchens on the Wi-Fi, heard while a Galaxy page is open (it lasts across the hub redrawing the page)
static var finder: Coop.Finder
static var live := 0
const FOUND_FOR := 3500            # (msec: a host not heard from for this long has gone)

var hub: Hub
var heard := ""                    # (the kitchens on the list as drawn: redrawn when it changes)

func _init(h: Hub) -> void:
	hub = h
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 10)

func _ready() -> void:
	var all := Stars.levels()
	add_child(Kit.label("Delphinos Intergalactic", 26))
	if not Galaxy.swarmed():
		var cd = Kit.card("Not open yet")
		var seen: int = Galaxy.st().visited.size()
		cd[1].add_child(Kit.label("%d of %d races have visited. Once they all have, Earth is swarmed with ships, and you open a second kitchen up in orbit to feed them: shifts against the clock, in a kitchen whose gravity fails." % [seen, Galaxy.races().size()], 18, Kit.MUTED, true))
		add_child(cd[0])
		return
	var top := Kit.hbox(10)
	var got := Kit.label("%d of %d stars" % [Stars.total(), all.size() * 4], 20, Kit.CHEESE)
	got.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(got)
	top.add_child(Kit.button("Assist: %s" % ("on" if Stars.assist() else "off"), _toggle_assist, "primary" if Stars.assist() else "ghost", 18))
	add_child(top)
	add_child(Kit.label("The station's gravity fails in service: pull the lever on the wall to bring it back gently, before the backup slams it back on and everything floating comes down hard."
		+ (" Assist is on: customers wait longer, shifts run longer and pizzas score more; a level you are stuck on can be skipped." if Stars.assist() else ""), 16, Kit.MUTED, true))
	add_child(_lobby())
	var g := Kit.grid(2)
	add_child(g)
	for lv in all: g.add_child(_card(lv))

func _enter_tree() -> void:
	live += 1

func _exit_tree() -> void:
	live -= 1
	var co := Coop.active()
	if co != null:
		for sig in [co.roster_changed, co.joined]:
			if sig.is_connected(_redraw): sig.disconnect(_redraw)
		if co.left.is_connected(_left): co.left.disconnect(_left)
	GalaxyPage._quiet.call_deferred()

## (no Galaxy page open any more: stop listening for kitchens)
static func _quiet() -> void:
	if live <= 0 and finder != null:
		finder.stop()
		finder = null

func _process(_dt: float) -> void:
	if finder == null: return
	finder.poll()
	if _hosts_key() != heard: _redraw()

func _redraw() -> void:
	if is_inside_tree(): hub.render.call_deferred()

func _left(reason: String) -> void:
	Kit.main.toast(reason, true)
	_redraw()

## the kitchens heard on the Wi-Fi recently: [[address, {name, port, players, max}]]
static func hosts() -> Array:
	var out := []
	if finder == null: return out
	var now := Time.get_ticks_msec()
	for ip in finder.found:
		var h: Dictionary = finder.found[ip]
		if now - int(h.seen) <= FOUND_FOR and int(h.v) == Coop.VERSION: out.append([ip, h])
	return out

func _hosts_key() -> String:
	return ",".join(hosts().map(func(e): return "%s:%d/%d" % [e[0], int(e[1].players), int(e[1].port)]))

# ---------- cooking together ----------

## the co-op card: host or join a kitchen on the Wi-Fi; once in one, who is cooking and who picks the shift
func _lobby() -> Control:
	var cd = Kit.card("Cook together")
	var box: VBoxContainer = cd[1]
	var co := Coop.active()
	if co != null:
		if finder != null:                                   # (in a kitchen now: no need to look for one)
			finder.stop()
			finder = null
		co.roster_changed.connect(_redraw)
		co.joined.connect(_redraw)
		co.left.connect(_left)
		if co.hosting() or not co.players.is_empty():
			var cooks := []
			var ids: Array = co.players.keys()
			ids.sort_custom(func(a, b): return int(co.players[a].slot) < int(co.players[b].slot))
			for id in ids: cooks.append(String(co.players[id].name) + (" (you)" if int(id) == co.me() else ""))
			var whose := "Your kitchen" if co.hosting() else "%s's kitchen" % co.name_of(1)
			box.add_child(Kit.label("%s: %s" % [whose, ", ".join(cooks)], 18, Kit.INK, true))
		else: box.add_child(Kit.label("Joining the kitchen…", 18, Kit.MUTED))
		box.add_child(Kit.label(("Pick a shift and everyone plays it with you: each cook at their own bench and oven, one order rail, one clock, one score and one lever between you. Others can still join."
			if co.hosting() else "The host picks the shift. Each cook works their own bench and oven; the order rail, the clock, the score and the lever are shared: take an order and it is yours on everyone's rail."), 15, Kit.MUTED, true))
		box.add_child(Kit.button("Stop hosting" if co.hosting() else "Leave", _leave, "ghost", 17))
		return cd[0]
	box.add_child(Kit.label("Up to four cooks on the same Wi-Fi, each in their own headset or on their own phone. One hosts; the others join their kitchen.", 15, Kit.MUTED, true))
	if finder == null:
		finder = Coop.Finder.new()
		if finder.start() != OK: box.add_child(Kit.label("(Not listening for kitchens on this Wi-Fi: is another copy of the game open?)", 14, Kit.MUTED, true))
	var found := hosts()
	heard = _hosts_key()
	for e in found:
		var h: Dictionary = e[1]
		var row := Kit.hbox(8)
		var l := Kit.label("%s's kitchen · %d of %d cooks" % [h.name, int(h.players), int(h.max)], 17)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		if int(h.players) < int(h.max): row.add_child(Kit.button("Join", _join.bind(String(e[0]), int(h.port)), "primary", 17))
		else: row.add_child(hub._tag("Full"))
		box.add_child(row)
	if found.is_empty(): box.add_child(Kit.label("Looking for kitchens on this Wi-Fi…", 15, Kit.MUTED))
	box.add_child(Kit.button("Host a kitchen", _host, "ghost", 17))
	return cd[0]

func _host() -> void:
	var err := Coop.shared().host()
	if err != OK: Kit.main.toast("Could not open a kitchen on this Wi-Fi (error %d)" % err, true)
	_redraw()

func _join(address: String, at_port: int) -> void:
	var err := Coop.shared().join(address, "Chef", at_port)
	if err != OK: Kit.main.toast("Could not reach that kitchen (error %d)" % err, true)
	_redraw()

func _leave() -> void:
	var co := Coop.active()
	if co != null: co.leave()
	_redraw()

func _card(lv: Dictionary) -> Control:
	var cd = Kit.card(lv.name)
	var box: VBoxContainer = cd[1]
	box.add_child(Kit.label("%s · %d:%02d shift" % [String(lv.world).capitalize() if String(lv.world).begins_with("the") else lv.world, int(Stars.shift_secs(lv)) / 60, int(Stars.shift_secs(lv)) % 60], 16, Kit.MUTED))
	var menu := []
	for id in lv.menu:
		if Data.REC.has(id): menu.append(Data.REC[id].name)
	box.add_child(Kit.label(", ".join(menu), 16, Kit.INK, true))
	var gv: Dictionary = lv.get("gravity", {})
	var gap := float(gv.get("gap", 0.0))
	box.add_child(Kit.label("Gravity holds" if gap <= 0.0 else "Gravity fails about every %s; the backup slams it on after %d s" % [_mins(gap), int(gv.get("slam", 10))], 15, Kit.MUTED, true))
	var row := Kit.hbox(10)
	var stars := StarRow.new()
	stars.n = Stars.best(lv.id)
	row.add_child(stars)
	row.add_child(Kit.label("  ".join(Stars.targets(lv, 1).map(func(s): return str(s))), 15, Kit.MUTED))
	box.add_child(row)
	var co := Coop.active()
	if co != null and not co.hosting() and Stars.open(lv.id):
		box.add_child(hub._tag("The host picks the shift"))
	elif Stars.open(lv.id):
		var act := Kit.hbox(8)
		act.add_child(Kit.button("Play", func(): Game.play_level(lv.id, 1), "primary", 18))
		if Stars.assist() and Stars.best(lv.id) == 0 and not Stars.st().skipped.has(lv.id):
			act.add_child(Kit.button("Skip", func(): hub._act(func(): Stars.skip(lv.id)), "ghost", 18))
		box.add_child(act)
	else:
		box.add_child(hub._tag("Needs %d star%s" % [int(lv.need), "" if int(lv.need) == 1 else "s"]))
		cd[0].modulate.a = 0.6
	return cd[0]

func _toggle_assist() -> void:
	hub._act(func(): Game.s.assist = not Stars.assist())

static func _mins(secs: float) -> String:
	if secs < 90.0: return "%d seconds" % int(secs)
	var m := secs / 60.0
	return "%s minutes" % (str(int(round(m))) if absf(m - round(m)) < 0.1 else "%.1f" % m)

## the best stars on a level: four stars, filled for each one earned
class StarRow extends Control:
	var n := 0

	func _init() -> void:
		custom_minimum_size = Vector2(4 * 26, 24)

	func _draw() -> void:
		for i in 4:
			var c := Vector2(12 + i * 26, 12)
			var pts := PackedVector2Array()
			for k in 10:
				var a := -PI / 2.0 + k * PI / 5.0
				pts.append(c + Vector2(cos(a), sin(a)) * (11.0 if k % 2 == 0 else 4.6))
			if i < n: draw_colored_polygon(pts, Kit.CHEESE)
			else:
				pts.append(pts[0])
				draw_polyline(pts, Kit.MUTED, 1.5, true)
