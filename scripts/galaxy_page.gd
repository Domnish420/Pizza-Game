class_name GalaxyPage
extends VBoxContainer
## The hub's Intergalactic page (Operation Pizza): the station's shifts as levels, the stars you have on each, Assist
## mode, and Play. Before the station opens it says how far the galaxy has got (`Galaxy.swarmed`). The rules are in
## `Stars` and `Level`; `Game.play_level` starts one.

var hub: Hub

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
	var g := Kit.grid(2)
	add_child(g)
	for lv in all: g.add_child(_card(lv))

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
	if Stars.open(lv.id):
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
