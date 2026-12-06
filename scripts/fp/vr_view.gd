class_name VRView
extends CanvasLayer
## Phone VR: the phone in a Cardboard-style viewer (Settings > Controls > VR viewer). The kitchen is drawn twice, once
## for each eye, side by side, each bent for the viewer's lens (shaders/lens.gdshader). Your head is the phone: its
## sensors (Godot's phone VR tracking, XRServer) turn your head straight away, with no smoothing (a lag in VR makes
## people feel sick), tilting included. The game's screens (the top bar, the recipe card, dialogs, Marco's guide) are
## drawn on a panel that floats in front of you at eye level and drifts round when you look well away; look down to
## work. A dot shows where you are looking on the panel: the viewer's button (a tap on the screen) or A clicks what is
## there, so every menu works from inside the headset. Your hands are a game controller's sticks and triggers
## (FPWorld._pad); without one, the viewer's button looking through the panel is your right hand at the middle of
## your view. Start looks at your station again; Back (or holding a finger on the screen for two seconds) leaves VR.
##
## Godot's own phone VR drawing (MobileVRInterface on the window) skips the lens correction and the 2D screens with the
## Compatibility renderer, so the eyes are drawn here instead; only its head tracking is used.
##
## In a headset (the Quest) there is no screen in front of you at all (the owner: "I want all of the touch phone
## controls to be removed from the quest version as its really jarring"). What you read or fill in is paper in the
## room: a dialog comes as a slip on a clipboard in front of you, the paperwork you take out of the rack on the left
## wall comes out in your hand, and the title is a board in a quiet room. The clipboard is as big as what is on it,
## you can take hold of it (grip) and move it, poke it with a fingertip or pinch at it from further off; letting go of
## paperwork puts it back. The game's words (a message, Marco's guide, what you are busy with) are words in the room
## below where you look. The pages are printed dark on cream (Kit.paper()).

const IPD := 0.064              # metres between your eyes
const FOV := 92.0               # each eye's view, top to bottom (degrees)
const PANEL_DIST := 1.25        # the game's screen floats this far in front of you (metres)
const PANEL_W := 1.7            # and is this wide
const PANEL_DIST_XR := 0.55     # in a headset, within reach of a fingertip (as big to the eye)
const PANEL_W_XR := 0.75
const POKE_IN := 0.006          # a fingertip this far into the panel presses it (metres)
const POKE_OUT := 0.02          # and drawn back this far in front of it lets go
const POKE_NEAR := 0.12         # within this, in front of it, it shows where it would press
const PAPER_W := 0.6            # in a headset the game's pages are paper: a whole page is this wide (metres)
const PAPER_MARGIN := 0.014     # the clipboard round the paper

static var active := false      # a VR viewer is on: the kitchen follows the headset (FPWorld reads this)
static var head_test = null     # tests: a Basis standing in for the phone's sensors

var ui_vp: SubViewport          # the game's screens, drawn for the panel
var eyes: Array = []            # each eye: its viewport, its camera, its picture on the screen
var void_root: Node3D           # a quiet dark room for the screens that are not the kitchen (the title, the hub)
var panel: MeshInstance3D
var panel_yaw := 0.0
var panel_pitch := 0.0
var panel_follow := false
var cursor: MeshInstance3D      # where you are looking on the panel
var gaze_px = null              # and that point in the game's screens (pixels), or null when you look past the panel
var base_t := Transform3D()     # where your eyes are this frame
var moved: Array = []           # what was moved into ui_vp, to put back
var rig: XRRig = null           # a real headset (OpenXR): it draws the window; no phone eyes then
var root_world: World3D = null  # the window's own 3D world, to give back
var xr_menu_down := [false, false]   # (in the menus a headset's pinch is a click on the panel)
var xr_menu_at := [Vector2.ZERO, Vector2.ZERO]
var hidden_views: Array = []    # the flat 3D views (and the look stick) switched off while the eyes draw the kitchen
var hold_t := 0.0               # how long a finger has been on the screen (two seconds leaves VR)
var holding := false
var gaze_click_down := false    # the viewer's button went down on the panel (its release belongs there too)
var poke_at := [null, null]     # a headset's fingertip pressing the panel: where, in the game's screens' pixels
var poke_d := [1.0, 1.0]        # how far in front of the panel each fingertip was last frame (metres)
var page_rect := Rect2()        # the part of the game's screens on the panel (the whole of them; in a headset, the page)
var paper: Node3D = null        # in a headset: the clipboard (its board and clip) the page (`panel`) is on
var paper_board: MeshInstance3D
var paper_sheet: MeshInstance3D
var paper_clip: MeshInstance3D
var paper_hand := -1            # the hand holding the clipboard, or -1 (it stays where it was put)
var paper_in_hand := Transform3D()
var paper_pending := -1         # paperwork just taken out with this hand: it comes out in that hand
var paper_kind := ""            # what is on it: "menu" (the title and its menus), "dialog", "paperwork"
var caption: Label3D = null     # in a headset: the game's words in the room
var caption_at := Vector2.ZERO  # where the words sit round you (yaw, pitch)

## where the headset is looking (the phone's sensors, or the tests' stand-in)
static func head_basis() -> Basis:
	if head_test != null: return head_test
	if XRRig.active: return XRRig.head().basis
	var arp = ARMode.pose()
	if arp != null: return arp.basis            # AR tracking the phone: its rotation (and FPWorld its position too)
	return XRServer.get_hmd_transform().basis

func _ready() -> void:
	layer = 80
	active = true
	if XRRig.running():
		# a real headset: OpenXR tracks you and draws the window (the tests' stand-in still draws two eyes here)
		rig = XRRig.new()
		add_child(rig)
		root_world = get_viewport().world_3d
	else:
		var xr := XRServer.find_interface("Native mobile")
		if xr != null and not xr.is_initialized() and ARMode.mode() == "off": xr.initialize()      # (with AR on, ARCore tracks)
	var size := get_viewport().get_visible_rect().size
	# the game's screens and dialogs, drawn into a picture for the panel
	ui_vp = SubViewport.new()
	ui_vp.transparent_bg = true
	ui_vp.size = Vector2i(size)
	ui_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(ui_vp)
	for n in [Kit.main.content, Kit.main.modal_root, Kit.main.toast_box]:
		n.reparent(ui_vp, false)
		moved.append(n)
	for l in _layers(): l.custom_viewport = ui_vp
	page_rect = Rect2(Vector2.ZERO, size)
	if rig != null:
		# a headset: no screen in front of you. A dialog is a slip of paper (no darkened screen round it), the game's
		# words are said in the room (the toast and Marco's panel are not drawn)
		(Kit.main.modal_root.get_child(0) as ColorRect).color = Color(0, 0, 0, 0)
		Kit.main.toast_box.modulate.a = 0.0
		var tu := get_node_or_null("/root/Tutor")
		if tu is CanvasLayer: tu.visible = false
		ui_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	# the quiet room
	var vv := SubViewport.new()
	vv.own_world_3d = true
	vv.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(vv)
	void_root = Node3D.new()
	vv.add_child(void_root)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Kit.BG
	void_root.add_child(we)
	# the two eyes, side by side, each bent for its lens (a real headset draws its own)
	if rig != null and XRRig.test == null: return
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(black)
	for i in 2:
		var vp := SubViewport.new()
		vp.size = Vector2i(int(size.x / 2.0), int(size.y))
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		vp.msaa_3d = Viewport.MSAA_2X
		add_child(vp)
		var cam := Camera3D.new()
		cam.fov = FOV
		cam.near = 0.03
		cam.far = 80.0
		vp.add_child(cam)
		cam.current = true
		var r := TextureRect.new()
		r.texture = vp.get_texture()
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.stretch_mode = TextureRect.STRETCH_SCALE
		r.position = Vector2(size.x / 2.0 * i, 0.0)
		r.size = Vector2(size.x / 2.0, size.y)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/lens.gdshader")
		m.set_shader_parameter("aspect", size.x / 2.0 / size.y)
		r.material = m
		add_child(r)
		eyes.append({"vp": vp, "cam": cam, "rect": r})

## the other layers drawn over the game (Marco's guide, the performance numbers): onto the panel with the rest
func _layers() -> Array:
	var out: Array = Kit.main.find_children("*", "PerfOverlay", true, false)
	var tutor := get_node_or_null("/root/Tutor")
	if tutor is CanvasLayer: out.append(tutor)
	return out

## put everything back the way it was (before this is freed)
func close() -> void:
	active = false
	if rig != null:
		get_viewport().world_3d = root_world
		rig.queue_free()
		rig = null
	set_process(false)                          # (it is freed at the end of the frame: do nothing more till then)
	set_process_input(false)
	for n in moved:
		if is_instance_valid(n): n.reparent(Kit.main, false)
	moved.clear()
	for l in _layers(): l.custom_viewport = Kit.main.get_viewport()
	if rig != null:
		(Kit.main.modal_root.get_child(0) as ColorRect).color = Color(0.04, 0.06, 0.05, 0.8)
		Kit.main.toast_box.modulate.a = 1.0
		var tu := get_node_or_null("/root/Tutor")
		if tu is CanvasLayer: tu.visible = true
	if caption != null and is_instance_valid(caption): caption.queue_free()
	if paper != null and is_instance_valid(paper): paper.queue_free()
	for v in hidden_views:
		if is_instance_valid(v): v.visible = true
	hidden_views.clear()
	if panel != null and is_instance_valid(panel): panel.queue_free()

## the kitchen on screen (the 3D kitchen between services, or service in 3D), if there is one
func world() -> FPWorld:
	var s = Kit.main.screen()
	if s == null: return null
	var w = s.get("world")
	if w == null and s.get("fp") != null: w = s.fp.world
	return w if w is FPWorld and is_instance_valid(w) and w.is_inside_tree() else null

func _process(dt: float) -> void:
	var w: FPWorld = world()
	if w != null:
		var fpv := w.get_parent().get_parent() as Control      # FPWorld -> its SubViewport -> FPView
		if fpv != null and fpv.visible:
			fpv.visible = false                                 # the eyes draw the kitchen now
			hidden_views.append(fpv)
		for stk in Kit.main.content.find_children("*", "LookStick", true, false):
			if stk.visible:
				stk.visible = false                             # your head looks round: no stick on the panel
				hidden_views.append(stk)
	var host: Node3D = w if w != null else void_root
	var w3d := host.get_world_3d()
	for e in eyes:
		if e.vp.world_3d != w3d: e.vp.world_3d = w3d
	var base: Transform3D = w.cam.global_transform if w != null else Transform3D(head_basis(), Vector3(0, 1.6, 0))
	if rig != null:
		# the headset: the window shows the kitchen's world (the rig stays in the window, where OpenXR draws from), and
		# the headset's space sits where the kitchen puts you (FPWorld.xr_origin); in the menus, as it is
		if XRRig.test == null and get_viewport().world_3d != w3d: get_viewport().world_3d = w3d
		rig.place(w.xr_origin() if w != null else Transform3D())
		base = rig.head_global()
		if w == null: _xr_menu()
	base_t = base
	for i in eyes.size():
		eyes[i].cam.global_transform = base.translated_local(Vector3((float(i) - 0.5) * IPD, 0.0, 0.0))
	if rig != null:
		_paper(host, base)
		_caption(host, base, dt)
	else: _panel(host, base, dt)
	_gaze(host, base)
	if rig != null and cursor != null: cursor.visible = false      # (in a headset your hands point, not your eyes)
	if holding:
		hold_t += dt
		if hold_t > 2.0:
			holding = false
			leave()

## the game's screen on a panel in front of you, at eye level: it stays put while you look round it, and drifts round
## to where you look once you look well away. A dialog comes to where you are looking (down at the bench, say), and so
## do the menus away from the kitchen (the title, the hub).
func _panel(host: Node3D, base: Transform3D, dt: float) -> void:
	var hy := _yaw_of(base)
	var f := -base.basis.z
	var hp := atan2(f.y, Vector2(f.x, f.z).length())
	var dialog: bool = Kit.main.modal_root.visible or host == void_root      # a dialog, or a menu: in front of you
	if panel != null and is_instance_valid(panel) and absf(panel.mesh.size.x - _pw()) > 0.001: panel.get_parent().remove_child(panel)
	if panel == null or not is_instance_valid(panel) or panel.get_parent() != host:
		if panel != null and is_instance_valid(panel): panel.queue_free()
		panel = MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(_pw(), _pw() * float(ui_vp.size.y) / float(ui_vp.size.x))
		panel.mesh = q
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.no_depth_test = true                 # the counter and your hands never hide it
		m.render_priority = 10
		m.albedo_texture = ui_vp.get_texture()
		panel.material_override = m
		panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		host.add_child(panel)
		panel_yaw = hy
	# it comes round once you look well away (in a dialog or a menu, also up or down), then stays put while you look
	# round it, so you can aim at its buttons
	var want_p: float = hp if dialog else 0.0
	var off := Vector2(angle_difference(panel_yaw, hy), want_p - panel_pitch).length()
	if off > deg_to_rad(40.0 if dialog else 32.0): panel_follow = true       # (the panel itself is about 34 degrees each side)
	elif off < deg_to_rad(3.0): panel_follow = false
	if panel_follow:
		var k := 1.0 - exp(-dt * (7.0 if dialog else 3.0))
		panel_yaw = lerp_angle(panel_yaw, hy, k)
		panel_pitch = lerp(panel_pitch, want_p, k)
	var b := Basis.from_euler(Vector3(panel_pitch, panel_yaw, 0.0))
	var near: bool = rig != null
	panel.global_transform = Transform3D(b, base.origin + b * Vector3(0.0, -0.03 if near else -0.06, -(PANEL_DIST_XR if near else PANEL_DIST)))
	# in a headset your hands show in front of it as you poke it (a dialog still shows over the counter it comes down to)
	(panel.material_override as StandardMaterial3D).no_depth_test = dialog or not near

## the panel's width: within reach in a headset, further off with a phone in a viewer
func _pw() -> float:
	return PANEL_W_XR if rig != null else PANEL_W

## a headset's fingertip poking the panel (it is within reach): pushed into it from in front it presses there, moved
## along it drags, drawn back out it lets go; near it, a ring shows where it would press. `ok` says whether a point
## on the game's screens takes a poke (in the kitchen, only the screens' own buttons and cards, not the kitchen seen
## through them). 0: nowhere near; 1: near, showing where; 2: pressing.
func poke(i: int, tip, ok: Callable = Callable()) -> int:
	if rig == null or tip == null or panel == null or not is_instance_valid(panel) or not panel.is_visible_in_tree() or i == paper_hand:
		_unpoke(i)
		return 0
	var local: Vector3 = panel.global_transform.affine_inverse() * (tip as Vector3)
	var q: Vector2 = panel.mesh.size
	var uv := Vector2(local.x / q.x + 0.5, 0.5 - local.y / q.y)
	var inside := uv.x >= 0.0 and uv.x <= 1.0 and uv.y >= 0.0 and uv.y <= 1.0
	var px := _px(uv)
	var d: float = local.z                                  # in front of it (toward you) is +z
	var before: float = poke_d[i]
	poke_d[i] = d
	if poke_at[i] != null:
		if d > POKE_OUT or d < -0.08 or not inside:
			_unpoke(i)
			return 1 if inside and d < POKE_NEAR and d > -0.08 else 0
		if px.distance_to(poke_at[i]) > 0.5:
			Kit.main.pad_ui.drag({"vp": ui_vp, "px": px}, poke_at[i])
			poke_at[i] = px
		Kit.main.pad_ui.ring(i, {"vp": ui_vp, "px": px}, true)
		return 2
	if not inside or d > POKE_NEAR or d < -0.08 or (ok.is_valid() and not ok.call(px)): return 0
	if d < POKE_IN and before >= POKE_IN:
		Kit.main.pad_ui.mouse({"vp": ui_vp, "px": px}, true)
		poke_at[i] = px
		XRRig.pulse(i, 0.5, 0.02)
		Kit.main.pad_ui.ring(i, {"vp": ui_vp, "px": px}, true)
		return 2
	Kit.main.pad_ui.ring(i, {"vp": ui_vp, "px": px}, false)
	return 1

## a poke let go (where it last was)
func _unpoke(i: int) -> void:
	if poke_at[i] == null: return
	Kit.main.pad_ui.mouse({"vp": ui_vp, "px": poke_at[i]}, false)
	poke_at[i] = null

## where you are looking on the panel: a dot there, and the point in the game's screens
func _gaze(host: Node3D, base: Transform3D) -> void:
	if cursor == null or not is_instance_valid(cursor) or cursor.get_parent() != host:
		if cursor != null and is_instance_valid(cursor): cursor.queue_free()
		cursor = MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.008
		sm.height = 0.016
		cursor.mesh = sm
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.no_depth_test = true
		m.render_priority = 11
		m.albedo_color = Kit.CHEESE
		cursor.material_override = m
		host.add_child(cursor)
	cursor.visible = false
	gaze_px = panel_px(base.origin, -base.basis.z)
	if gaze_px == null: return
	var q: Vector2 = panel.mesh.size
	var uv: Vector2 = _uv(gaze_px)
	cursor.global_position = panel.global_transform * Vector3((uv.x - 0.5) * q.x, (0.5 - uv.y) * q.y, 0.0)
	cursor.visible = true

## where a ray meets the panel: {"px": the game's screens' pixels, "pos": the point in the room}, or null
func panel_hit(from: Vector3, d: Vector3):
	var px = panel_px(from, d)
	if px == null: return null
	var q: Vector2 = panel.mesh.size
	var uv: Vector2 = _uv(px)
	return {"px": px, "pos": panel.global_transform * Vector3((uv.x - 0.5) * q.x, (0.5 - uv.y) * q.y, 0.0)}

## in the menus (no kitchen), a headset's hands point at the panel: a ring where each points, a pinch clicks and drags
func _xr_menu() -> void:
	for i in 2:
		var h := XRRig.hand(i)
		var u = null
		# a fingertip near the panel pokes it (a controller's is at the front of it)
		var tp = null
		if h.get("tracked", false):
			var ot: Transform3D = rig.origin.global_transform
			tp = ot * (h.tip as Vector3) if h.has("tip") else (ot * (h.aim as Transform3D)).origin
		if poke(i, tp) > 0 and not xr_menu_down[i]: continue
		if h.get("tracked", false):
			var aim: Transform3D = rig.origin.global_transform * h.aim
			var px = panel_px(aim.origin, -aim.basis.z)
			if px != null: u = {"vp": ui_vp, "px": px}
		var down: bool = u != null and float(h.get("pinch", 0.0)) > (0.45 if xr_menu_down[i] else 0.75)
		if down and not xr_menu_down[i]:
			Kit.main.pad_ui.mouse(u, true)
			XRRig.pulse(i, 0.4, 0.03)
		elif down and u.px != xr_menu_at[i]:
			Kit.main.pad_ui.drag(u, xr_menu_at[i])
		elif not down and xr_menu_down[i]:
			Kit.main.pad_ui.mouse({"vp": ui_vp, "px": xr_menu_at[i]}, false)
		xr_menu_down[i] = down
		if u != null: xr_menu_at[i] = u.px
		Kit.main.pad_ui.ring(i, u, down)

## where a ray (from a point, along a direction) meets the panel, in the game's screens' pixels; null if it misses
func panel_px(from: Vector3, d: Vector3):
	if panel == null or not is_instance_valid(panel) or not panel.is_visible_in_tree(): return null
	var pt := panel.global_transform
	var n := pt.basis.z
	var den := n.dot(d)
	if absf(den) < 0.0001: return null
	var t := n.dot(pt.origin - from) / den
	if t <= 0.0: return null
	var local := pt.affine_inverse() * (from + d * t)
	var q: Vector2 = panel.mesh.size
	var uv := Vector2(local.x / q.x + 0.5, 0.5 - local.y / q.y)
	if uv.x < 0.0 or uv.x > 1.0 or uv.y < 0.0 or uv.y > 1.0: return null
	return _px(uv)

## a point on the panel (0..1 across and down) in the game's screens' pixels, and back
func _px(uv: Vector2) -> Vector2:
	return page_rect.position + uv * page_rect.size

func _uv(px: Vector2) -> Vector2:
	return (px - page_rect.position) / page_rect.size

## the button you are looking at on the panel (in a dialog, only the dialog's), or null
func button_at(px: Vector2) -> BaseButton:
	var roots: Array = [Kit.main.modal_center] if Kit.main.modal_root.visible else [Kit.main.content, get_node_or_null("/root/Tutor")]
	var found: BaseButton = null
	for r in roots:
		if r == null: continue
		for b in r.find_children("*", "BaseButton", true, false):
			if b.is_visible_in_tree() and not b.disabled and b.get_global_rect().has_point(px): found = b
	return found

## click the button you are looking at on the panel: true if there was one
func click_gaze() -> bool:
	if gaze_px == null: return false
	var px: Vector2 = gaze_px
	if button_at(px) == null: return false
	var mm := InputEventMouseMotion.new()
	mm.position = px
	mm.global_position = px
	ui_vp.push_input(mm)
	for down in [true, false]:
		var mb := InputEventMouseButton.new()
		mb.button_index = MOUSE_BUTTON_LEFT
		mb.pressed = down
		mb.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		mb.position = px
		mb.global_position = px
		ui_vp.push_input(mb)
	Art.buzz(6)
	return true

## the way a view faces, round the room (radians)
func _yaw_of(t: Transform3D) -> float:
	var f := -t.basis.z
	return atan2(-f.x, -f.z)

func _input(e: InputEvent) -> void:
	# a controller's buttons work the game's screens on the panel (A presses the focused button)
	if e is InputEventJoypadButton or e is InputEventJoypadMotion or e is InputEventKey:
		if e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_BACK:
			leave()
			return
		# A clicks what you look at on the panel (in a dialog, A presses the button with the gold ring)
		if e is InputEventJoypadButton and e.button_index == JOY_BUTTON_A and not Kit.main.modal_root.visible:
			if e.pressed and not Kit.main.pad_ui.on: click_gaze()        # (once the sticks move rings, A clicks under them)
			return
		ui_vp.push_input(e)
	elif e is InputEventScreenTouch:
		# the viewer's button taps the screen: it clicks what you look at on the panel; in a dialog looking elsewhere,
		# it presses the main button; otherwise it is your right hand at the middle of your view. Holding a finger
		# down for two seconds leaves VR.
		holding = e.pressed
		hold_t = 0.0
		if e.pressed and click_gaze():
			gaze_click_down = true
			return
		if not e.pressed and gaze_click_down:
			gaze_click_down = false
			return
		if Kit.main.modal_root.visible:
			if e.pressed: _press_dialog()
			return
		var w: FPWorld = world()
		if w != null: w.gaze_press(e.pressed)

## press the dialog's focused button (or its main one)
func _press_dialog() -> void:
	var f := ui_vp.gui_get_focus_owner()
	if f is BaseButton:
		f.pressed.emit()
		return
	var bs: Array = Kit.main.modal_center.find_children("*", "Button", true, false)
	if not bs.is_empty(): bs[-1].pressed.emit()

## take the phone out of the viewer: the game on the screen again
func leave() -> void:
	if rig != null: return                       # a headset is always in VR
	Game.s.vr = false
	Game.save_game()
	Kit.main.set_vr(false)

# ---------- a headset: paper in the room ----------
## what goes on the paper now, as the part of the game's screens it shows, or null for nothing (no paper out): the
## title and its menus whole, a dialog's sheet, the paperwork you took out (Kit.main.screen().paper_page())
func paper_page(host: Node3D):
	if host == void_root:
		paper_kind = "menu"
		return Rect2(Vector2.ZERO, Vector2(ui_vp.size))
	if Kit.main.modal_root.visible:
		paper_kind = "dialog"
		var sheet = Kit.main.modal_center.get_child(0) if Kit.main.modal_center.get_child_count() > 0 else null
		if sheet is Control and sheet.size.x > 10.0: return (sheet as Control).get_global_rect().grow(4.0)
		return Rect2(Vector2.ZERO, Vector2(ui_vp.size))
	var s = Kit.main.screen()
	if s != null and s.has_method("paper_page"):
		paper_kind = "paperwork"
		return s.paper_page()
	return null

func _paper(host: Node3D, base: Transform3D) -> void:
	var r = paper_page(host)
	if paper == null or not is_instance_valid(paper) or paper.get_parent() != host: _paper_build(host)
	if r == null:
		if paper.visible:
			paper.visible = false
			paper_hand = -1
			for i in 2: _unpoke(i)
			ui_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		return
	var rect: Rect2 = r
	if rect != page_rect or not paper.visible: _paper_size(rect)
	if not paper.visible or paper_pending >= 0:
		paper.visible = true
		ui_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		_paper_place(host, base)
	elif paper_hand < 0 and paper.global_position.distance_to(base.origin) > 1.5:
		_paper_place(host, base)                       # (left behind at another station: it comes with you)
	if paper_hand >= 0:
		var h := XRRig.hand(paper_hand)
		if not h.get("tracked", false) or float(h.get("grip", 0.0)) < 0.4: _paper_let_go()
		else: paper.global_transform = _palm_t(paper_hand) * paper_in_hand

## the clipboard: a hardboard board, a metal clip at the top, the paper, and the page printed on it (the panel)
func _paper_build(host: Node3D) -> void:
	if paper != null and is_instance_valid(paper): paper.queue_free()
	paper = Node3D.new()
	paper.name = "Paper"
	paper.visible = false
	host.add_child(paper)
	var mk := func(mesh: Mesh, col: Color, unshaded: bool) -> MeshInstance3D:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		var m := StandardMaterial3D.new()
		m.albedo_color = col
		m.roughness = 0.7
		if unshaded: m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		paper.add_child(mi)
		return mi
	paper_board = mk.call(BoxMesh.new(), Color("8a6a40"), false)
	paper_sheet = mk.call(QuadMesh.new(), Kit.BG, true)
	paper_clip = mk.call(BoxMesh.new(), Color("d9dee1"), false)
	(paper_clip.material_override as StandardMaterial3D).metallic = 0.6
	panel = MeshInstance3D.new()
	panel.mesh = QuadMesh.new()
	var pm := StandardMaterial3D.new()
	pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pm.albedo_texture = ui_vp.get_texture()
	pm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	panel.material_override = pm
	panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	paper.add_child(panel)

## the paper as big as what is on it (a whole page is PAPER_W wide), the board round it and the clip at its top
func _paper_size(rect: Rect2) -> void:
	page_rect = rect
	var vs := Vector2(ui_vp.size)
	var sz := rect.size * (PAPER_W / vs.x)
	(panel.mesh as QuadMesh).size = sz
	panel.position = Vector3(0, 0, 0.0052)
	var pm := panel.material_override as StandardMaterial3D
	pm.uv1_scale = Vector3(rect.size.x / vs.x, rect.size.y / vs.y, 1.0)
	pm.uv1_offset = Vector3(rect.position.x / vs.x, rect.position.y / vs.y, 0.0)
	(paper_sheet.mesh as QuadMesh).size = sz + Vector2(0.004, 0.004)
	paper_sheet.position = Vector3(0, 0, 0.0046)
	(paper_board.mesh as BoxMesh).size = Vector3(sz.x + PAPER_MARGIN * 2.0, sz.y + PAPER_MARGIN * 2.0 + 0.03, 0.008)
	paper_board.position = Vector3(0, 0.015, 0)
	(paper_clip.mesh as BoxMesh).size = Vector3(minf(0.1, sz.x * 0.5), 0.032, 0.016)
	paper_clip.position = Vector3(0, sz.y / 2.0 + PAPER_MARGIN + 0.012, 0.008)
	(paper_sheet.material_override as StandardMaterial3D).albedo_color = Kit.BG

func paper_size() -> Vector2:
	return (panel.mesh as QuadMesh).size if panel != null and is_instance_valid(panel) else Vector2.ZERO

## where the paper comes out: in the hand that took it out, upright and turned to your eyes; a dialog in front of you,
## below eye level and tilted up to you like a clipboard held at your chest; the menus at eye level
func _paper_place(host: Node3D, base: Transform3D) -> void:
	var eye := base.origin
	var f := -base.basis.z
	f.y = 0.0
	f = f.normalized() if f.length() > 0.01 else Vector3.FORWARD
	var at: Vector3
	if host == void_root: at = eye + f * 0.6 + Vector3(0, -0.04, 0)
	elif paper_pending >= 0:
		var palm := _palm_t(paper_pending).origin
		at = palm + Vector3(0, paper_size().y * 0.5 + 0.03, 0) + (eye - palm).normalized() * 0.03
	else: at = eye + f * 0.46 + Vector3(0, -0.22, 0)
	paper.global_transform = Transform3D(Basis.looking_at(at - eye, Vector3.UP), at)
	if paper_pending >= 0:
		paper_hand = paper_pending
		paper_in_hand = _palm_t(paper_hand).affine_inverse() * paper.global_transform
		paper_pending = -1

## a hand's palm in the room (a controller's grip pose, a tracked hand's palm)
func _palm_t(i: int) -> Transform3D:
	var h := XRRig.hand(i)
	return rig.origin.global_transform * (h.get("palm", h.get("aim", Transform3D())) as Transform3D)

## the grip closing at the clipboard takes hold of it (FPWorld asks first, before what else is at your palm): true if
## it did
func paper_grab(i: int, palm: Vector3) -> bool:
	if rig == null or paper == null or not is_instance_valid(paper) or not paper.visible or paper_hand >= 0: return false
	var l := paper.global_transform.affine_inverse() * palm
	var sz := paper_size()
	if absf(l.x) > sz.x / 2.0 + 0.07 or absf(l.y) > sz.y / 2.0 + 0.08 or absf(l.z) > 0.09: return false
	paper_hand = i
	paper_in_hand = _palm_t(i).affine_inverse() * paper.global_transform
	_unpoke(i)
	XRRig.pulse(i, 0.4, 0.03)
	return true

## paperwork just taken out with hand i (FPWorld, when the grip took it from the rack): it comes out in that hand
func paper_from(i: int) -> void:
	if rig != null: paper_pending = i

## the hand holding the clipboard opened: paperwork goes back in the rack; a dialog or a menu stays where you left it
func _paper_let_go() -> void:
	paper_hand = -1
	if paper_kind == "paperwork":
		var s = Kit.main.screen()
		if s != null and s.has_method("close_paper"): s.close_paper()

## the game's words in the room, a little below where you look: a message, what Marco is saying, what you are busy
## with. They stay put while you look round them and come round when you look well away
func _caption(host: Node3D, base: Transform3D, dt: float) -> void:
	if caption == null or not is_instance_valid(caption) or caption.get_parent() != host:
		if caption != null and is_instance_valid(caption): caption.queue_free()
		caption = Label3D.new()
		caption.name = "Caption"
		caption.font_size = 30
		caption.pixel_size = 0.0006
		caption.outline_size = 10
		caption.modulate = Color("fbf4e2")
		caption.outline_modulate = Color(0.08, 0.06, 0.04, 0.92)
		caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		caption.width = 1100.0
		caption.no_depth_test = true
		caption.render_priority = 12
		caption.outline_render_priority = 11
		host.add_child(caption)
	var t := caption_text()
	caption.visible = t != ""
	if t == "": return
	caption.text = t
	var f := -base.basis.z
	var want := Vector2(atan2(-f.x, -f.z), clampf(atan2(f.y, Vector2(f.x, f.z).length()), deg_to_rad(-60.0), deg_to_rad(15.0)) - deg_to_rad(16.0))
	var off := Vector2(angle_difference(caption_at.x, want.x), want.y - caption_at.y)
	if off.length() > deg_to_rad(22.0) or not caption.has_meta("placed"):
		caption.set_meta("placed", true)
		caption_at = want if off.length() > deg_to_rad(60.0) else Vector2(lerp_angle(caption_at.x, want.x, 1.0 - exp(-dt * 4.0)), lerpf(caption_at.y, want.y, 1.0 - exp(-dt * 4.0)))
	var b := Basis.from_euler(Vector3(caption_at.y, caption_at.x, 0.0))
	caption.global_transform = Transform3D(b, base.origin + b * Vector3(0, 0, -0.85))

## the words: a message from the game (2.4 s), what you are busy with, what Marco (or a tip) is saying
func caption_text() -> String:
	var lines := []
	if Kit.main.toast_t > 0.0 and Kit.main.toast_label.text != "": lines.append(Kit.main.toast_label.text)
	var s = Kit.main.screen()
	if s != null and s.has_method("room_text"):
		var bt: String = s.room_text()
		if bt != "": lines.append(bt)
	var tu := get_node_or_null("/root/Tutor")
	if tu != null and tu.room_line() != "": lines.append(tu.room_line())
	return "\n\n".join(lines)
