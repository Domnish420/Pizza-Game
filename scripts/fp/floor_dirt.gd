extends MultiMeshInstance3D
## The dirt on the kitchen floor. As the kitchen's cleanliness (Hygiene "boh") drops through the day, patches of dirt
## build up on the floor you walk on: one for each 5% under 100, at most 18, each where that day's dirt falls (the
## same places all day). Mopped (FPWorld's mop, in a headset), a patch fades and shrinks as the mop head goes over it,
## faster with detergent in the bucket. One draw call: flat splotches in a MultiMesh, their strength in the alpha.

const AREA := Rect2(-1.0, -0.4, 1.82, 0.87)     # x, z: the floor between the counters (a patch is all inside it)
const MAX := 18
const PER := 5.0                                # % of cleanliness a patch
const HEAD_R := 0.1                             # the mop head's reach round its middle

var spots: Array = []          # {pos: Vector2 (x, z), r, rot, hp: 1 dirty .. 0 clean}
var day := -1
var mopping := false           # while the mop is out the patches only fade (more dirt still comes in service)

func _init() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var pm := PlaneMesh.new()
	pm.size = Vector2(1, 1)
	mm.mesh = pm
	mm.instance_count = MAX
	mm.visible_instance_count = 0
	multimesh = mm
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = _splotch()
	m.roughness = 0.95
	material_override = m

## a patch of dirt: dried, scuffed footprints of sauce, flour and grease, darker at the middle, ragged at its edge
static func _splotch() -> ImageTexture:
	var n := 128
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var edge := FastNoiseLite.new()
	edge.seed = 11
	edge.frequency = 0.045
	var grain := FastNoiseLite.new()
	grain.seed = 29
	grain.frequency = 0.22
	var c := Vector2(n, n) * 0.5
	for y in n:
		for x in n:
			var d := Vector2(x + 0.5, y + 0.5).distance_to(c) / (n * 0.5)
			var rim := 0.72 + 0.22 * edge.get_noise_2d(x, y)
			var a := clampf((rim - d) * 5.0, 0.0, 1.0) * clampf(0.55 + 0.45 * grain.get_noise_2d(x, y) + 0.25 * (1.0 - d), 0.0, 1.0)
			img.set_pixel(x, y, Color(0.29, 0.23, 0.16, a * 0.85))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

## match the floor to how clean the kitchen is (on day d): patches come as it gets dirtier; cleaned another way (the
## sheet on the phone, someone on the staff) the dirtiest go
func sync(level: float, d: int) -> void:
	if d != day:
		spots.clear()
		day = d
	var want := clampi(int(round((100.0 - level) / PER)), 0, MAX)
	while spots.size() < want:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash("dirt:%d:%d" % [d, spots.size()])
		var r := rng.randf_range(0.1, 0.19)
		var at := Vector2(rng.randf_range(AREA.position.x + r, AREA.end.x - r), rng.randf_range(AREA.position.y + r, AREA.end.y - r))
		spots.append({"pos": at, "r": r, "rot": rng.randf() * TAU, "hp": 1.0})
	if not mopping:
		while spots.size() > want: spots.pop_back()
	_draw_spots()

## the mop head at a point on the floor (x, z), moved this far since the last frame: the patches under it fade. k is
## how much of a patch a metre of mopping lifts. Returns how much dirt came up
func scrub(at: Vector2, moved: float, k: float) -> float:
	var got := 0.0
	for sp in spots:
		if sp.hp > 0.0 and (sp.pos as Vector2).distance_to(at) < float(sp.r) + HEAD_R:
			var dd := minf(float(sp.hp), moved * k)
			sp.hp = float(sp.hp) - dd
			got += dd
	if got > 0.0: _draw_spots()
	return got

## all the dirt on the floor (a patch 1 when untouched)
func total() -> float:
	var t := 0.0
	for sp in spots: t += maxf(0.0, float(sp.hp))
	return t

## the mop is put away: what it got up is gone for good
func done_mopping() -> void:
	mopping = false
	spots = spots.filter(func(sp): return float(sp.hp) > 0.05)

## how many patches show
func showing() -> int:
	return multimesh.visible_instance_count

func _draw_spots() -> void:
	var mm := multimesh
	var n := 0
	for sp in spots:
		if float(sp.hp) <= 0.02 or n >= MAX: continue
		var s: float = float(sp.r) * 2.0 * (0.55 + 0.45 * minf(float(sp.hp), 1.0))
		var t := Transform3D(Basis(Vector3.UP, float(sp.rot)) * Basis.from_scale(Vector3(s, 1.0, s)), Vector3(sp.pos.x, 0.003, sp.pos.y))
		mm.set_instance_transform(n, t)
		mm.set_instance_color(n, Color(1, 1, 1, clampf(float(sp.hp), 0.12, 1.0)))
		n += 1
	mm.visible_instance_count = n
