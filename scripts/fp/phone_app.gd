class_name PhoneApp
extends Button
## An app on the in-game phone's home screen (KitchenScreen, on a screen; the Hub draws the home screen): a rounded
## square with a little drawing of what it is for, its name under it, a red badge with how many things want you, and
## a padlock on the boss's apps (in the story, until the place is yours). Pressed, it darkens like a real icon.

const ICON := 78.0
const COLS := {"home": Color("3a8fb7"), "jobs": Color("4f9a57"), "suppliers": Color("e08a2e"), "kit": Color("c94f3b"),
	"stores": Color("8a6a40"), "dough": Color("b9743a"), "menu": Color("2f6b45"), "boh": Color("5b6770"),
	"foh": Color("a8566f"), "staff": Color("7b5ea7"), "property": Color("4a8c6f"), "galaxy": Color("27306a")}
const WHITE := Color("fbf8ef")
var key := ""
var app_name := ""
var badge := 0
var locked := false

func _init(k: String, nm: String, b: int = 0, lock: bool = false) -> void:
	key = k
	app_name = nm
	badge = b
	locked = lock
	flat = true
	focus_mode = Control.FOCUS_NONE
	custom_minimum_size = Vector2(108, 114)
	tooltip_text = nm
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

func _draw() -> void:
	var c := Vector2(size.x / 2.0, ICON / 2.0 + 4.0)
	var r := Rect2(c - Vector2(ICON, ICON) / 2.0, Vector2(ICON, ICON))
	var col: Color = COLS.get(key, Kit.PANEL2)
	if locked: col = col.lerp(Color("39403b"), 0.7)
	var down := get_draw_mode() in [DRAW_PRESSED, DRAW_HOVER_PRESSED]
	if down: col = col.darkened(0.25)
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(20)
	sb.shadow_color = Color(0, 0, 0, 0.3)
	sb.shadow_size = 0 if down else 4
	sb.shadow_offset = Vector2(0, 2)
	draw_style_box(sb, r.grow(-2.0) if down else r)
	_glyph(c, WHITE if not locked else Color(WHITE, 0.45))
	var f := get_theme_default_font()
	draw_string(f, Vector2(0, ICON + 30), app_name, HORIZONTAL_ALIGNMENT_CENTER, size.x, 16, Kit.MUTED if locked else Kit.INK)
	if badge > 0 and not locked:
		var bc := r.position + Vector2(ICON - 6, 6)
		draw_circle(bc, 13, Kit.TOMATO)
		draw_string(f, bc + Vector2(-13, 5), str(badge), HORIZONTAL_ALIGNMENT_CENTER, 26, 14, Color.WHITE)
	if locked:                                            # a padlock in the corner
		var lc := r.position + Vector2(ICON - 14, ICON - 14)
		draw_arc(lc + Vector2(0, -6), 6, PI, TAU, 10, Kit.INK, 3)
		draw_rect(Rect2(lc + Vector2(-9, -6), Vector2(18, 14)), Kit.INK)

## the app's little drawing, in white, about 50 pixels across round c
func _glyph(c: Vector2, w: Color) -> void:
	var dark := Color(0, 0, 0, 0.35)
	match key:
		"home":                                           # the diary: a page with a red top and today's day
			draw_rect(Rect2(c + Vector2(-22, -24), Vector2(44, 48)), w)
			draw_rect(Rect2(c + Vector2(-22, -24), Vector2(44, 13)), Kit.TOMATO)
			draw_string(get_theme_default_font(), c + Vector2(-22, 19), str(Game.s.day), HORIZONTAL_ALIGNMENT_CENTER, 44, 24, Kit.DARK)
		"jobs":                                           # a checklist: ticks and lines
			for k in 3:
				var y := -14.0 + k * 14.0
				draw_polyline(PackedVector2Array([c + Vector2(-22, y), c + Vector2(-17, y + 5), c + Vector2(-9, y - 5)]), w, 4.0)
				draw_line(c + Vector2(-2, y), c + Vector2(22, y), w, 4.0)
		"suppliers":                                      # the delivery van
			draw_rect(Rect2(c + Vector2(-25, -16), Vector2(32, 24)), w)
			draw_rect(Rect2(c + Vector2(9, -6), Vector2(16, 14)), w)
			for x in [-14.0, 14.0]:
				draw_circle(c + Vector2(x, 12), 7, w)
				draw_circle(c + Vector2(x, 12), 3, dark)
		"kit":                                            # a toolbox
			draw_arc(c + Vector2(0, -8), 10, PI, TAU, 12, w, 4.0)
			draw_rect(Rect2(c + Vector2(-24, -8), Vector2(48, 28)), w)
			draw_rect(Rect2(c + Vector2(-24, 2), Vector2(48, 3)), dark)
			draw_rect(Rect2(c + Vector2(-4, -1), Vector2(8, 9)), dark)
		"stores":                                         # a crate
			draw_rect(Rect2(c - Vector2(21, 21), Vector2(42, 42)), w, false, 5.0)
			draw_line(c + Vector2(-19, 19), c + Vector2(19, -19), w, 5.0)
			draw_line(c + Vector2(-21, 0), c + Vector2(21, 0), w, 3.0)
		"dough":                                          # three dough balls
			for p in [Vector2(-12, 9), Vector2(12, 9), Vector2(0, -9)]:
				draw_circle(c + p, 11, w)
				draw_arc(c + p, 11, 0.3, 1.4, 6, dark, 2.0)
		"menu":                                           # a pizza, cut
			draw_circle(c, 24, Color("f2d39b"))
			draw_circle(c, 19, Kit.TOMATO)
			for p in [Vector2(-8, -6), Vector2(7, -9), Vector2(9, 7), Vector2(-6, 9), Vector2(0, 0)]: draw_circle(c + p, 4, w)
			for a in 4: draw_line(c, c + Vector2.from_angle(a * PI / 4.0) * 24, Color("f2d39b"), 2.0)
			for a in 4: draw_line(c, c - Vector2.from_angle(a * PI / 4.0) * 24, Color("f2d39b"), 2.0)
		"boh":                                            # a pot on the stove
			draw_rect(Rect2(c + Vector2(-18, -6), Vector2(36, 26)), w)
			draw_rect(Rect2(c + Vector2(-21, -11), Vector2(42, 5)), w)
			draw_rect(Rect2(c + Vector2(-26, -2), Vector2(8, 4)), w)
			draw_rect(Rect2(c + Vector2(18, -2), Vector2(8, 4)), w)
			for x in [-8.0, 0.0, 8.0]: draw_arc(c + Vector2(x, -18), 3, PI * 0.5, PI * 1.5, 5, w, 2.0)
		"foh":                                            # the bell on the counter
			var dome := PackedVector2Array()
			for k in 13: dome.append(c + Vector2(0, 10) + Vector2.from_angle(PI + k * PI / 12.0) * 20)
			draw_colored_polygon(dome, w)
			draw_rect(Rect2(c + Vector2(-25, 12), Vector2(50, 6)), w)
			draw_circle(c + Vector2(0, -13), 4, w)
		"staff":                                          # a person
			draw_circle(c + Vector2(0, -11), 10, w)
			var body := PackedVector2Array()
			for k in 13: body.append(c + Vector2(0, 24) + Vector2(cos(PI + k * PI / 12.0) * 20, sin(PI + k * PI / 12.0) * 20))
			draw_colored_polygon(body, w)
		"property":                                       # the shop
			draw_colored_polygon(PackedVector2Array([c + Vector2(-26, -2), c + Vector2(0, -24), c + Vector2(26, -2)]), w)
			draw_rect(Rect2(c + Vector2(-19, -2), Vector2(38, 24)), w)
			draw_rect(Rect2(c + Vector2(-5, 6), Vector2(10, 16)), dark)
		"galaxy":                                         # a ringed planet among stars (Operation Pizza)
			var ring := PackedVector2Array()
			for k in 41: ring.append(c + Vector2(cos(k * TAU / 40.0) * 27, sin(k * TAU / 40.0) * 8).rotated(-0.35))
			draw_circle(c, 13, w)
			draw_polyline(ring, Color("f4c64f"), 3.0, true)
			for p in [Vector2(-24, -20), Vector2(22, -22), Vector2(-20, 22), Vector2(25, 18)]: draw_circle(c + p, 2, w)
		_:
			draw_circle(c, 18, w)
