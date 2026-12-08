extends "res://tests/bot.gd"
## The kitchen looks real: in a dining-room service, the steel, tiles, marble and oak carry their texture maps (colour,
## surface normals, roughness/metal), the room has a reflection probe so the steel shows the room, and a screenshot of
## every station. The wood oven is real size, built into the right wall: its deck map lies on a round deck 1.2 m across,
## 1.05 m up, and a pizza in it is its real size.

var svc
var fw

func look_at_point(p: Vector3, fov: float) -> void:
	var d: Vector3 = p - fw.cam.global_position
	fw.t_yaw = rad_to_deg(atan2(-d.x, -d.z))
	fw.t_pitch = rad_to_deg(atan2(d.y, Vector2(d.x, d.z).length()))
	fw.t_fov = fov
	await frames(30)

## every material under a node
func mats(n: Node, into: Array) -> Array:
	if n is MeshInstance3D and n.mesh != null:
		for s in n.mesh.get_surface_count():
			var mt = n.get_active_material(s)
			if mt != null and not into.has(mt): into.append(mt)
	for c in n.get_children(): mats(c, into)
	return into

func run() -> void:
	G.new_game()
	G.s.venue = 3
	G.s.tables = 4
	G.s.upg.oven = 3
	S.add("wood", 40, 2, 0.9)
	G.s.oven_lit = {"day": G.s.day, "at": G.s.clock - 120, "g": 2}
	await open_game()
	for row in Dy.prep_list(): Dy.do_prep(row.id, row.raw)
	Dy.set_up_counter()
	m.show_hub("home")
	await frames(10)
	oven_on()
	m.screen()._go_open()
	await frames(5)
	m.close_modal()
	await frames(5)
	svc = m.screen()
	svc.speed = 0
	fw = svc.fp.world
	check(fw.dine, "a dining-room kitchen", fw.dine)
	svc.parties.clear()
	svc.queue.clear()
	svc.door.clear()
	svc.waiters.clear()

	# the wood oven, real size: its deck map on a round deck 1.2 m across, 1.05 m up, behind the mouth at x 1.35; a
	# pizza in it 26-32 cm across
	var C: Vector2 = svc.oven.FLOOR_C
	var R: Vector2 = svc.oven.FLOOR_R
	var across: float = fw._deck3d(C - Vector2(R.x, 0)).distance_to(fw._deck3d(C + Vector2(R.x, 0)))
	var deep: float = fw._deck3d(C - Vector2(0, R.y)).distance_to(fw._deck3d(C + Vector2(0, R.y)))
	var mid: Vector3 = fw._deck3d(C)
	check(fw.dome_oven and absf(across - 1.2) < 0.01 and absf(deep - 1.2) < 0.01, "a round deck 1.2 m across", [snappedf(across, 0.01), snappedf(deep, 0.01)])
	check(mid.distance_to(Vector3(1.97, 1.05, 0.2)) < 0.02 and absf(fw._deck3d(Vector2(200, svc.oven.MOUTH)).x - 1.35) < 0.01, "1.05 m up, behind the mouth in the wall", mid)
	var pz_cm: float = svc.oven.prad * fw.ov_sz * 200.0
	check(pz_cm > 26.0 and pz_cm < 32.0, "a pizza in it is its real size (cm)", snappedf(pz_cm, 0.1))

	# the materials: texture maps on the real surfaces
	var all: Array = mats(fw, [])
	var normal := 0
	var metal := 0
	for mt in all:
		if mt is BaseMaterial3D:
			if mt.normal_enabled and mt.normal_texture != null: normal += 1
			if mt.metallic_texture != null or mt.metallic > 0.5: metal += 1
	check(normal >= 4, "surfaces with normal maps (tiles, steel, marble, wood)", normal)
	check(metal >= 2, "metal surfaces", metal)

	# the light: a reflection probe round the kitchen, a real tonemap, no toy saturation
	var probes: Array = fw.find_children("*", "ReflectionProbe", true, false)
	check(probes.size() >= 1, "a reflection probe in the kitchen", probes.size())
	check(fw.env.tonemap_mode != Environment.TONE_MAPPER_LINEAR, "a filmic tonemap", fw.env.tonemap_mode)
	check(not fw.env.adjustment_enabled or fw.env.adjustment_saturation <= 1.0, "colours as they are", fw.env.adjustment_saturation)

	# the topping rail holds food: sauce as a glossy bed, everything else heaped in pieces of its shape
	var heaped := 0
	var pieces := 0
	var wet := 0
	for e in fw.pan_nodes:
		var id: String = S.rail()[e.i].ing
		if id == "": continue
		if e.top != null and e.top.visible:
			heaped += 1
			pieces += e.top.multimesh.instance_count
		elif e.fill.visible and D.ING[id].cat == "sauce": wet += 1
	check(heaped >= 3 and pieces >= 60, "the rail's pans hold their toppings in pieces", [heaped, pieces])
	check(wet >= 1, "and the sauce as a glossy bed", wet)
	fw.goto("bench")
	await wait(1.2)
	await look_at_point(Vector3(0.0, 0.99, -1.0), 55.0)
	await shot("rail")

	for st in ["front", "bench", "board", "oven", "prep", "stores"]:
		fw.goto(st)
		await wait(1.2)
		await shot("station_" + st)
	fw.goto("bench")
	await wait(1.0)
	await look_at_point(Vector3(0.6, 0.9, -1.0), 70.0)
	await shot("counter_steel")
	await look_at_point(Vector3(-1.3, 1.6, -1.2), 70.0)
	await shot("wall_tiles")
	await look_at_point(Vector3(0.9, 2.0, -1.0), 80.0)
	await shot("canopy")
