extends "res://tests/bot.gd"
## The phone in your hand (the phone build, in the kitchen between services): the Phone button takes it out of your
## pocket and it slides up into your hands. A frame round its screen, the camera in the frame; the status bar (the
## game's time, the signal, the battery running down through the day); a home screen of apps, one for each page, a
## badge on the checklist with the jobs left. Tapping an app opens it; its back arrow, or the home bar along the
## bottom (tapped, or swiped up), goes back to the home screen. Every press on it clicks and buzzes. Tap round it and
## it goes back in your pocket. In the story the boss's apps are locked. Pressed the way a finger does: real clicks.

var k

## a press and release at a point on the screen, as a finger's tap (the game's input, from the top)
func tap(at: Vector2) -> void:
	for down in [true, false]:
		var e := click()
		e.pressed = down
		e.position = at
		e.global_position = at
		root.push_input(e)
		await process_frame
	await frames(2)

## a finger drawn from a to b (pressed at a, moved, let go at b)
func swipe(a: Vector2, b: Vector2) -> void:
	var e := click()
	e.position = a
	e.global_position = a
	root.push_input(e)
	for i in 6:
		var mv := InputEventMouseMotion.new()
		var p := a.lerp(b, (i + 1) / 6.0)
		mv.position = p
		mv.global_position = p
		mv.relative = (b - a) / 6.0
		mv.button_mask = MOUSE_BUTTON_MASK_LEFT
		root.push_input(mv)
		await process_frame
	var u := click()
	u.pressed = false
	u.position = b
	u.global_position = b
	root.push_input(u)
	await frames(3)

## (the game's classes are named, not referred to: they need the autoloads, which a bot compiles before)
func is_a(n: Object, cls: String) -> bool:
	return n != null and n.get_script() != null and n.get_script().get_global_name() == cls

func centre(c: Control) -> Vector2:
	return c.get_global_rect().get_center()

func run() -> void:
	G.new_game()
	await open_game()
	m.show_hub("home")
	await frames(10)
	k = m.screen()
	var A = root.get_node("Art")
	var b0: int = A.buzzes
	k.phone_btn.pressed.emit()
	var y0: float = k.phone_body.offset_top                # (at once: a slow machine's frames are longer than the slide)
	check(k.phone.visible and k.hub.tab == "apps", "the Phone button takes out the phone, at its home screen", [k.phone.visible, k.hub.tab])
	check(y0 > 20.0, "it slides up from the bottom of the screen", y0)
	await wait(0.4)
	check(is_zero_approx(k.phone_body.position.y), "into your hands", k.phone_body.position.y)
	check(A.buzzes > b0, "you feel it come out", [b0, A.buzzes])
	check(not k.hub.rail.visible, "no tabs down the side: apps", k.hub.rail.visible)
	var apps: Dictionary = k.hub.apps
	check(apps.size() == k.hub.TABS.size() - 1 and not apps.has("galaxy") and apps.values().all(func(a): return is_a(a, "PhoneApp") and a.is_visible_in_tree() and not a.locked),
		"an app for each page on the home screen (the star chart comes once the galaxy has heard of you)", apps.keys())
	var left: int = root.get_node("Checks").items("open").filter(func(x): return not x.done).size()
	check(left > 0 and apps.jobs.badge == left, "the checklist app has a badge with the jobs left", [apps.jobs.badge, left])
	var st: Array = k.phone.find_children("*", "Control", true, false).filter(func(c): return is_a(c, "PhoneStatus"))
	check(st.size() == 1 and st[0].is_visible_in_tree() and st[0].battery() == 100, "the status bar along the top: the time, the signal, a full battery in the morning",
		[st.size(), st[0].battery() if st.size() > 0 else null])
	check(k.phone_screen.get_global_rect().encloses(st[0].get_global_rect()) and k.phone_body.get_global_rect().encloses(k.phone_screen.get_global_rect()),
		"a frame round its screen", [k.phone_body.get_global_rect(), k.phone_screen.get_global_rect()])
	await shot("home-screen")

	# an app: tapped, it opens (with a click and a buzz); the back arrow goes home
	var p0: int = k.presses
	b0 = A.buzzes
	await tap(centre(apps.stores))
	check(k.hub.tab == "stores", "tap the Stores app and it opens", k.hub.tab)
	check(k.presses == p0 + 1 and A.buzzes > b0, "the press clicks and buzzes", [k.presses - p0, A.buzzes - b0])
	await shot("app")
	var back = null
	for b in k.hub.top.find_children("*", "Button", true, false):
		if b.text == "‹": back = b
	check(back != null, "an open app has a back arrow", back)
	if back != null:
		await tap(centre(back))
		check(k.hub.tab == "apps", "the back arrow: the home screen", k.hub.tab)
	# the home bar: tapped, or swiped up
	await tap(centre(k.hub.apps.menu))
	check(k.hub.tab == "menu", "the Menu app", k.hub.tab)
	await tap(centre(k.home_bar))
	check(k.hub.tab == "apps", "tap the home bar: the home screen", k.hub.tab)
	await tap(centre(k.hub.apps.dough))
	var hb: Vector2 = centre(k.home_bar)
	await swipe(hb, hb + Vector2(0, -60))
	check(k.hub.tab == "apps", "swipe up from the home bar: the home screen", k.hub.tab)
	# tap round it: it goes back in your pocket
	await tap(Vector2(20, k.get_global_rect().get_center().y))
	check(not k.phone.visible, "tap round the phone and it goes back in your pocket", k.phone.visible)
	await tap(centre(k.phone_btn))
	await wait(0.4)
	await tap(centre(k.phone.find_children("*", "Button", true, false).filter(func(b): return b.text.begins_with("Put the phone away"))[0]))
	check(not k.phone.visible, "or Put the phone away", k.phone.visible)
	# a job in the kitchen that is a page opens the phone at its app
	k.job("stores", {})
	await frames(3)
	check(k.phone.visible and k.hub.tab == "stores", "the stores in the kitchen open the phone at the Stores app", [k.phone.visible, k.hub.tab])
	k.close_phone()

	# in the story the boss's apps are locked
	St.start()
	G.s.story.guided_1 = true
	m.show_hub("home")
	await frames(10)
	k = m.screen()
	await tap(centre(k.phone_btn))
	await wait(0.4)
	apps = k.hub.apps
	var locked: Array = apps.keys().filter(func(t): return apps[t].locked)
	check(locked.has("suppliers") and locked.has("staff") and not apps.home.locked and not apps.jobs.locked and not apps.menu.locked,
		"a pizzaiolo's phone: the diary, the checklist and the menu; %s's apps locked" % St.BOSS, locked)
	await tap(centre(apps.suppliers))
	check(k.hub.tab == "apps", "a locked app does not open", k.hub.tab)
	await shot("story-phone")
