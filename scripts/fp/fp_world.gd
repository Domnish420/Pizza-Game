class_name FPWorld
extends Node3D
## Service in 3D, first person: you are standing at your station, seen from a chest-mounted wide camera (a GoPro on
## your chest). Everything you work with is in the room and you touch it where it is.
##
##   Ahead          the marble-topped pizza counter: the bench you stretch and top on, the rail of gastro pans behind
##                  it, the portion ladles, the ticket rail, and beyond it the serving hatch (van, kiosk) or the pass
##                  into the dining room (shop and up), with the customers, the queue, the tables and the riders.
##   Right          the cutting board, then the oven.
##   Left           the prep station: the prep tablet (tubs, refills, prep, deliveries) and the back door.
##
## Looking around: the station buttons turn your head; drag on anything that is not a surface to look freely
## (let go near a station and you settle on it); on a phone, turning the phone turns your head (gyroscope).
##
## Touch: the bench, board, oven and prep tablet are FPSurface quads running the 2D station controls, so stretching
## with two fingers, ladling, sliding pizzas into the oven and slicing work exactly as before. Pans, ladles, tickets,
## customers, tables and delivery crates are 3D objects you tap.
##
## Art: every prop asks Art.model("fp.<key>") first and builds a placeholder shape only if there is no model.
## Units are metres. You stand at the origin facing -Z with your eyes EYE high.

const EYE := 1.62
const SEAT_EYE := 1.37                  # seated in a headset: your eyes this high in the kitchen (the bench at a desk's height)
const LOOK := 0.11                     # degrees of head turn per pixel of drag
## each station: where you lean to (from where you stand), what you look at, and how wide the view is there
const STATION_LEAN := {"front": Vector3(0, 0, 0), "bench": Vector3(0, -0.13, -0.24), "board": Vector3(0.6, -0.17, -0.32), "oven": Vector3(0.4, -0.2, 0.2), "prep": Vector3(-0.72, -0.18, -0.4), "stores": Vector3(0, -0.05, 0.15)}
const STATION_AT := {"front": Vector3(0, 1.35, -3.0), "bench": Vector3(0, 0.92, -0.62), "board": Vector3(1.065, 0.94, -0.72), "oven": Vector3(1.28, 0.8, 0.2), "prep": Vector3(-1.6, 1.42, -0.42), "stores": Vector3(-0.1, 1.15, 1.3)}
const STATION_FOV := {"front": 74.0, "bench": 66.0, "board": 58.0, "oven": 64.0, "prep": 60.0, "stores": 76.0}
var STATIONS := {}                     # station -> Vector2(yaw, pitch), worked out from the lean and the target
## between services the prep station is about the counter (tubs, sink, mixer), not the service tablet on the wall
const CLOSED_AT := {"prep": Vector3(-1.38, 0.98, -0.5), "oven": Vector3(1.04, 1.05, 0.2)}
const CLOSED_LEAN := {"prep": Vector3(-0.55, -0.1, -0.3), "oven": Vector3(0.42, -0.3, 0.2)}
## the oven in service: its 400 x 320 deck map (OvenView) lies on the deck, the map's mouth line at the oven's mouth;
## pizzas waiting sit out on the landing. Every oven is its real size. A deck oven (DECKS, as built in
## tools/models/fixtures.py) stands against the right wall: its map is DECK_S metres a unit each way, so the Oven's
## pizzas (Oven.DECK_PRAD) are a real 30 cm, on a deck its real size (Oven.DECK_SLOTS). A dome oven (wood, rotary:
## tools/models/common.py, DXM/DYD/DR) is built into the right wall: the map's floor ellipse is its round deck, 1.2 m
## across, so a unit is longer into the oven than across it; its mouth is at x 1.35 and its deck 1.05 high, over the
## landing (_oven_place)
var ov_sx := 0.00235                   # metres a map unit into the oven (the map's y)
var ov_sz := 0.00235                   # and across it (the map's x, the room's z)
var ov_z0 := -0.27                     # the map's x = 0, in the room's z
var ov_xm := 1.04                      # the mouth line, in the room's x
var ov_y := 0.80                       # the deck's height
var ov_zc := 0.2                       # the middle of the mouth, across the room (z)
var ov_h := 0.27                       # the mouth's height over the deck
var ov_w := 0.52                       # and its width
var shelf3d := [Vector2(130, 307), Vector2(270, 307)]          # where pizzas wait, by the mouth (map units)
var shelf_y := 0.79
var dome_oven := false
var oven_key := "electric"             # the oven's model: its type ("electric2" for the twin-deck electric)
var peel_x := 0.84                     # where the peels stand, leaning back clear of the landing (in a headset)
## the deck ovens as built: the mouth line (x), the middle across (z), the deck's height, and the chamber's height,
## width (z) and depth (x). Between the side counter (z -0.28) and the freezer (z 0.72): the compact electric (2 pizzas
## side by side) in the van, the twin-deck (2 x 2 on its upper deck, the lower one shut) and the gas deck (3 x 2), whose
## decks are deeper, standing further out into the room
const DECK_S := 0.15 / 46.0
const DECKS := {
	"electric": {"mx": 1.08, "zc": 0.12, "y": 0.95, "h": 0.17, "w": 0.68, "d": 0.385},
	"electric2": {"mx": 0.79, "zc": 0.12, "y": 0.96, "h": 0.17, "w": 0.68, "d": 0.705},
	"gas": {"mx": 0.79, "zc": 0.22, "y": 0.95, "h": 0.2, "w": 0.92, "d": 0.705},
}
const DOME_R := 0.6                    # a dome oven's deck: its radius, the mouth line, its height (as built)
const DOME_XM := 1.35
const DOME_Y := 1.05
var station_at := STATION_AT.duplicate()
var station_lean := STATION_LEAN.duplicate()
var closed_at := CLOSED_AT.duplicate()
var closed_lean := CLOSED_LEAN.duplicate()
const SNAP := 18.0                     # let go of a free look within this many degrees of a station and you settle on it

var svc: ServiceScreen                 # the day's trading, or null between services
var lever: Node3D = null               # (a level) the artificial gravity lever on the wall
var lever_handle: Node3D = null        # its lever, swung about X: up is gravity on
var beacon: MeshInstance3D = null      # the beacon on top of it, lit while the gravity is off
var beacon_light: OmniLight3D = null
var kitchen = null                     # the KitchenScreen between services: it runs the jobs you tap
var view_closed := "front"             # where you are looking between services
var ctrls: Dictionary
# the paperwork rack on the left wall, between the prep tablet and the back door (fp.pigeonholes): each cell is one of
# the pages you run the place with, two across, top row first. On a screen it opens that page on the phone; in a
# headset you take the paper out and read it in your hand (VRView)
const PAPERS := ["home", "suppliers", "kit", "menu", "boh", "foh", "staff", "property"]
const PAPERS_AT := Vector3(-1.62, 1.635, 0.19)
const PH := {"cw": 0.115, "ch": 0.15, "d": 0.13, "t": 0.01, "cols": 2}     # its cells (as tools/models/props.py builds it)
const CARD_AT := Vector3(0.46, 0.93, -0.44)         # (in a headset) the recipe card's holder, on the counter right of the bench
const PHONE_AT := Vector3(1.62, 1.62, -0.45)        # the telephone on the right wall (phone orders), over the dough
const TABLET_AT := Vector3(1.62, 1.52, -0.75)       # the delivery app's tablet beside it, over the pass
const LEVER_AT := Vector3(1.36, 1.68, 1.28)        # (Operation Pizza, a level) the gravity lever on the back wall over the chest freezer (clear of its lid)
## the side counter, at real size (tools/models/common.py BOARD, LADLE_X; fixtures.pass_shelf; props.boxes, dough_tray):
const BOARD_AT := Vector3(1.065, 0.935, -0.72)      # the cutting board's middle: 500 x 500 oak, its top at 0.95
const PASS_AT := Vector3(1.47, 0.92, -0.885)        # the heated pass (400 x 300) along the right wall, behind the dough
const TRAYS_AT := Vector3(1.468, 0.92, -0.473)      # the dough proving: three 400 x 300 boxes stacked, at the counter's end
const TRAY_AT := Vector3(0.61, 0.92, -0.71)         # the dough box you take balls from, open on the bench's right end
const LADLE_X := {1: 0.86, 2: 0.923, 3: 0.996, 4: 1.077, 6: 1.168, 8: 1.268}   # each ladle size's hook on the rail
const BOXES_AT := Vector3(1.2, 1.56, -0.91)         # the shelf of folded boxes over the side counter (its top)
const BOX_H := 0.044                                # a folded 12-inch box (318 x 318 x 44)
const BOX_COL := 15                                 # folded boxes to a column: two columns fit under the ceiling
const BUNDLE_AT := Vector3(-0.255, 0.0, 0.86)       # the flat boxes: a bundle on edge between the fridge and the dry store
const MOP_AT := Vector3(-1.29, 0.0, 1.105)          # the Mopmate bucket (570 x 340) in the back-left corner
const TRAPS_AT := Vector3(-1.44, 0.0, 0.27)         # the carton of traps, between the prep counter and the door frame
const CRATES_AT := Vector3(-1.2, 0.0, 0.72)         # today's delivery, inside the back door
const MOP_GRIP := 1.05                              # (in a headset) from the mop's head up its handle to your hand
const MOP_STICK := 1.41                             # the mop from the bottom of its head to the top of its handle
const MOP_LIFT := 1.4                               # of a patch a metre of mopping lifts (with the detergent; half with water)
const FloorDirt := preload("res://scripts/fp/floor_dirt.gd")
var floor_dirt                                      # the dirt on the kitchen floor (FloorDirt)
var mop_rest = null                                 # the mop standing in its bucket: {node, parent, xform}
const BLANK_T := 0.003                              # a flat box's thickness (the bundle is 100 mm thick at scale 1)
var wall_phone: Node3D
var app_tablet: Node3D
var tablet_text: Label3D
var card_surface: FPSurface = null      # in a headset: the recipe card in its holder at the back of the bench
var job_nodes := {}                    # job -> Node3D (things that change with the state)
## the clock above the pass (the hatch in the van): you clock in and out on it; the game turns its hands
const CLOCK_AT := Vector3(0.0, 2.11, -1.087)
var clock_hands := []                  # [hour hand, minute hand], each turning about the dial's centre
var sign_text: Label3D                 # what the sign at the hatch tells the customers (OPEN, OPEN AT 11:30, CLOSED)
var job_t := 0.0
var dine := false
var retro := false                     # the Retro look: lighting per polygon corner, as 2000s consoles did
var ground_y := -0.6                   # the street is lower than the van floor
var head: Node3D
var cam: Camera3D
var yaw := 0.0
var pitch := -9.0
var t_yaw := 0.0
var t_pitch := -9.0
var gyro := Vector2.ZERO
var gyro_test = null                    # tests: a Vector3 to read instead of the phone's gyroscope
var _faced := ""                        # the station you just turned to face (the view follows the phone, not the station)
var face_want := ""                     # a station you are turning towards, and for how long (a glance does not count)
var face_dwell := 0.0
var tap_hand := 0                       # the hand (by screen side) of the last tap: it picks up what it tapped
# a game controller: the sticks move your hands, the triggers put them down, the stick clicks are your thumbs
const PAD := 100                        # pointer ids for the controller's hands: PAD + 0 the right, PAD + 1 the left
var pad_test = null                     # tests: a Dictionary standing in for the controller (see _pad_read)
var pad_dt := 0.0                       # tests: a fixed frame time for the controller's hands (0: the real one)
var pad_on := false                     # the controller is in use: the hands follow the sticks
var pad_at := [Vector2.ZERO, Vector2.ZERO]   # where each hand points, in the view's pixels (0 the right, 1 the left)
var pad_down := [false, false]          # that hand's trigger is pulled: the hand is down on what it points at
var pad_btn := {}                       # the buttons held last frame (each acts once per press)
var pad_dots: Array = []                # a dot where each hand would touch
var pad_ui := [false, false]            # that hand's trigger went down on the game's screens: it is the mouse there till it lets go
var pad_ui_at := [Vector2.ZERO, Vector2.ZERO]   # where (the screens' pixels)
var pad_over: Array = [null, null]      # what each hand points at on the screens this frame ({vp, px}), or null (the kitchen)
var pad_last := 0                       # the hand that moved last (the d-pad scrolls what it points at)
# a VR viewer (VRView): the headset is your head
var vr_roll := 0.0                      # your head's tilt (radians)
var _vr_turn := ""                      # a station you asked to face (Start, a shoulder button): the only thing that turns you round in VR
var _vr_was := false                    # VR (or AR) was on last frame
# AR (ARMode): the phone's real position moves you
var immersive := false                  # your real head is your head this frame: a VR viewer, or AR tracking
var ar_ref = null                       # where the phone was in the room when AR started (or Start was pressed)
var ar_pos := Vector3.ZERO              # how far you have moved from there, in the kitchen
var shell: Array = []                   # the walls, floor, ceiling and the view outside: hidden in AR's camera mode
var env: Environment
var _cam_bg := -1                       # the camera feed shown behind the kitchen (-1: the usual background)
# a VR headset's hands (XRRig): your real hands, each its own hand in the game
const XRP := 200                        # pointer ids for the headset's hands: XRP + 0 the right, XRP + 1 the left
var xr_touch := [null, null]            # the surface each fingertip is touching (FPSurface), or null
var xr_tip := [Vector3.ZERO, Vector3.ZERO]      # where it was (it moves the press only when it moves)
var xr_pinch := [false, false]          # pinching (or the trigger) on something in the kitchen
var xr_ui := [false, false]             # pinching on the game's screens (the panel): the mouse there
var xr_ui_at := [Vector2.ZERO, Vector2.ZERO]
var xr_btn := {}                        # buttons and the stick last frame (each acts once)
var xr_lasers: Array = []               # a thin beam from each hand to what it points at
var xr_dough_prev = null                # while your real hands hold the lifted dough: {mid, ang, t} last frame
var xr_hands: Array = [null, null]      # the rigged hands in a headset (VRHand; false: no model), 0 the right
var xr_grip := [false, false]           # each hand's grip closed (a controller's grip, a tracked hand's fist)
var xr_held: Array = [null, null]       # what each hand carries in its fist: {kind: "pan" (a handful) / "log" / "flour" /
                                        #   "ladle" (the ladle itself: its bowl is that hand's touch) / "peel", node}
var peel_carry = null                   # the pizza riding on the peel in your real hand: {pz, from: "shelf" / "board"}
var peel_stand: Node3D = null           # where the launching peel stands by the oven (in a headset)
var turner_stand: Node3D = null         # and the turning peel beside it (if you have one)
var brush_stand: Node3D = null          # and the oven brush (if you have one)
var wheel_rest: Node3D = null           # the pizza wheel lying on the board's counter (in a headset, if you have one)
const WHEEL_R := 0.05                   # its wheel's radius (the model: tools/models/props.py, "cutter.wheel")
const PEEL_REACH := 1.02                # from your fist to the middle of the peel's blade (metres)
const GRAB_REACH := 0.12                # how near the palm a thing has to be to grab it (metres)
var xr_dough_v := Vector3.ZERO          # how fast your hands are moving it (metres a second)
var xr_dough_up := false               # your hands have raised the lifted dough off the marble (lowering it again sets it down)
var dough_shadow: MeshInstance3D = null  # a soft shadow on the marble under the dough while it is up (lifted or tossed)
var bench_flour: MeshInstance3D = null   # the flour dusted on the marble round the dough
var stick := Vector2.ZERO               # the look stick (LookStick): -1..1 each way, held = turning
var lean := Vector3.ZERO
var t_lean := Vector3.ZERO
var t_fov := 74.0
var last_view := ""
var surfaces := {}                     # station -> FPSurface
var pass_box: MeshInstance3D = null    # a boxed takeaway waiting on the pass
var pizza3d := {}                      # "bench" / "board" -> Pizza3D, the pizza being worked on there, in 3D
var people := {}                       # party id -> {root, figs, who, p}
var table_nodes := []                  # [{root, plates, dirt}]
var pan_nodes := []                    # [{root, fill, top, ring, i}] (its name on tape on the rail)
var pan_sig := ""
var ladle_root: Node3D
var ladle_sig := ""
var ticket_root: Node3D
var ticket_sig := ""
var ticket_bars := []                  # [{bar, tk}]
var crates: Node3D
var mouse_node: Node3D
var hands := []                        # [{node, rest, target}]
var held: MeshInstance3D               # what is in your right hand
var marker: Node3D                     # the training-day marker bobbing over the thing to touch
var marker_on = null
var ptr := {}                          # pointer index -> what it is doing
var touch_seen := false
var _mats := {}
var time := 0.0

func _init(service: ServiceScreen, controls: Dictionary, host = null) -> void:
	svc = service
	ctrls = controls
	kitchen = host

## the station you are at (the service's view during service)
func cur_view() -> String:
	return svc.view if svc != null else view_closed

func goto(v: String) -> void:
	if svc != null: svc.set_view(v)
	else: view_closed = v

func _ready() -> void:
	retro = Game.s.get("retro", false)
	dine = bool(svc.L.dine) if svc != null else Game.calc_tables() > 0
	ground_y = 0.0 if dine else -0.42
	_oven_place()
	for st in station_at:
		var at: Vector3 = closed_at.get(st, station_at[st]) if svc == null else station_at[st]
		var ln: Vector3 = closed_lean.get(st, station_lean[st]) if svc == null else station_lean[st]
		var d: Vector3 = at - (Vector3(0, EYE, 0) + ln)
		STATIONS[st] = Vector2(rad_to_deg(atan2(-d.x, -d.z)), rad_to_deg(atan2(d.y, Vector2(d.x, d.z).length())))
	_environment()
	_room()
	_counter()
	_board_counter()
	_oven()
	_prep()
	if dine: _dining_room()
	else: _street()
	_back_of_house()
	_weather_outside()
	_staff()
	_camera()
	ticket_root = Node3D.new()
	add_child(ticket_root)
	ladle_root = Node3D.new()
	add_child(ladle_root)
	_sound_places()
	_look_at(cur_view(), true)

## where the sounds come from in VR (Art.places): the fire, the logs and the peels at the oven; the bell at the pass;
## the customers (their murmur, an order, paying) beyond the hatch or in the dining room; the knock at the back door;
## the time clock; a ticket on the rail; the oven brush at the oven; your hands' own sounds (a tap, a slap, a sprinkle, a scoop, a cut) at the hand
## that made them (snd_hand, moved each frame)
var snd_hand: Node3D
const HAND_SOUNDS := ["tap", "slap", "sprinkle", "scoop", "plop", "cut"]
func _sound_places() -> void:
	var front := Vector3(0, 1.25, -2.6 if dine else -1.8)
	var spots := {"oven": [Vector3(ov_xm + 0.34, ov_y + 0.15, ov_zc), ["fire", "log", "peel", "sweep"]], "pass": [PASS_AT + Vector3(0, 0.08, 0), ["bell"]],
		"front": [front, ["murmur", "ding", "cash", "rain"]], "door": [Vector3(-1.58, 1.2, 0.75), ["knock"]],
		"clock": [CLOCK_AT, ["punch"]], "rail": [Vector3(0, 1.9, -1.0), ["ticket"]]}
	for k in spots:
		var n := Node3D.new()
		n.name = "Sound_" + k
		add_child(n)
		n.position = spots[k][0]
		for snd in spots[k][1]: Art.places[snd] = n
	snd_hand = Node3D.new()
	snd_hand.name = "Sound_hand"
	add_child(snd_hand)
	for snd in HAND_SOUNDS: Art.places[snd] = snd_hand

## each frame: in VR sounds come from their places (the window's or this kitchen's view listening from your head), and
## your hands' sounds from the hand that is working (in a headset; with a controller's hands, in front of you, low)
func _sound_where() -> void:
	Art.spatial = VRView.active or XRRig.active
	var vp := get_viewport()
	if vp is SubViewport: vp.audio_listener_enable_3d = Art.spatial and not (XRRig.active and XRRig.test == null)
	if not Art.spatial or snd_hand == null: return
	var vh := _vr_hand(tap_hand) if XRRig.active else null
	snd_hand.global_position = vh.tip() if vh != null and vh.visible else cam.global_transform * Vector3(0, -0.35, -0.45)

# ---------- building blocks ----------
func _mat(col: Color, rough: float = 0.75, metal: float = 0.0, unshaded: bool = false) -> StandardMaterial3D:
	var key := "%s/%.2f/%.2f/%s" % [col.to_html(), rough, metal, unshaded]
	if _mats.has(key): return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	if col.a < 1.0: m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if unshaded: m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	elif retro: m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	_mats[key] = m
	return m

func _box(size: Vector3, pos: Vector3, col: Color, parent: Node = null, rough: float = 0.75, metal: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.position = pos
	mi.material_override = _mat(col, rough, metal)
	(parent if parent != null else self).add_child(mi)
	return mi

func _cyl(r: float, h: float, pos: Vector3, col: Color, parent: Node = null, metal: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = h
	c.radial_segments = 16
	mi.mesh = c
	mi.position = pos
	mi.material_override = _mat(col, 0.5, metal)
	(parent if parent != null else self).add_child(mi)
	return mi

## words on something real (a screen, a ticket, the sign, a stamp, a strip of tape): never floating in the air
func _label(text: String, pos: Vector3, px: int, col: Color, parent: Node = null, pixel: float = 0.0012) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.position = pos
	l.font_size = px
	l.pixel_size = pixel
	l.modulate = col
	l.outline_size = 0
	(parent if parent != null else self).add_child(l)
	return l

## something you can tap: a box collider carrying what tapping it does
func _tappable(parent: Node3D, size: Vector3, offset: Vector3, act: Dictionary) -> StaticBody3D:
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = size
	cs.shape = bx
	cs.position = offset
	sb.add_child(cs)
	sb.set_meta("act", act)
	parent.add_child(sb)
	return sb

## the generated (or hand-made) model if there is one, else the placeholder built by `make`
func _prop(key: String, pos: Vector3, make: Callable, parent: Node = null) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	(parent if parent != null else self).add_child(root)
	var m := Art.model("fp." + key)
	if m != null:
		root.add_child(m)
		_shade(m)
	else: make.call(root)
	return root

## a model's materials lit per pixel, or per corner in the Retro look (they are shared, so this is quick after once),
## and coloured by the model's vertex colours (its plain colours are there: lib.flatten; a model imported fresh by this
## Godot can come in with them switched off)
func _shade(n: Node) -> void:
	var want := BaseMaterial3D.SHADING_MODE_PER_VERTEX if retro else BaseMaterial3D.SHADING_MODE_PER_PIXEL
	if n is MeshInstance3D and n.mesh != null:
		for s in n.mesh.get_surface_count():
			var mt = n.get_active_material(s)
			if mt is BaseMaterial3D and mt.shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED and mt.shading_mode != want:
				mt.shading_mode = want
			if mt is BaseMaterial3D and not mt.vertex_color_use_as_albedo and n.mesh is ArrayMesh and n.mesh.surface_get_format(s) & Mesh.ARRAY_FORMAT_COLOR:
				mt.vertex_color_use_as_albedo = true
	for c in n.get_children(): _shade(c)

# ---------- the room ----------
func _environment() -> void:
	var we := WorldEnvironment.new()
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("9cc6e8") if not dine else Color("2a2622")
	# a real kitchen's light: neutral white LED panels (about 4000 K), the room's own bounce as the ambient, and colours
	# as they are (no boost); AgX keeps bright steel and the fire from clipping to flat white
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("f2f0ec")
	env.ambient_light_energy = 0.5
	env.reflected_light_source = Environment.REFLECTION_SOURCE_BG
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.15
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -30, 0)
	sun.light_energy = 0.75 if not dine else 0.3
	sun.light_color = Color("fff6ea")
	add_child(sun)
	# the ceiling panels over the counter and over the back
	for p in [Vector3(0, 2.15, -0.45), Vector3(0, 2.15, 0.75)]:
		var lamp := OmniLight3D.new()
		lamp.position = p
		lamp.omni_range = 3.6
		lamp.omni_attenuation = 1.4
		lamp.light_energy = 1.25
		lamp.light_color = Color("fff3e4")
		add_child(lamp)
	# the steel shows the room: a probe the size of the room, its picture taken once the room is built (box projection,
	# so a reflection sits where the thing it shows is)
	var probe := ReflectionProbe.new()
	probe.name = "RoomProbe"
	probe.size = Vector3(3.3, 2.26, 2.46)
	probe.position = Vector3(0, 1.13, 0.08)
	probe.origin_offset = Vector3(0, 0.3, 0)
	probe.box_projection = true
	probe.interior = true
	probe.update_mode = ReflectionProbe.UPDATE_ONCE
	probe.ambient_mode = ReflectionProbe.AMBIENT_COLOR
	probe.ambient_color = Color("f2f0ec")
	probe.ambient_color_energy = 0.5
	add_child(probe)

func _room() -> void:
	shell.append(_prop("room." + ("kitchen" if dine else "van"), Vector3.ZERO, _mk_room))

func _mk_room(r: Node3D) -> void:
	var wall := Color("e9e4da") if dine else Color("dfe5e8")
	_box(Vector3(3.3, 0.1, 2.7), Vector3(0, -0.05, -0.05), Color("5b5550"), r)              # floor
	_box(Vector3(3.3, 0.06, 2.7), Vector3(0, 2.25, -0.05), Color("f2f2f2"), r)              # ceiling
	_box(Vector3(0.06, 2.3, 2.7), Vector3(1.65, 1.1, -0.05), wall, r)                      # right wall
	_box(Vector3(0.06, 2.3, 2.7), Vector3(-1.65, 1.1, -0.05), wall, r)                     # left wall
	_box(Vector3(3.3, 2.3, 0.06), Vector3(0, 1.1, 1.3), wall, r)                           # back wall
	_box(Vector3(0.05, 2.0, 0.8), Vector3(-1.62, 1.0, 0.75), Color("8d6e4f"), r)           # back door
	if dine:
		_box(Vector3(3.3, 0.28, 0.06), Vector3(0, 2.11, -1.12), wall, r)                   # the pass is open above the counter,
		_box(Vector3(0.82, 1.07, 0.06), Vector3(1.23, 1.435, -1.12), wall, r)              # a wall behind the side counter
		return
	_box(Vector3(3.3, 1.05, 0.06), Vector3(0, 0.525, -1.12), wall, r)                      # the hatch: wall below,
	_box(Vector3(3.3, 0.4, 0.06), Vector3(0, 2.05, -1.12), wall, r)                        # above,
	_box(Vector3(0.85, 0.8, 0.06), Vector3(-1.225, 1.45, -1.12), wall, r)                  # and either side
	_box(Vector3(0.85, 0.8, 0.06), Vector3(1.225, 1.45, -1.12), wall, r)
	_box(Vector3(1.7, 0.04, 0.26), Vector3(0, 1.05, -1.26), Color("b8bec2"), r, 0.4, 0.6)   # the ledge outside

## the pizza counter: marble top, the bench, the rail of pans behind it, the ticket rail above
func _counter() -> void:
	_prop("counter", Vector3.ZERO, _mk_counter)
	# what used to be buttons: the pass you send pizzas out on, the bin, the dough sheeter
	var pass_n := _prop("pass", PASS_AT, _mk_pass)
	job_nodes.pass = pass_n
	_tappable(pass_n, Vector3(0.3, 0.2, 0.4), Vector3(0, 0.1, 0), {"kind": "pass"})
	var pp := Pizza3D.new()                             # the first pizza waiting on it, under the strip warmer
	pp.unit = 0.6 / 320.0
	pp.position = PASS_AT + Vector3(0, 0.068, 0)
	pp.steam_on = true
	add_child(pp)
	pizza3d.pass = pp
	var bin_n := _prop("bin", Vector3(-0.62, 0.92, -0.78), _mk_bin)
	job_nodes.bin = bin_n
	_tappable(bin_n, Vector3(0.18, 0.2, 0.18), Vector3(0, 0.08, 0), {"kind": "bin"})
	var fl := _prop("flour_tub", Vector3(-0.38, 0.92, -0.4), _mk_flour_tub)
	job_nodes.flour = fl
	_tappable(fl, Vector3(0.16, 0.14, 0.16), Vector3(0, 0.05, 0), {"kind": "flour"})
	if float(Game.tier("roller").auto) > 0.0:
		var sh := _prop("sheeter", Vector3(-0.62, 0.92, -0.45), _mk_sheeter)
		_tappable(sh, Vector3(0.42, 0.5, 0.3), Vector3(0, 0.25, 0), {"kind": "sheeter"})
	if svc == null: return
	var s := FPSurface.new()
	s.setup("bench", ctrls.bench, Vector2i(640, 640), Vector2(0.6, 0.6), true, true)
	s.position = Vector3(0, 0.922, -0.62)
	s.rotation_degrees.x = -90
	add_child(s)
	surfaces.bench = s
	_pizza_on("bench", s, Vector3(0, 0.921, -0.62), 0.6 / 320.0)

func _mk_counter(r: Node3D) -> void:
	_box(Vector3(1.6, 0.88, 0.64), Vector3(0, 0.44, -0.78), Color("aab1b5"), r, 0.35, 0.7)       # stainless body
	_box(Vector3(1.62, 0.04, 0.66), Vector3(0, 0.9, -0.78), Color("ece9e3"), r, 0.25)             # marble top
	_box(Vector3(1.6, 0.08, 0.26), Vector3(0, 0.95, -1.0), Color("9aa3a8"), r, 0.35, 0.7)         # the chilled rail
	var glass := _box(Vector3(1.6, 0.01, 0.2), Vector3(0, 1.12, -1.0), Color(0.85, 0.95, 1.0, 0.08), r, 0.05)
	glass.rotation_degrees.x = 25                                                                   # sneeze guard
	_box(Vector3(1.7, 0.02, 0.03), Vector3(0, 1.96, -1.06), Color("8d969b"), r, 0.3, 0.8)         # ticket rail

## the first pizza waiting on the heated pass: steaming while it is fresh, not once it has stood long enough to dry
## under the lamp; a takeaway stands there boxed (one of the folded boxes, closed)
func _sync_pass() -> void:
	var first = null
	for z in svc.on_pass:
		if z.tk.state == "pass":
			first = z
			break
	var boxed: bool = first != null and first.tk.has("res") and first.tk.res.use.has("box")
	pizza3d.pass.steam_on = first != null and svc.pass_secs(first.tk) < svc.DRY_S
	pizza3d.pass.show_pizza(null if boxed else first)
	if pass_box == null and job_nodes.has("boxes_folded") and job_nodes.boxes_folded is MultiMeshInstance3D:
		var one: Mesh = (job_nodes.boxes_folded as MultiMeshInstance3D).multimesh.mesh
		if one != null:
			pass_box = MeshInstance3D.new()
			pass_box.mesh = one
			var bb := one.get_aabb()
			pass_box.position = PASS_AT + Vector3(0, 0.068, 0) - Vector3(bb.get_center().x, bb.position.y, bb.get_center().z)
			add_child(pass_box)
	if pass_box != null: pass_box.visible = boxed

## the pizza at a working surface is a real 3D pizza; the surface itself becomes a see-through overlay drawn on top
## (guides, your fingertips, the cut line), still taking the touches exactly where they were
func _pizza_on(station: String, s: FPSurface, at: Vector3, unit: float) -> void:
	s.overlay()
	s.control.draw3d = true
	var p := Pizza3D.new()
	p.unit = unit
	p.position = at
	p.steam_on = station == "board"
	p.set_meta("y0", at.y)
	add_child(p)
	pizza3d[station] = p

func _mk_logs(r: Node3D) -> void:
	for i in 5:
		var lg := _cyl(0.035, 0.24, Vector3(-0.04 + (i % 3) * 0.04, 0.04 + (i / 3) * 0.07, 0), Color("6b4a2b"), r)
		lg.rotation_degrees.z = 90

func _mk_pass(r: Node3D) -> void:
	_box(Vector3(0.3, 0.065, 0.4), Vector3(0, 0.0325, 0), Color("c3c9cc"), r, 0.25, 0.85)        # the heated pass shelf
	_box(Vector3(0.27, 0.005, 0.37), Vector3(0, 0.066, 0), Color(1.0, 0.55, 0.3), r)            # glowing top
	_box(Vector3(0.15, 0.065, 0.457), Vector3(0, 0.45, 0.0285), Color("bfc4c7"), r, 0.3, 0.8)  # the strip warmer

func _mk_bin(r: Node3D) -> void:
	_cyl(0.07, 0.14, Vector3(0, 0.07, 0), Color("4a4a4a"), r)
	_cyl(0.075, 0.015, Vector3(0, 0.145, 0), Color("333333"), r)

## a tub of bench flour, a scoop in it
func _mk_flour_tub(r: Node3D) -> void:
	_cyl(0.065, 0.09, Vector3(0, 0.045, 0), Color("c9ccce"), r, 0.5)
	_cyl(0.058, 0.006, Vector3(0, 0.088, 0), Color("f6f1e6"), r)
	var sc := _cyl(0.008, 0.11, Vector3(0.02, 0.11, 0.0), Color("b9b2a3"), r, 0.4)
	sc.rotation_degrees.z = -25

func _mk_sheeter(r: Node3D) -> void:
	_box(Vector3(0.28, 0.16, 0.26), Vector3(0, 0.08, 0), Color("d9dcdc"), r, 0.3, 0.5)
	var roller := _cyl(0.03, 0.26, Vector3(0, 0.2, 0), Color("c3c9cc"), r, 0.8)
	roller.rotation_degrees.z = 90

func _board_counter() -> void:
	_prop("counter.side", Vector3.ZERO, _mk_side)
	if svc == null: return
	var s := FPSurface.new()
	s.setup("board", ctrls.board, Vector2i(640, 640), Vector2(0.5, 0.5), true, true)
	s.position = BOARD_AT + Vector3(0, 0.01, 0)
	s.rotation_degrees = Vector3(-90, 0, 0)
	add_child(s)
	surfaces.board = s
	_pizza_on("board", s, BOARD_AT + Vector3(0, 0.006, 0), 0.5 / 320.0)

func _mk_side(r: Node3D) -> void:
	_box(Vector3(0.82, 0.88, 0.64), Vector3(1.22, 0.44, -0.78), Color("aab1b5"), r, 0.35, 0.7)
	_box(Vector3(0.84, 0.04, 0.66), Vector3(1.22, 0.9, -0.78), Color("c9ccce"), r, 0.3, 0.6)
	_box(Vector3(0.5, 0.02, 0.5), BOARD_AT - Vector3(0, 0.005, 0), Color("7a5634"), r)            # the wooden board

## where the oven's deck is, for the oven you have: a deck oven stands in front of the right wall; a dome oven (wood,
## rotary, in the dining-room kitchen) is built into it, its deck 1.2 m across behind the mouth, its landing in front
func _oven_place() -> void:
	var t: Dictionary = Game.tier("oven")
	var kind: String = t.type
	dome_oven = kind == "wood" or kind == "rotary"
	oven_key = kind + ("2" if kind == "electric" and int(t.slots) > 2 else "")
	if not dome_oven:
		var d: Dictionary = DECKS[oven_key]
		ov_sz = DECK_S
		ov_sx = DECK_S
		ov_xm = d.mx
		ov_y = d.y
		ov_zc = d.zc
		ov_z0 = d.zc - 200.0 * DECK_S
		ov_h = d.h
		ov_w = d.w
		shelf_y = d.y - 0.022                       # the landing in front of the mouth, a little under the deck
		shelf3d = [_deck2d(Vector3(d.mx - 0.165, 0, d.zc - 0.17)), _deck2d(Vector3(d.mx - 0.165, 0, d.zc + 0.17))]
		peel_x = d.mx - 0.44
		# the mouth is low: you look in from half a metre out, your eyes low enough to see the back of the deck
		var eye: float = d.y + d.h + d.h / d.d * 0.5 * 0.85
		station_at.oven = Vector3(d.mx + d.d * 0.5, d.y, d.zc)
		station_lean.oven = Vector3(d.mx - 0.5, eye - EYE, d.zc)
		closed_at.oven = Vector3(d.mx, d.y + d.h * 0.5, d.zc)
		closed_lean.oven = Vector3(d.mx - 0.62, -0.28, d.zc)
		return
	ov_h = 0.27
	ov_sz = DOME_R / Oven.FLOOR_R.x
	ov_sx = DOME_R / Oven.FLOOR_R.y
	ov_xm = DOME_XM
	ov_y = DOME_Y
	ov_z0 = 0.2 - Oven.FLOOR_C.x * ov_sz
	shelf_y = DOME_Y - 0.01                     # the marble landing, in front of the mouth
	shelf3d = [_deck2d(Vector3(1.17, 0, -0.02)), _deck2d(Vector3(1.17, 0, 0.42))]
	station_at.oven = Vector3(1.8, DOME_Y, 0.2)
	station_lean.oven = Vector3(0.78, -0.2, 0.2)
	closed_at.oven = Vector3(1.35, 1.2, 0.2)
	closed_lean.oven = Vector3(0.5, -0.22, 0.2)

## where you let go of a log for it to go on the fire: at the mouth (a dome's fire is at the back, out of reach)
func _oven_mouth() -> Vector3:
	return Vector3(ov_xm - 0.03, ov_y + 0.12, ov_zc)

func _oven() -> void:
	var kind: String = Game.tier("oven").type
	var om := _prop("oven." + oven_key, Vector3.ZERO, _mk_oven.bind(kind))
	# an electric deck's temperature display, on its control column (the model's point 'temp_display', facing the room)
	var dp := om.find_child("temp_display", true, false) as Node3D
	if dp != null:
		oven_display = Label3D.new()
		oven_display.pixel_size = 0.0008
		oven_display.font_size = 34
		oven_display.modulate = Color("ff5a2a")
		oven_display.outline_size = 0
		oven_display.position = Vector3(-0.0005, 0, 0)
		oven_display.rotation_degrees.y = -90.0            # (facing the room, -X)
		dp.add_child(oven_display)
	oven_needle = om.find_child("temp_needle", true, false) as Node3D
	# a wood oven's lining: black with soot while it comes up, white once the dome is hot (Oven.dome_soot)
	var ch := om.find_child("chamber", true, false) as MeshInstance3D
	if ch != null and Data.OVENS[kind].feeds and ch.get_active_material(0) is BaseMaterial3D:
		chamber_mat = (ch.get_active_material(0) as BaseMaterial3D).duplicate()
		ch.material_override = chamber_mat
	# a deck oven's two lamps on its column (power green, heat amber while the elements are on), its elements (they
	# glow while heating) and a gas deck's flames (only while it is lit); a wood oven's heap of ash on the fire bed
	for k in ["lamp_power", "lamp_heat"]:
		var lp := om.find_child(k, true, false) as Node3D
		if lp != null: oven_lamps[k] = _lamp(lp, Color("3cff6a") if k == "lamp_power" else Color("ffb02a"))
	oven_elements = om.find_child("elements", true, false) as MeshInstance3D
	oven_flames = om.find_child("flames", true, false) as Node3D
	var pk := om.find_child("pilot", true, false) as Node3D       # a gas deck's pilot knob and igniter, under the landing
	if pk != null: _tappable(pk, Vector3(0.1, 0.12, 0.24), Vector3.ZERO, {"kind": "pilot"})
	ash_heap = om.find_child("ash_heap", true, false) as Node3D
	if not dome_oven: _prop("wall.patch" + ("" if dine else "_van"), Vector3.ZERO, func(_r: Node3D): pass)     # (the dome's opening in the wall, filled)
	if Game.tier("oven").type == "wood":       # the logs, stacked in the store under the landing
		var logs := _prop("logs", Vector3(ov_xm + 0.08, 0.12, 0.2), _mk_logs)
		_tappable(logs, Vector3(0.2, 0.3, 0.26), Vector3(0, 0.15, 0), {"kind": "log"})
	if svc == null:
		# between services: the door closes a cold oven; a wood oven lit this morning stands open with its fire going
		# (a deck oven's is stainless with a window; a dome's is a riveted iron plate with two wooden handles)
		var dh: float = 0.33 if dome_oven else ov_h + 0.07       # (the door's height and width, over the deck)
		var dw: float = 0.62 if dome_oven else ov_w + 0.1
		oven_door = _prop("oven_door." + ("iron" if dome_oven else oven_key), Vector3.ZERO, func(r: Node3D):
			_box(Vector3(0.025, dh, dw), Vector3(ov_xm - 0.04, ov_y + dh / 2.0, ov_zc), Color("2f2d2b"), r, 0.5, 0.3)
			var hb := _cyl(0.014, dw * 0.8, Vector3(ov_xm - 0.07, ov_y + dh * 0.7, ov_zc), Color("c3c9cc"), r, 0.3)
			hb.rotation_degrees.x = 90)
		var spot := Node3D.new()
		spot.position = Vector3(ov_xm - 0.04, ov_y + dh / 2.0, ov_zc)
		add_child(spot)
		_job("oven", spot, Vector3(0.12, dh + 0.04, dw + 0.08), Vector3.ZERO)
		if Data.OVENS[kind].feeds:
			fire_oven = Oven.new(Game.tier("oven"))
			fire_oven.tempo = Day.oven_slow(fire_oven.kind)
			fire_oven.start_day(120.0)
			_oven_inside(kind, fire_oven)
		return
	# in service: the deck itself is the surface you work on, lying flat inside the oven, seen through the mouth
	ctrls.oven.draw3d = true
	ctrls.oven.shelf_pos = shelf3d
	var s := FPSurface.new()
	s.setup("oven", ctrls.oven, Vector2i(800, 640), Vector2(400.0 * ov_sz, 320.0 * ov_sx), false)
	s.overlay(false)
	s.basis = Basis(Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0))     # the map's right is +z, its up is into the oven
	s.position = _deck3d(Vector2(200, 160), ov_y + 0.002)
	add_child(s)
	surfaces.oven = s
	_oven_inside(kind, svc.oven)

## a point on the oven's deck map, in the room
func _deck3d(p: Vector2, y: float = ov_y) -> Vector3:
	return Vector3(ov_xm + (OvenView.MOUTH_Y - p.y) * ov_sx, y, ov_z0 + p.x * ov_sz)

var oven_nodes := {}                   # "p<pizza id>" / "s<ticket id>" -> the pizza in or at the oven, in 3D
var oven_lamps := {}                   # "lamp_power" / "lamp_heat" -> a deck oven's lamp (_lamp)
var oven_elements: MeshInstance3D      # a deck oven's heating elements (they glow while heating)
var oven_flames: Node3D                # a gas deck's burner flames
var ash_heap: Node3D                   # the ash on a wood oven's fire bed, as much as there is
var ir_gun: Node3D                     # the infrared thermometer in your left hand, reading the deck where you point it
var ir_lcd: Label3D
var ir_dot: MeshInstance3D             # its laser's red dot on the deck
var oven_light: OmniLight3D
var flames := []                       # [{node, base, ph, w, h}]
var log_nodes := []                    # the logs burning on the fire bed
var embers: MeshInstance3D
var peel: Node3D                       # the launching peel, under a pizza you are sliding in or out
var turner: Node3D                     # the turning peel
var brush3d: Node3D                    # the oven brush, sweeping where you drag over the bare deck
var grip_at = null                     # where your right hand holds the peel's handle (or null)
var oven_door: Node3D
var oven_display: Label3D                 # an electric deck's temperature display
var oven_needle: Node3D                   # the oven's dial thermometer's needle (0-500 °C, turned about +X)
var chamber_mat: BaseMaterial3D           # a wood oven's lining (the model's `chamber`), darkened by the dome's soot
const SOOT_TINT := Color(0.14, 0.12, 0.11)
var prep_screen: Label3D                 # the prep list on the tablet between services
var fire_oven: Oven                    # between services: the wood oven's fire as it is this morning

## the light of the fire or the elements inside, the flames, the logs and coals, and the peels
func _oven_inside(kind: String, ov: Oven) -> void:
	oven_light = OmniLight3D.new()
	var dk: Dictionary = DECKS.get(oven_key, {})
	oven_light.position = Vector3(1.85, 1.25, 0.2) if dome_oven else Vector3(ov_xm + dk.d * 0.5, ov_y + ov_h * 0.75, ov_zc)
	oven_light.omni_range = 0.85 if dome_oven else maxf(dk.d, dk.w) * 0.8 + 0.1
	oven_light.light_color = {"electric": Color("ff9a5a"), "gas": Color("ffc08a"), "wood": Color("ff8a3a"), "rotary": Color("ff9a4a")}.get(kind, Color("ff9a5a"))
	oven_light.light_energy = 1.4
	add_child(oven_light)
	if kind == "wood" or kind == "rotary":
		var fm := StandardMaterial3D.new()
		fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		fm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		fm.albedo_color = Color(1.0, 0.55, 0.15)
		var fm2: StandardMaterial3D = fm.duplicate()
		fm2.albedo_color = Color(1.0, 0.85, 0.35)
		var at := _deck3d(ov.fire_pos)
		var fs: float = 1.4 if dome_oven else 1.0          # (a big dome's fire: longer logs, taller flames)
		for i in 9:
			var mi := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 1.0
			sm.height = 2.0
			sm.radial_segments = 10
			sm.rings = 6
			mi.mesh = sm
			mi.material_override = fm if i % 2 == 0 else fm2
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var off := Vector3(randf_range(-0.06, 0.06), 0, randf_range(-0.07, 0.07)) * fs if i > 0 else Vector3.ZERO
			mi.position = at + off
			add_child(mi)
			flames.append({"node": mi, "base": at + off, "ph": randf() * TAU, "w": (0.035 if i == 0 else randf_range(0.018, 0.03)) * fs, "h": (0.13 if i == 0 else randf_range(0.06, 0.11)) * fs})
		if kind == "wood":
			# the coals glowing in the fire bed, and a pool of logs to burn on them
			embers = MeshInstance3D.new()
			var em := CylinderMesh.new()
			em.top_radius = 0.12 * fs; em.bottom_radius = 0.12 * fs; em.height = 0.004; em.radial_segments = 24
			embers.mesh = em
			var emm := StandardMaterial3D.new()
			emm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			emm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			emm.albedo_color = Color(1.0, 0.35, 0.08)
			embers.material_override = emm
			embers.position = at + Vector3(0, 0.02, 0)
			add_child(embers)
			for k in 6:
				var lg := MeshInstance3D.new()
				var cm := CylinderMesh.new()
				cm.top_radius = 0.026 * fs; cm.bottom_radius = 0.03 * fs; cm.height = 0.22 * fs; cm.radial_segments = 9
				lg.mesh = cm
				var lm := StandardMaterial3D.new()
				lm.albedo_color = Color("6b4a2b")
				lm.roughness = 0.9
				lg.material_override = lm
				lg.visible = false
				add_child(lg)
				log_nodes.append(lg)
	# the peels: the launching peel under a pizza you slide, the turning peel at the edge you turn
	peel = _peel_model("peel", 0.165)
	turner = _peel_model("peel.turning", 0.1)
	brush3d = _peel_node("brush")
	brush3d.visible = false
	add_child(brush3d)

## a peel model (or a stand-in): its blade centred on the node, the handle back toward you along -X
func _peel_model(key: String, blade_r: float) -> Node3D:
	var n := Node3D.new()
	var m := Art.model("fp." + key)
	if m != null:
		n.add_child(m)
		_shade(m)
	else:
		_cyl(blade_r, 0.004, Vector3(0, 0.002, 0), Color("d5d9db"), n, 0.3)
		var h := _cyl(0.013, 0.9, Vector3(-blade_r - 0.45, 0.02, 0), Color("b98a55"), n)
		h.rotation_degrees.z = 90
	n.visible = false
	add_child(n)
	return n

func _oven_pizza(key: String, u: float) -> Pizza3D:
	if not oven_nodes.has(key):
		var p := Pizza3D.new()
		p.unit = u
		p.yaw_offset = -PI / 2.0          # the deck map's x runs along the room's z
		add_child(p)
		oven_nodes[key] = p
	return oven_nodes[key]

## a pizza one of your crew is baking: just a simple pizza, browning as it goes
func _staff_pizza(key: String, r: float, p: float) -> Node3D:
	if not oven_nodes.has(key):
		var n := Node3D.new()
		_cyl(r, 0.02, Vector3(0, 0.01, 0), Color("e3c48e"), n)
		_cyl(r * 0.8, 0.022, Vector3(0, 0.012, 0), Color("c8321f"), n)
		for k in 6: _cyl(r * 0.14, 0.024, Vector3(cos(k * 1.1) * r * 0.45, 0.013, sin(k * 1.1) * r * 0.45), Color("fbe7a0"), n)
		add_child(n)
		oven_nodes[key] = n
	var node: Node3D = oven_nodes[key]
	node.get_child(0).material_override = _mat(Color("e3c48e").lerp(Color("b5702e"), clamp(p, 0.0, 1.0)))
	return node

## a lamp on a control panel at the point `at`: a small lens that lights up (_lit)
func _lamp(at: Node3D, col: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.0065
	sm.height = 0.013
	sm.radial_segments = 12
	sm.rings = 6
	m.mesh = sm
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.albedo_color = col
	m.material_override = mt
	m.visible = false
	at.add_child(m)
	return m

## the infrared thermometer in your left hand pointed at `spot` on the deck, its LCD reading `t` (null: put away)
func _sync_ir(spot, t: float = 0.0) -> void:
	if spot == null:
		if ir_gun != null: ir_gun.visible = false
		if ir_dot != null: ir_dot.visible = false
		return
	if ir_gun == null:
		ir_gun = _prop("ir_gun", Vector3.ZERO, _mk_ir_gun)
		var lcd := ir_gun.find_child("lcd", true, false) as Node3D
		ir_lcd = _label("", Vector3(0, 0, 0.0004), 40, Color("1d2a1a"), lcd if lcd != null else ir_gun, 0.00023)
		ir_dot = _cyl(0.004, 0.001, Vector3.ZERO, Color("ff2a1a"), self)
		var dm := StandardMaterial3D.new()
		dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		dm.albedo_color = Color("ff2a1a")
		ir_dot.material_override = dm
	# in your left hand: the real one in a headset (the grip in your fist), or low on the left of the frame
	var vh = xr_hands[1] if XRRig.active else null
	var hand: Node3D = vh if vh is VRHand and vh.visible else (hands[1].node if hands.size() > 1 else cam)
	var at: Vector3 = hand.global_transform * (Vector3(0, 0.06, -0.04) if hand is VRHand else Vector3(0.0, 0.07, -0.03))
	ir_gun.visible = true
	ir_gun.global_position = at
	if not at.is_equal_approx(spot): ir_gun.look_at(spot, Vector3.UP)
	ir_lcd.text = "%d°C" % roundi(t)
	ir_dot.visible = true
	ir_dot.global_position = spot + Vector3(0, 0.002, 0)

func _mk_ir_gun(r: Node3D) -> void:
	_box(Vector3(0.04, 0.048, 0.13), Vector3.ZERO, Color("e2ad22"), r)
	_box(Vector3(0.032, 0.09, 0.036), Vector3(0, -0.062, 0.038), Color("26292b"), r)
	var lcd := Node3D.new()
	lcd.name = "lcd"
	lcd.position = Vector3(0, 0.008, 0.066)
	r.add_child(lcd)

## everything in and at the oven, each frame: the pizzas on the deck and the landing, their states, the peels in your
## hand, the fire
func _sync_oven() -> void:
	var ov: Oven = svc.oven
	var ovv: OvenView = ctrls.oven
	var u: float = ov_sz * ov.prad / 106.0
	var r_m: float = ov.prad * ov_sz
	var dg = ovv.drag
	var seen := {}
	peel.visible = false
	turner.visible = false
	brush3d.visible = false
	grip_at = null
	if dg != null and dg.mode == "brush" and _xr_holding("brush") < 0: _hold(brush3d, _deck3d(dg.pos, ov_y + 0.005), 1.0, 0.0, 0.053, 0.222)
	var ir: bool = Equip.has("ir_thermo") and ov.def.feeds
	var ir_at = null                     # where your infrared thermometer is pointed (the spot a pizza is moving to)
	var ir_t := 0.0
	for o in ov.items:
		var at := _deck3d(o.at)
		if o.owner == "me":
			var key := "p%d" % o.pz.id
			seen[key] = true
			var n := _oven_pizza(key, u)
			var moving: bool = dg != null and dg.pz == o.pz and dg.mode == "move"
			if moving: at = _deck3d(dg.pos, ov_y + 0.025)
			n.position = at
			n.rotation = Vector3.ZERO
			n.show_pizza(o.pz)
			if dg != null and dg.pz == o.pz and dg.mode == "lift":
				# lifted on the turning peel: that side tilts up off the deck, the peel under it
				var dir: Vector2 = Vector2.from_angle(dg.edge + o.pz.turn)
				var edge3 := _deck3d(o.at + dir * ov.prad * o.pz.base.R / 106.0 * 0.85, ov_y + 0.004)
				var v := Vector3(edge3.x - at.x, 0.0, edge3.z - at.z).normalized()
				n.basis = Basis(v.cross(Vector3.UP).normalized(), 0.16) * n.basis
				n.position.y += 0.012
				if _xr_holding("turner") < 0: _hold(turner, edge3 + Vector3(0, 0.01, 0), 0.8, 0.0)      # (its handle back out of the mouth, toward you)
			elif dg != null and dg.pz == o.pz and dg.mode == "dome":
				# held up to the dome on the turning peel, under its middle (in your real hand: as high as you hold it)
				var th := _xr_holding("turner")
				if th >= 0: n.position.y = maxf(n.position.y, _peel_blade(th).y + 0.006)
				else:
					n.position.y += 0.12
					_hold(turner, n.position - Vector3(0, 0.008, 0), 0.8, 0.0)
			if moving and ir:
				ir_at = _deck3d(dg.pos)                 # (its dot on the deck under the pizza you are moving)
				ir_t = ov.deck_at(dg.pos)
			if moving: _hold(peel, at, r_m * 1.15 / 0.165, 0.0)
		else:
			var key := "s%d" % o.tk.id
			seen[key] = true
			_staff_pizza(key, r_m * 0.92, o.p).position = at
	for i in ov.shelf.size():
		var pz: Pizza = ov.shelf[i]
		var key := "p%d" % pz.id
		seen[key] = true
		var n := _oven_pizza(key, u)
		var at := _deck3d(shelf3d[min(i, shelf3d.size() - 1)], shelf_y)
		if peel_carry != null and pz == peel_carry.pz: at = _peel_carry_at()      # (on your peel)
		if dg != null and dg.pz == pz and dg.mode == "move":
			at = _deck3d(dg.pos, ov_y + 0.025)
			_hold(peel, at, r_m * 1.15 / 0.165, 0.0)
			if ir and dg.pos.y < OvenView.MOUTH_Y:
				ir_at = _deck3d(dg.pos)
				ir_t = ov.deck_at(dg.pos)
		n.position = at
		n.show_pizza(pz)
	if peel_carry != null and peel_carry.from == "board":
		# a pizza you have peeled out of the oven, on its way to the board
		var key := "p%d" % peel_carry.pz.id
		seen[key] = true
		var n := _oven_pizza(key, u)
		n.position = _peel_carry_at()
		n.rotation = Vector3.ZERO
		n.show_pizza(peel_carry.pz)
	for key in oven_nodes.keys():
		if not seen.has(key):
			oven_nodes[key].queue_free()
			oven_nodes.erase(key)
	_sync_ir(ir_at, ir_t)
	_sync_fire(ov)
	_sync_display(ov.dome if ov.def.feeds else ov.deck_t, ov.def.feeds)

## the oven's heat on its gauges: an electric deck's display in red figures (dark while it is off: t < 0), the dial's
## needle (a dome oven's reads the dome) from 0 °C at the lower left round to 500 °C at the lower right
func _sync_display(t: float, dome := false) -> void:
	if oven_needle != null: oven_needle.rotation_degrees.x = -135.0 + 270.0 * clampf(maxf(t, Oven.ROOM), 0.0, 500.0) / 500.0
	if oven_display == null or dome: return
	var s := "" if t < 0.0 else "%d" % int(round(t))
	if oven_display.text != s: oven_display.text = s

## a peel in your hand: blade at `at` (scaled), the handle back toward you, your right hand round its end
## (`rise`: the handle's height over the blade where it leaves it, `slope`: how much it climbs as it runs back: the
## oven brush's handle slopes up to your hand)
func _hold(pl: Node3D, at: Vector3, s: float, yaw: float, rise: float = 0.03, slope: float = 0.0) -> void:
	pl.visible = true
	pl.position = at - Vector3(0, 0.005 * s, 0)
	pl.scale = Vector3.ONE * s
	pl.rotation.y = yaw
	# your hand holds the handle as far back as it can while still in sight (a peel's handle is longer than the view)
	var vh: float = get_viewport().get_visible_rect().size.y
	var lx := -0.4
	var x := -0.45
	while x >= -1.05:
		var w: Vector3 = pl.global_transform * Vector3(x, rise - slope * x, 0.0)
		if cam.is_position_behind(w) or cam.unproject_position(w).y > vh * 0.8: break
		lx = x
		x -= 0.05
	grip_at = pl.global_transform * Vector3(lx, rise - slope * lx, 0.0)

## the fire: the logs on it burning down (charring, shrinking), the coals glowing, flames as big as the fire is
func _sync_fire(ov: Oven) -> void:
	var fl: float = ov.flame() if ov.def.feeds else (1.0 if ov.def.fire > 0.0 else 0.0)
	var at := _deck3d(ov.fire_pos)
	for i in log_nodes.size():
		var n: MeshInstance3D = log_nodes[i]
		if i >= ov.logs.size():
			n.visible = false
			continue
		var l: Dictionary = ov.logs[i]
		n.visible = true
		# laid along the left wall on the coals, side by side, the next ones on top (as a pizzaiolo stacks them)
		var lay := i % 3
		var fs: float = 1.4 if dome_oven else 1.0
		n.position = at + Vector3(0.02 * sin(i * 2.1), 0.032 + 0.048 * (i / 3) + 0.006 * lay, 0.056 * (lay - 1) + 0.028 * (i / 3)) * fs
		n.rotation = Vector3(0, 0.12 * sin(i * 2.7), PI / 2.0)
		n.scale = Vector3.ONE * (0.6 + 0.4 * clamp(l.m, 0.0, 1.0))
		var lm: StandardMaterial3D = n.material_override
		var burnt: float = clamp(1.0 - l.m, 0.0, 1.0)
		lm.albedo_color = Color("6b4a2b").lerp(Color("231912"), burnt)
		lm.emission_enabled = true
		lm.emission = Color(1.0, 0.35, 0.08)
		lm.emission_energy_multiplier = 0.6 * clamp(l.age / 12.0, 0.0, 1.0) * burnt
	if embers != null:
		var em: StandardMaterial3D = embers.material_override
		em.albedo_color = Color(1.0, 0.35, 0.08) * clamp(0.2 + 0.8 * (ov.coals if ov.def.feeds else 1.0), 0.0, 1.0)
	for f in flames:
		var k: float = 0.75 + 0.25 * sin(time * 9.0 + f.ph) + 0.12 * sin(time * 23.0 + f.ph * 2.0)
		var h: float = f.h * clamp(fl, 0.0, 2.0) * k
		var wd: float = f.w * (0.7 + 0.35 * clamp(fl, 0.0, 2.0))
		f.node.visible = h > 0.004
		f.node.scale = Vector3(wd, max(h, 0.001), wd)
		f.node.position = f.base + Vector3(0.006 * sin(time * 7.0 + f.ph), ov_y + 0.03 + h * 0.7 - f.base.y, 0)
	if chamber_mat != null: chamber_mat.albedo_color = Color.WHITE.lerp(SOOT_TINT, ov.dome_soot if ov.def.feeds else 0.0)
	if oven_light != null:
		var flick: float = 1.0 + (0.12 * sin(time * 11.0) + 0.08 * sin(time * 27.0) if not flames.is_empty() else 0.0)
		var heat: float = clamp((ov.dome - 100.0) / 380.0, 0.0, 1.3) if ov.def.feeds else 1.0
		oven_light.light_energy = (0.3 + 1.2 * heat) * flick

## between services: a wood oven lit this morning stands open with its fire going; after close its fire burns down to
## embers on the open hearth till its door is shut on them for the night; one left open all night is still open in the
## morning, one shut stays shut till it is lit
func _sync_closed_oven() -> void:
	if fire_oven == null: return
	var L: Dictionary = Game.s.get("oven_lit", {})
	var night: Dictionary = Game.s.get("oven_night", {})
	var lit: bool = int(L.get("day", -1)) == Game.s.day and Game.s.phase == "morning"
	if Story.role() == "pizzaiolo" and Game.s.phase == "morning": lit = true
	var left_open: bool = Story.role() != "pizzaiolo" and not night.is_empty() and float(night.get("shut", -1.0)) < 0.0
	if not lit and left_open and Game.s.phase != "morning" and int(night.get("day", -1)) == Game.s.day:
		oven_door.visible = false                  # tonight's embers, glowing less as they die
		oven_light.visible = true
		for n in log_nodes: n.visible = false
		if embers != null: embers.visible = true
		fire_oven.logs = []
		fire_oven.coals = clampf(exp(-(Stock.abs_min() - float(night.at)) / 90.0), 0.0, 1.0)
		fire_oven.dome = Oven.left_at()
		fire_oven.dome_soot = 0.0
		_sync_fire(fire_oven)
		return
	oven_door.visible = not lit and not left_open
	oven_light.visible = lit
	for f in flames: f.node.visible = lit
	for n in log_nodes: n.visible = false
	if embers != null: embers.visible = lit
	if not lit:
		fire_oven.logs = []                        # (no fire: nothing to hear through an open mouth)
		fire_oven.coals = 0.0
		if chamber_mat != null: chamber_mat.albedo_color = Color.WHITE
		return
	if fire_oven.logs.size() < 2: fire_oven.add_log(2.0)
	fire_oven.step(get_process_delta_time(), 1.0)
	fire_oven.dome = Oven.morning_dome()
	fire_oven.dome_soot = Oven.morning_soot()
	_sync_fire(fire_oven)

func _mk_oven(r: Node3D, kind: String) -> void:
	var col := Color("4a4a4a") if kind == "electric" or kind == "gas" else Color("8a4b32")
	_box(Vector3(0.6, 0.6, 1.3), Vector3(1.35, 0.3, 0.2), Color("3a3a3a"), r)                 # stand
	_box(Vector3(0.6, 1.0, 1.3), Vector3(1.35, 1.1, 0.2), col, r, 0.8)                      # body
	if kind == "wood" or kind == "rotary": _cyl(0.16, 0.6, Vector3(1.4, 1.9, 0.2), Color("555555"), r)   # flue

func _prep() -> void:
	_prop("prep", Vector3.ZERO, _mk_prep)
	if svc != null:
		var s := FPSurface.new()
		s.setup("prep", ctrls.prep, Vector2i(820, 600), Vector2(0.86, 0.63), false)
		s.position = Vector3(-1.6, 1.42, -0.42)
		s.rotation_degrees.y = 90
		add_child(s)
		surfaces.prep = s
	else:
		# between services the tablet shows the day's prep list (in service it is the live prep surface)
		# (top-aligned, from just inside the top of what the morning prep view takes in, so no line is cut off)
		prep_screen = _label("", Vector3(-1.597, 1.47, -0.42), 26, Color("f3efe4"), self, 0.001)
		prep_screen.rotation_degrees.y = 90
		prep_screen.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		prep_screen.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		prep_screen.width = 780
		prep_screen.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		prep_screen.line_spacing = 2
	crates = _prop("crates", CRATES_AT, _mk_crates)
	_tappable(crates, Vector3(0.66, 0.7, 0.42), Vector3(-0.085, 0.35, 0), {"kind": "job", "job": "crates"})     # (clear of the fridge's)

## the prep list as the tablet shows it: what is left to prep for today (or, in the evening, for tomorrow)
func _prep_text(morning: bool) -> String:
	var rows := Day.prep_list(Game.s.day if morning else Game.s.day + 1)
	var lines := ["PREP LIST · %s" % ("today" if morning else "for tomorrow"), ""]
	var left := 0.0
	for row in rows:
		var nm: String = Data.ING[row.id].name
		if row.get("block", "") != "": lines.append("x  %s: %s" % [nm, row.block])
		elif row.raw > 0.5:
			lines.append("-  %s: %s to prep" % [nm, Stock.amount(row.id, row.raw)])
			left += row.minutes
		else: lines.append("ok  %s" % nm)
	if rows.is_empty(): lines.append("Nothing to prep.")
	elif left > 0.0: lines.append("\nAbout %d min of prep. Tap the counter to start." % int(ceil(left)))
	else: lines.append("\nAll prepped.")
	return "\n".join(lines.slice(0, 12))

func _mk_prep(r: Node3D) -> void:
	_box(Vector3(0.62, 0.88, 1.3), Vector3(-1.32, 0.44, -0.45), Color("aab1b5"), r, 0.35, 0.7)
	_box(Vector3(0.64, 0.04, 1.32), Vector3(-1.32, 0.9, -0.45), Color("c9ccce"), r, 0.3, 0.6)
	for i in 3: _cyl(0.09, 0.2, Vector3(-1.38, 1.02, -0.9 + i * 0.22), Color("f4f4f2"), r)        # tubs
	_box(Vector3(0.5, 0.18, 0.4), Vector3(-1.32, 0.84, 0.0), Color("b8bec2"), r, 0.2, 0.8)     # sink

func _mk_crates(r: Node3D) -> void:
	_box(Vector3(0.5, 0.3, 0.38), Vector3(0, 0.15, 0), Color("9c7a4e"), r)
	_box(Vector3(0.45, 0.28, 0.35), Vector3(0.05, 0.44, 0.02), Color("8a6a40"), r)

## the van or kiosk looks out over a street
func _street() -> void:
	shell.append(_prop("street", Vector3.ZERO, _mk_street))

func _mk_street(r: Node3D) -> void:
	_box(Vector3(40, 0.1, 40), Vector3(0, ground_y - 0.05, -21.2), Color("6d6f70"), r)          # road
	_box(Vector3(40, 0.06, 4.5), Vector3(0, ground_y + 0.03, -3.4), Color("a29d95"), r)         # pavement
	var cols := [Color("b5654a"), Color("d8c39a"), Color("7a8aa0"), Color("c9a27a"), Color("8a9a7a")]
	for i in 7:
		var h: float = 5.0 + (i * 37 % 5)
		_box(Vector3(5.6, h, 3.0), Vector3(-17.0 + i * 5.7, ground_y + h / 2.0, -17.0), cols[i % cols.size()], r)
	_cyl(0.06, 3.2, Vector3(2.6, ground_y + 1.6, -2.6), Color("333333"), r)

## the day's weather outside the hatch (Weather): the sky grey in rain, dark in a storm, white with snow; rain or snow
## falling over the street (a van or a kiosk; a restaurant hears it on the windows)
var precip: CPUParticles3D = null
var weather := "cloud"                                # (the day's, read once)
func _weather_outside() -> void:
	var k := Weather.kind()
	weather = k
	if dine: return
	env.background_color = {"rain": Color("98a3ac"), "storm": Color("6f7880"), "snow": Color("cdd4da"), "cold": Color("b4c4d2"), "cloud": Color("aebfcc")}.get(k, Color("9cc6e8"))
	if k in ["rain", "storm", "snow", "cloud", "cold"]:
		for c in get_children():
			if c is DirectionalLight3D: c.light_energy *= 0.6 if k == "storm" else 0.8
	if not k in ["rain", "storm", "snow"]: return
	var snow := k == "snow"
	var p := CPUParticles3D.new()
	p.name = "Precipitation"
	p.amount = 260 if snow else (700 if k == "storm" else 450)
	p.lifetime = 4.5 if snow else 0.6
	p.preprocess = p.lifetime                         # (already falling when you get there)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(3.6, 0.1, 2.6)
	p.position = Vector3(0, ground_y + 3.3, -4.0)
	p.direction = Vector3(0.12 if k == "storm" else 0.04, -1, 0)
	p.spread = 25.0 if snow else 2.0
	p.initial_velocity_min = 0.5 if snow else 6.5
	p.initial_velocity_max = 0.9 if snow else 8.0
	p.gravity = Vector3(0.05, -0.35, 0) if snow else Vector3(0, -9.8, 0)
	var q := QuadMesh.new()
	q.size = Vector2(0.035, 0.035) if snow else Vector2(0.01, 0.24)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(1, 1, 1, 0.9) if snow else Color(0.86, 0.92, 1.0, 0.42)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED if snow else BaseMaterial3D.BILLBOARD_FIXED_Y
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	q.material = m
	p.mesh = q
	add_child(p)
	precip = p
	shell.append(p)                                   # (hidden with the street in AR's camera mode)

## shops and restaurants look out over the dining room from the pass
func _dining_room() -> void:
	shell.append(_prop("dining", Vector3.ZERO, _mk_dining))
	for i in 3:
		var l := OmniLight3D.new()
		l.position = Vector3(-1.5 + i * 2.0, 2.7, -4.0 - i * 3.0)
		l.omni_range = 6.0
		l.light_energy = 1.1
		l.light_color = Color("ffd9a8")
		add_child(l)
	for tb in (svc.tables if svc != null else _closed_tables()):
		var root := _prop("table", _to3d(tb.pos), _mk_table)
		var plates := Node3D.new()
		root.add_child(plates)
		for k in 2: _cyl(0.15, 0.02, Vector3(-0.17 + k * 0.34, 0.78, 0), Color("f6f2ea"), plates)
		var dirt := Node3D.new()
		root.add_child(dirt)
		_cyl(0.13, 0.02, Vector3(0.1, 0.78, 0.1), Color("c9c2b0"), dirt)
		_box(Vector3(0.08, 0.02, 0.05), Vector3(-0.15, 0.79, -0.1), Color("8a7a60"), dirt)
		_tappable(root, Vector3(1.0, 0.9, 1.0), Vector3(0, 0.45, 0), {"kind": "table", "i": tb.i})
		table_nodes.append({"root": root, "plates": plates, "dirt": dirt, "tb": tb})

func _mk_dining(r: Node3D) -> void:
	_box(Vector3(14, 0.1, 13), Vector3(0, -0.05, -7.6), Color("8a6a4a"), r)                     # floor
	_box(Vector3(14, 3.0, 0.1), Vector3(0, 1.5, -14.1), Color("d8cbb4"), r)                      # far wall
	_box(Vector3(0.1, 3.0, 13), Vector3(-5.2, 1.5, -7.6), Color("cfc2ab"), r)
	_box(Vector3(0.1, 3.0, 13), Vector3(4.2, 1.5, -7.6), Color("cfc2ab"), r)
	_box(Vector3(14, 0.1, 13), Vector3(0, 3.0, -7.6), Color("efe9df"), r)

func _mk_table(r: Node3D) -> void:
	_box(Vector3(0.8, 0.05, 0.8), Vector3(0, 0.74, 0), Color("7a5a3a"), r)
	_cyl(0.05, 0.72, Vector3(0, 0.36, 0), Color("333333"), r)
	for k in 4:
		var a := Vector2(0.62, 0).rotated(k * PI / 2.0)
		_box(Vector3(0.38, 0.45, 0.38), Vector3(a.x, 0.225, a.y), Color("5a4030"), r)

## the tables of the dining room when no service is running (laid out the way service lays them out)
func _closed_tables() -> Array:
	var out := []
	var n := Game.calc_tables()
	if n <= 0: return out
	var cols := int(ceil(sqrt(n * 1.9)))
	var rows := int(ceil(float(n) / cols))
	var cw := 430.0 / cols
	var ch := 235.0 / rows
	for i in n: out.append({"i": i, "pos": Vector2(195 + cw * (i % cols + 0.5), 22 + ch * (i / cols + 0.5)), "party": null, "dirty": false})
	return out

# ---------- the back of house: everything you do between services is something in the room ----------
## A job you tap: a StaticBody3D with {"kind": "job", "job": <name>}. Nothing floats over it: how it stands shows on the
## thing itself (_sync_jobs). Between services the KitchenScreen runs the job (KitchenScreen.job); during service most
## of them wait.
func _job(job: String, node: Node3D, size: Vector3, offset: Vector3) -> void:
	_tappable(node, size, offset, {"kind": "job", "job": job})
	job_nodes[job] = node

func _back_of_house() -> void:
	# the fridge, with its thermometer, against the back wall
	var fr := _prop("fridge", Vector3(-0.6, 0, 0.855), _mk_fridge)
	_job("stores", fr, Vector3(0.7, 2.0, 0.82), Vector3(0, 1.0, 0))
	# its condensing unit on top, behind the louvred grille: the coil you clean (Upkeep)
	var grille := Node3D.new()
	grille.name = "CoilGrille"
	grille.position = Vector3(0.07, 1.87, -0.39)
	fr.add_child(grille)
	_job("coil", grille, Vector3(0.48, 0.1, 0.06), Vector3.ZERO)
	# the controller's display on top of the door (the cabinet's temperature in red figures) and the dust on the coil
	fridge_led = _led(fr.find_child("temp_display", true, false) as Node3D)
	var cp := fr.find_child("coil", true, false) as Node3D
	coil_dust = _dust(cp if cp != null else grille)
	var th := _prop("thermometer", Vector3(-0.43, 1.45, 0.44), _mk_thermo)
	_job("temp_fridge", th, Vector3(0.14, 0.14, 0.08), Vector3.ZERO)
	thermo_needle = th.find_child("temp_needle", true, false) as Node3D
	if Stock.store_cap("freezer") > 0:
		var fz := _prop("freezer", Vector3(1.25, 0, 1.0), _mk_freezer)
		_job("freezer", fz, Vector3(0.74, 0.88, 0.58), Vector3(0, 0.44, 0))       # lift the lid: what to take out to thaw
		var tp := fz.find_child("temp_display", true, false) as Node3D
		if tp == null:
			tp = Node3D.new()
			tp.position = Vector3(0.25, 0.66, -0.29)
			fz.add_child(tp)
		_job("temp_freezer", tp, Vector3(0.13, 0.07, 0.06), Vector3(0.012, 0, 0))   # its controller: the temperature log
		freezer_led = _led(fz.find_child("temp_display", true, false) as Node3D)
		freezer_frost = _frost(fz)
	# the dry store shelves
	var dry := _prop("drystore", Vector3(0.42, 0, 1.045), _mk_dry)
	_job("dry", dry, Vector3(0.95, 1.9, 0.47), Vector3(0, 0.95, 0))
	# cleaning: the kitchen's mop bucket in the back corner by the door, under the extinguisher; the spray for the front
	# by the hatch
	var mop := _prop("mop", MOP_AT, _mk_mop)
	_job("clean_boh", mop, Vector3(0.58, 0.84, 0.34), Vector3(0, 0.42, 0))
	var mp := mop.find_child("mop", true, false) as Node3D
	if mp != null: mop_rest = {"node": mp, "parent": mp.get_parent(), "xform": mp.transform}
	# the dirt on the floor (as dirty as the kitchen is), mopped up with the mop in a headset
	floor_dirt = FloorDirt.new()
	floor_dirt.name = "FloorDirt"
	add_child(floor_dirt)
	floor_dirt.sync(Hygiene.level("boh"), int(Game.s.day))
	var spray := _prop("spray", Vector3(0.72, 0.92, -0.42), _mk_spray)
	_job("clean_foh", spray, Vector3(0.14, 0.26, 0.14), Vector3(0, 0.12, 0))
	# pest control: the carton of traps on the floor by the back door's hinge, where mice come in
	var trap := _prop("trapbox", TRAPS_AT, _mk_trapbox)
	_job("traps", trap, Vector3(0.28, 0.2, 0.13), Vector3(0, 0.09, 0))
	# pizza boxes: the folded ones on the shelf over the side counter, in two columns (as many as you have folded, one
	# on another), the flat ones in their bundle on edge by the dry store (thicker the more you have)
	var bx := _prop("boxes", BOXES_AT, _mk_boxshelf)
	if not job_nodes.has("boxes_folded"):              # a model: one folded box is the part folded_mesh
		var one := bx.find_child("folded_mesh", true, false) as MeshInstance3D
		var c0 := bx.find_child("folded", true, false) as Node3D
		var c1 := bx.find_child("col1", true, false) as Node3D
		if one != null and c0 != null and c1 != null: job_nodes.boxes_folded = _stack(one, [c0, c1], BOX_H, BOX_COL)
	var bun := _prop("box_bundle", BUNDLE_AT, _mk_bundle)
	job_nodes.boxes_flat = bun
	_job("boxes", bx, Vector3(0.72, 0.66, 0.36), Vector3(0, 0.33, 0))
	# the sink, with the dirty tubs in it (and a bag of something frozen under the cold tap, when you forgot to take it
	# out last night)
	var sink := Node3D.new()
	sink.position = Vector3(-1.32, 0.93, 0.0)
	add_child(sink)
	_job("wash", sink, Vector3(0.55, 0.3, 0.45), Vector3.ZERO)
	thaw_bag = Node3D.new()                     # under the tap: the bag, and the cold water running onto it
	thaw_bag.position = Vector3(-0.1, -0.19, 0.1)                 # on the bowl's floor (y 0.72), under the spout
	thaw_bag.visible = false
	sink.add_child(thaw_bag)
	var bag := MeshInstance3D.new()
	var pillow := SphereMesh.new()
	pillow.radius = 0.5
	pillow.height = 1.0
	bag.mesh = pillow
	bag.scale = Vector3(0.2, 0.04, 0.15)
	bag.rotation_degrees.y = 12.0
	var bm := StandardMaterial3D.new()
	bm.albedo_color = Color(0.85, 0.6, 0.55)
	bm.roughness = 0.12
	bm.metallic_specular = 0.9
	bag.material_override = bm
	bag.name = "Bag"
	thaw_bag.add_child(bag)
	var stream := MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = 0.004
	cy.bottom_radius = 0.006
	cy.height = 0.395
	cy.radial_segments = 8
	stream.mesh = cy
	stream.position = Vector3(-0.02, 0.2175, 0.02)               # from the spout (y 1.155) to the bag
	var wm := StandardMaterial3D.new()
	wm.albedo_color = Color(0.8, 0.9, 1.0, 0.45)
	wm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wm.roughness = 0.05
	stream.material_override = wm
	thaw_bag.add_child(stream)
	# the prep tubs and what is left to prep
	var tubs := Node3D.new()
	tubs.position = Vector3(-1.38, 0.92, -0.68)
	add_child(tubs)
	_job("prep", tubs, Vector3(0.3, 0.3, 0.7), Vector3(0, 0.12, 0))
	# the dough: the mixer (or bowl) and the proving trays
	var mx := _prop("mixer" if int(Game.s.upg.mixer) > 0 else "bowl", Vector3(-1.325, 0.92, -0.93), _mk_mixer.bind(int(Game.s.upg.mixer) > 0))
	_job("dough", mx, Vector3(0.36, 0.55, 0.36), Vector3(0, 0.25, 0))
	var fl := mx.find_child("fault_lamp", true, false) as Node3D
	mixer_lamp = _lamp(fl, Color("ff2a1a")) if fl != null else null
	var trays := _prop("dough_trays", TRAYS_AT, _mk_trays)
	_job("dough_trays", trays, Vector3(0.3, 0.32, 0.4), Vector3(0, 0.16, 0))
	# the box open on the bench: the balls out of the fridge tempering are in it (six to a box)
	var tray := _prop("dough_tray", TRAY_AT, _mk_tray)
	job_nodes.dough_tray = tray
	var ball := tray.find_child("ball_mesh", true, false) as MeshInstance3D
	if ball != null and not job_nodes.has("dough_balls"):
		var pts: Array = []
		for k in 6:
			var b := tray.find_child("ball%d" % k, true, false) as Node3D
			if b != null: pts.append(b)
		job_nodes.dough_balls = _stack(ball, pts, 0.0, 1)
	_ball_xf()
	# the opening checklist on its clipboard, and the sign at the hatch
	var cb := _prop("clipboard", Vector3(-0.98, 1.55, -1.08), _mk_clipboard)
	if dine:            # a restaurant is open above the counters: the clipboard hangs from the pass's header on strings
		for x in [-0.08, 0.08]: _string(cb, Vector3(x, 0.15, -0.004), Vector3(x * 0.7, 0.42, -0.004))
	_job("checklist", cb, Vector3(0.26, 0.34, 0.06), Vector3.ZERO)
	# the paperwork rack on the left wall, above the sink by the back door: one cell for each page you run the place with
	var ph := _prop("pigeonholes", PAPERS_AT, _mk_pigeonholes)
	ph.rotation_degrees.y = 90.0
	for i in PAPERS.size():
		_tappable(ph, Vector3(PH.cw, PH.ch, PH.d), _ph_cell(i), {"kind": "job", "job": "paper_" + PAPERS[i]})
	job_nodes.papers = ph
	# the telephone (phone orders) and the delivery app's tablet, on the right wall above the side counter
	wall_phone = _prop("wallphone", PHONE_AT, _mk_wallphone)
	wall_phone.rotation_degrees.y = -90.0
	_tappable(wall_phone, Vector3(0.2, 0.26, 0.12), Vector3(0, 0, 0.05), {"kind": "phone"})
	_setup_handset()
	app_tablet = _prop("apptablet", TABLET_AT, _mk_apptablet)
	app_tablet.rotation_degrees.y = -90.0
	_tappable(app_tablet, Vector3(0.27, 0.2, 0.06), Vector3(0, 0, 0.02), {"kind": "tablet"})
	if Game.level != null: _setup_lever()
	tablet_text = _label("", Vector3(0, 0.0, 0.022), 30, Color("9ff0b0"), app_tablet, 0.0008)
	tablet_text.width = 280
	tablet_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var sign := _prop("sign", Vector3(0.58, 1.66, -1.06), _mk_sign)
	sign_text = _label("", Vector3(0, 0.0, 0.04), 44, Color("f4c64f"), sign, 0.0016)
	# the clock above the pass: tap it to clock in (open up), to clock out early in service, and to clock out at night
	var clk := _prop("timeclock", CLOCK_AT, _mk_clock)
	_job("open", clk, Vector3(0.3, 0.3, 0.1), Vector3(0, 0, 0.04))
	clock_hands = [clk.find_child("hand_h", true, false), clk.find_child("hand_m", true, false)]

var fridge_led: Label3D                 # the fridge controller's display
var freezer_led: Label3D                # the freezer's
var thermo_needle: Node3D               # the needle of the dial thermometer on the fridge door
var coil_dust: MeshInstance3D           # the dust on the fridge's condenser coil
var freezer_frost: MultiMeshInstance3D  # ice growing out of the chest freezer's lid seal
var thaw_bag: Node3D                    # a bag of frozen food thawing under cold water in the sink
var mixer_lamp: MeshInstance3D          # the mixer's red fault lamp

## a controller's display at the point `at` (its face toward -Z): red seven-segment-ish figures, dark when off
func _led(at: Node3D) -> Label3D:
	if at == null: return null
	var l := _label("", Vector3(0, 0, -0.0005), 30, Color("ff3a2a"), at, 0.0007)
	l.rotation_degrees.y = 180.0
	l.double_sided = false
	return l

## the ice that grows out of a chest freezer's lid seal as the frost inside builds up (Upkeep.frost): a lumpy white
## crust along the front, which holds the lid off its seal
func _frost(fz: Node3D) -> MultiMeshInstance3D:
	var at := fz.find_child("frost", true, false) as Node3D
	var mi := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var lump := SphereMesh.new()
	lump.radius = 0.006
	lump.height = 0.008
	lump.radial_segments = 8
	lump.rings = 4
	mm.mesh = lump
	mm.instance_count = 56
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 56:
		var x := rng.randf_range(-0.35, 0.35)
		var k := rng.randf_range(0.5, 1.3)
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(k * rng.randf_range(2.0, 4.0), k, k * 0.7)),
			Vector3(x, rng.randf_range(-0.003, 0.002), rng.randf_range(-0.0015, 0.0015))))
	mi.multimesh = mm
	var mt := StandardMaterial3D.new()
	mt.albedo_color = Color("f4f9fc")
	mt.roughness = 0.25
	mt.emission_enabled = true                  # ice catches the light: it reads white against the white cabinet
	mt.emission = Color("dfeef7")
	mt.emission_energy_multiplier = 0.25
	mi.material_override = mt
	mi.visible = false
	if at != null: at.add_child(mi)
	else:
		mi.position = Vector3(0, 0.797, -0.283)
		fz.add_child(mi)
	return mi

## the dust on a condenser coil's grille at `at` (facing -Z): fluff in the slots, thicker the longer since it was cleaned
func _dust(at: Node3D) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.46, 0.075)
	m.mesh = q
	m.position = Vector3(0, 0, -0.003)
	m.rotation_degrees.y = 180.0
	var mt := StandardMaterial3D.new()
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var nz := NoiseTexture2D.new()
	nz.width = 192
	nz.height = 32
	var fn := FastNoiseLite.new()
	fn.frequency = 0.16
	nz.noise = fn
	mt.albedo_texture = nz
	mt.albedo_color = Color(0.86, 0.83, 0.76, 0.0)
	mt.roughness = 1.0
	m.material_override = mt
	m.visible = false
	at.add_child(m)
	return m

func _mk_fridge(r: Node3D) -> void:
	_box(Vector3(0.66, 1.86, 0.66), Vector3(0, 0.93, 0), Color("eef1f2"), r, 0.3, 0.2)
	_box(Vector3(0.6, 1.76, 0.02), Vector3(0, 0.95, -0.34), Color("f7f8f8"), r, 0.25, 0.1)
	_box(Vector3(0.03, 0.5, 0.04), Vector3(0.24, 1.1, -0.37), Color("9aa3a8"), r, 0.3, 0.8)

func _mk_freezer(r: Node3D) -> void:
	_box(Vector3(0.6, 0.86, 0.45), Vector3(0, 0.43, 0), Color("e3eef5"), r, 0.3, 0.2)
	_box(Vector3(0.6, 0.04, 0.45), Vector3(0, 0.88, 0), Color("cfdde6"), r)

func _mk_thermo(r: Node3D) -> void:
	var dial := _cyl(0.05, 0.02, Vector3.ZERO, Color("f2f2f2"), r)
	dial.rotation_degrees.x = 90

func _mk_dry(r: Node3D) -> void:
	var steel := Color("b8bec2")
	for y in [0.1, 0.6, 1.1, 1.6]: _box(Vector3(0.9, 0.03, 0.4), Vector3(0, y, 0), steel, r, 0.3, 0.7)
	for x in [-0.44, 0.44]: _box(Vector3(0.03, 1.8, 0.4), Vector3(x, 0.9, 0), steel, r, 0.3, 0.7)
	for i in 3: _box(Vector3(0.24, 0.32, 0.22), Vector3(-0.28 + i * 0.28, 0.28, 0), Color("e8dcc0"), r)      # flour sacks
	for i in 5: _cyl(0.05, 0.12, Vector3(-0.32 + i * 0.16, 0.68, 0), Color("c9452f"), r)                   # tins
	for i in 4: _box(Vector3(0.14, 0.2, 0.12), Vector3(-0.3 + i * 0.2, 1.21, 0), Color("6b8f3a"), r)        # jars and packets

func _mk_mop(r: Node3D) -> void:
	_box(Vector3(0.57, 0.36, 0.34), Vector3(0, 0.25, 0), Color("e8c23a"), r)
	_box(Vector3(0.24, 0.2, 0.26), Vector3(0.145, 0.53, 0), Color("5d6770"), r)
	var mp := Node3D.new()                              # the mop (as the model has it: 'mop', its head at the origin)
	mp.name = "mop"
	mp.position = Vector3(0.155, 0.21, 0.0)
	mp.rotation_degrees.x = 6.4
	r.add_child(mp)
	_cyl(0.012, 1.2, Vector3(0, 0.81, 0), Color("9aa0a3"), mp)
	_box(Vector3(0.15, 0.13, 0.23), Vector3(0, 0.065, 0), Color("dfe6e8"), mp)

func _mk_spray(r: Node3D) -> void:
	_cyl(0.035, 0.16, Vector3(0, 0.08, 0), Color("4a9ad9"), r)
	_box(Vector3(0.05, 0.05, 0.04), Vector3(0.01, 0.18, 0), Color("ffffff"), r)

func _mk_trapbox(r: Node3D) -> void:
	_box(Vector3(0.24, 0.1, 0.11), Vector3(0, 0.05, 0), Color("c9a36a"), r)

func _mk_boxshelf(r: Node3D) -> void:
	_box(Vector3(0.72, 0.02, 0.36), Vector3(0, -0.01, 0), Color("b8bec2"), r, 0.3, 0.7)
	var cols: Array = []
	for x in [-0.18, 0.18]:
		var c := Node3D.new()
		c.position = Vector3(x, 0, 0.01)
		r.add_child(c)
		cols.append(c)
	var one := _box(Vector3(0.318, BOX_H, 0.318), Vector3(0, BOX_H / 2.0, 0), Color("c9a36a"), cols[0])
	job_nodes.boxes_folded = _stack(one, cols, BOX_H, BOX_COL)

func _mk_bundle(r: Node3D) -> void:
	_box(Vector3(0.1, 0.5, 0.8), Vector3(0.05, 0.25, 0), Color("c9a36a"), r)

## copies of a model's part, drawn in one call however many there are (a MultiMesh), the part itself hidden: on each of
## the points (siblings; the part hangs under the first), per of them one on another, h apart. visible_instance_count
## says how many show: the first point's fill first
func _stack(part: MeshInstance3D, points: Array, h: float, per: int) -> MultiMeshInstance3D:
	var host := (points[0] as Node3D).get_parent() as Node3D
	var up: Vector3 = host.global_transform.basis.inverse() * Vector3(0, h, 0)
	var off: Transform3D = part.transform if part.get_parent() == points[0] else (points[0] as Node3D).transform.affine_inverse() * host.global_transform.affine_inverse() * part.global_transform
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = part.mesh
	mm.instance_count = points.size() * per
	for c in points.size():
		for i in per:
			var t: Transform3D = (points[c] as Node3D).transform * off
			t.origin += up * i
			mm.set_instance_transform(c * per + i, t)
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = part.material_override
	host.add_child(mi)
	part.visible = false
	return mi

func _mk_mixer(r: Node3D, mixer: bool) -> void:
	if mixer:
		_box(Vector3(0.3, 0.08, 0.34), Vector3(0, 0.04, 0), Color("d9dcdc"), r, 0.3, 0.5)
		_box(Vector3(0.1, 0.45, 0.12), Vector3(0, 0.27, 0.11), Color("d9dcdc"), r, 0.3, 0.5)
		_box(Vector3(0.26, 0.1, 0.32), Vector3(0, 0.5, 0.0), Color("d9dcdc"), r, 0.3, 0.5)
		_cyl(0.12, 0.18, Vector3(0, 0.17, -0.03), Color("c3c9cc"), r, 0.8)
	else:
		_cyl(0.16, 0.12, Vector3(0, 0.06, 0), Color("c3c9cc"), r, 0.8)

func _mk_trays(r: Node3D) -> void:
	for i in 3:
		_box(Vector3(0.3, 0.096, 0.4), Vector3(0, 0.05 + i * 0.1, 0), Color(0.9, 0.92, 0.95, 0.9), r, 0.4)

func _mk_tray(r: Node3D) -> void:
	_box(Vector3(0.4, 0.01, 0.3), Vector3(0, 0.005, 0), Color(0.9, 0.92, 0.95, 0.9), r, 0.4)
	var pts: Array = []
	for k in 6:
		var p := Node3D.new()
		p.position = Vector3(-0.127 + (k % 3) * 0.127, 0.012, -0.068 + (k / 3) * 0.136)
		r.add_child(p)
		pts.append(p)
	var one := _box(Vector3(0.11, 0.05, 0.11), Vector3(0, 0.025, 0), Color("efdcb6"), pts[0])
	job_nodes.dough_balls = _stack(one, pts, 0.0, 1)

## where each ball in the open box sits as it comes out of the fridge (tight and round); they relax as they warm
func _ball_xf() -> void:
	if not job_nodes.has("dough_balls"): return
	var mm: MultiMesh = job_nodes.dough_balls.multimesh
	var xf: Array = []
	for i in mm.instance_count: xf.append(mm.get_instance_transform(i))
	job_nodes.dough_ball_xf = xf
	job_nodes.dough_relax = 0.0

## the balls out on the side relax as they warm, spreading and settling lower; over-proved, they slump flat
func _relax_balls(bm: MultiMesh) -> void:
	if not job_nodes.has("dough_ball_xf"): return
	var o := Stock.out_state()
	var relax: float = clampf((float(o[1]) - Stock.FRIDGE_C) / (Stock.WORKS_C - Stock.FRIDGE_C), 0.0, 1.0) * 0.16 + minf(float(o[2]), 1.5) * 0.14
	if absf(relax - float(job_nodes.dough_relax)) < 0.01: return
	job_nodes.dough_relax = relax
	var b: float = bm.mesh.get_aabb().position.y         # (scaled about its underside, so it stays on the tray)
	var sc := Transform3D(Basis(), Vector3(0, b, 0)) * Transform3D(Basis.from_scale(Vector3(1.0 + relax, 1.0 - relax * 0.9, 1.0 + relax)), Vector3.ZERO) * Transform3D(Basis(), Vector3(0, -b, 0))
	for i in bm.instance_count: bm.set_instance_transform(i, (job_nodes.dough_ball_xf[i] as Transform3D) * sc)

## a thin string between two points in a node's space (they share a depth): what things hang from
func _string(parent: Node3D, a: Vector3, b: Vector3) -> void:
	var d := b - a
	var c := _cyl(0.0025, d.length(), (a + b) / 2.0, Color("cdbf9a"), parent)
	c.rotation.z = -atan2(d.x, d.y)

## the middle of the rack's cell i, in the rack's own space (its back on the wall, facing +Z)
func _ph_cell(i: int) -> Vector3:
	var rows := ceili(PAPERS.size() / float(PH.cols))
	var w: float = PH.cols * PH.cw + (PH.cols + 1) * PH.t
	var h: float = rows * PH.ch + (rows + 1) * PH.t
	return Vector3(-w / 2.0 + PH.t + PH.cw / 2.0 + (i % PH.cols) * (PH.cw + PH.t), h / 2.0 - PH.t - PH.ch / 2.0 - (i / PH.cols) * (PH.ch + PH.t), PH.d / 2.0)

func _mk_pigeonholes(r: Node3D) -> void:
	var rows := ceili(PAPERS.size() / float(PH.cols))
	_box(Vector3(PH.cols * PH.cw + (PH.cols + 1) * PH.t, rows * PH.ch + (rows + 1) * PH.t, PH.d), Vector3(0, 0, PH.d / 2.0), Color("b98a55"), r)
	for i in PAPERS.size(): _box(Vector3(0.1, 0.13, 0.02), _ph_cell(i) + Vector3(0, 0, 0.045), Color(["8e2a24", "f2cf3c", "2f6fb3", "6b1f2a", "6d7a82", "2f6b4a", "fbf8ef", "f3e6c8"][i]), r)

func _mk_wallphone(r: Node3D) -> void:
	_box(Vector3(0.17, 0.21, 0.05), Vector3(0, 0, 0.025), Color("f1e6cf"), r)
	var hs := Node3D.new()
	hs.name = "handset"
	hs.position = Vector3(-0.04, 0, 0.078)
	r.add_child(hs)
	_box(Vector3(0.05, 0.2, 0.04), Vector3(0, 0, -0.008), Color("e0533a"), hs)

# ---------- the wall telephone's handset ----------
## The handset lifts off the wall phone. In a headset you take it in your fist (grip) and hold it to your ear; on a
## screen a tap lifts it to your ear (and a tap on it, or the phone, puts it back). Lifted while the phone rings, you
## have answered: the caller talks while it is at your ear (in a headset the call waits while it is not), and once
## they have ordered you put it back (on a screen it goes back by itself). Put back before they have finished, they
## are gone. Let go of it away from the phone and it drops, off the hook, onto the trays under the phone (the caller
## waits). Nobody calling, it is the dial tone. Its
## coiled cord is drawn from the socket under the phone to the jack under the mouthpiece.
const HS_SOCKET := Vector3(-0.04, -0.112, 0.03)      # the cord's socket (the model's: in the phone's space)
const HS_JACK := Vector3(0, -0.104, 0)                # and its jack (in the handset's)
const HS_EAR := 0.3                                   # this near your head (metres), the handset is at your ear
const HS_HOOK := 0.3                                  # let go this near its cradle, it goes back on the hook
# dropped anywhere else, it lies on the dough trays under the phone (their top 1.11 m up), the earpiece toward you
const HS_DOWN := Transform3D(Basis(Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0)), Vector3(0.02, -0.37, 0.15))
var handset: Node3D = null
var hs_rest := Transform3D()          # its place in the cradle (in its parent's space)
var hs_state := "cradle"              # cradle / hand (a headset's) / ear (on a screen) / down (dropped, off the hook) / back (going back)
var hs_hand := -1                     # the hand holding it (in a headset)
var hs_t := 0.0                       # seconds since it went into this state
var hs_from := Transform3D()          # where it was then
var hs_call := false                  # lifting it answered a call
var hs_cord: MeshInstance3D = null
var hs_cord_at := []                  # the ends the cord was last drawn between (in the phone's space)

func _setup_handset() -> void:
	handset = wall_phone.find_child("handset", true, false) as Node3D
	if handset == null: return
	hs_rest = handset.transform
	_tappable(handset, Vector3(0.07, 0.22, 0.07), Vector3.ZERO, {"kind": "phone"})
	hs_cord = MeshInstance3D.new()
	hs_cord.name = "Cord"
	var cm := _mat(TOMATO_COL, 0.5)
	cm.cull_mode = BaseMaterial3D.CULL_DISABLED
	hs_cord.material_override = cm
	wall_phone.add_child(hs_cord)
	Art.places["ring"] = wall_phone
	for snd in ["pickup", "hangup", "voice", "dialtone"]: Art.places[snd] = handset

## true while the handset is off the hook
func hs_lifted() -> bool:
	return hs_state in ["hand", "ear", "down"]

## a tap on the phone (or the handset): on a screen it lifts the handset to your ear or puts it back; in a headset you
## take the handset in your hand instead
func _tap_phone() -> void:
	if XRRig.active:
		if not hs_lifted(): Kit.main.toast("Take the handset off the phone to answer (grip)")
		return
	if hs_state == "ear": _hs_hang_up()
	else: _hs_lift(-1)

## lift the handset: into hand i in a headset, to your ear on a screen (i -1). Ringing, you have answered; busy with
## something else, you cannot (false)
func _hs_lift(i: int) -> bool:
	if svc != null and not svc.busy.is_empty() and not svc.on_call():
		svc.is_free()                                  # (says what you are doing)
		return false
	hs_from = handset.global_transform
	hs_t = 0.0
	hs_state = "ear" if i < 0 else "hand"
	hs_hand = i
	Art.sfx("pickup")
	if i >= 0: XRRig.pulse(i, 0.5, 0.05)
	else: Art.buzz(30)
	hs_call = false
	if svc != null and svc.on_call(): hs_call = true
	elif svc != null and svc.phones.size() > 0:
		svc.answer_phone()
		hs_call = svc.on_call()
	if not hs_call and i < 0: Kit.main.toast("Just the dial tone: nobody is calling")
	return true

## in a headset: hand i takes the handset (off the hook, from your other hand, or where it was dropped)
func _hs_take(i: int) -> void:
	if hs_state == "hand" and hs_hand == i: return
	if hs_state == "hand" and hs_hand >= 0: xr_held[hs_hand] = null
	elif hs_state != "down" and not _hs_lift(i): return
	XRRig.pulse(i, 0.4, 0.04)
	hs_from = handset.global_transform
	hs_t = 0.0
	hs_state = "hand"
	hs_hand = i
	xr_held[i] = {"kind": "handset", "node": null}

## let go of in a headset: by its cradle it goes back on the hook (hanging up); anywhere else it drops, off the hook
func _hs_let_go() -> void:
	var rest: Transform3D = (handset.get_parent() as Node3D).global_transform * hs_rest
	if handset.global_position.distance_to(rest.origin) < HS_HOOK: _hs_hang_up()
	else: _hs_drop()

func _hs_drop() -> void:
	hs_from = handset.global_transform
	hs_t = 0.0
	hs_state = "down"
	hs_hand = -1

## put the handset back on the hook: a call not finished is a caller lost
func _hs_hang_up() -> void:
	if svc != null and svc.on_call(): svc.hang_up()
	hs_from = handset.global_transform
	hs_t = 0.0
	hs_state = "back"
	hs_hand = -1
	hs_call = false

## the handset in hand i's fist (worked out in the controller's grip frame, as the peel is): the grip through your fist,
## the earpiece up by your thumb, its holes toward your head
func _hs_in_hand(i: int) -> Transform3D:
	var vh := _vr_hand(i)
	var grip: Transform3D
	if vh != null:
		grip = vh.global_transform * Transform3D(Basis(Vector3(0, 0, 1), deg_to_rad(90.0 if i == 1 else -90.0)), Vector3.ZERO).affine_inverse()
	else:
		var h: Dictionary = XRRig.hand(i)
		grip = xr_origin() * (h.get("palm", h.get("aim", Transform3D())) as Transform3D)
	var b := Basis(Vector3(0, -1, 0), Vector3(0, 0, -1), Vector3(1, 0, 0)) if i == 0 else Basis(Vector3(0, 1, 0), Vector3(0, 0, -1), Vector3(-1, 0, 0))
	return grip * Transform3D(b, Vector3.ZERO)

## where your head is in the kitchen
func _head_at() -> Vector3:
	return (xr_origin() * XRRig.head()).origin if XRRig.active else cam.global_position

## (on a screen) the handset at your ear: low in the corner of your view, the earpiece up and back toward your ear
func _hs_at_ear() -> Transform3D:
	var y := Vector3(0.25, 0.8, 0.55).normalized()
	var z := (Vector3.RIGHT - y * y.x).normalized()
	return cam.global_transform * Transform3D(Basis(y.cross(z), y, z), Vector3(0.23, -0.14, -0.27))

## each frame: the handset where it is (in the cradle, in your hand, at your ear, dropped, going back), its cord,
## the voice on the line (or the dial tone), and whether the caller is waiting for you to listen
func _handset(dt: float) -> void:
	if handset == null or not is_instance_valid(handset): return
	hs_t += dt
	var on_call: bool = svc != null and svc.on_call()
	match hs_state:
		"hand":
			if not XRRig.active or hs_hand < 0 or xr_held[hs_hand] == null or xr_held[hs_hand].kind != "handset": _hs_drop()
			else: handset.global_transform = hs_from.interpolate_with(_hs_in_hand(hs_hand), smoothstep(0.0, 0.12, hs_t))
		"ear":
			handset.global_transform = hs_from.interpolate_with(_hs_at_ear(), smoothstep(0.0, 0.3, hs_t))
			# the call over (they have ordered, or it was the dial tone), it goes back by itself
			if (hs_call and not on_call and hs_t > 0.4) or (not hs_call and hs_t > 2.0): _hs_hang_up()
		"down":
			# dropped: it falls onto the dough trays under the phone and lies there on its side, off the hook
			handset.global_transform = hs_from.interpolate_with(wall_phone.global_transform * HS_DOWN, smoothstep(0.0, 0.3, hs_t))
			if hs_t >= 0.3 and hs_t - dt < 0.3: Art.sfx("pickup")              # (it clatters down)
		"back":
			var k := smoothstep(0.0, 0.25, hs_t)
			handset.global_transform = hs_from.interpolate_with(handset.get_parent().global_transform * hs_rest, k)
			if hs_t >= 0.25:
				handset.transform = hs_rest
				hs_state = "cradle"
				Art.sfx("hangup")
				Art.buzz(40)
	_hs_cord()
	var off := hs_lifted()
	var near := XRRig.active and hs_state == "hand" and handset.global_position.distance_to(_head_at()) < HS_EAR
	if svc != null: svc.ear_away = on_call and XRRig.active and off and not near
	Art.loop("voice", (0.0 if not (off and on_call) else (1.0 if near else 0.6 if XRRig.active else 0.7)), dt)
	Art.loop("dialtone", 0.45 if off and not on_call else 0.0, dt)

## the coiled cord from the socket to the handset's jack (drawn again only when the handset has moved): a curve that
## hangs between them (less as it is pulled straight) with the coil wound round it, thinner as it stretches
func _hs_cord() -> void:
	var a := HS_SOCKET
	var inv := wall_phone.global_transform.affine_inverse()
	var b: Vector3 = inv * (handset.global_transform * HS_JACK)
	var bd: Vector3 = (inv.basis * (handset.global_transform.basis * Vector3.DOWN)).normalized()
	if hs_cord_at.size() == 2 and (hs_cord_at[0] as Vector3).distance_to(b) < 0.002 and (hs_cord_at[1] as Vector3).distance_to(bd) < 0.02: return
	hs_cord_at = [b, bd]
	var down: Vector3 = (inv.basis * Vector3.DOWN).normalized()
	var d := a.distance_to(b)
	var sag := clampf((1.1 - d) * 0.3, 0.03, 0.16)          # a coiled cord: about 20 cm hung up
	var p1 := a + down * (0.05 + sag)
	var p2 := b + bd * 0.05 + down * sag
	# the curve, then the coil round it at even steps along it
	var path := PackedVector3Array()
	for k in 41:
		var t := k / 40.0
		var u := 1.0 - t
		path.append(a * u * u * u + p1 * 3.0 * u * u * t + p2 * 3.0 * u * t * t + b * t * t * t)
	var lens := [0.0]
	for k in range(1, path.size()): lens.append(lens[k - 1] + path[k].distance_to(path[k - 1]))
	var total: float = lens[-1]
	var coils := 26
	var rc := 0.0075 * clampf(0.8 / maxf(total, 0.01), 0.35, 1.0)
	var n := coils * 8
	var pts := PackedVector3Array()
	var seg := 0
	var nrm := Vector3.ZERO
	for k in n + 1:
		var s := total * k / n
		while seg < path.size() - 2 and lens[seg + 1] < s: seg += 1
		var f: float = (s - lens[seg]) / maxf(lens[seg + 1] - lens[seg], 1e-6)
		var c: Vector3 = path[seg].lerp(path[seg + 1], f)
		var tg: Vector3 = (path[seg + 1] - path[seg]).normalized()
		if k == 0: nrm = tg.cross(Vector3.RIGHT if absf(tg.x) < 0.9 else Vector3.UP).normalized()
		else: nrm = (nrm - tg * nrm.dot(tg)).normalized()          # (carried along the curve, so the coil does not twist)
		var bn := tg.cross(nrm)
		var ends := minf(smoothstep(0.0, 0.04, float(k) / n), smoothstep(0.0, 0.04, 1.0 - float(k) / n))
		var th := TAU * coils * k / n
		pts.append(c + (nrm * cos(th) + bn * sin(th)) * rc * ends)
	hs_cord.mesh = _tube(pts, 0.0022)

## a thin tube along points (4 sides, smooth)
func _tube(pts: PackedVector3Array, r: float) -> ArrayMesh:
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var idx := PackedInt32Array()
	var nrm := Vector3.ZERO
	for k in pts.size():
		var tg: Vector3 = (pts[mini(k + 1, pts.size() - 1)] - pts[maxi(k - 1, 0)]).normalized()
		if k == 0: nrm = tg.cross(Vector3.UP if absf(tg.y) < 0.9 else Vector3.RIGHT).normalized()
		else: nrm = (nrm - tg * nrm.dot(tg)).normalized()
		var bn := tg.cross(nrm)
		for j in 4:
			var o := nrm * cos(j * TAU / 4.0) + bn * sin(j * TAU / 4.0)
			verts.append(pts[k] + o * r)
			norms.append(o)
		if k > 0:
			for j in 4:
				var a0 := (k - 1) * 4 + j
				var a1 := (k - 1) * 4 + (j + 1) % 4
				idx.append_array([a0, a0 + 4, a1, a1, a0 + 4, a1 + 4])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m

func _mk_apptablet(r: Node3D) -> void:
	_box(Vector3(0.26, 0.18, 0.012), Vector3(0, 0, 0.012), Color("33383b"), r)

func _mk_clipboard(r: Node3D) -> void:
	_box(Vector3(0.24, 0.32, 0.015), Vector3.ZERO, Color("8a6a40"), r)
	_box(Vector3(0.21, 0.27, 0.005), Vector3(0, -0.01, 0.01), Color("fbf8ef"), r)

func _mk_clock(r: Node3D) -> void:
	var dial := _cyl(0.13, 0.04, Vector3(0, 0, 0.02), Color("e0533a"), r)
	dial.rotation_degrees.x = 90
	var face := _cyl(0.115, 0.01, Vector3(0, 0, 0.045), Color("fbf8ef"), r)
	face.rotation_degrees.x = 90
	for h in [["hand_h", 0.045, 0.012], ["hand_m", 0.075, 0.008]]:
		var n := Node3D.new()
		n.name = h[0]
		n.position = Vector3(0, 0, 0.055)
		r.add_child(n)
		_box(Vector3(h[2], h[1], 0.003), Vector3(0, h[1] / 2.0, 0), Color("33383b"), n)

func _mk_sign(r: Node3D) -> void:
	_box(Vector3(0.4, 0.22, 0.02), Vector3.ZERO, Color("1b2a1f"), r)

## green when it is done, amber when it is getting there, red when it needs you
func _ok_col(ok: bool, warn: bool = false) -> Color:
	return Kit.BASIL if ok else (Kit.CHEESE if warn else Kit.TOMATO)

## how things stand, shown on the things themselves: the displays, needles and lamps on the kit, the boxes folded,
## the balls in the tray, the crates of a delivery, the sign at the hatch
func _sync_jobs() -> void:
	var G := Game
	var morning: bool = G.s.phase == "morning"
	var blink: bool = int(time / 0.4) % 2 == 0
	if floor_dirt != null: floor_dirt.sync(Hygiene.level("boh"), int(G.s.day))
	if svc == null and (oven_display != null or oven_needle != null):
		var on: Dictionary = G.s.get("oven_lit", {})
		var on_now: bool = G.s.phase == "morning" and (int(on.get("day", -1)) == G.s.day or Story.role() == "pizzaiolo")
		var mins: float = (150.0 if Story.role() == "pizzaiolo" else float(G.s.clock) - float(on.get("at", G.s.clock))) if on_now else -1.0
		var okind: String = G.tier("oven").type
		if Data.OVENS[okind].feeds: _sync_display(Oven.morning_dome() if G.s.phase == "morning" else Oven.left_at(), true)     # (what the night left, unlit)
		else: _sync_display(Oven.warm_deck(okind, mins) if on_now else -1.0)
	_sync_oven_kit(blink)
	if prep_screen != null: prep_screen.text = _prep_text(morning)
	# the fridge: its display reads the cabinet (blinking HI over 8 °C), the needle on the door the same; the coil's dust
	var ft := Checks.temp_of("fridge")
	if fridge_led != null: fridge_led.text = "HI" if ft > 8.0 and not blink else "%.1f" % ft
	if thermo_needle != null: thermo_needle.rotation_degrees.z = 3.0 * (clampf(ft, -30.0, 50.0) + 30.0) - 120.0
	var zt := Checks.temp_of("freezer")
	if freezer_led != null: freezer_led.text = "HI" if zt > -15.0 and not blink else "%d" % roundi(zt)
	if freezer_frost != null:
		var mm := Upkeep.frost()
		var k := clampf((mm - 1.5) / 10.0, 0.0, 1.0)
		freezer_frost.visible = mm >= 1.5
		freezer_frost.scale = Vector3(1.0, 0.5 + 1.5 * k, 0.6 + 1.2 * k)
	if thaw_bag != null:
		var in_sink := ""
		for id in G.s.stock:
			if not Stock.needs_thaw(id): continue
			for l in Stock.lots(id):
				if l.get("w", false) and float(l.get("th", 0.0)) > Stock.abs_min(): in_sink = id
		thaw_bag.visible = in_sink != ""
		if in_sink != "": ((thaw_bag.get_node("Bag") as MeshInstance3D).material_override as StandardMaterial3D).albedo_color = Color(Data.ING[in_sink].col).lerp(Color.WHITE, 0.3)
	if coil_dust != null:
		var dust := clampf((Upkeep.coil() - 0.15) / 0.85, 0.0, 1.0) if Upkeep.has("fridge") else 0.0
		coil_dust.visible = dust > 0.0
		(coil_dust.material_override as StandardMaterial3D).albedo_color.a = 0.25 + 0.7 * dust
	if mixer_lamp != null: mixer_lamp.visible = Upkeep.broken("mixer") and blink
	if job_nodes.has("boxes_folded"):
		var mm: MultiMesh = job_nodes.boxes_folded.multimesh
		mm.visible_instance_count = mini(Stock.folded(), mm.instance_count)
	if job_nodes.has("boxes_flat"):           # the bundle on edge: 3 mm a box, 100 mm at scale 1
		job_nodes.boxes_flat.visible = Stock.have("box") >= 1
		job_nodes.boxes_flat.scale.x = clampf(Stock.have("box") * BLANK_T / 0.1, 0.03, 2.2)
	if job_nodes.has("dough_balls"):          # the open box on the bench: the balls out of the fridge, tempering
		var bm: MultiMesh = job_nodes.dough_balls.multimesh
		bm.visible_instance_count = mini(Stock.dough_out(), bm.instance_count)
		_relax_balls(bm)
	crates.visible = G.s.dock.size() > 0
	var closed_today: bool = G.s.hygiene.get("closed_day", -1) == G.s.day
	if sign_text != null:
		if svc != null: sign_text.text = "OPEN"
		elif closed_today or not morning: sign_text.text = "CLOSED" + ("\ntoday" if closed_today and morning else "")
		else: sign_text.text = "OPEN AT\n%s" % Data.hhmm(max(Day.now(), Day.open_time()))
		sign_text.modulate = Kit.BASIL if svc != null else Color("f4c64f")

## the oven's own kit: a deck oven's power lamp (on while it is switched on), its heat lamp and glowing elements (while
## the elements are heating: below the set heat), a gas deck's flames; a wood oven's heap of ash
func _sync_oven_kit(blink: bool) -> void:
	var G := Game
	var okind: String = G.tier("oven").type
	var on := false
	var t := Oven.ROOM
	var set_t: float = float(Data.OVENS[okind].get("set", 330))
	if svc != null:
		on = svc.oven.on
		t = svc.oven.deck_t
		set_t = svc.oven.set_t()
	elif G.s.phase == "morning":
		var lt: Dictionary = G.s.get("oven_lit", {})
		on = int(lt.get("day", -1)) == G.s.day or Story.role() == "pizzaiolo"
		if on: t = Oven.warm_deck(okind, 150.0 if Story.role() == "pizzaiolo" else float(G.s.clock) - float(lt.get("at", G.s.clock)))
	# what has gone shows too: a dead bottom element or a stuck contactor keeps the heat lamp lit (the thermostat never
	# cuts them), a dead top element leaves the elements under the ceiling dark, choked jets burn lazy and yellow
	var f: String = svc.oven.fault if svc != null else Upkeep.oven_fault()
	var heating: bool = on and (t < set_t - 10.0 or f in ["bottom", "contactor"])
	if oven_lamps.has("lamp_power"): oven_lamps.lamp_power.visible = on
	if oven_lamps.has("lamp_heat"): oven_lamps.lamp_heat.visible = heating
	if oven_elements != null:
		var glow: float = 0.0 if not on or f == "top" else (1.0 if heating else (0.45 if blink else 0.3))
		if glow <= 0.0: oven_elements.material_override = null
		else:
			var em := oven_elements.material_override as StandardMaterial3D
			if em == null:
				em = StandardMaterial3D.new()
				em.albedo_color = Color("3a1a10")
				em.emission_enabled = true
				em.emission = Color("ff4a12")
				oven_elements.material_override = em
			em.emission_energy_multiplier = 1.6 * glow
	if oven_flames != null:
		oven_flames.visible = on
		var lazy: bool = f == "jets"
		if lazy != (oven_flames.get_meta("lazy", false) as bool):
			oven_flames.set_meta("lazy", lazy)
			var yl: StandardMaterial3D = null
			if lazy:
				yl = StandardMaterial3D.new()
				yl.albedo_color = Color("ffa22a")
				yl.emission_enabled = true
				yl.emission = Color("ff8a1a")
				yl.emission_energy_multiplier = 1.4
			for mi in oven_flames.find_children("*", "MeshInstance3D", true, false) + ([oven_flames] if oven_flames is MeshInstance3D else []):
				(mi as MeshInstance3D).material_override = yl
	if ash_heap != null:
		var ash: float = svc.oven.ash if svc != null else float(G.s.get("oven_ash", 0.0))
		ash_heap.visible = ash > 0.02
		ash_heap.scale = Vector3.ONE * clampf(sqrt(ash / Oven.ASH_OK), 0.35, 1.6)

func _camera() -> void:
	head = Node3D.new()
	head.position = Vector3(0, EYE, 0)
	add_child(head)
	cam = Camera3D.new()
	cam.fov = 74.0
	cam.near = 0.03
	cam.far = 80.0
	cam.current = true
	head.add_child(cam)
	# your hands (just hands: no forearms in the way of the work), low in the frame like a chest camera sees them
	for side in [1, -1]:
		var nm := "right" if side == 1 else "left"
		var h := _prop("hand." + nm, Vector3.ZERO, _mk_hand, cam)
		var rest := Vector3(0.23 * side, -0.235, -0.44)          # low in the corners of the frame: just your hands, no arms
		h.position = rest
		# the hand's poses: open (dough), a pinch (a topping), a grip (the ladle, the peel)
		var poses := {}
		if Art.has_model("fp.hand." + nm):
			poses.open = h.get_child(0)
			for pose in ["pinch", "grip"]:
				var m := Art.model("fp.hand.%s.%s" % [nm, pose])
				if m == null: continue
				m.visible = false
				h.add_child(m)
				_shade(m)
				poses[pose] = m
		hands.append({"node": h, "rest": rest, "target": null, "poses": poses, "pose": "open"})
	# what you are holding: a handful of the topping, or the ladle
	held = MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.035
	sm.height = 0.05
	held.mesh = sm
	held.position = Vector3(0, 0.03, -0.06)
	held.visible = false
	hands[0].node.add_child(held)

func _mk_hand(r: Node3D) -> void:
	var arm := _cyl(0.04, 0.38, Vector3(0, 0, 0.27), Color("d9a77f"), r)
	arm.rotation_degrees.x = 90
	_box(Vector3(0.09, 0.03, 0.11), Vector3(0, 0, 0.055), Color("e2b58f"), r)

# ---------- where things are ----------
## a point in the 2D front-of-house layout (640 x 320) in the 3D world
func _to3d(p2: Vector2) -> Vector3:
	if dine: return Vector3((p2.y - 160.0) * 0.024, 0.0, -1.25 - max(0.35, (p2.x - 40.0) * 0.022))
	return Vector3((p2.y - 228.0) * 0.016, ground_y, -1.12 - max(0.45, (p2.x - 262.0) * 0.025))

func _look_at(v: String, snap: bool = false) -> void:
	var st: Vector2 = STATIONS.get(v, STATIONS.front)
	if immersive and not snap:
		# in VR (and AR) your real head is where you look: the game moving you on never swings you round (that makes
		# people sick); only a station you asked to face does (Start, the shoulder buttons), and that also puts you
		# back where you stood
		if v == _vr_turn:
			t_yaw = st.x - gyro.x
			if XRRig.active: ar_ref = XRRig.head()
			elif ARMode.pose() != null: ar_ref = ARMode.pose()
		_vr_turn = ""
		_faced = ""
		t_pitch = 0.0
		t_lean = Vector3.ZERO if (ARMode.active or XRRig.active) else (closed_lean.get(v, station_lean.get(v, Vector3.ZERO)) if svc == null else station_lean.get(v, Vector3.ZERO))
		t_fov = VRView.FOV
		last_view = v
		return
	if LookStick.phone_look() and not snap:
		# the phone is your head: a station you turned to face changes nothing about where you look; any other change
		# (a station button, the game moving you on) turns you to it from where the phone points now
		if v != _faced:
			t_yaw = st.x - gyro.x
			t_pitch = st.y - gyro.y
		_faced = ""
		t_lean = (closed_lean.get(v, station_lean.get(v, Vector3.ZERO)) if svc == null else station_lean.get(v, Vector3.ZERO))
		t_fov = STATION_FOV.get(v, 74.0)
		last_view = v
		return
	t_yaw = st.x
	t_pitch = st.y
	t_lean = (closed_lean.get(v, station_lean.get(v, Vector3.ZERO)) if svc == null else station_lean.get(v, Vector3.ZERO))
	t_fov = STATION_FOV.get(v, 74.0)
	gyro = Vector2.ZERO
	if snap:
		yaw = t_yaw
		pitch = t_pitch
		lean = t_lean
	last_view = v

# ---------- every frame ----------
func _process(dt: float) -> void:
	time += dt
	_sound_where()
	_sound(dt)
	if clock_hands.size() == 2 and clock_hands[0] != null and clock_hands[1] != null:
		var mins: float = svc.minute() if svc != null else Day.now()
		clock_hands[0].rotation.z = -TAU * fmod(mins, 720.0) / 720.0
		clock_hands[1].rotation.z = -TAU * fmod(mins, 60.0) / 60.0
	if cur_view() != last_view: _look_at(cur_view())
	var g: Vector3 = gyro_test if gyro_test != null else Input.get_gyroscope()
	var arp = XRRig.head() if XRRig.active else ARMode.pose()
	immersive = VRView.active or arp != null
	var phone := LookStick.phone_look() and not immersive
	var working := _working()
	if immersive:
		# the headset, or the phone tracked by AR: where it points is where you look, at once; with AR, where it is
		# is where you are
		var hb: Basis = arp.basis if arp != null else VRView.head_basis()
		var he := hb.get_euler(EULER_ORDER_YXZ)
		gyro = Vector2(rad_to_deg(he.y), clampf(rad_to_deg(he.x), -85.0, 60.0))
		vr_roll = he.z
		if not _vr_was:
			t_yaw = STATIONS.get(cur_view(), STATIONS.front).x - gyro.x      # put on: you face your station
			_vr_was = true
			ar_ref = arp
			if arp != null: t_lean = Vector3.ZERO
		if arp != null:
			if ar_ref == null: ar_ref = arp
			ar_pos = Basis(Vector3.UP, deg_to_rad(t_yaw)) * (arp.origin - _xr_ref())
		else:
			ar_pos = Vector3.ZERO
		if not working: _face_station(dt)
		g = Vector3.ZERO
	elif _vr_was:
		# taken off: back to the screen, looking at your station
		_vr_was = false
		gyro = Vector2.ZERO
		vr_roll = 0.0
		ar_pos = Vector3.ZERO
		ar_ref = null
		cam.rotation.z = 0.0
		_look_at(cur_view())
	_ar_camera()
	# the phone's movement turns your head; while a thumb is working on something it holds still, so the dough does
	# not slide under your thumb when the phone moves in your hands
	if g.length() > 0.02 and (phone or LookStick.gyro_helps()) and not working:
		# Godot turns the phone's gyroscope into the screen's axes (x to the right of the screen, y up it, in either
		# landscape): turning round is about y (to the left is +), tilting the top towards you is about x (looking up)
		var gain := look_speed() if phone else 1.0
		gyro.x += rad_to_deg(g.y) * dt * gain
		var dy: float = rad_to_deg(g.x) * dt * gain * look_flip()
		if phone: gyro.y = clamp(gyro.y + dy, -85.0 - t_pitch, 40.0 - t_pitch)
		else: gyro.y = clamp(gyro.y + dy, -60.0, 60.0)
	if phone and not working: _face_station(dt)
	_pad(pad_dt if pad_dt > 0.0 else dt)
	if stick != Vector2.ZERO and not immersive:
		# the look stick: the further you push, the faster you turn (eased so small pushes are fine aiming)
		var sp := stick * stick.length() * look_speed()
		t_yaw -= sp.x * 120.0 * dt
		t_pitch = clamp(t_pitch - sp.y * 80.0 * dt * look_flip(), -85.0, 40.0)
	var k := 1.0 - exp(-dt * 9.0)
	if immersive:
		t_pitch = 0.0
		yaw = t_yaw + gyro.x                   # no smoothing: your head is your head
		pitch = gyro.y
		if not VRView.active and Kit.main != null and Kit.main.ar != null and ARMode.mode() == "camera":
			var f: float = Kit.main.ar.fov(get_viewport().get_visible_rect().size.aspect())
			if f > 1.0: t_fov = f                  # the camera's own view, so the kitchen sits right in its picture
	else:
		yaw = lerp_angle(deg_to_rad(yaw), deg_to_rad(t_yaw + gyro.x), k) * 180.0 / PI
		pitch = lerp(pitch, clamp(t_pitch + gyro.y, -85.0, 40.0), k)
	lean = lean.lerp(t_lean, k)
	head.position = Vector3(0, EYE, 0) + lean + ar_pos
	head.rotation_degrees.y = yaw
	cam.rotation_degrees.x = pitch
	if immersive: cam.rotation.z = vr_roll
	cam.fov = lerp(cam.fov, t_fov, k)
	cam.position.y = 0.0 if immersive else sin(time * 1.7) * 0.004       # breathing (not in VR or AR: it would sway you)
	_sync_pans()
	_sync_ladles()
	_sync_dough()
	_sync_hands(dt)
	if XRRig.active: _xr(dt)
	_handset(dt)
	if lever != null: _sync_lever(dt)
	if not staff.is_empty(): _animate_staff(dt)
	job_t -= dt
	if job_t <= 0.0:
		job_t = 0.4
		_sync_jobs()
	if svc == null: _sync_closed_oven()
	if svc == null: return
	for st in ["bench", "board", "oven"]:
		surfaces[st].control.queue_redraw()
	if pizza3d.has("bench"): pizza3d.bench.show_pizza(svc.bench)
	if pizza3d.has("board"):
		var on_board = svc.board[0] if svc.board.size() > 0 else null
		if peel_carry != null and on_board == peel_carry.pz: on_board = null        # (it is on your peel)
		pizza3d.board.show_pizza(on_board)
	if pizza3d.has("pass"): _sync_pass()
	if surfaces.has("oven") and ctrls.oven.draw3d: _sync_oven()
	_sync_people(dt)
	_sync_tables()
	_sync_tickets()
	_sync_misc(dt)

func _sync_people(dt: float) -> void:
	var acts := {}
	for a in svc.actionables():
		if a.has("p"): acts[a.p.id] = a.kind
	if look_target != null: look_target.global_position = _head_at()
	var seen := {}
	for p in svc.parties:
		if p.type == "deliv" and p.state != "rider": continue
		seen[p.id] = true
		if not people.has(p.id): people[p.id] = _person(p)
		var e: Dictionary = people[p.id]
		var tb = svc.tables[p.table] if p.table >= 0 else null
		var at_table: bool = tb != null and p.pos.distance_to(tb.pos) < 6
		var kind: String = acts.get(p.id, "")
		_party(e, p, tb, _to3d(tb.pos if at_table else p.pos), kind, dt)
	# gone from the service (out of the door, or the rider with the bags): they walk on out of the room, then are gone
	var out := _to3d(svc.L.spawn)
	for id in people.keys():
		if seen.has(id): continue
		var e: Dictionary = people[id]
		e.gone = float(e.get("gone", 0.0)) + dt
		_party(e, e.p, null, out, "", dt)
		var there: bool = e.figs.all(func(f): return f.global_position.distance_to(out) < 0.6)
		if there or e.gone > 15.0:
			e.root.queue_free()
			people.erase(id)

func _mk_person(r: Node3D, col: Color, app: bool) -> void:
	var body := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 0.2
	cap.height = 1.4
	body.mesh = cap
	body.position.y = 0.72
	body.material_override = _mat(col)
	r.add_child(body)
	var hd := MeshInstance3D.new()
	var sp := SphereMesh.new()
	sp.radius = 0.12
	sp.height = 0.24
	hd.mesh = sp
	hd.position.y = 1.58
	hd.material_override = _mat(Color("2b2b2b") if app else Color("e8c39e"))
	r.add_child(hd)
	if app: _box(Vector3(0.36, 0.36, 0.22), Vector3(0, 1.15, 0.26), Color("4fc7a8"), r)      # the insulated bag

func _person(p: Dictionary) -> Dictionary:
	var root := Node3D.new()
	add_child(root)
	root.position = _to3d(p.pos)
	var e := {"root": root, "figs": [], "who": [], "speed": 0.0, "hold": 0.0, "p": p}
	var app: bool = p.get("app", false)
	var looks := []
	for i in int(p.n) if not app else 1: looks.append((int(p.look) + i) % 6)
	# customer.0 is a kid: never the one ordering at the front (a kid alone gets an adult's look)
	if looks.size() > 0 and looks[0] == 0:
		if looks.size() > 1: looks.append(looks.pop_front())
		else: looks[0] = 1 + int(p.id) % 5
	for i in looks.size():
		var key := "rider" if app else "customer.%d" % looks[i]
		var col := Color("2fa88a") if app else Color.from_hsv(fmod(float(p.hue) + i * 0.17, 1.0), 0.45, 0.78)
		var fig := _prop(key, Vector3.ZERO, _mk_person.bind(col, app), root)
		var m := _give_moves(fig)
		m.merge({"at": root.global_position + root.global_basis * _slot(i, looks.size()), "yaw": 0.0, "lift": 0.0, "speed": 0.0,
			"sat": false, "hold": 0.0, "bite_at": 0.0, "state": String(p.state), "kind": "", "got": int(p.got)})
		fig.global_position = m.at
		e.figs.append(fig)
		e.who.append(m)
	_tappable(root, Vector3(0.6 + 0.4 * (e.figs.size() - 1), 2.05, 0.6), Vector3(0, 1.02, 0), {"kind": "party", "id": p.id})
	return e

# ---------- people moving ----------
## The people play the shared moves (PeopleAnim: Quaternius' Universal Animation Library): each walks to its place
## (beside the rest of its party, or its chair at their table) at a walking pace, turns to face the way it goes, sits
## down and gets up, and once there does what the party is doing: ordering, waiting (arms folded once they are
## impatient), paying, complaining, eating (a bite now and then, chatting between), carrying a takeaway out, the
## rider on the phone. Whoever wants something from you looks at you.

## the library's walks cover this much floor a second, at the library's size (a body's own is scaled by its legs)
const WALK_GAIT := {"Walk": 1.58, "Walk_Carry": 1.05}
## how fast people cross the room (the service moves them briskly; a body far behind its place hurries a little)
const WALK_MAX := 1.9
## the hips sitting on a chair: their height (the seat's top, 0.465, and the seat of the trousers), and how far out
## from the middle of the table (the chairs stand 0.62 out, 0.4 deep: sat back in them, the big heads clear each other)
const SEAT_HIPS := 0.53
const SEAT_OUT := 0.7

var look_target: Node3D = null        # where your eyes are: people turn their heads to it

## give a figure the moves, its head's turn toward you and its eating arm; {} for a figure with no skeleton
func _give_moves(fig: Node3D) -> Dictionary:
	var ap := PeopleAnim.attach(fig)
	if ap == null: return {}
	if look_target == null:
		look_target = Node3D.new()
		look_target.name = "YourEyes"
		add_child(look_target)
		if cam != null: look_target.global_position = _head_at()      # (the crew are placed before the camera)
	var sk := PeopleAnim.skeleton(fig)
	var pel := sk.find_bone("pelvis")
	var m := {"ap": ap, "sk": sk, "pel": pel, "look": PeopleAnim.add_look(fig, look_target), "bite": PeopleAnim.add_bite(fig),
		"once": "", "ph": randf(), "gait": sk.motion_scale,
		"stand": fig.to_local(sk.global_transform * sk.get_bone_global_rest(pel).origin).y}
	ap.play("Idle")
	ap.seek(randf() * ap.current_animation_length, true)         # not all in step
	return m

## a figure's place in its party, standing: side by side
func _slot(i: int, n: int) -> Vector3:
	return Vector3((i - (n - 1) / 2.0) * 0.45, 0, 0)

## a step toward a place, at a walking pace (easing in at the end)
func _step(at: Vector3, to: Vector3, dt: float) -> Vector3:
	var d := to - at
	var far := d.length()
	var v := minf(WALK_MAX * (1.0 + clampf(far - 2.0, 0.0, 3.0) * 0.15), far * 6.0)
	return at + d.limit_length(v * dt)

## a party: its tap box and bubble walk to where the service has it; each of its people walks to their own place
func _party(e: Dictionary, p: Dictionary, tb, target: Vector3, kind: String, dt: float) -> void:
	var root: Node3D = e.root
	var was := root.position
	if e.hold > 0.0: e.hold -= dt                   # getting up, taking their order: they go when they have done
	else: root.position = _step(was, target, dt)
	var vel := (root.position - was) / maxf(dt, 0.001)
	vel.y = 0.0
	e.speed = lerpf(e.speed, vel.length(), 1.0 - exp(-dt * 6.0))
	# walking: face the way it is going; standing: face the counter (the hatch, or you at the pass)
	var face: Vector3 = root.position + vel.normalized() if vel.length() > 0.25 else Vector3(0, root.position.y, -1.1 if not dine else 0.0)
	var flat := Vector3(face.x, root.position.y, face.z)
	if (tb == null or vel.length() > 0.25) and root.position.distance_to(flat) > 0.05:
		var want: float = root.global_transform.looking_at(flat, Vector3.UP, true).basis.get_euler().y
		root.rotation.y = lerp_angle(root.rotation.y, want, 1.0 - exp(-dt * 8.0))
	for i in e.figs.size(): _walker(e, i, p, tb, kind, dt)

## one person: where to be (their place beside the others, or their chair once their table is near), getting there,
## sitting and standing, and what they do
func _walker(e: Dictionary, i: int, p: Dictionary, tb, kind: String, dt: float) -> void:
	var f: Node3D = e.figs[i]
	var m: Dictionary = e.who[i]
	var root: Node3D = e.root
	var goal: Vector3
	var face := root.rotation.y
	var chair := false
	if tb != null and root.position.distance_to(_to3d(tb.pos)) < 2.5:
		var a := Vector2(SEAT_OUT, 0).rotated(i * PI / 2.0)
		face = atan2(-a.x, -a.y)                                   # facing the middle of the table
		var hips: Vector3 = PeopleAnim.seat_hips(f) if m.has("ap") else Vector3.ZERO
		goal = _to3d(tb.pos) + Vector3(a.x, 0, a.y) - Basis(Vector3.UP, face) * Vector3(hips.x, 0, hips.z)
		chair = true
	else:
		goal = root.position + root.basis * _slot(i, e.figs.size())
	goal.y = root.position.y
	# sitting down when at the chair; up again when the party goes
	var ap: AnimationPlayer = m.get("ap")
	if chair and not m.sat and m.hold <= 0.0 and m.at.distance_to(goal) < 0.06:
		m.sat = true
		m.yaw = face
		if ap != null: _once(m, "Sitting_Enter")
	elif m.sat and not chair:
		m.sat = false
		var up: float = _once(m, "Sitting_Exit") * 0.85 if ap != null else 0.3
		m.hold = up
		e.hold = maxf(e.hold, up)
	var was: Vector3 = m.at
	if m.hold > 0.0: m.hold -= dt
	elif not m.sat: m.at = _step(m.at, goal, dt)
	var v: Vector3 = (m.at - was) / maxf(dt, 0.001)
	var sp := Vector2(v.x, v.z).length()
	m.speed = lerpf(m.speed, sp, 1.0 - exp(-dt * 8.0))
	if not m.sat: m.yaw = lerp_angle(m.yaw, atan2(v.x, v.z) if sp > 0.3 else face, 1.0 - exp(-dt * 8.0))
	# the seat's height: lifted onto the chair as the hips come down (Sitting_Enter), let down as they rise
	var lift := 0.0
	if ap != null and String(ap.current_animation).begins_with("Sitting"):
		var sk: Skeleton3D = m.sk
		var hips: Vector3 = PeopleAnim.seat_hips(f)
		var now: float = f.to_local(sk.global_transform * sk.get_bone_global_pose(m.pel).origin).y
		var down := clampf((m.stand - now) / maxf(m.stand - hips.y, 0.05), 0.0, 1.0)
		lift = (SEAT_HIPS - hips.y) * down
	elif ap == null and m.sat: lift = -0.3                         # (a stand-in figure sinks into the chair)
	m.lift = lerpf(m.lift, lift, 1.0 - exp(-dt * 14.0))
	f.global_position = m.at + Vector3(0, m.lift, 0)
	f.global_rotation = Vector3(0, m.yaw, 0)
	if ap != null: _act(e, i, m, p, kind, dt)

## what a person does: the move for their party's state, a one-off when something happens (they nod when their
## order is taken, hand over the money, take their pizza), and whether they look at you
func _act(e: Dictionary, i: int, m: Dictionary, p: Dictionary, kind: String, dt: float) -> void:
	var ap: AnimationPlayer = m.ap
	var frac: float = clampf(p.pat / maxf(1.0, p.max), 0.0, 1.0)
	var chat: bool = e.figs.size() > 1 and (i + int(time / 6.0 + m.ph * 4.0)) % 2 == 0     # talking among themselves
	var look := 0.0
	var mv := "Idle"
	var speed := 1.0
	var stood: bool = not m.sat and m.hold <= 0.0
	# what just happened
	if stood and m.speed < 0.2:
		if int(p.got) > m.got: m.hold = minf(_once(m, "Interact"), 1.4)          # their order, handed over
		elif p.state == "paying" and m.state != "paying" and i == 0: _once(m, "Interact")
		elif m.kind == "order" and kind == "" and p.state != "leave" and i == 0: _once(m, "Yes")
	if m.hold > 0.0: e.hold = maxf(e.hold, m.hold)
	m.got = int(p.got)
	m.state = String(p.state)
	m.kind = kind
	if m.sat:
		match String(p.state):
			"eat":
				# a bite now and then, chatting (or looking about) between
				if m.once == "" and time >= m.bite_at:
					m.bite_at = time + _once(m, "Sitting_Eat") + randf_range(1.2, 4.0)
				mv = "Sitting_Talking" if chat else "Sitting_Idle"
			"ask", "bill", "complain", "paying":
				mv = "Sitting_Talking"
				look = 1.0
			_:
				mv = "Sitting_Talking" if chat else "Sitting_Idle"
				look = 0.3
	elif m.speed > 0.2 and m.hold <= 0.0:
		var carry: bool = p.type == "take" and int(p.got) > 0 and i == 0
		mv = "Walk_Carry" if carry else "Walk"
		speed = clampf(m.speed / (WALK_GAIT[mv] * m.gait), 0.6, 2.6)
	else:
		match String(p.state):
			"rider": mv = "Idle_TalkingPhone"
			"complain": mv = "Idle_No"
			_:
				if (kind == "order" or p.state == "ask") and i == 0: mv = "Idle_Talking"
				elif frac < 0.45 and p.state in ["wait", "queue", "door", "ask"]: mv = "Idle_FoldArms"
				elif chat and i > 0: mv = "Idle_Talking"
		look = 1.0 if kind != "" else 0.5
		if mv == "Idle_TalkingPhone": look = 0.25
	_play(m, mv, speed)
	if m.once != "": look = 0.0 if m.once in ["Sitting_Eat", "Sitting_Enter", "Sitting_Exit"] else look
	_look(m, look, dt)
	if m.bite != null: m.bite.influence = PeopleAnim.bite(ap)
	if i == 0 and p.type == "take": _carry(e, m, ap.current_animation == "Walk_Carry")

## a figure's move: a loop it keeps to (crossfaded into), unless a one-off (sitting down, nodding, paying) is still
## playing out
func _play(m: Dictionary, mv: String, speed: float = 1.0) -> void:
	var ap: AnimationPlayer = m.ap
	if m.once != "":
		if ap.current_animation == m.once and ap.is_playing() and ap.current_animation_position < ap.current_animation_length - 0.2: return
		m.once = ""
	ap.speed_scale = speed
	if ap.current_animation != mv or not ap.is_playing(): ap.play(mv, 0.3)

## a one-off move; how long it takes
func _once(m: Dictionary, mv: String) -> float:
	var ap: AnimationPlayer = m.ap
	m.once = mv
	ap.speed_scale = 1.0
	ap.play(mv, 0.2)
	ap.seek(0.0)
	return ap.current_animation_length

## turn the head toward you (want 1), or leave it to the move (0), eased
func _look(m: Dictionary, want: float, dt: float) -> void:
	if m.look != null: m.look.influence = lerpf(m.look.influence, want, 1.0 - exp(-dt * 3.0))

## a takeaway carried out in both hands: a pizza box between them
func _carry(e: Dictionary, m: Dictionary, on: bool) -> void:
	if not on:
		if e.has("box"): e.box.visible = false
		return
	if not e.has("box"):
		var box := _box(Vector3(0.3, 0.045, 0.3), Vector3.ZERO, Color("c9a37a"), e.root)
		e.box = box
		# on the hands as they are drawn this frame (not as they were last frame: it would lag behind the walk)
		var sk: Skeleton3D = m.sk
		var hl := sk.find_bone("hand_l")
		var hr := sk.find_bone("hand_r")
		sk.skeleton_updated.connect(func():
			if box.visible and box.is_inside_tree() and sk.is_inside_tree(): box.global_position = sk.global_transform * ((sk.get_bone_global_pose(hl).origin + sk.get_bone_global_pose(hr).origin) * 0.5) + Vector3(0, 0.035, 0))
	e.box.global_rotation = Vector3(0, m.yaw, 0)
	e.box.visible = true

# ---------- the crew ----------
## the crew at Bella Napoli, there to be seen: Marco by the pass while you are his pizzaiolo (he watches every
## pizza go out and talks you through your training day), Luca at the end of the prep counter once you are senior
var staff := []

func _staff() -> void:
	if not dine: return
	match Story.role():
		"pizzaiolo": _staff_member("staff.marco", Vector3(2.15, 0.0, -1.95), "marco")        # out past the pass, clear of the stations
		"senior": _staff_member("staff.luca", Vector3(-1.02, 0.0, 0.38), "luca")

func _staff_member(key: String, at: Vector3, who: String) -> void:
	if not Art.has_model("fp." + key): return
	var f := _prop(key, at, func(_r): pass)
	var to_you := Vector2(-at.x, -at.z)
	f.rotation.y = atan2(to_you.x, to_you.y)             # facing you
	staff.append({"node": f, "who": who, "m": _give_moves(f), "next": 2.0})

## the crew's life: they follow you with their eyes; Marco stands by (arms folded now and then) and talks while he is
## teaching you; Luca works the prep counter, reaching for things and picking them up
func _animate_staff(dt: float) -> void:
	if look_target != null: look_target.global_position = _head_at()
	for e in staff:
		var m: Dictionary = e.m
		if m.is_empty(): continue
		var look := 0.85
		if e.who == "marco":
			_play(m, "Idle_Talking" if Tutor.running() else ("Idle_FoldArms" if int(time / 9.0 + m.ph * 3.0) % 3 == 2 else "Idle"))
		else:
			if m.once == "" and time >= e.next:
				e.next = time + _once(m, "Interact" if randf() < 0.6 else "PickUp_Table") + randf_range(1.5, 4.0)
			_play(m, "Idle")
			if m.once != "": look = 0.0
		_look(m, look, dt)

func _sync_tables() -> void:
	for e in table_nodes:
		var tb: Dictionary = e.tb
		e.plates.visible = tb.party != null and tb.party.state in ["eat", "bill"]
		e.dirt.visible = tb.dirty

## a strip of masking tape at `at` (facing +Z) with `text` on it in black marker, no wider than `w`
func _tape(text: String, at: Vector3, w: float, parent: Node3D) -> void:
	var t := text.left(14)
	var px: float = minf(0.00062, (w * 0.86) / (maxf(4.0, t.length()) * 30.0 * 0.56))
	var tw: float = minf(w * 0.92, t.length() * 30.0 * 0.56 * px + 0.012)
	_box(Vector3(tw, 0.026, 0.0006), at, Color("e9dfc0"), parent)
	var l := _label(t, at + Vector3(0, 0, 0.0006), 30, Color("1c1c1c"), parent, px)
	l.double_sided = false

func _sync_pans() -> void:
	var r := Stock.rail()
	var sig := str(r.size()) + ":" + ",".join(r.map(func(p): return p.ing))
	if sig != pan_sig:
		pan_sig = sig
		for e in pan_nodes: e.root.queue_free()
		pan_nodes = []
		var n := r.size()
		var rows := 1 if n <= 14 else 2
		var per := int(ceil(float(n) / rows))
		for i in n:
			var row := i / per
			var col := i % per
			var pw: float = 1.5 / per
			var pos := Vector3(-0.75 + pw * (col + 0.5), 0.99 + row * 0.07, -1.0 - row * 0.05)
			var id: String = r[i].ing
			var root := _prop("pan", pos, _mk_pan.bind(pw))
			if Art.has_model("fp.pan"): root.get_child(0).scale.x = pw * 0.96 / 0.1
			var food := _pan_food(root, id, pw)
			var ring := _box(Vector3(pw * 0.96, 0.005, 0.22), Vector3(0, 0.035, 0), Color(0.96, 0.78, 0.31), root)
			var nm: String = "" if id == "" else Data.ING[id].name
			# its name in marker pen on a strip of masking tape stuck on the rail's front wall under it (the wall's face
			# at z -0.87, y 0.92 to 1.0); a second row's tape goes under the first row's
			if nm != "": _tape(nm, Vector3(0, -0.012 - row * 0.034 - row * 0.07, 0.131 + row * 0.05), pw, root)
			_tappable(root, Vector3(pw * 0.95, 0.12, 0.24), Vector3.ZERO, {"kind": "pan", "i": i})
			pan_nodes.append({"root": root, "fill": food.bed, "top": food.top, "ring": ring, "i": i})
	for e in pan_nodes:
		var pan: Dictionary = r[e.i]
		var frac: float = 0.0 if pan.ing == "" else clamp(pan.q / max(1.0, Stock.pan_cap(pan.ing)), 0.0, 1.0)
		e.fill.scale.y = max(0.02, frac)
		e.fill.position.y = -0.025 + 0.025 * frac
		e.fill.visible = frac > 0.0
		if e.top != null:
			e.top.position.y = -0.025 + 0.05 * frac       # (on the bed, as high as the pan is full)
			e.top.visible = frac > 0.0
		e.ring.visible = pan.ing != "" and svc != null and svc.tool == pan.ing

## what is in a pan, as it looks: a sauce's glossy surface; anything else heaped in pieces (the shapes its toppings
## have on a pizza: Pizza3D.piece_mesh) over a bed of the same, all of it sinking as the pan empties
const PIECE_AREA := {"disc": 250.0, "square": 130.0, "strip": 120.0, "leaf": 160.0, "blob": 100.0, "cap": 150.0, "arc": 180.0,
	"ring": 200.0, "dot": 30.0, "tri": 84.0, "grain": 40.0, "shred": 25.0}
func _pan_food(root: Node3D, id: String, pw: float) -> Dictionary:
	var w: float = pw * 0.84
	if id == "": return {"bed": _box(Vector3(w, 0.05, 0.17), Vector3.ZERO, Color("777777"), root), "top": null}
	var it: Dictionary = Data.ING[id]
	var col := Color(it.col)
	var wet: bool = it.cat == "sauce"
	var bed := _box(Vector3(w, 0.05, 0.17), Vector3.ZERO, col if wet else col.darkened(0.18), root, 0.18 if wet else 0.85)
	if wet: return {"bed": bed, "top": null}
	var shape: String = it.shape if float(it.piece) > 0.0 else "shred"      # (no pieces: grated or torn, like the mozzarella)
	var u: float = 0.6 / 320.0                       # the pizza's units (Pizza3D.unit)
	var hw: float = (w / 2.0 - 0.01) / u
	var hd: float = 0.075 / u
	var n: int = clampi(int(4.0 * hw * hd / PIECE_AREA.get(shape, 120.0) * 1.7), 12, 400)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id)
	var xf := []
	for k in n:
		var p := Vector2(rng.randf_range(-hw, hw), rng.randf_range(-hd, hd))
		var c: Color = col.darkened(rng.randf() * 0.14).lightened(rng.randf() * 0.06)
		var axis := Vector3(rng.randf() - 0.5, 0.0, rng.randf() - 0.5).normalized()
		var tilt := Basis(axis, rng.randf_range(0.0, 0.55))
		for t in Pizza3D.piece_at(shape, p, rng.randf_range(-3.0, 0.5), rng.randf() * TAU):
			t.basis = tilt * t.basis
			xf.append([t, c])
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = Pizza3D.piece_mesh(shape)
	mm.instance_count = xf.size()
	for k in xf.size():
		mm.set_instance_transform(k, xf[k][0])
		mm.set_instance_color(k, xf[k][1])
	var top := MultiMeshInstance3D.new()
	top.name = "Food"
	top.multimesh = mm
	top.scale = Vector3.ONE * u
	top.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(top)
	return {"bed": bed, "top": top}

## an open gastronorm pan: a base and four walls, so you can see how full it is
func _mk_pan(r: Node3D, pw: float) -> void:
	var steel := Color("c3c9cc")
	var w: float = pw * 0.92
	_box(Vector3(w, 0.006, 0.2), Vector3(0, -0.03, 0), steel, r, 0.25, 0.85)
	_box(Vector3(w, 0.06, 0.006), Vector3(0, 0, -0.1), steel, r, 0.25, 0.85)
	_box(Vector3(w, 0.06, 0.006), Vector3(0, 0, 0.1), steel, r, 0.25, 0.85)
	_box(Vector3(0.006, 0.06, 0.2), Vector3(-w / 2.0, 0, 0), steel, r, 0.25, 0.85)
	_box(Vector3(0.006, 0.06, 0.2), Vector3(w / 2.0, 0, 0), steel, r, 0.25, 0.85)

func _mk_ladle(r: Node3D, oz: int) -> void:
	_cyl(0.008, 0.26, Vector3(0, -0.13, 0), Color("c3c9cc"), r, 0.8)
	var bowl := MeshInstance3D.new()
	var sp := SphereMesh.new()
	sp.radius = 0.025 + 0.006 * oz
	sp.height = sp.radius
	bowl.mesh = sp
	bowl.position = Vector3(0, -0.27, 0)
	bowl.material_override = _mat(Color("c3c9cc"), 0.3, 0.8)
	r.add_child(bowl)

func _mk_ticket(r: Node3D, spent: bool) -> void:
	var paper := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.19, 0.26)
	paper.mesh = q
	paper.material_override = _mat(Color("fbf8ef") if not spent else Color(0.85, 0.85, 0.85, 0.85), 0.9, 0.0, true)
	r.add_child(paper)

func _mk_mouse(r: Node3D) -> void:
	_box(Vector3(0.1, 0.05, 0.05), Vector3(0, 0.025, 0), Color("6d6a66"), r)

func _sync_ladles() -> void:
	var sizes := Data.LADLES.filter(func(oz): return Game.ladles(oz) > 0)
	var held: int = svc.ladle_oz if svc != null else 0
	var in_hand := 0                                  # a ladle in your real hand: its hook is empty
	for hh in xr_held:
		if hh != null and hh.kind == "ladle": in_hand = int(hh.oz)
	var sig := ",".join(sizes.map(func(x): return str(x))) + "/" + str(held) + "/" + str(in_hand)
	if sig == ladle_sig: return
	ladle_sig = sig
	for c in ladle_root.get_children(): c.queue_free()
	for i in sizes.size():
		var oz: int = sizes[i]
		var root := _prop("ladle.%d" % oz, Vector3(LADLE_X.get(oz, 0.86 + i * 0.08), 1.3, -1.02), _mk_ladle.bind(oz), ladle_root)
		root.visible = oz != in_hand
		# its size stamped on the grip, reading down it (the grip's face is at z 0.017, from y -0.035 to -0.105)
		var ll := _label("%d oz" % oz, Vector3(0, -0.07, 0.0175), 24, Color(1, 1, 1, 0.9), root, 0.00042)
		ll.rotation_degrees.z = -90.0
		ll.double_sided = false
		_tappable(root, Vector3(0.1, 0.36, 0.1), Vector3(0, -0.16, 0), {"kind": "ladle", "oz": oz})

func _sync_tickets() -> void:
	var shown: Array = svc.tickets.slice(0, 8)
	var sig := ""
	for tk in shown: sig += "%d:%s:%s;" % [tk.id, tk.state, tk.owner]
	for e in svc.spiked: sig += "x%d:%s;" % [e.tk.id, e.why]
	if sig != ticket_sig:
		ticket_sig = sig
		for c in ticket_root.get_children(): c.queue_free()
		ticket_bars = []
		var items: Array = shown.map(func(tk): return {"tk": tk, "why": ""})
		for e in svc.spiked:
			if items.size() < 8: items.append({"tk": e.tk, "why": e.why})
		for i in items.size():
			var tk: Dictionary = items[i].tk
			var why: String = items[i].why
			var root := _prop("ticket", Vector3(-0.74 + i * 0.205, 1.82, -1.05), _mk_ticket.bind(why != ""), ticket_root)
			var ti: Dictionary = svc.ticket_info(tk)
			var head_col: Color = ti.col if why == "" else (Kit.TOMATO if why != "COLLECTED" and why != "SERVED" else Kit.BASIL)
			_box(Vector3(0.19, 0.03, 0.004), Vector3(0, 0.115, 0.002), head_col, root)
			var lines := "#%d %s\n%s\n%s" % [tk.id, tk.rec.name, ti.where, ti.kind]
			if ti.note != "": lines += "\n" + ti.note.to_upper()
			lines += "\n" + (why if why != "" else ti.status)
			var l := _label(lines, Vector3(-0.088, 0.09, 0.003), 30, Color("1b2a1f"), root, 0.00085)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.width = 200
			l.double_sided = false
			if why == "":
				var bar := _box(Vector3(0.18, 0.012, 0.004), Vector3(0, -0.118, 0.002), Kit.BASIL, root)
				ticket_bars.append({"bar": bar, "tk": tk})
				_tappable(root, Vector3(0.19, 0.26, 0.03), Vector3.ZERO, {"kind": "ticket", "id": tk.id})
	for e in ticket_bars:
		var p: Dictionary = e.tk.p
		var frac: float = clamp(p.pat / max(1.0, p.max), 0.0, 1.0) if p.state in ["wait", "queue", "ask", "door", "rider"] else 1.0
		e.bar.scale.x = max(0.02, frac)
		e.bar.position.x = -0.09 * (1.0 - frac)
		e.bar.material_override = _mat(Kit.BASIL if frac > 0.5 else (Kit.CHEESE if frac > 0.25 else Kit.TOMATO))

func _sync_misc(_dt: float) -> void:
	crates.visible = Game.s.dock.size() > 0
	if wall_phone != null:
		var ringing: bool = svc.phones.size() > 0
		wall_phone.rotation_degrees.z = sin(Time.get_ticks_msec() * 0.06) * 4.0 if ringing else 0.0
	if tablet_text != null:
		var n: int = svc.tablet.size()
		tablet_text.text = ("%s\n%d new order%s: tap to accept" % [Data.APP.name, n, "" if n == 1 else "s"]) if n > 0 else (Data.APP.name if Game.s.app.on else "")
		tablet_text.modulate = Color("ffd166") if n > 0 else Color("9ff0b0")
	if not svc.mouse.is_empty():
		if mouse_node == null:
			mouse_node = _prop("mouse", Vector3.ZERO, _mk_mouse)
		mouse_node.position = _to3d(svc.mouse.pos)
	elif mouse_node != null:
		mouse_node.queue_free()
		mouse_node = null

# ---------- the training-day marker ----------
## point at something (or null for nothing)
func set_highlight(node) -> void:
	marker_on = node
	if marker == null:
		marker = Node3D.new()
		add_child(marker)
		var cone := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.045
		cm.bottom_radius = 0.0
		cm.height = 0.11
		cone.mesh = cm
		cone.material_override = _mat(Kit.CHEESE, 0.4, 0.0, true)
		marker.add_child(cone)
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.09
		tm.outer_radius = 0.11
		ring.mesh = tm
		ring.position.y = -0.14
		ring.material_override = _mat(Color(Kit.CHEESE, 0.8), 0.4, 0.0, true)
		marker.add_child(ring)
	marker.visible = node != null and is_instance_valid(node)

## what a training step points at: "job:<name>", "pan:<ingredient>", "ticket", "surface:<station>", "pass", "bin"
func node_for(key: String):
	if key.begins_with("job:"): return job_nodes.get(key.substr(4), null)
	if key.begins_with("surface:"): return surfaces.get(key.substr(8), null)
	if key.begins_with("pan:"):
		var r := Stock.rail()
		for e in pan_nodes:
			if e.i < r.size() and r[e.i].ing == key.substr(4): return e.root
		return null
	if key == "ticket": return ticket_root.get_child(0) if ticket_root.get_child_count() > 0 else null
	return job_nodes.get(key, null)

func _sync_marker() -> void:
	if marker == null or not marker.visible: return
	if marker_on == null or not is_instance_valid(marker_on):
		marker.visible = false
		return
	# tickets hang high on the rail and the clock is high on the wall, so their marker points up from underneath
	# (above would be off the top of the view, or through the ceiling)
	var under: bool = marker_on.get_parent() == ticket_root or marker_on.global_position.y > 1.9
	var top := -0.36 if under else (0.32 if marker_on is FPSurface else 0.45)
	marker.global_position = marker_on.global_position + Vector3(0, top + sin(time * 5.0) * 0.03, 0)
	marker.rotation = Vector3(PI if under else 0.0, time * 2.0, 0.0)

func _sync_hands(dt: float) -> void:
	_sync_marker()
	var tool: String = svc.tool if svc != null else ""
	held.visible = tool != ""
	if tool != "":
		var sauce: bool = Data.ING[tool].kind == "sauce"
		held.material_override = _mat(Color(Data.ING[tool].col) if not sauce or svc.ladle_g > 0.0 else Color("c3c9cc"), 0.6, 0.8 if sauce and svc.ladle_g <= 0.0 else 0.0)
		held.scale = Vector3(1.4, 0.7, 1.4) if sauce else Vector3.ONE
	# what you hold is in the hand that picked it up; each hand takes the shape of what it is doing
	var th: int = clampi(svc.tool_hand if svc != null else 0, 0, hands.size() - 1)
	if held.get_parent() != hands[th].node: held.reparent(hands[th].node, false)
	if XRRig.active: return                    # (in a headset your real hands place them: _xr)
	for i in hands.size():
		var want := "open"
		if tool != "" and i == th: want = "grip" if Data.ING[tool].kind == "sauce" else "pinch"
		elif i == 0 and grip_at != null: want = "grip"
		elif i == 1 and ir_gun != null and ir_gun.visible: want = "grip"      # (the infrared thermometer in your fist)
		_pose(hands[i], want)
	for i in hands.size():
		var h: Dictionary = hands[i]
		var goal: Vector3 = h.rest
		if h.target != null: goal = cam.to_local(h.target) + Vector3(0.02 * (1 if i == 0 else -1), 0.02, 0.05)
		if i == 0 and grip_at != null: goal = cam.to_local(grip_at) + Vector3(0.0, 0.035, 0.07)      # round the peel's handle
		if i == 1 and ir_gun != null and ir_gun.visible: goal = h.rest + Vector3(0.05, 0.06, 0.0)   # up into view, pointing it
		h.node.position = h.node.position.lerp(goal, 1.0 - exp(-dt * 14.0))

func _pose(h: Dictionary, want: String) -> void:
	if h.pose == want or not h.poses.has(want): return
	for k in h.poses: h.poses[k].visible = k == want
	h.pose = want

# ---------- touch ----------
func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		touch_seen = true
		if pad_on and e.pressed: _pad_off()                # thumbs on the screen again: the controller's hands rest
		_press(e.index, e.position, e.pressed)
	elif e is InputEventScreenDrag:
		_move(e.index, e.position, e.relative)
	elif touch_seen:
		return                                             # on a touchscreen, ignore the mouse events made from touches
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		_press(-1, e.position, e.pressed)
	elif e is InputEventMouseMotion and (e.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		_move(-1, e.position, e.relative)

func _ray(pos: Vector2) -> Dictionary:
	return _ray_from(cam.project_ray_origin(pos), cam.project_ray_normal(pos))

## what a ray from a point meets (a headset's hand points from where it is, not from the screen)
func _ray_from(from: Vector3, dir: Vector3) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(from, from + dir * 40.0)
	var res := get_world_3d().direct_space_state.intersect_ray(q)
	if res.is_empty() or not res.collider.has_meta("act"): return {"from": from, "dir": dir}
	return {"act": res.collider.get_meta("act"), "point": res.position, "from": from, "dir": dir}

## the hand a pointer is, when it is fixed (a controller's or a headset's hand), or -1 (a thumb: by the screen's side)
func _fixed_hand(index: int) -> int:
	if index >= XRP: return index - XRP
	if index >= PAD: return index - PAD
	return -1

func _press(index: int, pos: Vector2, down: bool, ray = null) -> void:
	if down:
		var hit: Dictionary = ray if ray != null else _ray(pos)
		var cap := {"start": pos, "moved": false, "kind": "look"}
		if hit.has("act"):
			var act: Dictionary = hit.act
			if act.kind == "surface":
				var s: FPSurface = act.surface
				var other := cur_view() != s.station
				if other: goto(s.station)            # first touch on another station turns you to face it
				if other and index < XRP:
					cap.kind = "none"                # (a headset's fingertip is already there: it presses at once)
				else:
					var px = s.to_px(hit.from, hit.dir)
					if px != null:
						cap.kind = "surface"
						cap.s = s
						cap.px = px
						cap.hand = index if index < 0 else (_fixed_hand(index) if index >= PAD else _hand_for(pos))   # your left thumb is your left hand
						if s.control is Bench: s.control.pad_hand[cap.hand] = index >= PAD and index < XRP
						s.press(cap.hand, px, true)
						_hand(cap.hand, s.from_px(px))
			else:
				cap.kind = "tap"
				cap.act = act
		if index >= PAD and cap.kind == "look": cap.kind = "none"     # a controller hand pointing at nothing does nothing
		ptr[index] = cap
		return
	if not ptr.has(index): return
	var c: Dictionary = ptr[index]
	ptr.erase(index)
	match c.kind:
		"surface":
			var hit: Dictionary = ray if ray != null else _ray(pos)
			var px = c.s.to_px(hit.from, hit.dir)
			c.s.press(c.hand, px if px != null else c.px, false)
			_hand(c.hand, null)
		"tap":
			tap_hand = _fixed_hand(index) if index >= PAD else (1 if c.start.x < get_viewport().get_visible_rect().size.x * 0.5 else 0)
			if not c.moved: _tap(c.act)
		"look":
			_settle()

func _move(index: int, pos: Vector2, rel: Vector2, ray = null) -> void:
	if not ptr.has(index): return
	var c: Dictionary = ptr[index]
	if pos.distance_to(c.start) > 14.0: c.moved = true
	match c.kind:
		"surface":
			var hit: Dictionary = ray if ray != null else _ray(pos)
			var px = c.s.to_px(hit.from, hit.dir)
			if px == null: return
			c.s.drag(c.hand, px, px - c.px)
			c.px = px
			_hand(c.hand, c.s.from_px(px))
		"tap":
			if c.moved: c.kind = "none" if index >= PAD else "look"
		"look":
			var k: float = LOOK * 720.0 / max(1.0, get_viewport().get_visible_rect().size.y)
			t_yaw -= rel.x * k * look_speed()
			t_pitch = clamp(t_pitch - rel.y * k * look_speed() * look_flip(), -85.0, 40.0)

## the look stick let go: settle on a station if you are looking near one
func settle_look() -> void:
	_settle()

## the background: the kitchen's hum; a wood fire crackling (louder when you are at the oven); the dining room's
## murmur, with the customers in it (louder when you face them)
func _sound(dt: float) -> void:
	Art.loop("room", 0.16, dt)
	var fire := 0.0
	var ov: Oven = svc.oven if svc != null else fire_oven
	if ov != null and ov.def.feeds and (svc != null or (oven_door != null and not oven_door.visible)):
		fire = clamp(ov.power() / 1.3, 0.0, 1.0)
	Art.loop("fire", fire * (0.85 if cur_view() == "oven" else 0.3), dt)
	var crowd := 0.0
	if svc != null:
		var n := 0
		for p in svc.parties:
			if p.state != "leave" and p.get("pos", Vector2(-100, -100)).x > -50.0: n += int(p.n)
		crowd = clamp(n / 14.0, 0.0, 1.0)
	Art.loop("murmur", crowd * (0.6 if cur_view() == "front" else 0.3), dt)
	Art.loop("rain", {"rain": 0.45, "storm": 0.75}.get(weather, 0.0) * (0.35 if dine else 1.0), dt)        # (on the van's roof; on a restaurant's windows)
	Art.loop("music", 0.0 if svc != null else 0.28, dt)        # quietly between services; in service, the room
## how fast the stick and a drag turn your head (Settings > Controls: Look speed)
func look_speed() -> float:
	return {"slow": 0.6, "normal": 1.0, "fast": 1.6}.get(String(Game.s.get("look_speed", "normal")), 1.0)

## -1 when up and down are swapped (Settings > Controls: Invert up and down)
func look_flip() -> float:
	return -1.0 if Game.s.get("invert_look", false) else 1.0

## with the phone for looking: the station you turn to face (and hold for a moment, so a glance does not count)
## becomes the one you work at. The one you are at keeps you until another is clearly nearer.
func _face_station(dt: float) -> void:
	var h := t_yaw + gyro.x
	var p := t_pitch + gyro.y
	var keys: Array = ["front", "bench", "board", "oven", "prep"] if svc != null else ["front", "bench", "oven", "prep", "stores"]
	var cur := cur_view()
	var best := cur
	var bd := _off_station(cur, h, p) - 6.0
	for st in keys:
		var d := _off_station(st, h, p)
		if d < bd and d < 32.0:
			best = st
			bd = d
	if best == cur:
		face_dwell = 0.0
		face_want = ""
		return
	if best != face_want:
		face_want = best
		face_dwell = 0.0
	face_dwell += dt
	if face_dwell >= 0.3:
		_faced = best
		face_dwell = 0.0
		face_want = ""
		goto(best)

## how far (degrees) where you look is from a station
func _off_station(st: String, h: float, p: float) -> float:
	var a: Vector2 = STATIONS.get(st, STATIONS.front)
	return Vector2(rad_to_deg(angle_difference(deg_to_rad(a.x), deg_to_rad(h))), a.y - p).length()

## a thumb is on a working surface (the dough, the board, the oven's deck, the prep tablet)
func _working() -> bool:
	for c in ptr.values():
		if c.kind == "surface": return true
	return false

## a station button, with the phone for looking: face that station from where you stand (the phone's direction now
## points at it), without having to turn round
func face(st: String) -> void:
	_faced = ""
	_vr_turn = st
	goto(st)
	_look_at(st)

## the look stick tapped: look back at the station you are at
func recentre() -> void:
	if LookStick.phone_look():
		face(cur_view())
		return
	_look_at(cur_view())

## let go of a free look near a station and you settle on it
func _settle() -> void:
	if LookStick.phone_look(): return             # the phone is your head: where it points, you look (turning to a station picks it)
	var best := ""
	var bd := SNAP
	for st in STATIONS:
		var a: Vector2 = STATIONS[st]
		var d := Vector2(rad_to_deg(angle_difference(deg_to_rad(a.x), deg_to_rad(t_yaw))), a.y - t_pitch).length()
		if d < bd:
			bd = d
			best = st
	if best != "":
		if best != cur_view(): goto(best)
		else: _look_at(best)

# ---------- a game controller: the sticks are your hands ----------
## the controller now: both sticks, both triggers, the stick clicks (your thumbs) and the shoulder buttons
func _pad_read() -> Dictionary:
	if pad_test != null: return pad_test
	return PadUI.read()

## each frame: the right stick moves the right hand over what you look at and the right trigger puts it down (a
## thumb on the screen, in effect: hold and move to press, spread, stretch, slide); the same on the left. Clicking a
## stick in is that hand's thumb: it lets go of what the hand holds. The shoulder buttons turn you to the station on
## the left or the right. Looking is your head (the phone, or the headset). A hand pointing at the game's screens (the
## top bar, the phone, a job's sheet, a dialog; in VR, the panel) is a finger there instead: a ring shows where, the
## trigger presses and drags (scrubbing, kneading, folding, buttons), the d-pad scrolls.
func _pad(dt: float) -> void:
	var p := _pad_read()
	if VRView.active and not pad_on: _gaze_dot()
	if p.is_empty():
		if pad_on: _pad_off()                      # the controller went away: the hands rest
		return
	var modal: bool = Kit.main != null and Kit.main.modal_root.visible
	var sticks: Array = [p.get("r", Vector2.ZERO), p.get("l", Vector2.ZERO)]
	var trig: Array = [float(p.get("rt", 0.0)), float(p.get("lt", 0.0))]
	var size := get_viewport().get_visible_rect().size
	if not pad_on:
		for i in 2:
			if sticks[i].length() > 0.4 or trig[i] > 0.6: pad_on = true
		for b in ["r3", "l3", "lb", "rb", "start"]:
			if p.get(b, false): pad_on = true
		if not pad_on: return
		if Kit.main != null: Kit.main.pad = true
		var spread := size.y * 0.16 if VRView.active else size.x * 0.12
		pad_at = [Vector2(size.x * 0.5 + spread, size.y * 0.66), Vector2(size.x * 0.5 - spread, size.y * 0.66)]
	if Kit.main != null and not modal: Kit.main.content.get_viewport().gui_release_focus()     # the sticks are hands, not menu keys
	# the hands reach the whole screen (the top bar too); in VR, what one eye sees
	var lo := Vector2(4, 4)
	var hi := size - Vector2(4, 4)
	if VRView.active:
		lo.x = size.x * 0.5 - size.y * 0.42
		hi.x = size.x * 0.5 + size.y * 0.42
	else:
		var fv := _fpview()
		if fv != null and fv.size.x > 1.0 and Kit.main != null:
			var sc: Vector2 = fv.size / size
			var o: Vector2 = fv.get_global_rect().position
			lo = -o / sc + Vector2(4, 4)
			hi = (Kit.main.get_viewport().get_visible_rect().size - o) / sc - Vector2(4, 4)
	for i in 2:
		var v: Vector2 = sticks[i]
		var mag := clampf((v.length() - 0.15) / 0.85, 0.0, 1.0)
		var prev: Vector2 = pad_at[i]
		if mag > 0.0:
			pad_at[i] = (prev + v.normalized() * pow(mag, 1.6) * size.y * 0.95 * look_speed() * dt).clamp(lo, hi)
			pad_last = i
		pad_over[i] = _pad_ui_point(i)
		var want: bool = trig[i] > (0.3 if pad_down[i] else 0.55)
		if want != pad_down[i]:
			pad_down[i] = want
			if want:
				if pad_over[i] != null and not pad_ui[1 - i]:
					pad_ui[i] = true                   # a finger on the screens
					_ui_mouse(pad_over[i], true, i)
				elif pad_over[i] == null:
					_press(PAD + i, pad_at[i], true)
				Art.buzz(6)
			elif pad_ui[i]:
				pad_ui[i] = false
				var u = _pad_ui_px(i)
				_ui_mouse(u if u != null else {"vp": _ui_vp(), "px": pad_ui_at[i]}, false, i)
			else:
				_press(PAD + i, pad_at[i], false)
		elif pad_down[i] and pad_at[i] != prev:
			if pad_ui[i]:
				var u = _pad_ui_px(i)
				if u != null: _ui_drag(u, i)
			else:
				_move(PAD + i, pad_at[i], pad_at[i] - prev)
	for b in ["r3", "l3", "lb", "rb", "start", "up", "down"]:
		var on: bool = p.get(b, false)
		if on and not pad_btn.get(b, false):
			if b in ["up", "down"]: _pad_scroll(b == "up")
			elif not modal: _pad_button(b)
		pad_btn[b] = on
	_pad_hover()

func _pad_button(b: String) -> void:
	match b:
		"r3", "l3":
			# a thumb: that hand lets go of what it holds
			var i := 0 if b == "r3" else 1
			if svc != null and svc.tool != "" and svc.tool_hand == i: svc.put_down()
		"lb": turn_station(-1)
		"rb": turn_station(1)
		"start": face(cur_view())                  # look at your station again (where you are looking now becomes it)

# ---- the controller's hands on the game's screens (2D) ----
## the 3D view on screen (FPView), the container this world is drawn in
func _fpview() -> Control:
	var p := get_parent()
	return p.get_parent() as Control if p != null else null

## where the game's screens are drawn: the window, or in VR the panel's viewport
func _ui_vp() -> Viewport:
	return Kit.main.vr.ui_vp if VRView.active and Kit.main.vr != null else Kit.main.get_viewport()

## where hand i points on the game's screens ({vp, px}), whatever is there; null if it misses them (in VR, the panel)
func _pad_ui_px(i: int):
	if Kit.main == null: return null
	if VRView.active:
		if Kit.main.vr == null: return null
		var px = Kit.main.vr.panel_px(cam.project_ray_origin(pad_at[i]), cam.project_ray_normal(pad_at[i]))
		return {"vp": Kit.main.vr.ui_vp, "px": px} if px != null else null
	var fv := _fpview()
	if fv == null: return null
	var sc: Vector2 = fv.size / get_viewport().get_visible_rect().size
	return {"vp": Kit.main.get_viewport(), "px": fv.get_global_rect().position + pad_at[i] * sc}

## the same, but only if something there takes a finger (a button, the phone, a sheet, a dialog), not the kitchen
func _pad_ui_point(i: int):
	var u = _pad_ui_px(i)
	if u == null: return null
	var c: Control = Kit.main.ui_at(u.px)
	var fv := _fpview()
	if c == null or c == fv or (fv != null and c.is_ancestor_of(fv)): return null
	return u

## a finger going down on (or lifting off) the game's screens (PadUI does the work)
func _ui_mouse(u: Dictionary, down: bool, i: int) -> void:
	Kit.main.pad_ui.mouse(u, down)
	pad_ui_at[i] = u.px

## and moving with it down (scrubbing, kneading, dragging)
func _ui_drag(u: Dictionary, i: int) -> void:
	Kit.main.pad_ui.drag(u, pad_ui_at[i])
	pad_ui_at[i] = u.px

## the d-pad scrolls what the last-moved hand points at on the screens (the phone's pages); in a dialog it moves
## between buttons instead (Godot's own focus)
func _pad_scroll(up: bool) -> void:
	if Kit.main != null and Kit.main.modal_root.visible: return
	var u = pad_over[pad_last]
	if u != null: Kit.main.pad_ui.scroll(u, up)

## a ring on the screens where each hand points at them
func _pad_rings() -> void:
	if Kit.main == null: return
	for i in 2:
		var u = _pad_ui_px(i) if pad_ui[i] else pad_over[i]
		Kit.main.pad_ui.ring(i, u if pad_on else null, pad_ui[i])

## turn to the next station round to the left (-1) or the right (1)
func turn_station(step: int) -> void:
	var ring: Array = ["prep", "front", "bench", "board", "oven"] if svc != null else ["prep", "front", "bench", "oven", "stores"]
	var i := ring.find(cur_view())
	var st: String = ring[wrapi(i + step, 0, ring.size())] if i >= 0 else "front"
	if LookStick.phone_look() or immersive: face(st)
	else: goto(st)

## each hand hovers over what it points at, with a dot where it would touch
func _pad_hover() -> void:
	if pad_dots.is_empty(): _pad_hover_dots()
	_pad_rings()
	for i in 2:
		if pad_over[i] != null or pad_ui[i]:
			pad_dots[i].visible = false            # it points at the screens: the ring shows where
			if not ptr.has(PAD + i): hands[i].target = null
			continue
		var hit := _ray(pad_at[i])
		var at: Vector3 = hit.point if hit.has("point") else hit.from + hit.dir * 0.6
		pad_dots[i].visible = pad_on
		pad_dots[i].global_position = at
		var c = ptr.get(PAD + i)
		if c == null or c.kind != "surface": hands[i].target = at + Vector3(0, 0.03, 0)     # hovering just over it

func _pad_hover_dots() -> void:
	for i in 2:
		var d := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.009
		sm.height = 0.018
		d.mesh = sm
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.no_depth_test = true
		m.albedo_color = Color(1, 1, 1, 0.85)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		d.material_override = m
		add_child(d)
		pad_dots.append(d)

## AR's camera mode: the camera's picture behind the kitchen, without the room's walls (the counters, the oven and the
## people stand in your room); otherwise the usual background
## On the Quest the same setting is Meta's passthrough: your real room through the headset's cameras, behind a
## see-through background.
func _ar_camera() -> void:
	var rig = Kit.main.vr.rig if Kit.main != null and Kit.main.vr != null else null
	var want := -1
	if ARMode.mode() == "camera":
		want = 999 if (XRRig.active and rig != null) else ARMode.feed_id()        # (999: the headset's passthrough)
	if want == _cam_bg or env == null: return
	if _cam_bg == 999 and rig != null: rig.passthrough(false)
	_cam_bg = want
	if want == 999:
		if not rig.passthrough(true): Kit.main.toast("This headset cannot show your room", true)
		env.background_mode = Environment.BG_COLOR
		env.background_color = Color(0, 0, 0, 0)
	elif want >= 0:
		CameraServer.set_monitoring_feeds(true)        # (Godot 4.5+: the camera server watches its feeds only when asked)
		env.background_mode = Environment.BG_CAMERA_FEED
		env.background_camera_feed_id = want
	else:
		env.background_mode = Environment.BG_COLOR
		env.background_color = Color("9cc6e8") if not dine else Color("2a2622")
	for n in shell:
		if is_instance_valid(n): n.visible = want < 0

## (Operation Pizza, a level) the gravity lever on the left wall: tap it, or grab it in a headset, to pull it
func _setup_lever() -> void:
	lever = _prop("gravlever", LEVER_AT, _mk_lever)
	lever.rotation_degrees.y = 180.0
	_tappable(lever, Vector3(0.22, 0.46, 0.18), Vector3(0, 0, 0.07), {"kind": "lever"})
	lever_handle = lever.find_child("handle", true, false) as Node3D
	beacon = lever.find_child("beacon_mesh", true, false) as MeshInstance3D
	beacon_light = OmniLight3D.new()
	beacon_light.light_color = Color(1.0, 0.45, 0.15)
	beacon_light.omni_range = 3.0
	beacon_light.light_energy = 0.0
	beacon_light.position = Vector3(0, 0.26, 0.12)
	lever.add_child(beacon_light)

## (no model) a plate, a lever on a hub in its middle and a beacon on top
func _mk_lever(root: Node3D) -> void:
	_box(Vector3(0.18, 0.4, 0.03), Vector3(0, 0, 0.015), Color("5d676c"), root)
	var hd := Node3D.new()
	hd.name = "handle"
	hd.position = Vector3(0, 0, 0.05)
	root.add_child(hd)
	_box(Vector3(0.02, 0.1, 0.02), Vector3(0, 0.05, 0.008), Color("cfd6da"), hd)
	_box(Vector3(0.05, 0.05, 0.05), Vector3(0, 0.105, 0.008), Color("e0533a"), hd)
	var b := _box(Vector3(0.045, 0.04, 0.045), Vector3(0, 0.24, 0.03), Color("f08a2a"), root)
	b.name = "beacon_mesh"

## the gravity the level's kitchen has, or null
func _gravity() -> Gravity:
	return Game.level.gravity if Game.level != null else null

## the lever down: the gravity has tripped and nobody has pulled it back up yet
func lever_down() -> bool:
	var gv := _gravity()
	return gv != null and (gv.state == "down" or gv.state == "off")

## the lever swings down when the gravity trips (and up as you pull it), and the beacon flashes while it is off
func _sync_lever(dt: float) -> void:
	var gv := _gravity()
	if gv == null: return
	var down := lever_down()
	if lever_handle != null:
		lever_handle.rotation.x = lerpf(lever_handle.rotation.x, deg_to_rad(160.0) if down else 0.0, 1.0 - exp(-dt * (6.0 if down else 14.0)))
	var flash: bool = gv.state != "on" and gv.state != "soft"
	var on := flash and fmod(time, 0.6) < 0.36
	beacon_light.light_energy = 2.5 if on else 0.0
	if beacon != null:
		if not beacon.has_meta("base"): beacon.set_meta("base", beacon.material_override)
		if on:
			if not beacon.has_meta("lit"):
				var m := StandardMaterial3D.new()
				m.albedo_color = Color(1.0, 0.55, 0.2)
				m.emission_enabled = true
				m.emission = Color(1.0, 0.5, 0.15)
				m.emission_energy_multiplier = 3.0
				beacon.set_meta("lit", m)
			beacon.material_override = beacon.get_meta("lit")
		else: beacon.material_override = beacon.get_meta("base")

## where a floating pizza has drifted to (its offset in the room, metres), as the gravity moves it: along the bench,
## out from the wall, and up off it (or down to the floor)
func _float_at(pz) -> Vector3:
	var gv := _gravity()
	if gv == null or pz == null: return Vector3.ZERO
	var th: Dictionary = gv.thing("pz%d" % pz.id)
	if th.is_empty(): return Vector3.ZERO
	var q: Vector3 = th.p
	return Vector3(q.x, q.z, -q.y)

## the dough off the bench: lifted on your knuckles, or up in the air spinning after a toss
func _sync_dough() -> void:
	if svc == null or not pizza3d.has("bench"): return
	var p: Pizza3D = pizza3d.bench
	var h: float = svc.bench.base.height() if svc.bench != null else 0.0
	var y0 := float(p.get_meta("y0", p.position.y))
	if not p.has_meta("xz0"): p.set_meta("xz0", Vector2(p.position.x, p.position.z))
	var xz0: Vector2 = p.get_meta("xz0")
	var fl := _float_at(svc.bench)
	p.position = Vector3(xz0.x + fl.x, y0 + h + fl.y, xz0.y + fl.z)
	# a soft shadow on the marble under it while it is up, smaller and fainter the higher it goes
	# the flour on the marble round it: more dusting, a whiter patch (it is used up as you work the dough)
	var showf: bool = svc.bench != null and svc.bench.stage == "shape" and svc.bench.base.method == "hand"
	if showf:
		if bench_flour == null: bench_flour = _soft_disc(Color(1.0, 0.96, 0.86, 0.9))
		bench_flour.visible = true
		bench_flour.position = Vector3(p.position.x, y0 + 0.001, p.position.z)
		var fr: float = svc.bench.base.mean_r() * p.unit * 1.35
		bench_flour.scale = Vector3(fr, 1.0, fr)
		(bench_flour.material_override as StandardMaterial3D).albedo_color.a = clampf(svc.bench.base.flour * 0.45, 0.0, 0.85)
	elif bench_flour != null:
		bench_flour.visible = false
	if h > 0.005 and svc.bench != null:
		if dough_shadow == null: dough_shadow = _soft_disc(Color(0.1, 0.08, 0.06, 0.55))
		dough_shadow.visible = true
		dough_shadow.position = Vector3(p.position.x, y0 + 0.002, p.position.z)
		var rad: float = svc.bench.base.mean_r() * p.unit * (1.0 + h * 0.8)
		dough_shadow.scale = Vector3(rad, 1.0, rad)
		(dough_shadow.material_override as StandardMaterial3D).albedo_color.a = clampf(1.0 - h * 1.5, 0.3, 1.0)
	elif dough_shadow != null:
		dough_shadow.visible = false

# ---------- a VR headset: your real hands ----------
## a soft round patch lying flat (a shadow, flour on the marble): 2 x 2 at scale 1, fading out to its edge
func _soft_disc(col: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(2, 2)
	mi.mesh = pm
	var gt := GradientTexture2D.new()
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	var gr := Gradient.new()
	gr.set_color(0, col)
	gr.set_color(1, Color(col, 0.0))
	gt.gradient = gr
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = gt
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi

## where the headset's space sits in the kitchen, so that its camera is exactly your head here (see the head's
## composition in _process: your station's turn, then the headset's own turn and position from where you started)
func xr_origin() -> Transform3D:
	var b := Basis(Vector3.UP, deg_to_rad(t_yaw))
	return Transform3D(b, Vector3(0, EYE, 0) + lean - b * _xr_ref())

## where your head was when you put the headset on (or last faced your station), in the headset's space: that place is
## your station. Height (Settings: Headset): standing, the headset's floor is the kitchen's floor, so you are your own
## height and the counters are at their real heights; seated, your eyes are put SEAT_EYE high, so the bench comes down
## to a desk. (AR on a phone: just where the phone was.)
func _xr_ref() -> Vector3:
	if ar_ref == null: return Vector3.ZERO
	var r: Vector3 = ar_ref.origin
	if XRRig.active:
		if xr_seated(): r.y += EYE - SEAT_EYE
		else: r.y = EYE
	return r

## the headset setting: seated (the kitchen brought down to you) rather than standing (real heights)
static func xr_seated() -> bool:
	return String(Game.s.get("xr_height", "standing")) == "seated"

static func xr_height_name() -> String:
	return "Headset: seated (the kitchen comes down to you)" if xr_seated() else "Headset: standing (counters at real height)"

static func next_xr_height() -> void:
	Game.s.xr_height = "standing" if xr_seated() else "seated"

## each frame in a headset: your hands where your real hands are; a fingertip on a working surface is a finger on it
## (two fingertips stretch the dough); a pinch (or the trigger) works what the hand points at further away, and the
## game's screens on the panel; the thumbstick turns you to the next station; B or Y lets go of what that hand holds;
## the menu button looks at your station again
func _xr(_dt: float) -> void:
	var o := xr_origin()
	if svc != null and peel_stand == null: _make_peel_stand()
	if svc != null and wheel_rest == null: _make_wheel_rest()
	var hs := [XRRig.hand(0), XRRig.hand(1)]
	for i in 2:
		if hs[i].get("tracked", false): _xr_place_hand(i, o, hs[i])
		elif xr_hands[i] is VRHand: xr_hands[i].visible = false
	var holding := _xr_dough(o, hs)
	for i in 2:
		var h: Dictionary = hs[i]
		if not h.get("tracked", false):
			_xr_release(i)
			continue
		_xr_grab(i, h, o)
		_xr_ladle_dip(i)
		_xr_peel(i, h, _dt)
		_xr_turner(i)
		_xr_brush(i)
		var tip := _xr_tip(i, h, o)
		_xr_wheel(i)
		_xr_mop(i, h, o)
		var aim: Transform3D = o * (h.aim as Transform3D)
		var touching := false if holding else _xr_touch(i, tip)
		# a fingertip at the panel (within reach in front of you) pokes the game's screens on it
		var pk := 0
		if not touching and not xr_ui[i] and not xr_pinch[i] and Kit.main != null and Kit.main.vr != null:
			pk = Kit.main.vr.poke(i, tip, _pokeable)
		if pk > 0: _xr_laser(i, aim.origin, null)
		else: _xr_point(i, aim, float(h.get("pinch", 0.0)), touching)
		_xr_buttons(i, h)

## your real hands under the lifted dough (two fingertips held still on it lift it, as on the screen): turning them
## round each other turns it and its weight stretches it; throwing them up throws it, spinning as fast as you were
## turning it; bringing them down to the marble sets it down. True while they hold it.
func _xr_dough(o: Transform3D, hs: Array) -> bool:
	if svc == null or svc.bench == null or svc.view != "bench" or not surfaces.has("bench"): return false
	var b: PizzaBase = svc.bench.base
	var bench: Bench = surfaces.bench.control
	var h0: Dictionary = hs[0]
	var h1: Dictionary = hs[1]
	var both: bool = h0.get("tracked", false) and h1.get("tracked", false)
	var s: FPSurface = surfaces.bench
	if b.air > 0.0 and both and pizza3d.has("bench"):
		# tossed: both hands under it as it comes down catch it (FPWorld tells the bench; it lands on them)
		var c: Vector3 = pizza3d.bench.global_position
		var ok := true
		for k in 2:
			var tp := _xr_tip(k, hs[k], o)
			var lz := s.to_local(tp).z
			ok = ok and Vector2(tp.x - c.x, tp.z - c.z).length() < 0.25 and lz > 0.03 and tp.y < c.y + 0.08
		bench.xr_catch = ok
	if not b.lifted:
		bench.xr_hold = false
		xr_dough_prev = null
		return false
	if not both: return true
	if not bench.xr_hold:
		bench.xr_hold = true                          # (the fingertips that lifted it are under it now, off the marble)
		xr_dough_up = false
		for i in 2:
			if xr_touch[i] != null:
				_press(XRP + i, Vector2.ZERO, false, _xr_down(xr_touch[i], xr_tip[i]))
				xr_touch[i] = null
	var t0 := _xr_tip(0, h0, o)
	var t1 := _xr_tip(1, h1, o)
	var mid := (t0 + t1) * 0.5
	if pizza3d.has("bench"): b.hold_h = clampf(mid.y + 0.01 - float(pizza3d.bench.get_meta("y0", 0.0)), 0.02, 0.7)   # (it is where your hands are)
	var ang := atan2(t1.z - t0.z, t1.x - t0.x)
	var now := Time.get_ticks_usec()
	if xr_dough_prev != null:
		var dt := bench.frame_dt(maxf((now - int(xr_dough_prev.t)) / 1000000.0, 0.001))
		bench.twist(angle_difference(float(xr_dough_prev.ang), ang))
		xr_dough_v = xr_dough_v.lerp((mid - (xr_dough_prev.mid as Vector3)) / dt, 0.5)
		if xr_dough_v.y > 0.9:
			bench.tossed(b.toss(bench.spin(), clampf(xr_dough_v.y / 2.2, 0.4, 1.1)))
			bench.xr_hold = false
			xr_dough_prev = null
			xr_dough_v = Vector3.ZERO
			return true
	xr_dough_prev = {"mid": mid, "ang": ang, "t": now}
	var z := minf(s.to_local(t0).z, s.to_local(t1).z)
	if z > 0.04: xr_dough_up = true                   # (raised off the marble...)
	elif z < 0.02 and xr_dough_up:
		b.lifted = false                              # (...and brought back down to it)
		b.hold_h = 0.12
		bench.xr_hold = false
		xr_dough_prev = null
	return true

## the hand model on your real hand, shaped by what it does
func _xr_place_hand(i: int, o: Transform3D, h: Dictionary) -> void:
	var hn: Node3D = hands[i].node
	var palm: Transform3D = o * (h.get("palm", h.aim) as Transform3D)
	var vh := _vr_hand(i)
	if vh != null:
		# the rigged hand: on the controller round its handle, its fingers following the buttons; or on your tracked
		# palm, its fingers following yours
		hn.visible = false
		vh.visible = true
		if h.has("joints"):
			vh.on_palm(palm)
			var js := []
			for t in h.joints: js.append(o * (t as Transform3D).origin)
			vh.track(js)
		else:
			vh.on_grip(palm)
			var c := _xr_curls(i, h)
			vh.curl(c[0], c[1])
		return
	hn.global_transform = palm * Transform3D(Basis(), Vector3(0.0, 0.0, 0.05))     # (the model's wrist sits behind the palm)
	var want := "open"
	if svc != null and svc.tool != "" and svc.tool_hand == i: want = "grip" if Data.ING[svc.tool].kind == "sauce" else "pinch"
	elif float(h.get("pinch", 0.0)) > 0.6: want = "pinch"
	elif float(h.get("grip", 0.0)) > 0.6: want = "grip"
	_pose(hands[i], want)

## the grip (the full hand: a controller's grip, a tracked hand's fist) takes hold of what is at your palm, and opening
## the hand lets go of it where the hand is. From a pan you take a handful: open your hand over the pizza and it
## drops there (anywhere else it goes back). A log from the stack goes on the fire if you let go of it at the oven's
## mouth; a handful of flour from the tub dusts the bench if you let go over it. Anything else you can tap (a
## ticket, the pass, the bin, the clock, a ladle) does what a tap does as you take hold of it.
func _xr_grab(i: int, h: Dictionary, o: Transform3D) -> void:
	var g := float(h.get("grip", 0.0))
	var on: bool = g > (0.4 if xr_grip[i] else 0.65)
	if on == xr_grip[i]: return
	xr_grip[i] = on
	var vh := _vr_hand(i)
	var palm: Vector3 = vh.palm() if vh != null else (o * (h.get("palm", h.aim) as Transform3D)).origin
	if on and Kit.main != null and Kit.main.vr != null and Kit.main.vr.paper_grab(i, palm): return     # (the clipboard)
	if on: _xr_take(i, palm)
	else: _xr_let_go(i, palm)

## the thing you can take hold of nearest a point (within reach), as its act, or null
func _act_near(at: Vector3, reach: float):
	var b = _body_near(at, reach)
	return b.get_meta("act") if b != null else null

## the tappable body nearest a point (within reach), or null
func _body_near(at: Vector3, reach: float):
	var q := PhysicsShapeQueryParameters3D.new()
	var sp := SphereShape3D.new()
	sp.radius = reach
	q.shape = sp
	q.transform = Transform3D(Basis(), at)
	var best = null
	var bd := INF
	for r in get_world_3d().direct_space_state.intersect_shape(q, 24):
		var c = r.collider
		if c == null or not c.has_meta("act"): continue
		# to the middle of the shape touched (one body can have its shape off to one side: a pigeonhole in the rack)
		var sh = (c as CollisionObject3D).shape_owner_get_owner((c as CollisionObject3D).shape_find_owner(r.shape))
		var d: float = (sh as Node3D if sh is Node3D else c as Node3D).global_position.distance_to(at)
		if d < bd:
			bd = d
			best = c
	return best

func _xr_take(i: int, palm: Vector3) -> void:
	if _at_mop_handle(palm):
		tap_hand = i
		XRRig.pulse(i, 0.5, 0.04)
		_xr_hold_mop(i)
		return
	var body = _body_near(palm, GRAB_REACH)
	if body == null: return
	var act: Dictionary = body.get_meta("act")
	tap_hand = i
	XRRig.pulse(i, 0.5, 0.04)
	if String(act.kind) == "job" and act.get("job", "") == "clean_boh" and mop_rest != null and floor_dirt != null:
		_xr_hold_mop(i)
		return
	match String(act.kind):
		"pan":
			if svc == null: return
			_tap(act)
			if svc.tool != "" and svc.tool_hand == i and Data.ING[svc.tool].kind != "sauce":
				_xr_hold(i, "pan", Color(Data.ING[svc.tool].col))
		"log":
			if svc == null: return
			_xr_hold(i, "log", Color("6b4a2b"))
		"flour":
			if svc == null or svc.bench == null or svc.bench.base.method != "hand": return
			_xr_hold(i, "flour", Color("f6f1e6"))
		"ladle":
			if svc == null: return
			_tap(act)
			if svc.tool != "" and svc.tool_hand == i and Data.ING[svc.tool].kind == "sauce": _xr_hold_ladle(i, int(act.oz), body.get_parent())
		"peel":
			if svc == null or (xr_held[1 - i] != null and xr_held[1 - i].kind == "peel"): return
			_xr_hold_peel(i)
		"turner":
			if svc == null or (xr_held[1 - i] != null and xr_held[1 - i].kind == "turner"): return
			_xr_hold_peel(i, "turner")
		"brush":
			if svc == null or (xr_held[1 - i] != null and xr_held[1 - i].kind == "brush"): return
			_xr_hold_peel(i, "brush")
		"wheel":
			if svc == null or (xr_held[1 - i] != null and xr_held[1 - i].kind == "wheel"): return
			_xr_hold_wheel(i)
		"phone":
			if handset != null: _hs_take(i)
			else: _tap(act)
		_:
			_tap(act)
			# paperwork taken out of the rack (or off its hook) comes out in the hand that took it
			if kitchen != null and kitchen.paper_page() != null and Kit.main.vr != null: Kit.main.vr.paper_from(i)

## the ladle itself in your fist: the handle up through it, the bowl below your little finger (where you scoop and
## pour with it); its hook on the rail is empty while you have it
func _xr_hold_ladle(i: int, oz: int, _rack: Node3D) -> void:
	var vh := _vr_hand(i)
	var s := 1.0 if i == 0 else -1.0
	var lad := _prop("ladle.%d" % oz, Vector3.ZERO, _mk_ladle.bind(oz), vh)
	if vh != null: lad.transform = Transform3D(Basis(Vector3(0, 0, 1), deg_to_rad(90.0 * s)), Vector3(-0.06 * s, 0.0, 0.0))
	xr_held[i] = {"kind": "ladle", "node": lad, "oz": oz, "in_pan": false}

## the launching peel in your fist: it reaches forward from your hand, its blade flat (worked out in the controller's
## grip frame, OpenXR's: -Z where your index finger points, +Y up), so it lies as a peel does whichever hand holds it
## (the turning peel the same way: a small round blade on a longer handle; the oven brush too, its head down below the
## line of your arm where its handle slopes down to it)
func _xr_hold_peel(i: int, kind: String = "peel") -> void:
	var vh := _vr_hand(i)
	var pl := _peel_node(kind)
	(vh if vh != null else self).add_child(pl)
	var reach: float = {"peel": PEEL_REACH, "turner": TURNER_REACH, "brush": BRUSH_REACH}[kind]
	var in_grip := Transform3D(Basis(Vector3.UP, deg_to_rad(90.0)), Vector3(0, -0.02 - (BRUSH_DROP if kind == "brush" else 0.0), -reach))
	pl.transform = Transform3D(Basis(Vector3(0, 0, 1), deg_to_rad(90.0 if i == 1 else -90.0)), Vector3.ZERO).affine_inverse() * in_grip
	var stand: Node3D = {"peel": peel_stand, "turner": turner_stand, "brush": brush_stand}[kind]
	if stand != null: stand.visible = false
	xr_held[i] = {"kind": kind, "node": pl, "prev": null, "v": Vector3.ZERO, "trig": false, "last": null, "on": null, "mode": ""}

## a peel to hold: the launching peel or the turning peel, the models the oven uses (full size: you hold the end of
## the handle), its blade centred on the node and flat, the handle back along -X
const TURNER_REACH := 1.08
const BRUSH_REACH := 1.21       # the oven brush: its head this far forward of your fist ...
const BRUSH_DROP := 0.29        # ... and this far down (its handle slopes up to your hand)
func _peel_node(kind: String) -> Node3D:
	var pl := Node3D.new()
	var m := Art.model({"peel": "fp.peel", "turner": "fp.peel.turning", "brush": "fp.oven_brush"}[kind])
	if m != null:
		pl.add_child(m)
		_shade(m)
		return pl
	if kind == "brush":
		# the head across, the bristles' tips at the origin, the handle sloping up and back to your fist
		_box(Vector3(0.05, 0.03, 0.2), Vector3(0, 0.047, 0), Color("c9a06a"), pl)
		_box(Vector3(0.04, 0.032, 0.19), Vector3(0, 0.016, 0), Color("b8913f"), pl, 0.45, 0.5)
		var hd := _cyl(0.011, 1.24, Vector3(-0.64, 0.2, 0), Color("d5d9db"), pl, 0.3)
		hd.rotation_degrees.z = 90.0 - 12.5
		return pl
	var br := 0.17 if kind == "peel" else 0.1
	_cyl(br, 0.006, Vector3(0, 0.003, 0), Color("d5d9db"), pl, 0.3)                 # the blade
	var h := _cyl(0.014, 0.95, Vector3(-br - 0.475, 0.012, 0), Color("b98a55"), pl)   # the handle, back to your fist
	h.rotation_degrees.z = 90
	return pl

## the pizza wheel in your fist: its handle through your hand, the wheel forward of it and tipped down, the way you
## hold one to cut (worked out in the controller's grip frame, as the peel is)
func _xr_hold_wheel(i: int) -> void:
	var vh := _vr_hand(i)
	var wh := _wheel_node()
	(vh if vh != null else self).add_child(wh)
	var grip_at := Vector3(-0.135, WHEEL_R + 0.048, 0.0)                  # the middle of the handle, in the model
	var lift := atan2(0.034, 0.122)                                       # (the handle rises toward its end)
	var in_grip := Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-30.0)) * Basis(Vector3.UP, deg_to_rad(90.0)) * Basis(Vector3(0, 0, 1), lift), Vector3.ZERO) * Transform3D(Basis(), -grip_at)
	wh.transform = Transform3D(Basis(Vector3(0, 0, 1), deg_to_rad(90.0 if i == 1 else -90.0)), Vector3.ZERO).affine_inverse() * in_grip
	if wheel_rest != null: wheel_rest.visible = false
	xr_held[i] = {"kind": "wheel", "node": wh, "prev": null}

## the pizza wheel model (or a stand-in): the bottom of its wheel at the origin, the handle back along -X; its wheel
## turns round the node named "wheel" (at the axle)
func _wheel_node() -> Node3D:
	var n := Node3D.new()
	var m := Art.model("fp.cutter.wheel")
	if m != null:
		n.add_child(m)
		_shade(m)
		return n
	var piv := Node3D.new()
	piv.name = "wheel"
	piv.position = Vector3(0, WHEEL_R, 0)
	n.add_child(piv)
	var d := _cyl(WHEEL_R, 0.003, Vector3.ZERO, Color("dfe4e7"), piv, 0.3)
	d.rotation_degrees.x = 90
	var h := _cyl(0.013, 0.13, Vector3(-0.12, WHEEL_R + 0.045, 0), TOMATO_COL, n)
	h.rotation_degrees.z = 75
	return n
const TOMATO_COL := Color("e0533a")

## where the held wheel touches what is under it: the lowest point of its rim
func _wheel_contact(i: int) -> Vector3:
	var piv := _wheel_pivot(i)
	if piv == null: return (xr_held[i].node as Node3D).global_position
	var n := piv.global_transform.basis.z.normalized()
	var down := Vector3.DOWN - n * Vector3.DOWN.dot(n)
	if down.length() < 0.01: return piv.global_position + Vector3.DOWN * WHEEL_R
	return piv.global_position + down.normalized() * WHEEL_R

func _wheel_pivot(i: int) -> Node3D:
	if xr_held[i] == null or xr_held[i].kind != "wheel" or not is_instance_valid(xr_held[i].node): return null
	return (xr_held[i].node as Node3D).find_child("wheel", true, false) as Node3D

## each frame with the wheel in your hand: rolled along the board it turns (and you feel it); the cut itself is the
## board's: the wheel's rim is your fingertip there (_xr_tip), so rolled across the pizza and lifted, it is a cut
func _xr_wheel(i: int) -> void:
	var piv := _wheel_pivot(i)
	if piv == null: return
	var held = xr_held[i]
	var c := _wheel_contact(i)
	if held.prev != null and xr_touch[i] != null:
		var mv: Vector3 = c - (held.prev as Vector3)
		var fwd := (held.node as Node3D).global_transform.basis.x       # (the handle's way, not the turning wheel's)
		var roll := mv.dot(fwd) / WHEEL_R
		piv.rotate_object_local(Vector3(0, 0, 1), -roll)
		held.rolled = float(held.get("rolled", 0.0)) + absf(roll)
		if absf(mv.dot(fwd)) > 0.004: XRRig.pulse(i, 0.15, 0.015)
	held.prev = c

## which hand holds a thing of this kind, or -1
func _xr_holding(kind: String) -> int:
	for i in 2:
		if xr_held[i] != null and xr_held[i].kind == kind: return i
	return -1

## each frame with the turning peel in your hand, in the oven: its blade slid under a pizza's edge on the deck lifts
## that side, and moving the blade turns the pizza (pushed forward with the left side lifted, it turns to the right:
## OvenView's lift); lift the blade away and it is set down. Slid under the middle and raised, it holds the pizza up to
## the dome (the top finishes, the base stops); lower it and the pizza is set back down.
func _xr_turner(i: int) -> void:
	var held = xr_held[i]
	if held == null or held.kind != "turner" or svc == null: return
	var ov: Oven = svc.oven
	var ovv: OvenView = ctrls.oven
	var b := _peel_blade(i)
	var dp := _deck2d(b)
	var at_deck: bool = absf(b.y - ov_y) < 0.035
	if held.on != null and not ov.items.has(held.on):
		held.on = null
		ovv.drag = null
	if held.on == null:
		if not at_deck: return
		for o in ov.mine():
			if o.auto: continue
			var pr: float = ovv._pizza_r(o.pz)
			var d := dp.distance_to(o.at)
			if d < pr * 0.4:
				held.on = o
				held.mode = "under"
				return
			if d < pr * 1.1:
				ovv.drag = {"pz": o.pz, "o": o, "mode": "lift", "pos": dp, "start": dp, "last": dp, "edge": (dp - o.at).angle() - o.pz.turn}
				o.lifted = true
				held.on = o
				held.mode = "lift"
				Art.sfx("tap", true, 0.2)
				XRRig.pulse(i, 0.4, 0.04)
				return
		return
	var o: Dictionary = held.on
	var pr: float = ovv._pizza_r(o.pz)
	match String(held.mode):
		"lift":
			if at_deck and dp.distance_to(o.at) < pr * 0.45:
				# slid on in, right under its middle: the whole pizza is on the blade now (raise it to the dome)
				ovv._up(dp)
				held.mode = "under"
			elif at_deck and dp.distance_to(o.at) < pr * 1.6: ovv._move(dp)
			else:
				ovv._up(dp)
				held.on = null
		"under":
			if dp.distance_to(o.at) > pr * 0.6 or b.y < ov_y - 0.04: held.on = null
			elif b.y > ov_y + 0.06:
				ovv.drag = {"pz": o.pz, "o": o, "mode": "dome", "pos": o.at, "start": o.at, "last": o.at, "t0": 0.0}
				ovv.dome(ovv.drag)
				held.mode = "dome"
				XRRig.pulse(i, 0.4, 0.04)
		"dome":
			if b.y < ov_y + 0.03 or dp.distance_to(o.at) > pr:
				ovv._up(o.at)
				held.on = null

## each frame with the oven brush in your hand: its head down on the deck sweeps what it passes over (OvenView's brush)
func _xr_brush(i: int) -> void:
	var held = xr_held[i]
	if held == null or held.kind != "brush" or svc == null: return
	var b := _peel_blade(i)
	var dp := _deck2d(b)
	if absf(b.y - ov_y) > 0.03 or dp.y > OvenView.MOUTH_Y or not svc.oven.on_floor(dp, 0.0):
		held.last = null
		return
	if held.last != null and (held.last as Vector2).distance_to(dp) > 0.5:
		if svc.oven_brush(held.last, dp) and svc.oven.debris() > 0.05: XRRig.pulse(i, 0.15, 0.02)
	held.last = dp

## where a pizza on your peel sits: on its blade
func _peel_carry_at() -> Vector3:
	for i in 2:
		if xr_held[i] != null and xr_held[i].kind == "peel": return _peel_blade(i) + Vector3(0, 0.006, 0)
	return Vector3.ZERO

## in a headset, the launching peel standing by the oven, to take by its handle (made the first time it is needed)
func _make_peel_stand() -> void:
	if peel_stand != null or svc == null: return
	peel_stand = _stand("peel", Vector3(peel_x, 0.0, -0.2))          # (leaning on the front of the oven, or its landing)
	if Equip.has("turner"): turner_stand = _stand("turner", Vector3(peel_x, 0.0, 0.66))
	if Equip.has("oven_brush"): brush_stand = _stand("brush", Vector3(peel_x, 0.0, 0.9))

## a peel leaning on the front of the oven beside the mouth: its blade on the floor, its handle up at your hand (the
## stand's origin is the end of the handle, where you take hold)
## in a headset, the pizza wheel lying on the counter behind the board (if the kitchen has one)
func _make_wheel_rest() -> void:
	if wheel_rest != null or svc == null or Equip.cutter() != "wheel": return
	wheel_rest = Node3D.new()
	add_child(wheel_rest)
	wheel_rest.position = Vector3(1.1, 0.933, -1.09)
	var wh := _wheel_node()
	wh.rotation_degrees.x = 90.0                        # on its side, the handle toward you, clear of the board
	wheel_rest.add_child(wh)
	_tappable(wheel_rest, Vector3(0.14, 0.06, 0.08), Vector3(-0.13, 0.0, 0.09), {"kind": "wheel"})

func _stand(kind: String, at: Vector3) -> Node3D:
	var pl := _peel_node(kind)
	var br: float = {"peel": 0.165, "turner": 0.1, "brush": 0.05}[kind]
	var reach: float = {"peel": PEEL_REACH, "turner": TURNER_REACH, "brush": Vector2(BRUSH_REACH, BRUSH_DROP).length()}[kind]   # the blade's middle from your fist
	var st := Node3D.new()
	add_child(st)
	pl.rotation_degrees.z = -84.5 if kind == "brush" else -97.0       # the handle up, leaning back against the oven
	var dir := Vector3(sin(deg_to_rad(7.0)), cos(deg_to_rad(7.0)), 0)
	st.position = at + Vector3(0, 0.01 + br, 0) + dir * reach
	pl.position = -dir * reach
	st.add_child(pl)
	_tappable(st, Vector3(0.1, 0.24, 0.1), Vector3(0, -0.08, 0), {"kind": kind})
	return st

## the middle of the held peel's blade, in the kitchen
func _peel_blade(i: int) -> Vector3:
	return (xr_held[i].node as Node3D).global_position

## a point in the oven (the deck's own units), from the kitchen
func _deck2d(p: Vector3) -> Vector2:
	return Vector2((p.z - ov_z0) / ov_sz, OvenView.MOUTH_Y - (p.x - ov_xm) / ov_sx)

## each frame with the peel in your hand: slid under a pizza (on the landing shelf by the oven or on the deck) it takes
## it on; with a pizza on it and the blade over the deck, a sharp pull back (or the trigger) slides it off there; a baked
## one slides off onto the cutting board
func _xr_peel(i: int, h: Dictionary, dt: float) -> void:
	var held = xr_held[i]
	if held == null or held.kind != "peel" or svc == null: return
	var b := _peel_blade(i)
	if held.prev != null: held.v = (held.v as Vector3).lerp((b - (held.prev as Vector3)) / maxf(dt, 0.001), 0.5)
	held.prev = b
	var trig: bool = float(h.get("pinch", 0.0)) > 0.7
	var pressed: bool = trig and not held.trig                 # (the trigger as you press it, not while it is held)
	held.trig = trig
	# after taking a pizza on or sliding one off, the peel waits until its blade has moved away from there
	if held.last != null:
		if b.distance_to(held.last) < 0.12: return
		held.last = null
	var ov: Oven = svc.oven
	var r_m: float = ov.prad * ov_sz
	if peel_carry == null:
		# under a pizza on the landing shelf, or one of yours on the deck
		for k in ov.shelf.size():
			var at := _deck3d(shelf3d[mini(k, shelf3d.size() - 1)], shelf_y)
			if Vector2(b.x - at.x, b.z - at.z).length() < r_m * 0.6 and absf(b.y - at.y) < 0.04:
				peel_carry = {"pz": ov.shelf[k], "from": "shelf"}
				held.last = b
				XRRig.pulse(i, 0.5, 0.05)
				Art.sfx("peel", true)
				return
		for o in ov.mine():
			if o.auto: continue
			var at := _deck3d(o.at)
			if Vector2(b.x - at.x, b.z - at.z).length() < r_m * 0.6 and absf(b.y - at.y) < 0.04:
				svc.oven_pull(o)                                 # (it is out of the oven: on the peel, then the board)
				peel_carry = {"pz": o.pz, "from": "board"}
				held.last = b
				XRRig.pulse(i, 0.5, 0.05)
				return
		return
	# a pizza on the peel: slide it off where the blade is
	var back: Vector3 = (held.node as Node3D).global_transform.basis.x       # (along the handle, toward the blade)
	var jerk: bool = (held.v as Vector3).dot(back) < -0.8 or pressed
	if not jerk: return
	var pz: Pizza = peel_carry.pz
	var dp := _deck2d(b)
	if absf(b.y - ov_y) < 0.08 and ov.on_floor(dp, ov.prad):
		if peel_carry.from == "board": svc.board.erase(pz)
		if ov.free_place():
			if ov.spot_ok(dp): svc.oven_load(pz, ov.free_slot(), dp)
			else:
				Kit.main.toast("No room there" if dp.distance_to(ov.fire_pos) > 52.0 + ov.prad else "Not on the fire!", true)
				if peel_carry.from == "board": svc.board.append(pz)
				return
		else:
			var slot := ov.free_slot_near(dp)
			if slot < 0:
				Kit.main.toast("The oven is full", true)
				if peel_carry.from == "board": svc.board.append(pz)
				return
			svc.oven_load(pz, slot)
		peel_carry = null
		held.last = b
		XRRig.pulse(i, 0.6, 0.06)
	elif surfaces.has("board") and peel_carry.from == "board":
		var sb: FPSurface = surfaces.board
		var lz := sb.to_local(b).z
		if lz > -0.02 and lz < 0.08 and Vector2(sb.to_local(b).x, sb.to_local(b).y).length() < 0.3:
			peel_carry = null                                  # (it was on the board already, as far as the kitchen goes)
			held.last = b
			Art.sfx("peel", true)
			XRRig.pulse(i, 0.6, 0.06)

## the bottom of the held ladle's bowl, in the kitchen
func _ladle_bowl(i: int) -> Vector3:
	var lad: Node3D = xr_held[i].node
	return lad.global_transform * Vector3(0, -0.27 - (0.025 + 0.006 * int(xr_held[i].oz)) * 0.45, 0)

## the held ladle dipped in the sauce pan scoops from it (once each time it goes in)
func _xr_ladle_dip(i: int) -> void:
	var held = xr_held[i]
	if held == null or held.kind != "ladle" or svc == null or svc.bench == null: return
	var sauce: String = svc.bench.rec.sauce
	var body = _body_near(_ladle_bowl(i), 0.07) if sauce != "" else null
	var a = body.get_meta("act") if body != null else {}
	var inside: bool = a is Dictionary and a.get("kind", "") == "pan" and int(a.get("i", -1)) == Stock.rail_slot(sauce)
	if inside and not held.in_pan and svc.ladle_g <= 0.0:
		tap_hand = i
		_tap(a)
		XRRig.pulse(i, 0.4, 0.04)
	held.in_pan = inside

## something in your fist, shown there (at the model's grip point, where a handle sits in the fist)
func _xr_hold(i: int, kind: String, col: Color) -> void:
	var mi := MeshInstance3D.new()
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	mi.material_override = m
	if kind == "log":
		var cm := CylinderMesh.new()
		cm.top_radius = 0.03
		cm.bottom_radius = 0.032
		cm.height = 0.26
		mi.mesh = cm
		mi.rotation_degrees.z = 90.0                       # (along the knuckles, across the fist)
	else:
		var sm := SphereMesh.new()
		sm.radius = 0.028
		sm.height = 0.045
		mi.mesh = sm
	var vh := _vr_hand(i)
	if vh != null: vh.add_child(mi)
	else: add_child(mi)
	xr_held[i] = {"kind": kind, "node": mi}

func _xr_let_go(i: int, palm: Vector3) -> void:
	var held = xr_held[i]
	xr_held[i] = null
	if held == null: return
	XRRig.pulse(i, 0.3, 0.03)
	if held.kind == "mop":
		_mop_back(held)
		return
	if is_instance_valid(held.node): held.node.queue_free()
	match String(held.kind):
		"wheel":
			if wheel_rest != null: wheel_rest.visible = true
		"turner":
			if turner_stand != null: turner_stand.visible = true
			if held.on != null and ctrls.oven.drag != null: ctrls.oven._up(held.on.at)
		"brush":
			if brush_stand != null: brush_stand.visible = true
		"peel":
			if peel_stand != null: peel_stand.visible = true
			peel_carry = null                                 # (a pizza on it stays where the kitchen has it: the shelf or the board)
		"ladle":
			# back on its hook (what was in it goes back in the pan)
			if svc != null and svc.tool != "" and svc.tool_hand == i and Data.ING[svc.tool].kind == "sauce":
				svc.ladle_g = 0.0
				svc.put_down()
		"pan":
			if svc == null or svc.tool == "" or svc.tool_hand != i: return
			var p = _bench_under(palm)
			if p != null and svc.bench != null and (p as Vector2).length() < svc.bench.base.mean_r() * 1.05:
				_drop_handful(p)
			svc.put_down()                                  # (the rest goes back in the pan)
		"log":
			if svc != null and svc.oven.def.feeds and (palm.distance_to(_deck3d(svc.oven.fire_pos)) < 0.6 or palm.distance_to(_oven_mouth()) < 0.3):
				svc.add_log()
				Art.sfx("log")
		"flour":
			if svc != null and _bench_under(palm) != null: svc.dust()
		"handset":
			_hs_let_go()

## the point on the dough (bench units, its middle at 0,0) straight under a point in the kitchen, if it is over the bench
func _bench_under(at: Vector3):
	if not surfaces.has("bench"): return null
	var s: FPSurface = surfaces.bench
	if s.to_local(at).z < 0.0 or s.to_local(at).z > 0.45: return null
	var px = s.to_px(at, -s.global_transform.basis.z.normalized())
	if px == null: return null
	if px.x < 0.0 or px.y < 0.0 or px.x > s.vp.size.x or px.y > s.vp.size.y: return null
	return s.control._local(px)

## a handful let go over the pizza at p: a few pieces of a topping, or cheese scattered round there
func _drop_handful(p: Vector2) -> void:
	var it: Dictionary = Data.ING[svc.tool]
	var n := 3 if it.kind == "top" else 6
	for k in n:
		var q: Vector2 = p + Vector2.from_angle(k * TAU / n + randf() * 0.5) * (0.0 if k == 0 else randf_range(6.0, 16.0))
		svc.apply_tool(q, null)
	Art.sfx("sprinkle", true)

## the mop out of its bucket into your hand (in a headset). The bucket's water has the detergent in it: a clean's
## worth of chemicals goes in as you take it out (with less than half, it is water only and never comes up clean)
func _xr_hold_mop(i: int) -> void:
	if xr_held[1 - i] != null and xr_held[1 - i].kind == "mop": return
	var mp: Node3D = mop_rest.node
	var t := mp.global_transform
	mp.get_parent().remove_child(mp)
	add_child(mp)
	mp.global_transform = t
	var want := Hygiene.chem_needed("boh")
	var got: Dictionary = Stock.take("sanitiser", want)
	floor_dirt.mopping = true
	xr_held[i] = {"kind": "mop", "node": mp, "prev": null, "level0": Hygiene.level("boh"), "dirt0": floor_dirt.total(),
		"got": 0.0, "soap": float(got.got) >= want * 0.5}
	Art.sfx("pickup")
	if not xr_held[i].soap and Kit.main != null: Kit.main.toast("No cleaning chemicals: mopping with water only", true)

## each frame with the mop in your hand: its head on the floor out along where your hand points, as far as the handle
## reaches below your hand, the handle up through your fist; pushed over the dirt, the dirt comes up (two passes for a
## patch with the detergent, four with water), and you feel it. Lifted (your hand higher than the handle), it hangs
func _xr_mop(i: int, h: Dictionary, o: Transform3D) -> void:
	var held = xr_held[i]
	if held == null or held.kind != "mop" or not is_instance_valid(held.node): return
	var vh := _vr_hand(i)
	var hand: Vector3 = vh.palm() if vh != null else (o * (h.get("palm", h.aim) as Transform3D)).origin
	var fwd: Vector3 = -(o * (h.aim as Transform3D)).basis.z
	var flat := Vector3(fwd.x, 0.0, fwd.z)
	if flat.length() < 0.05: flat = cam.global_transform.basis.z * Vector3(-1, 0, -1)
	flat = flat.normalized()
	var on_floor: bool = hand.y < MOP_GRIP
	var head: Vector3 = hand - Vector3(0, MOP_GRIP, 0)
	if on_floor: head = Vector3(hand.x, 0.0, hand.z) + flat * sqrt(MOP_GRIP * MOP_GRIP - hand.y * hand.y)
	head.x = clampf(head.x, -1.55, 1.55)
	head.z = clampf(head.z, -1.05, 1.22)
	var up := (hand - head).normalized()
	var side := up.cross(flat)
	if side.length() < 0.01: side = Vector3.RIGHT
	side = side.normalized()
	(held.node as Node3D).global_transform = Transform3D(Basis(side, up, side.cross(up)), head)
	if on_floor and held.prev != null:
		var moved := Vector2(head.x - held.prev.x, head.z - held.prev.z).length()
		if moved > 0.0005 and moved < 0.5:
			var got: float = floor_dirt.scrub(Vector2(head.x, head.z), moved, MOP_LIFT if held.soap else MOP_LIFT * 0.5)
			held.got += got
			if got > 0.0: XRRig.pulse(i, 0.12, 0.02)
	held.prev = head if on_floor else null

## whether a hand at `at` is round the handle of the mop standing in its bucket (from its socket to its grip)
func _at_mop_handle(at: Vector3) -> bool:
	if mop_rest == null or floor_dirt == null or not is_instance_valid(mop_rest.node): return false
	var mp: Node3D = mop_rest.node
	if mp.get_parent() != mop_rest.parent: return false
	var a: Vector3 = mp.global_transform * Vector3(0, 0.25, 0)
	var b: Vector3 = mp.global_transform * Vector3(0, MOP_STICK, 0)
	return Geometry3D.get_closest_point_to_segment(at, a, b).distance_to(at) < GRAB_REACH

## where the mop in hand i has its head (the middle of its bottom), or null
func _mop_head(i: int):
	if xr_held[i] == null or xr_held[i].kind != "mop": return null
	return (xr_held[i].node as Node3D).global_position

## the mop back in its bucket: the job done as far as you took it, as the cleaning sheet counts it (how much of the
## dirt came up, the detergent, the kit you have), and between services the time it took
func _mop_back(held: Dictionary) -> void:
	var mp: Node3D = held.node
	if is_instance_valid(mp) and mop_rest != null and is_instance_valid(mop_rest.parent):
		mp.get_parent().remove_child(mp)
		(mop_rest.parent as Node).add_child(mp)
		mp.transform = mop_rest.xform
	floor_dirt.done_mopping()
	var did: float = clampf(float(held.got) / float(held.dirt0), 0.0, 1.0) if float(held.dirt0) > 0.0 else 0.0
	if did <= 0.0:
		floor_dirt.sync(Hygiene.level("boh"), int(Game.s.day))
		return
	var level0: float = held.level0
	var mins: float = ceil(Hygiene.clean_minutes("boh") * did)
	var to: float = level0 + (100.0 - level0) * did
	if not held.soap: to = minf(to, 70.0)
	to = minf(to, float(Equip.clean_cap("boh").cap))
	Game.s.clean.boh = clampf(maxf(Hygiene.level("boh"), to), 0.0, 100.0)
	floor_dirt.sync(Hygiene.level("boh"), int(Game.s.day))
	var note := "Kitchen %d%% clean" % Hygiene.level("boh")
	if svc == null:
		var notes := Day.spend(mins)
		note += " · %d min" % mins
		if notes.size() > 0: note += " · " + notes[0]
		Game.save_game()
	if Kit.main != null: Kit.main.toast(note)
	_sync_jobs()

## the rigged VR hand for hand i (0 the right), made the first time it is needed; null without its model
func _vr_hand(i: int) -> VRHand:
	if xr_hands[i] == null:
		var vh := VRHand.new(i == 0)
		add_child(vh)
		if not vh.ok():
			vh.queue_free()
			xr_hands[i] = false
			return null
		_shade(vh.model)
		xr_hands[i] = vh
	return xr_hands[i] if xr_hands[i] is VRHand else null

## how a controller hand's fingers curl: [[index, middle, ring, little], thumb]. The trigger curls the index finger,
## the grip the other three; holding the ladle or the peel it is a fist, holding a topping a pinch.
func _xr_curls(i: int, h: Dictionary) -> Array:
	if xr_held[i] != null: return [[1.0, 1.0, 1.0, 1.0], 0.8]             # (something in your fist)
	if svc != null and svc.tool != "" and svc.tool_hand == i:
		if Data.ING[svc.tool].kind == "sauce": return [[1.0, 1.0, 1.0, 1.0], 0.8]
		return [[0.62, 0.5, 0.55, 0.6], 0.75]
	var tr := float(h.get("pinch", 0.0))
	var gr := float(h.get("grip", 0.0))
	var r0 := 0.15
	return [[r0 + (1.0 - r0) * tr, r0 + (1.0 - r0) * gr, r0 + (1.0 - r0) * gr, r0 + (1.0 - r0) * gr], 0.1 + 0.6 * maxf(gr, tr * 0.7)]

## where hand i's fingertip is in the kitchen: a tracked hand's own (or the stand-in's), else the index fingertip of the
## hand model on the controller
func _xr_tip(i: int, h: Dictionary, o: Transform3D) -> Vector3:
	if xr_held[i] != null and xr_held[i].kind == "ladle": return _ladle_bowl(i)      # (the ladle's bowl is what touches)
	if xr_held[i] != null and xr_held[i].kind == "wheel": return _wheel_contact(i)   # (and the wheel's rim)
	if h.has("tip"): return o * (h.tip as Vector3)
	if xr_hands[i] is VRHand: return xr_hands[i].tip("Index")
	var aim: Transform3D = o * (h.aim as Transform3D)
	return aim.origin + aim.basis * Vector3(0, 0, -0.03)

## a fingertip on a working surface (the dough on the bench, the board, the oven's deck, the prep tablet): within a
## centimetre of it, inside it. True while it is touching.
func _xr_touch(i: int, tip: Vector3) -> bool:
	var s = xr_touch[i]
	if s != null:
		var l: Vector3 = s.to_local(tip)
		var q: Vector2 = s.quad_size
		if not is_instance_valid(s) or l.z > 0.025 or absf(l.x) > q.x * 0.5 + 0.02 or absf(l.y) > q.y * 0.5 + 0.02:
			if is_instance_valid(s): _press(XRP + i, Vector2.ZERO, false, _xr_down(s, tip))
			xr_touch[i] = null
			return false
		if tip.distance_to(xr_tip[i]) > 0.001:
			_move(XRP + i, Vector2.ZERO, Vector2.ZERO, _xr_down(s, tip))
			xr_tip[i] = tip
		return true
	if xr_pinch[i] or xr_ui[i]: return false            # (a pinch keeps that hand on what it pinched)
	for k in surfaces:
		var sf = surfaces[k]
		if sf == null or not is_instance_valid(sf) or not sf.is_visible_in_tree(): continue
		var l: Vector3 = sf.to_local(tip)
		var q: Vector2 = sf.quad_size
		if l.z < 0.012 and l.z > -0.06 and absf(l.x) <= q.x * 0.5 and absf(l.y) <= q.y * 0.5:
			xr_touch[i] = sf
			xr_tip[i] = tip
			_press(XRP + i, Vector2.ZERO, true, _xr_down(sf, tip))
			XRRig.pulse(i, 0.3, 0.03)
			return true
	return false

## the ray straight down onto a surface under a fingertip
func _xr_down(s: FPSurface, tip: Vector3) -> Dictionary:
	var n := s.global_transform.basis.z.normalized()
	return _ray_from(tip + n * 0.05, -n)

## a pinch (or the trigger): the game's screens on the panel first, then what the hand points at in the kitchen
func _xr_point(i: int, aim: Transform3D, pinch: float, touching: bool) -> void:
	var from := aim.origin
	var dir := -aim.basis.z.normalized()
	var u = null
	var ui_pos = null
	if Kit.main != null and Kit.main.vr != null:
		var ph = Kit.main.vr.panel_hit(from, dir)
		if ph != null:
			var c: Control = Kit.main.ui_at(ph.px)
			var fv := _fpview()
			if xr_ui[i] or (c != null and c != fv and not (fv != null and c.is_ancestor_of(fv))):
				u = {"vp": Kit.main.vr.ui_vp, "px": ph.px}
				ui_pos = ph.pos
	var hit := _ray_from(from, dir)
	var down := pinch > (0.45 if (xr_pinch[i] or xr_ui[i]) else 0.75)
	if down and not xr_pinch[i] and not xr_ui[i]:
		if not touching:
			if u != null and not xr_ui[1 - i]:
				xr_ui[i] = true
				xr_ui_at[i] = u.px
				Kit.main.pad_ui.mouse(u, true)
			else:
				xr_pinch[i] = true
				_press(XRP + i, Vector2.ZERO, true, hit)
			XRRig.pulse(i, 0.4, 0.03)
	elif down and xr_ui[i]:
		if u != null and u.px != xr_ui_at[i]:
			Kit.main.pad_ui.drag(u, xr_ui_at[i])
			xr_ui_at[i] = u.px
	elif down and xr_pinch[i]:
		_move(XRP + i, Vector2.ZERO, Vector2.ZERO, hit)
	elif not down:
		if xr_ui[i]:
			Kit.main.pad_ui.mouse({"vp": Kit.main.vr.ui_vp, "px": xr_ui_at[i]}, false)
			xr_ui[i] = false
		if xr_pinch[i]:
			_press(XRP + i, Vector2.ZERO, false, hit)
			xr_pinch[i] = false
	if Kit.main != null: Kit.main.pad_ui.ring(i, u if not touching else null, xr_ui[i])
	var to = ui_pos if ui_pos != null else (hit.point if hit.has("point") else null)
	_xr_laser(i, from, to if not touching else null)

## whether a point on the game's screens takes a poke: what is drawn there is the screens' own (a button, a card, the
## top bar), not the kitchen seen through them
func _pokeable(px: Vector2) -> bool:
	var c: Control = Kit.main.ui_at(px)
	var fv := _fpview()
	return c != null and c != fv and not (fv != null and c.is_ancestor_of(fv))

## a thin beam from the hand to what it points at (nothing when it points at nothing)
func _xr_laser(i: int, from: Vector3, to) -> void:
	while xr_lasers.size() <= i:
		var l := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.003, 0.003, 1.0)
		l.mesh = bm
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(1, 1, 1, 0.45)
		l.material_override = m
		l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(l)
		xr_lasers.append(l)
	var ln: MeshInstance3D = xr_lasers[i]
	ln.visible = to != null and from.distance_to(to) > 0.05
	if not ln.visible: return
	var d: float = from.distance_to(to)
	ln.global_transform = Transform3D(Basis.looking_at(to - from, Vector3.UP), from.lerp(to, 0.5)).scaled_local(Vector3(1, 1, d))

## the thumbstick turns you to the next station; B or Y lets go of what that hand holds; the menu button looks at your
## station again (where you stand and look becomes it)
func _xr_buttons(i: int, h: Dictionary) -> void:
	var st: Vector2 = h.get("stick", Vector2.ZERO)
	var tk := "turn%d" % i
	if absf(st.x) > 0.7 and not xr_btn.get(tk, false):
		xr_btn[tk] = true
		turn_station(1 if st.x > 0.0 else -1)
		XRRig.pulse(i, 0.3, 0.03)
	elif absf(st.x) < 0.3:
		xr_btn[tk] = false
	for b in ["by", "menu"]:
		var on := bool(h.get(b, false))
		var key := "%s%d" % [b, i]
		if on and not xr_btn.get(key, false):
			if b == "by" and svc != null and svc.tool != "" and svc.tool_hand == i: svc.put_down()
			elif b == "by" and svc != null and svc.on_call(): Kit.main.toast("Put the handset back on the phone to hang up")
			elif b == "by" and svc != null and not svc.busy.is_empty(): svc.stop_busy()        # (stop what you were doing)
			elif b == "menu": face(cur_view())
		xr_btn[key] = on

## a hand gone (out of sight, the controller put down): what it was doing ends
func _xr_release(i: int) -> void:
	if xr_held[i] != null and xr_held[i].kind == "mop":
		_mop_back(xr_held[i])
		xr_held[i] = null
	if xr_held[i] != null and xr_held[i].kind == "handset":
		xr_held[i] = null
		if hs_hand == i: _hs_drop()                   # (it drops, off the hook)
	if xr_held[i] != null and xr_held[i].kind == "peel":
		if peel_stand != null: peel_stand.visible = true
		peel_carry = null
	if xr_held[i] != null and xr_held[i].kind == "wheel" and wheel_rest != null: wheel_rest.visible = true
	if xr_held[i] != null and xr_held[i].kind == "brush" and brush_stand != null: brush_stand.visible = true
	if xr_held[i] != null and xr_held[i].kind == "turner":
		if turner_stand != null: turner_stand.visible = true
		if xr_held[i].on != null and ctrls.oven.drag != null: ctrls.oven._up(xr_held[i].on.at)
	if xr_held[i] != null:
		if is_instance_valid(xr_held[i].node): xr_held[i].node.queue_free()
		xr_held[i] = null
	xr_grip[i] = false
	if xr_touch[i] != null:
		if is_instance_valid(xr_touch[i]): _press(XRP + i, Vector2.ZERO, false, _xr_down(xr_touch[i], xr_tip[i]))
		xr_touch[i] = null
	if xr_pinch[i]:
		_press(XRP + i, Vector2.ZERO, false, null)
		xr_pinch[i] = false
	if xr_ui[i]:
		if Kit.main != null and Kit.main.vr != null: Kit.main.pad_ui.mouse({"vp": Kit.main.vr.ui_vp, "px": xr_ui_at[i]}, false)
		xr_ui[i] = false
	if i < xr_lasers.size(): xr_lasers[i].visible = false
	if Kit.main != null: Kit.main.pad_ui.ring(i, null, false)

## the viewer's button (a tap on the screen in a Cardboard-style viewer): your right hand at the middle of your view
func gaze_press(down: bool) -> void:
	_press(PAD, get_viewport().get_visible_rect().size * 0.5, down)

## in VR without a controller: a dot where the middle of your view meets things (where the viewer's button acts)
func _gaze_dot() -> void:
	if pad_dots.is_empty(): _pad_hover_dots()
	var hit := _ray(get_viewport().get_visible_rect().size * 0.5)
	pad_dots[0].visible = true
	pad_dots[0].global_position = hit.point if hit.has("point") else hit.from + hit.dir * 0.6
	pad_dots[1].visible = false

## the controller put away (or thumbs on the screen): the hands go back to rest
func _pad_off() -> void:
	pad_on = false
	for i in 2:
		if pad_ui[i]:
			pad_ui[i] = false
			if Kit.main != null: _ui_mouse({"vp": _ui_vp(), "px": pad_ui_at[i]}, false, i)
		elif pad_down[i]: _press(PAD + i, pad_at[i], false)
		pad_down[i] = false
		pad_over[i] = null
		if Kit.main != null: Kit.main.pad_ui.ring(i, null, false)
		hands[i].target = null
		if i < pad_dots.size(): pad_dots[i].visible = false

## the hand for a thumb on the screen: 1 (the left) on the left half, 0 (the right) on the right half; if that hand is
## already working, the other one
func _hand_for(pos: Vector2) -> int:
	var want := 1 if pos.x < get_viewport().get_visible_rect().size.x * 0.5 else 0
	for c in ptr.values():
		if c.get("hand", -9) == want: return 1 - want
	return want

func _hand(index: int, at) -> void:
	var i: int = 1 if index == 1 else 0
	hands[i].target = at

func _tap(act: Dictionary) -> void:
	if act.kind == "phone" and handset != null:
		_tap_phone()
		return
	if act.get("job", "") == "open":
		Art.sfx("punch")                  # the time card in the clock: ka-chunk
		Art.buzz(40)
		if svc != null:
			svc._ask_close()              # the clock in service: clock out early?
			return
	if act.kind == "job" or svc == null:
		if kitchen != null: kitchen.job(String(act.get("job", act.kind)), act)
		elif act.get("job", "") == "crates": svc.set_view("prep")
		elif act.get("job", "") == "dough_trays": svc.temper_tray()        # a tray out of the fridge to temper
		elif act.get("job", "") in ["temp_fridge", "temp_freezer"]: Kit.main.toast("The %s is reading %.1f °C" % ["fridge" if act.job == "temp_fridge" else "freezer", Checks.temp_of("fridge" if act.job == "temp_fridge" else "freezer")])
		else: Kit.main.toast("That can wait until after service")
		return
	match act.kind:
		"phone":
			if svc.phones.is_empty():
				Kit.main.toast("Nobody on the line")
				return
			svc.answer_phone()
		"tablet":
			if svc.tablet.is_empty():
				Kit.main.toast("No app orders waiting" if Game.s.app.on else "You are not on the delivery app")
				return
			svc.accept_app()
		"pass":
			if svc.board.is_empty():
				Kit.main.toast("Nothing on the board to send out. Pull it from the oven and slice it first")
				return
			svc.serve()
		"bin":
			var pz = (svc.board[0] if svc.board.size() > 0 else null) if svc.view == "board" else svc.bench
			if pz == null:
				Kit.main.toast("Nothing to bin")
				return
			Kit.main.confirm("Bin it?", "The %s goes in the bin and its ticket goes back on the rail." % pz.rec.name, "Bin it", svc.bin)
		"log":
			svc.add_log()
			Art.sfx("tap")
		"pilot":
			svc.relight()
		"lever":
			svc.pull_lever()
		"flour":
			if svc.bench == null or (svc.bench.base.method != "hand" and svc.bench.sauce == ""):
				Kit.main.toast("Bench flour: for opening a ball by hand, or under the edge of a pizza that is sticking")
				return
			svc.set_view("bench")
			svc.dust()
		"sheeter":
			if svc.bench == null or svc.bench.base.method != "roll":
				Kit.main.toast("The sheeter rolls thin bases: put a Roman ball on the bench first")
				return
			svc.set_view("bench")
			svc.sheeter()
			Art.sfx("tap")
		"pan":
			if svc.view in ["front", "oven", "prep"]: svc.set_view("bench")
			svc.tool_hand = tap_hand                # the hand that tapped the pan takes what is in it
			svc.rail_tap(int(act.i))
		"ladle":
			if svc.ladle_g > 0.0:
				Kit.main.toast("Drop what is in the ladle first")
				return
			if svc.tool != "" and Data.ING[svc.tool].kind == "sauce" and int(act.oz) == svc.ladle_oz:
				svc.tool = ""                    # hang the ladle back up: hands free
				svc.dirty = true
				return
			svc.ladle_oz = int(act.oz)
			svc.tool_hand = tap_hand                # the hand that took the ladle holds it
			if svc.bench != null and svc.bench.rec.sauce != "": svc.tool = svc.bench.rec.sauce
			svc.dirty = true
		"ticket":
			for tk in svc.tickets:
				if tk.id == act.id:
					svc.claim(tk)
					if svc.bench != null and svc.bench.tk == tk: svc.set_view("bench")
		"party":
			for a in svc.actionables():
				if a.has("p") and a.p.id == act.id:
					svc.do_action(a, true)
					return
		"table":
			for a in svc.actionables():
				if (a.has("tb") and a.tb.i == act.i) or (a.has("p") and a.p.table == act.i):
					svc.do_action(a, true)
					return


## in a headset the recipe card is a card in the room (no screen in front of you): in a holder on the counter to the
## right of the bench, turned up to you. The service's card (the pizza, its grams, the one thing to do next) is drawn on it
func hang_card(card: Control) -> void:
	if card_surface != null: return
	card.get_parent().remove_child(card)
	var s := FPSurface.new()
	s.setup("card", card, Vector2i(340, 310), Vector2(0.22, 0.2), false)
	s.position = CARD_AT + Vector3(0, 0.1, 0)
	s.rotation_degrees = Vector3(-24.0, -45.0, 0.0)
	add_child(s)
	s.body.collision_layer = 0                 # (a card to read: your hands go past it)
	s.body.input_ray_pickable = false
	card_surface = s
	var holder := _box(Vector3(0.2, 0.02, 0.05), CARD_AT + Vector3(0, 0.01, 0.02), Color("9aa3a8"))
	holder.rotation_degrees.y = -45.0
