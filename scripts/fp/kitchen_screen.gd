class_name KitchenScreen
extends Control
## Between services, in 3D: the morning before you open and the evening after you close, in the same first-person
## kitchen (FPWorld with no service running). Every job is something in the room you walk up to and tap:
##
##   the crates by the back door      put the delivery away by hand (ShelfTask)
##   the tubs on the prep counter     the next thing on the prep list, by hand (PrepTask)
##   the sink                         wash the dirty tubs
##   the pans on the rail             set up the counter / refill a pan from the tubs
##   the mixer or bowl                make dough (DoughGame)
##   the proving trays                how much dough is ready (the Dough page)
##   the mop and bucket               clean the kitchen by hand (CleanTask)
##   the spray by the hatch           clean the hatch or the dining room (CleanTask)
##   the box of traps                 lay and reset traps on the floor plan (TrapTask)
##   the pizza boxes on the shelf     fold boxes (FoldTask)
##   the fridge thermometer           write the temperature in the log
##   the fridge, the dry store        the Stores page: stock, vents, rotation
##   the clipboard                    the checklist (the Jobs page)
##   the clock above the pass         clock in to open for service; clock out to lock up and go home
##   the oven                         the Kitchen page (ovens and equipment)
##
##   the paperwork rack            the diary, the order book, the KitBox catalogue, the menu folder, the kitchen's
##   by the back door              manuals, the front's bookings, the staff rota, the post about the premises
##
## Everything else (ordering, KitBox, the menu, staff, premises) is also on your phone: the Phone button opens the same
## management screens as the classic layout (Hub), in a phone held in front of you. In a headset there is no phone and
## nothing flat on a screen: every page is paper you take out (VRView puts it in your hand); paper_page() says which
## part of the screens is the page.

const PHONE_TABS := ["suppliers", "kit", "stores", "menu", "boh", "foh", "staff", "property", "galaxy"]

var fp: FPView
var world: FPWorld
var hub: Hub
var phone: Control
var top_l: Label
var cash_l: Label
var top_bar: HBoxContainer            # the strip along the top (the station buttons go here when the phone looks)
var clock_l: Label                # the time, and when you open (you clock in on the clock above the pass)
var phone_btn: Button
var paper_panel: Control           # the page itself (the phone's screen, or in a headset the paper)
var phone_body: Control            # (on a screen) the phone itself: what slides up into your hands
var phone_screen: PanelContainer   # its screen
var home_bar: Button               # the bar along the bottom of its screen: the home screen
var presses := 0                   # presses on its screen (each clicks and buzzes)
const PAPER_PX := 1000             # in a headset the page is an open book or folder this wide (pixels of the game's screens)
var list_box: VBoxContainer
var list_panel: PanelContainer
var tab_btns := {}
var start_tab := ""
var sig := ""
var t_ui := 0.0

func _init(tab: String = "") -> void:
	start_tab = tab
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL

func _ready() -> void:
	_build()
	if PHONE_TABS.has(start_tab): open_phone(start_tab)
	elif start_tab == "dough": world.goto("prep")

## the world is rebuilt when the premises or the big kit change (a new oven, a bigger counter, more tables)
func _sig() -> String:
	return "%d/%d/%d/%d/%d/%s" % [int(Game.s.venue), int(Game.s.upg.oven), int(Game.s.upg.prep), Game.calc_tables(), int(Game.s.upg.mixer), str(Stock.store_cap("freezer") > 0)]

func _build() -> void:
	Kit.clear(self)
	sig = _sig()
	var col := Kit.vbox(4)
	col.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(col)
	# the strip along the top: the time, where and when, your money, the phone (you open and lock up on the clock
	# above the pass, in the room)
	var top := Kit.hbox(10)
	top_bar = top
	col.add_child(top)
	clock_l = Kit.label("", 19, Kit.CHEESE)
	top.add_child(clock_l)
	top_l = Kit.label("", 17, Kit.MUTED)
	top_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_l.clip_text = true
	top.add_child(top_l)
	cash_l = Kit.label("", 24, Kit.CHEESE)
	top.add_child(cash_l)
	phone_btn = Kit.button("Phone", func(): open_phone("home" if Kit.on_paper else "apps"), "primary", 20)
	top.add_child(phone_btn)
	var stack := Control.new()
	stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(stack)
	fp = FPView.new(null, {}, self)
	fp.set_anchors_preset(Control.PRESET_FULL_RECT)
	stack.add_child(fp)
	world = fp.world
	# where to look: the stick in the corner, and one button per station beside it
	var tabs := Kit.hbox(5)
	for k in [["front", "Hatch" if Game.calc_tables() == 0 else "Pass"], ["bench", "Counter"], ["oven", "Oven"], ["prep", "Prep"], ["stores", "Stores"]]:
		var b := Kit.button(k[1], world.face.bind(k[0]) if LookStick.phone_look() else world.goto.bind(k[0]), "tab", 16)
		b.custom_minimum_size = Vector2(88, 46)
		tabs.add_child(b)
		tab_btns[k[0]] = b
	var cl := Kit.button("Checklist", func(): list_panel.visible = not list_panel.visible, "ghost", 15)
	cl.custom_minimum_size = Vector2(92, 46)
	tabs.add_child(cl)
	LookStick.lay_out(stack, world, tabs, top_bar)
	# what is still to do today, in the corner
	list_panel = Kit.panel(Color(0.1, 0.14, 0.11, 0.82), 10)
	list_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	list_panel.offset_left = 8
	list_panel.offset_top = 8
	list_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	list_box = Kit.vbox(2)
	list_panel.add_child(list_box)
	stack.add_child(list_panel)
	# the phone: the management screens, held in front of you (in a headset, paper: VRView)
	if Kit.on_paper: _build_paper(top, tabs)
	else: _build_phone()
	_refresh()

## in a headset: no phone and nothing flat on a screen. The top bar, the station buttons and the checklist corner go
## (you look round; the time is on the clock above the pass); the phone is only its page, which VRView puts on paper:
## an open book or folder, PAPER_PX of the game's screens across (some 45 cm), its own "Put it back" at the top
func _build_paper(top: Control, tabs: Control) -> void:
	top.visible = false
	tabs.visible = false
	list_panel.visible = false
	phone = Control.new()
	phone.set_anchors_preset(Control.PRESET_FULL_RECT)
	phone.visible = false
	add_child(phone)
	var sheet := Control.new()
	sheet.anchor_left = 0.5
	sheet.anchor_right = 0.5
	sheet.anchor_bottom = 1.0
	sheet.offset_left = -PAPER_PX / 2.0
	sheet.offset_right = PAPER_PX / 2.0
	phone.add_child(sheet)
	var screen := Kit.panel(Kit.BG, 8, 16)
	screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	sheet.add_child(screen)
	paper_panel = screen
	hub = Hub.new()
	hub.size_flags_vertical = Control.SIZE_EXPAND_FILL
	screen.add_child(hub)

## on a screen: a real phone you hold. It slides up from the bottom of the screen; a dark frame round its screen, the
## camera in the frame, the buttons on its edge; along the top of its screen the status bar (the time, the signal, the
## battery); a home screen of apps (the Hub's pages); the home bar along the bottom (tap it, or swipe up, for the
## home screen). Every press on it clicks and buzzes. Tap round it (or Put the phone away) and it goes back in your
## pocket.
func _build_phone() -> void:
	phone = Control.new()
	phone.set_anchors_preset(Control.PRESET_FULL_RECT)
	phone.visible = false
	add_child(phone)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.5)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: close_phone())
	phone.add_child(dim)
	var device := Control.new()
	device.set_anchors_preset(Control.PRESET_FULL_RECT)
	device.offset_left = 44
	device.offset_right = -44
	device.offset_top = 30
	device.offset_bottom = -58
	device.mouse_filter = Control.MOUSE_FILTER_IGNORE
	phone.add_child(device)
	phone_body = Control.new()                         # (what slides up)
	phone_body.set_anchors_preset(Control.PRESET_FULL_RECT)
	phone_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	device.add_child(phone_body)
	for b in [[0.12, 46.0], [0.12 + 0.06, 46.0], [0.86, 70.0]]:      # the volume buttons and the power button, on its edge
		var sb := Panel.new()
		sb.add_theme_stylebox_override("panel", Kit.box(Color("4a4a50"), 3, 0))
		sb.anchor_left = b[0]
		sb.anchor_right = b[0]
		sb.offset_left = 0
		sb.offset_right = b[1]
		sb.offset_top = -5
		sb.offset_bottom = 4
		phone_body.add_child(sb)
	var frame := Panel.new()
	var fs := StyleBoxFlat.new()
	fs.bg_color = Color("141416")
	fs.set_corner_radius_all(46)
	fs.set_border_width_all(3)
	fs.border_color = Color("3a3a3e")
	fs.shadow_color = Color(0, 0, 0, 0.45)
	fs.shadow_size = 18
	frame.add_theme_stylebox_override("panel", fs)
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	phone_body.add_child(frame)
	var cam_dot := Panel.new()                         # the camera, in the frame beside the screen
	cam_dot.add_theme_stylebox_override("panel", Kit.box(Color("05070a"), 7, 0))
	cam_dot.anchor_top = 0.5
	cam_dot.anchor_bottom = 0.5
	cam_dot.offset_left = 11
	cam_dot.offset_right = 25
	cam_dot.offset_top = -7
	cam_dot.offset_bottom = 7
	phone_body.add_child(cam_dot)
	phone_screen = PanelContainer.new()
	var ss := StyleBoxFlat.new()
	ss.bg_color = Kit.BG
	ss.set_corner_radius_all(32)
	phone_screen.add_theme_stylebox_override("panel", ss)
	phone_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	phone_screen.offset_left = 36
	phone_screen.offset_right = -14
	phone_screen.offset_top = 12
	phone_screen.offset_bottom = -12
	phone_screen.clip_contents = true
	phone_body.add_child(phone_screen)
	paper_panel = phone_screen
	var sv := Kit.vbox(4)
	phone_screen.add_child(sv)
	sv.add_child(PhoneStatus.new())
	var pad := MarginContainer.new()
	pad.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for m in ["margin_left", "margin_right"]: pad.add_theme_constant_override(m, 14)
	sv.add_child(pad)
	hub = Hub.new()
	hub.phone = true
	hub.tab = "apps"
	hub.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pad.add_child(hub)
	home_bar = Button.new()                            # the home bar: tap it (or swipe up on it) for the home screen
	home_bar.flat = true
	home_bar.focus_mode = Control.FOCUS_NONE
	home_bar.custom_minimum_size = Vector2(0, 24)
	home_bar.tooltip_text = "Home"
	home_bar.pressed.connect(func(): hub.go("apps"))
	home_bar.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseMotion and e.button_mask != 0 and e.relative.y < -4.0 and hub.tab != "apps": hub.go("apps"))
	var pill := Panel.new()
	pill.add_theme_stylebox_override("panel", Kit.box(Color(Kit.INK, 0.75), 3, 0))
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.anchor_left = 0.5
	pill.anchor_right = 0.5
	pill.anchor_top = 0.5
	pill.anchor_bottom = 0.5
	pill.offset_left = -70
	pill.offset_right = 70
	pill.offset_top = -3
	pill.offset_bottom = 3
	home_bar.add_child(pill)
	sv.add_child(home_bar)
	var away := Kit.button("Put the phone away", close_phone, "ghost", 15)
	away.anchor_left = 0.5
	away.anchor_right = 0.5
	away.anchor_top = 1.0
	away.anchor_bottom = 1.0
	away.offset_left = -110
	away.offset_right = 110
	away.offset_top = -48
	away.offset_bottom = -10
	phone.add_child(away)

func open_phone(tab: String) -> void:
	var was := phone.visible
	phone.visible = true
	hub.go(tab)
	if not was and phone_body != null:
		# out of your pocket: it slides up into your hands, with a click and a buzz
		_slide(size.y)
		create_tween().tween_method(_slide, size.y, 0.0, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		Art.sfx("tap", true)
		Art.buzz(20)

## the phone this far below where you hold it (its offsets, so the layout keeps it there)
func _slide(y: float) -> void:
	phone_body.offset_top = y
	phone_body.offset_bottom = y

func close_phone() -> void:
	if phone.visible and phone_body != null:
		Art.sfx("tap", true)
		Art.buzz(12)
	phone.visible = false

## every press on the phone (on a screen) clicks and buzzes, the way a real one does
func _input(e: InputEvent) -> void:
	if phone == null or not phone.visible or phone_screen == null: return
	if not (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT): return
	if not phone_screen.get_global_rect().has_point(e.position): return
	Art.sfx("tap", true, 0.04)
	Art.buzz(10)
	presses += 1

## in a headset: the page out on paper, as the part of the game's screens it is (VRView), or null (none out)
func paper_page():
	return paper_panel.get_global_rect() if phone.visible and Kit.on_paper else null

## the paper put back (let go of, or its "Put it back")
func close_paper() -> void:
	close_phone()

func _process(dt: float) -> void:
	t_ui -= dt
	if t_ui > 0.0: return
	t_ui = 0.3
	if _sig() != sig:
		var was := world.cur_view()
		_build()
		world.goto(was)
		return
	_refresh()

func _refresh() -> void:
	var G := Game
	var morning: bool = G.s.phase == "morning"
	var late: bool = morning and Day.now() > Day.open_time()
	top_l.text = "%s  ·  %s  ·  Level %d" % [Story.EMPLOYER if Story.employed() else G.venue().name, "%s day %d" % [Data.DAY_SHORT[G.weekday()], G.s.day], G.s.level]
	cash_l.text = ("Savings " + Kit.money(G.s.story.savings)) if Story.employed() else Kit.money(G.s.cash)
	# the time now, and what is next
	var now := Data.hhmm(Day.now())
	if G.s.hygiene.get("closed_day", -1) == G.s.day and morning: clock_l.text = "%s  ·  closed today" % now
	elif morning and late: clock_l.text = "%s  ·  open now" % now
	elif morning: clock_l.text = "%s  ·  %s %s" % [now, "service at" if Story.employed() else "open at", Data.hhmm(Day.open_time())]
	else: clock_l.text = "%s  ·  %s" % [now, "clock off" if Story.employed() else "lock up"]
	for k in tab_btns:
		var on: bool = world.cur_view() == k
		tab_btns[k].add_theme_stylebox_override("normal", Kit.box(Kit.PANEL2 if on else Kit.PANEL, 10, 8))
		tab_btns[k].add_theme_color_override("font_color", Kit.INK if on else Kit.MUTED)
	Kit.clear(list_box)
	var items := Checks.items("open" if morning else "close")
	list_box.add_child(Kit.label(("Before you open" if morning else "Before you go home") + " (%d/%d)" % [items.filter(func(x): return x.done).size(), items.size()], 16, Kit.CHEESE))
	var left := items.filter(func(x): return not x.done)
	for it in left.slice(0, 3): list_box.add_child(Kit.label("·  " + it.text, 14, Kit.INK))
	if left.size() > 3: list_box.add_child(Kit.label("   and %d more (Checklist)" % (left.size() - 3), 13, Kit.MUTED))

## something in the kitchen was tapped
func job(name: String, act: Dictionary) -> void:
	if phone.visible:
		if not Kit.on_paper: return
		close_phone()                    # (in a headset: you put one paper back as you take the next)
	var G := Game
	var morning: bool = G.s.phase == "morning"
	if name.begins_with("paper_"):
		var tab := name.substr(6)
		var allowed := Hub.allowed_tabs()
		if allowed.size() > 0 and not allowed.has(tab):
			Kit.main.toast("That is %s's paperwork" % Story.BOSS)
			return
		open_phone(tab)
		return
	match name:
		"phone": Kit.main.toast("The phone rings with orders once you are open")
		"tablet": Kit.main.toast(("%s sends orders here once you are open" % Data.APP.name) if G.s.app.on else "The delivery app's tablet: join on the Front of house page")
		"open" when not Tutor.may_open():
			Kit.main.toast("Not yet: %s has more to show you" % Story.BOSS)
		"open":
			if G.s.hygiene.get("closed_day", -1) == G.s.day and morning: hub._closed_day()
			elif morning: hub._open()
			else: hub._sleep()
		"crates":
			if G.s.dock.is_empty():
				Kit.main.toast("Nothing at the back door")
				return
			var e: Dictionary = G.s.dock[0]
			var t := ShelfTask.new(e)
			Kit.main.modal(t, 900)
		"prep":
			for row in Day.prep_list(G.s.day if morning else G.s.day + 1):
				if row.raw > 0 and row.get("block", "") == "":
					Kit.main.modal(PrepTask.new(row.id, row.raw), 900)
					return
			for row in Day.prep_list():
				if row.get("block", "") != "":
					Kit.main.toast(row.block, true)
					return
			Kit.main.toast("Nothing left on the prep list")
		"wash":
			var n := Stock.dirty_tubs()
			if n == 0:
				Kit.main.toast("The sink is empty")
				return
			_spend(Stock.wash_minutes(), "Washed %d tubs" % n, func(): Stock.wash_all())
		"pan":                  # setting up the counter: every pan that can be filled from the tubs or the stores is
			var res := Day.set_up_counter()
			if res.missing.size() > 0: Kit.main.toast("No room on the rail for " + ", ".join(res.missing.map(func(x): return Data.ING[x].name.to_lower())), true)
			if res.filled > 0:
				_spend(res.minutes, "Counter set up: %d pan%s filled" % [res.filled, "" if res.filled == 1 else "s"], Callable())
				return
			var i: int = int(act.get("i", -1))
			var pan: Dictionary = Stock.rail()[i] if i >= 0 and i < Stock.rail().size() else {}
			if pan.is_empty() or pan.ing == "": Kit.main.toast("That pan is not used tonight")
			elif Stock.refill_source(pan.ing) <= 0.5: Kit.main.toast(("Prep some %s first (the tubs on the prep counter)" % Data.ING[pan.ing].name.to_lower()) if Data.needs_prep(pan.ing) else ("No %s in stock" % Data.ING[pan.ing].name.to_lower()), true)
			elif Stock.fill_to(pan.ing) < Stock.pan_cap(pan.ing) - 1.0: Kit.main.toast("The %s pan has what three hours will take: more would only sit out of the fridge" % Data.ING[pan.ing].name.to_lower())
			else: Kit.main.toast("The %s pan is full" % Data.ING[pan.ing].name.to_lower())
		"coil": _coil_job()
		"dough":
			if Upkeep.broken("mixer"): Kit.main.toast("The mixer is broken (%s): you knead by hand, a kilo at a time" % Upkeep.fault("mixer").name, true)
			if not Equip.can_mix():
				Kit.main.toast("You need a mixing bowl. Order one from %s." % Equip.SHOP.name, true)
				return
			if Equip.dough_room() <= 0:
				Kit.main.toast("The proving trays are full. Order more from %s." % Equip.SHOP.name, true)
				return
			var plan := G.dough_plan()
			var style := ""
			for st in plan:
				if int(plan[st]) > 0 and (style == "" or int(plan[st]) > int(plan[style])): style = st
			if style == "":
				var ds := G.menu_doughs(G.menu_on(G.s.day + 1))
				style = ds[0] if ds.size() > 0 else "neapolitan"
			if not DoughGame.can_batch(Data.DOUGHS[style], 0.5):
				Kit.main.toast("Not enough flour for %s dough" % Data.DOUGHS[style].name, true)
				return
			Kit.main.modal(DoughGame.new(style), 1040)
		"dough_trays": _dough_trays()
		"clean_boh": Kit.main.modal(CleanTask.new("boh"), 900)
		"clean_foh", "table": Kit.main.modal(CleanTask.new("foh"), 900)
		"traps": Kit.main.modal(TrapTask.new(), 900)
		"boxes": Kit.main.modal(FoldTask.new(), 900)
		"temp_fridge", "temp_freezer":
			var st := "fridge" if name == "temp_fridge" else "freezer"
			if Story.role() == "pizzaiolo":
				Kit.main.toast("%s keeps the temperature log" % Story.BOSS)
				return
			if not Equip.thermo_for(st):
				Kit.main.toast("There is no thermometer in the %s. Order one from %s." % [st, Equip.SHOP.name], true)
				return
			if Checks.logged(st):
				Kit.main.toast("Already logged: %.1f °C" % Checks.temp_of(st))
				return
			var tv := Checks.record(st)
			_spend(1, "%s: %.1f °C written in the log%s" % [Data.STORE_NAME[st], tv, Checks.range_note(st, tv)], Callable())
		"freezer":
			if Story.role() == "pizzaiolo": Kit.main.toast("%s's crew takes the frozen food out the night before" % Story.BOSS)
			else: Kit.main.modal(FreezerCard.new(Callable(), true), 860)
		"stores", "dry":
			if Story.role() == "pizzaiolo": Kit.main.toast("%s looks after the stores" % Story.BOSS)
			else: open_phone("stores")
		"checklist": open_phone("jobs")
		"oven", "pilot": _oven_job()
		"ladle": Kit.main.toast("Ladles hang here ready for service")

## the fridge's condenser grille: clean the coil (a quarter of an hour), or, the fridge broken, call the engineer
func _coil_job() -> void:
	if not Upkeep.has("fridge"):
		Kit.main.toast("%s looks after the fridge" % Story.BOSS if Story.employed() else "An ice cool box has nothing to clean")
		return
	if Upkeep.broken("fridge"):
		if Upkeep.coming("fridge"):
			Kit.main.toast("The engineer comes at %s" % Upkeep.when("fridge"))
			return
		var r := Upkeep.call_engineer("fridge")
		Game.save_game()
		Kit.main.toast(r.text, not r.ok)
		return
	if int(Game.s.upkeep.coil) == Game.s.day:
		Kit.main.toast("The condenser coil is clean")
		return
	var dusty: bool = Upkeep.coil() >= 0.5
	_spend(Upkeep.COIL_MIN, "You brush and vacuum %s out of the condenser coil. The fridge breathes again." % ("the flour dust" if dusty else "a little dust"), func(): Upkeep.clean_coil())

## the oven: a wood oven is lit in the morning, about two hours before opening, and is then kept going; a deck oven
## is switched on, three quarters of an hour or so before opening
## the trays of dough by the counter: in the morning, take today's out to temper (two hours or so before opening);
## at night, put back what is left on the side; otherwise the dough page
func _dough_trays() -> void:
	var G := Game
	if Story.role() == "pizzaiolo" or G.s.phase not in ["morning", "evening"]:
		open_phone("dough")
		return
	if G.s.phase == "morning" and Stock.dough_out() == 0 and Stock.dough_count() > 0:
		var mins := Stock.temper_minutes(G.menu_doughs(G.menu_now())[0] if G.menu_doughs(G.menu_now()).size() > 0 else "neapolitan")
		_spend(2, "You take the trays the first three hours need out of the fridge onto the side, lids on. In a %d °C kitchen the balls are ready to open in about %d minutes." % [
			roundi(Stock.kitchen_c()), roundi(mins)], func(): Stock.temper_for_service())
		return
	if G.s.phase == "evening" and Stock.dough_out() > 0:
		_spend(2, "", func():
			var db := Stock.dough_back()
			Kit.main.toast("%d ball%s back in the fridge%s." % [db[0], "" if db[0] == 1 else "s", (", %d too over-proved to keep went in the bin" % db[1]) if db[1] > 0 else ""], db[1] > 0))
		return
	open_phone("dough")

func _oven_job() -> void:
	var G := Game
	var kind: String = G.tier("oven").type
	if not Data.OVENS[kind].feeds:
		var on: Dictionary = G.s.get("oven_lit", {})
		var want := int(Oven.warm_minutes(kind))
		var st := int(Data.OVENS[kind].get("set", 330))
		var warn := (" " + String(Upkeep.OVEN_NOTES[Upkeep.oven_fault()]) % Upkeep.fault("oven").name) if Upkeep.broken("oven") else ""
		if Story.role() == "pizzaiolo": Kit.main.toast("%s switched the oven on first thing." % Story.BOSS)
		elif G.s.phase != "morning": Kit.main.toast("The oven is off for the night")
		elif int(on.get("day", -1)) == G.s.day:
			Kit.main.toast("The oven is at about %d °C (on since %s). It is set to %d °C: about %d minutes from cold.%s" % [
				Oven.warm_deck(kind, float(G.s.clock) - float(on.at)), Data.hhmm(int(on.at)), st, want, warn], warn != "")
		else:
			_spend(1, "You %s and set it to %d °C. It takes about %d minutes to come up to heat.%s" % [
				"hold the gas knob in, click the igniter and count to thirty till the pilot holds, then turn the burners up" if kind != "electric" else "switch the oven on",
				st, want, warn], func():
				G.s.oven_lit = {"day": G.s.day, "at": G.s.clock})
		return
	if Story.role() == "pizzaiolo":
		Kit.main.toast("%s lit the oven at dawn. You will feed it during service." % Story.BOSS)
		return
	var L: Dictionary = G.s.get("oven_lit", {})
	var ash: float = float(G.s.get("oven_ash", 0.0))
	if G.s.phase != "morning":
		# after close: shut the iron door on the embers and the masonry keeps its heat for the morning
		if Oven.shut_tonight():
			Kit.main.toast("The door is shut on the embers. The oven is at about %d °C and will be about %d °C when you are in tomorrow." % [roundi(Oven.left_at()), roundi(Oven.by_morning())])
		elif int(G.s.get("oven_night", {}).get("day", -1)) == G.s.day:
			var open_t := Oven.by_morning()
			_spend(2, "", func():
				Oven.shut_door()
				Kit.main.toast("You push the last embers to the back and shut the iron door on them. It will be about %d °C when you are in tomorrow (left open, about %d °C): lit then, it is hot in about %d minutes." % [
					roundi(Oven.by_morning()), roundi(open_t), roundi(Oven.ready_minutes(Oven.by_morning(), ash, Stock.wood_w()))]))
		else: Kit.main.toast("The fire is dying down for the night")
		return
	if int(L.get("day", -1)) == G.s.day:
		var t0 := Oven.lit_from(L)
		Kit.main.toast("The oven is at about %d °C (lit at %s%s). It is hot enough for pizza (430 °C) about %d minutes from lighting." % [Oven.morning_dome(), Data.hhmm(int(L.at)),
			(", on last night's %d °C" % roundi(t0)) if t0 > 60.0 else "", roundi(Oven.ready_minutes(t0, ash, float(L.get("w", Oven.DRY_W))) / 5.0) * 5])
		return
	var warm := Oven.left_at()
	if ash >= Oven.ASH_OK:
		_spend(5, "You rake the old ash (%.1f kg) out of the %s oven into the metal bin. Now it will draw." % [ash, "cold" if warm < 60.0 else "still-warm"], func():
			G.s.oven_ash = 0.0
			G.s.ash_day = G.s.day)
		return
	if Stock.have("wood") < 3.0:
		Kit.main.toast("You need at least 3 logs to light it, and you have %d. Order firewood." % int(Stock.have("wood")), true)
		return
	var lg := Stock.take("wood", 3.0)
	var lw: float = float(lg.get("w", Oven.DRY_W))
	var mins := roundi(Oven.ready_minutes(warm, ash, lw) / 5.0) * 5
	_spend(10, ("You lay kindling and three logs in the oven and light them. It takes about %d minutes to come up to heat; it is kept fed until you open." % mins) if warm < 60.0
		else ("You lay three logs on last night's warm hearth (%d °C) and they catch at once. It is hot in about %d minutes; it is kept fed until you open." % [roundi(warm), mins]), func():
		G.s.oven_lit = {"day": G.s.day, "at": G.s.clock, "g": lg.g, "w": lw})
func _spend(minutes: float, done_text: String, fn: Callable) -> void:
	if fn.is_valid(): fn.call()
	var notes := Day.spend(minutes)
	Game.save_game()
	if notes.size() > 0: Kit.main.message("Meanwhile", "\n".join(notes), "OK")
	elif done_text != "": Kit.main.toast(done_text)

# ---------- the same calls the classic hub answers (the game and its tests use them) ----------
func _open() -> void: hub._open()
func _go_open() -> void: hub._go_open()
func _sleep() -> void: hub._sleep()
func _do_sleep() -> void: hub._do_sleep()
func _closed_day() -> void: hub._closed_day()
func render() -> void: hub.render()
func go(t: String) -> void: open_phone(t)
