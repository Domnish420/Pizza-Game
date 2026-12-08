extends "res://tests/bot.gd"
## No floating words in the room: nothing hangs in the air over the kit, the jobs, the pizzas or the people. How things
## stand shows on the real thing: the fridge controller's red figures, the needle of the thermometer on its door, the
## freezer's display, a deck oven's lamps and glowing elements, the infrared thermometer's LCD in your hand with its
## laser dot on the deck, the pans' names on masking tape along the rail, each ladle's size stamped on its grip.

var w

## every Label3D in the 3D world that floats: turned to face you, drawn the same size near or far, or through things
func floating() -> Array:
	var out := []
	for l in w.find_children("*", "Label3D", true, false):
		if l.billboard != BaseMaterial3D.BILLBOARD_DISABLED or l.fixed_size or l.no_depth_test: out.append(l.text)
	return out

func run() -> void:
	G.new_game()
	G.s.upg.fridge = maxi(1, int(G.s.upg.fridge))
	await open_game()
	m.show_hub("home")
	await frames(10)
	var k = m.screen()
	w = k.world
	w._sync_jobs()
	check(floating().is_empty(), "between services nothing floats in the kitchen", floating())
	var ck = root.get_node("Checks")
	var ft: float = ck.temp_of("fridge")
	check(w.fridge_led != null and w.fridge_led.text == "%.1f" % ft and w.fridge_led.billboard == BaseMaterial3D.BILLBOARD_DISABLED,
		"the fridge controller's display reads the cabinet in red figures (%.1f °C)" % ft, w.fridge_led.text if w.fridge_led != null else null)
	check(w.thermo_needle != null and absf(w.thermo_needle.rotation_degrees.z - (3.0 * (ft + 30.0) - 120.0)) < 0.1,
		"the thermometer on the door points the same (-30 °C lower left, +50 °C lower right)", w.thermo_needle.rotation_degrees.z if w.thermo_needle != null else null)
	if w.freezer_led != null:
		var fz: float = ck.temp_of("freezer")
		check(w.freezer_led.text == "%d" % roundi(fz) and fz < -16.5 and fz > -19.5 and absf(ck.temp_of("freezer") - fz) < 0.01,
			"the freezer's display reads about -18 °C, steady from one look to the next", [w.freezer_led.text, fz])
	w.goto("stores")
	await wait(1.2)
	await shot("stores")
	var ld: Vector3 = w.fridge_led.global_position - w.cam.global_position        # look up at the fridge's display
	w.t_yaw = rad_to_deg(atan2(-ld.x, -ld.z))
	w.t_pitch = rad_to_deg(atan2(ld.y, Vector2(ld.x, ld.z).length()))
	w.t_fov = 30.0
	await wait(1.2)
	await shot("fridge_display")
	w.t_fov = 74.0

	# the infrared thermometer: in your left hand, its LCD reading where its laser's dot is on the deck
	var spot := Vector3(1.6, 1.06, 0.2)
	w._sync_ir(spot, 412.4)
	check(w.ir_gun != null and w.ir_gun.visible and w.ir_lcd.text == "412°C" and w.ir_dot.visible and w.ir_dot.global_position.distance_to(spot) < 0.01,
		"the infrared thermometer is out: its LCD reads 412 °C, its red dot on the spot", [w.ir_lcd.text if w.ir_lcd != null else null])
	var aim: Vector3 = -w.ir_gun.global_basis.z
	check(aim.dot((spot - w.ir_gun.global_position).normalized()) > 0.99, "it points at the dot, its lens toward it", aim)
	w._sync_ir(null)
	check(not w.ir_gun.visible and not w.ir_dot.visible, "put away when you are not moving a pizza")

	# service: the pans' names on tape, the ladles stamped, the people with nothing over their heads
	oven_on()
	w.goto("front")
	await wait(1.2)
	var px: Vector2 = w.cam.unproject_position(w.job_nodes.open.global_position)
	w._press(0, px, true)
	w._press(0, px, false)
	await frames(5)
	press_modal("Open anyway")
	await frames(10)
	var svc = m.screen()
	if svc.get_script().get_global_name() != "ServiceScreen":
		check(false, "opened for service")
		return
	w = svc.fp.world
	for i in 2: svc.spawn_party()                # (two parties in now, not when they happen to come)
	await until(func(): return svc.parties.size() >= 1, 30.0)
	await wait(1.0)
	check(svc.parties.size() >= 1 and w.people.size() >= 1, "customers are in", svc.parties.size())
	check(floating().is_empty(), "in service nothing floats: no bubbles or names over the people, no tags over the pizzas", floating())
	var rail: Array = S.rail()
	var taped := 0
	for e in w.pan_nodes:
		var id: String = rail[e.i].ing
		if id == "": continue
		var tl: Array = e.root.find_children("*", "Label3D", true, false)
		if tl.size() == 1 and tl[0].text == String(D.ING[id].name).left(14) and absf(tl[0].global_position.z - (-0.8694)) < 0.003 and tl[0].global_position.y < 1.0:
			taped += 1
	check(taped > 0 and taped == rail.filter(func(p): return p.ing != "").size(), "every pan's name is on tape on the rail's front under it", [taped, rail.size()])
	var stamps: Array = w.ladle_root.find_children("*", "Label3D", true, false).map(func(l): return l.text)
	check(not stamps.is_empty() and stamps.all(func(t): return t.ends_with(" oz")), "each ladle's size is stamped on its grip", stamps)
	w.goto("bench")
	await wait(1.2)
	await shot("rail")
	w.goto("front")
	await wait(1.2)
	await shot("front")
