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

const IPD := 0.064              # metres between your eyes
const FOV := 92.0               # each eye's view, top to bottom (degrees)
const PANEL_DIST := 1.25        # the game's screen floats this far in front of you (metres)
const PANEL_W := 1.7            # and is this wide
const PANEL_DIST_XR := 0.55     # in a headset, within reach of a fingertip (as big to the eye)
const PANEL_W_XR := 0.75
const POKE_IN := 0.006          # a fingertip this far into the panel presses it (metres)
const POKE_OUT := 0.02          # and drawn back this far in front of it lets go
const POKE_NEAR := 0.12         # within this, in front of it, it shows where it would press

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
	_panel(host, base, dt)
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
	if rig == null or tip == null or panel == null or not is_instance_valid(panel) or not panel.is_inside_tree():
		_unpoke(i)
		return 0
	var local: Vector3 = panel.global_transform.affine_inverse() * (tip as Vector3)
	var q: Vector2 = panel.mesh.size
	var uv := Vector2(local.x / q.x + 0.5, 0.5 - local.y / q.y)
	var inside := uv.x >= 0.0 and uv.x <= 1.0 and uv.y >= 0.0 and uv.y <= 1.0
	var px := uv * Vector2(ui_vp.size)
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
	var uv: Vector2 = gaze_px / Vector2(ui_vp.size)
	cursor.global_position = panel.global_transform * Vector3((uv.x - 0.5) * q.x, (0.5 - uv.y) * q.y, 0.0)
	cursor.visible = true

## where a ray meets the panel: {"px": the game's screens' pixels, "pos": the point in the room}, or null
func panel_hit(from: Vector3, d: Vector3):
	var px = panel_px(from, d)
	if px == null: return null
	var q: Vector2 = panel.mesh.size
	var uv: Vector2 = px / Vector2(ui_vp.size)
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
	if panel == null or not is_instance_valid(panel) or not panel.is_inside_tree(): return null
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
	return uv * Vector2(ui_vp.size)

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
