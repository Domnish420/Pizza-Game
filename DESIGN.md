# Delphinos Pizzeria: design notes

## What this is

A pizza-making and restaurant-management game for phones in landscape, built in Godot 4.7 (GDScript,
Compatibility renderer). The player makes every pizza by hand, buys every ingredient by weight from real kinds
of suppliers, and grows a one-person pop-up van into a flagship trattoria with a full front- and back-of-house team.

**The art direction is 3D and first person.** Service is played from a chest-mounted GoPro-style camera: you are
standing at your station in the van or the kitchen, your hands at the bottom of the frame, and everything you work
with is a 3D object in the room that you touch where it is. Think a VR game played on a phone.

This is the shared picture of the game for the two of us building it: the owner (the vision, the art, play-testing)
and Claude (the code, the generated models, the tests). `README.md` says how a day works and maps the code,
`ART_KEYS.md` lists every image and model the game asks for, and `ROADMAP.md` is what is built and what is next.
Each part below says how it works now and what would make it better.

## The owner's vision, in their words

- "My vision for the art of the game is 3D, all of it to be 3D interactable. I want the game really to be from a
  GoPro angle, having it all be first person. Like a VR game for mobile."

- "I want to be making all of it (dough, the pizza itself, etc), buying ingredients and managing a restaurant."
- "Everything is real upgrades you would do to your back and front of house."
- "A fully interactive scene where I take orders from customers in each setting (customers walk up to the van,
  have to take orders from people sitting down etc.)"
- "Two fingers to stretch dough ... the dough forms properly from all the different techniques and methods of
  dough stretching for the crust you want or the thinness of the base."
- "Put the pizza in the oven myself and be the one turning it. Starting with an electric oven: put it in and leave it,
  2 at a time, in a pop-up van. Later a wood-fire that we need to turn to make sure it's all cooking and colouring properly."
- "Lifting the pizza on one side allows you to rotate it wether you push forward or pull backwards. Pushing rotate to
  the right and vice versa. This allows you to properly cook the crust to get that leoparding all around." So the
  turning peel lifts the side you touch (`OvenView`, mode "lift"), and `lift_push` turns the pizza by how far you push
  across that edge (the lifted edge goes with the peel; it pivots); held up it bakes less from the deck. Leopard spots
  (`Pizza.spots`, one per crust sector) come only from the flames' radiant heat once the crust has set (`Oven._spot`),
  so they go all round only if the pizza is turned; `Pizza.leopard()` measures how spotted and how even by quarters,
  and the review says so. The 3D crust draws them per sector (the pizza shader's `spots`). The same peel domes a
  pizza: its middle held still `OvenView.DOME_HOLD` seconds lifts all of it to the dome (mode "dome", `o.domed`): the
  top gets `Oven.DOMED` times the dome's heat and the deck none, the way a pizzaiolo finishes the top without
  burning the base.
- "Dough streching, tossing and spinning the dough are all unique interactions thats everyone will do differently.
  Need to make sure that all techniques are able to be used for the get go, wether your passionate about pizza or
  never done it before. The end progression of this is being able to fully make pizzas that a chef like me can do."
  So there is no technique to unlock: pressing, stretching, the slap, lifting it onto your knuckles, draping and
  tossing all work on the first base (`Bench`, see section 1), with fingers, a controller's hands and a headset's real
  hands. Each can be done well or badly (a pressed-flat crust, a flop, a tear), so a beginner gets a base out and a
  chef's hands get a better one. The progression is your own hands: `Skills` (`scripts/skills.gd`, kept in
  `Game.s.skills`) counts the bases you send to the oven (`Service._carry_to_oven`), your tosses (`Bench.tossed`) and
  your pizzas served (`Service.serve`) against nine milestones, First base to Chef's hands, with a rank from Beginner
  to Chef's hands; the phone's Today page shows them ("Your hands"). They are never needed to unlock anything.
- "Buying things by weight, as you would in real life", from "different businesses for different quality
  ingredients that all have variable costs". Quality costs more but customers tip more; quantity over quality is a
  valid choice when money is short.
- "Keep to a stock list so you're not over-using and losing money on the pizzas."
- "Customers rate the look of your pizza, giving tips and ratings depending on everything that made service."
- "Buying in larger amounts is always cheaper no matter the product. Some products you can only buy in bulk, like
  flour: only large 25 kg bags."
- "Watch out for stock rotation and spoilage, making sure ventilation is occurring in areas that need it. Not enough in
  fridges causes spoilage earlier and too much makes the fridges freeze. Not enough in the dry store causes spoilage
  and too much allows bugs and pests in (and rodents getting in if the kitchen and front of house aren't cleaned
  properly and traps aren't laid)."
- "Stock is always bought the day before, but suppliers deliver at varying times depending on the season and day of
  the week. Some only deliver on certain days, some are next-day. It's all about rotating stock correctly and not
  over-supplying."
- "Prep is done in the morning. If you run out of prep mid-shift, you have to prep it, or take it off the menu if
  there isn't time or you don't have the staff to prep while you're serving."
- "I want a fully immersive experience."
- "Prep is done into tubs (2 L and 4 L), and these are put into gastros on top of the fridge. The pizza counter has a
  marble base, which is the top we need for stretching dough, and the glass counter is where we put our toppings."
- "Sauce is taken out with a ladle of a specific amount, 1 oz, 2 oz, 4 oz. 2 oz is the amount you need: take the sauce
  out, drop it onto the pizza, then spread it out. That way you only use the amount needed." Every ladle size is bought
  separately, and you need several because more than one section uses them.
- "Make all kitchen utensils like this, we will have a multitude of them", bought from "our own" catering-supplies
  site (modelled on the big UK catering suppliers). In the game it is KitBox; rename it in `data/equipment.json`.
- The story mode: start as an employed pizzaiolo making pizzas and prep to a checklist, then senior pizzaiolo running
  the back-of-house checks, ordering and checklists, then go solo in the van and work up to your own restaurant
  (see `ROADMAP.md`).

The owner supplied reference photos of the real kit: white 2 L and 4 L deli tubs, and a stainless pizza prep counter
with a granite/marble top, drawers and doors below, and a refrigerated rail of about ten gastronorm pans under a glass
sneeze guard. The photos are with the owner; the counter, tubs and rail should look like them.

## The art style (decided with the owner)

**Realism (the owner, December 2026).** "We need different models for everything as we need higher definition to
almost completely realistic. The people don't have to be 1 to 1 but I want the kitchen to be." So the kitchen and
everything in it is being remodelled to look real, life-size and true to a working pizzeria, and the people will be made
in higher definition, though they need not be lifelike. The game is VR first (Quest), so the budget to plan for is the
headset's, not the phone's.

- **True to the real thing**: each piece of kit is built to a real machine's measurements and parts, under a made-up
  brand (Gelida fridges, Ardente ovens, Impasto mixers...). The measurements, the parts and the brands are in
  `tools/models/REFERENCE.md`; no real maker's name or logo ever appears.
- **Real materials**: physically based textures (colour, a normal map for the surface relief, roughness and metal):
  photo scans from Poly Haven (CC0) for the quarry-tile floor, the oak and the brick, and maps the toolkit generates
  for brushed stainless steel, the subway tiles, the Carrara marble, the oven's mosaic and firebrick, and the plaster
  ceiling (`tools/models/lib.py`, "real materials"). Real edges: a sheet-steel edge is a few millimetres round, not a
  toy's chunky bevel.
- **Real light**: neutral white LED light (about 4000 K), colours as they are (no saturation boost), the AgX
  tonemap; a reflection probe the size of the room, so the steel shows the room round it. Shadows are still painted in
  (ambient occlusion baked into the vertex colours), now neutral grey, as real contact shadows are.
- **Still to come**: the wood oven at its real size (it needs an alcove; its 2D view and deck map follow it), the
  remaining small props, and the people in higher definition.

Until each part is remodelled it keeps the earlier style below.

Chunky, bright and toy-like, in the spirit of *Job Simulator* and *Overcooked*: a first-person game you play with
your hands, where everything looks good to pick up. The owner tried the idea of a PS2-era look and chose this
instead; the PS2 look lives on as an optional "Retro look" switch on the phone's Today page.

- **Shapes**: chunky and rounded. Every box has soft rounded edges, handles and knobs are oversized and easy to
  read as "grab me", props are slightly larger than life. No fine fiddly detail.
- **Colour**: warm and saturated, from the ingredients: tomato `#e0533a`, basil `#4caf50`, mozzarella/cheese
  `#f4c64f`, cream `#f6efe0`, crust `#e3a35c`, terracotta `#c8643a`, wood `#c98b52`, teal `#2fb39a` as the accent
  for handles and the bin, charcoal `#33383b` instead of black. Steel is light and painted-looking, not a dark
  mirror. The palette is in `tools/models/common.py`.
- **Light**: warm and soft. Shadows are painted in: ambient occlusion is baked into every model's vertex colours
  (corners, creases, contact with the floor), in a warm tint rather than black, and the game multiplies them into the
  colours. Rooms are baked with their fixtures standing in them, so the floor darkens round the counters.
- **Textures**: few and soft. Flat colour by default; small (128-256 px) painted-looking textures only where they add
  something (marble, wood, tiles, the oven's mosaic). No bump or normal maps.
- **People**: soft clay toys, after the owner's reference (`docs/people-style-reference.jpg`): a big wide head (about a
  third of the figure) with a round bulb of a nose, ears that stick out, small glossy bead eyes (or happy closed
  ones), thick brows, rosy cheeks and a wide open smile with teeth; sculpted hair in chunky clumps and curls; bodies
  that differ (a kid, a plump granny, a big-bellied papa, a tall thin businessman); clothes with their details (a
  hoodie's hood and drawstrings, a floral cardigan, a varsity jacket, a suit and tie, a quilted puffer); four-finger
  cartoon hands on the arms; big shoes with real soles. Adults' faces sit at your eye height, so they look at you over
  the van's ledge. The crew are built the same way: Marco the boss (toque, moustache, double-breasted chef's jacket,
  rolling pin) and Luca the junior (paper hat, apron); they stand in the kitchen and follow you with their heads
  (Marco stands by, arms folded now and then, and talks while he teaches; Luca works the prep counter).
  Never realistic faces.
- **The pizza is the hero**: the one thing allowed real detail and appetite appeal (stretchy dough, glossy sauce,
  melting cheese, leopard-spot char, steam), standing out against the simple world.
- **Text stays sharp**: labels, tickets and the HUD are always drawn at full resolution.
- **Phone budget** (measured, not guessed: the numbers below are what the game draws). On a phone the limit is
  **draw calls**, not triangles: every separate mesh-and-material is one, and a mid-range phone running this renderer
  is comfortable up to about 300 a frame. Aim for each view to stay under about 250 draw calls and 150,000 triangles.
  - Where we are: the van at the hatch in service about 75 draw calls and 70,000 triangles; the restaurant's pass with
    a few tables seated about 250 and 155,000 (it was 500 before plain colours were merged). Every other station is
    under 90.
  - What things cost: a person about 12 draw calls and 15,000 triangles near, falling to about 2,500 triangles past
    8 m (Godot makes lower-detail versions on import and switches by distance, so far tables are already cheap); a
    table and chairs 5; a prop 1 to 5; a room 5 to 7.
  - What keeps it down: every plain colour in a model is merged into one material, its colour stored in the vertex
    colours (`lib.flatten`), so only textured, glowing and see-through parts add draw calls; and fewer separate parts.
  - How to raise it: measure on the phones you care about with **Show performance** (Settings), then spend what is
    spare. **Graphics** (Settings) trades sharpness for speed on old phones: Low draws the kitchen at 70%, without
    edge smoothing, and switches far things to simpler versions sooner. The next savings, if a full restaurant
    needs them: tables and chairs drawn as one batch (a MultiMesh), and far customers as a single mesh.

## How the code is split (keep it this way)

- **Data** (`data/*.json`): every number and name. Add ingredients, suppliers, pizzas, menus, ovens here.
- **The 3D world** (`scripts/fp/`): presentation only. It reads the service state and calls the same methods the 2D
  layout does (`rail_tap`, `claim`, `do_action`, `set_view`); it never changes the rules.
- **Rules** (autoloads `Data`, `Stock`, `Market`, `Game`, plus `pizza.gd`, `pizza_base.gd`, `oven.gd`,
  `service.gd`, `upkeep.gd`): no drawing at all.
- **Presentation** (`front_scene.gd`, `bench.gd`, `oven_view.gd`, `pizza_draw.gd`, `hub.gd`, the `*_page.gd`
  files, `kit.gd`): draws the state and turns touches into calls on the rules.

Art goes in through `Art.tex(key)`: drop a PNG at `assets/<key with dots as dashes>.png` and it replaces the
placeholder. Start there before touching drawing code. If you change a JSON shape, update `scripts/data.gd` too.
The save file is `user://crust_empire_v8.json`; changing what is saved means bumping that name.

## The parts of the game, and what is next for each

### 0. The 3D first-person world (everything else lives in it)

Service runs in `scripts/fp/`. `FPWorld` builds the room, `FPView` puts it on screen behind a light HUD, and
`FPSurface` turns a 2D station control into a working surface in the room.

- **The camera** (`FPWorld._camera`, `STATION_LEAN`, `STATION_AT`, `STATION_FOV`): eye height 1.62 m, standing at the
  origin facing -Z. Five stations: front (the hatch or the pass), bench, board, oven and prep. Station buttons turn your
  head and lean you in. Keep the wide, slightly low chest-cam framing.
- **The phone is your head** (the owner: "Lets just do moving the phone so both thumbs are the hands and are always
  independent from each other"). On a phone, looking is moving the phone (`LookStick.phone_look()`, setting `look`:
  auto / phone / both / stick): the gyroscope turns the view (`FPWorld.gyro`, Godot gives it in the screen's axes, y
  for turning, x for tilting), the station you face for 0.3 s becomes the one you work at (`_face_station`, the
  current one keeps you until another is 6° nearer), and the view never snaps: it stays where the phone points. While
  a thumb is on a working surface the view holds still (`_working`). The station buttons sit in the top bar and turn
  you to a station from where the phone points (`face()`). This is the first step towards AR: the phone already moves
  like a window into the kitchen. On a computer, or with Look set to the stick, a thumb stick
  (`scripts/fp/look_stick.gd`, bottom left) turns the head instead (let go near a station to settle on it, tap to
  recentre); dragging on anything that isn't a surface looks round either way.
- **The hands** (`hand.right`, `hand.left`): just hands, no forearms (the owner found the arms got in the way of the
  pizza). Each thumb is a hand, independent of the other: the half of the screen a thumb lands on picks the hand
  (`FPWorld._hand_for`; the other hand if that one is busy), and the hand that taps a pan or a ladle holds it
  (`svc.tool_hand`; the held mesh is parented to it, and the put-down button sits under that thumb). On the bench each
  finger has its own job (`Bench.roles`): the holding hand puts the topping on, an empty hand presses the dough (two
  empty hands stretch it) or cuts on the board. Poses: open, pinch, grip; driven by which tool is in use and which
  hand holds it.
- **A game controller is two hands** (the owner: "both joysticks to move the hands with the triggers being the hands
  with R3/L3 being the thumbs"). `FPWorld._pad`: each stick moves its hand's pointer over the view (`pad_at`, in the
  view's pixels, speed eased by how far you push); a trigger past halfway is that hand's finger going down
  (`_press(PAD + hand, ...)`: the same path as a thumb on the screen, so everything a thumb does a trigger does);
  R3/L3 let go of what that hand holds; LB/RB turn to the next station (`turn_station`). The hand hovers over what it
  points at with a dot. This is also the VR hands until tracked hands: the same pointers, aimed from the headset.
- **Phone VR** (`scripts/fp/vr_view.gd`, setting `vr`; the owner: "head movements and real life movement to move the
  player and we use both joysticks to move the hands"). Godot's own phone VR drawing skips the lens correction and
  the 2D screens with the Compatibility renderer, so VRView draws the eyes itself: two SubViewports sharing the
  kitchen's World3D, cameras an eye's width apart (`IPD`) following `FPWorld.cam`, shown side by side through
  `shaders/lens.gdshader` (barrel distortion for the viewer's pincushion lens). Only Godot's head tracking is used
  (`MobileVRInterface`, read through `XRServer.get_hmd_transform()`; tests use `VRView.head_test`). In VR the head is
  never smoothed and the station's pitch is not added (the horizon stays level), the game moving you to a station does
  not turn you (`_vr_turn`: only Start and the shoulders do), and the breathing sway is off. The game's screens
  (`content`, the dialogs, the toast, Marco's guide and the performance numbers) move into a transparent SubViewport
  shown on a panel in the room (eye level, drifting round when you look 32 degrees away; a dialog or a menu comes to
  where you look and then holds still so you can aim). Gaze clicking: `VRView._gaze` finds where the middle of your
  view meets the panel (a gold dot) and `click_gaze` clicks the button there (mouse events pushed into the panel's
  viewport); off the buttons, the viewer's button is the right hand (`FPWorld.gaze_press`).
- **Every mechanic in every mode.** The 2D screens (minigame sheets, the phone, dialogs, the title, the hub) all take
  mouse presses and drags (touch arrives as an emulated mouse), so a controller's hand pointing at them is a mouse
  there: `Main.ui_at` finds what on the screens would take a finger at a point (the 3D view itself doesn't count),
  `PadUI` injects the press, drag and release (and the wheel for the d-pad) and draws the ring. In the kitchen,
  `FPWorld._pad` decides per hand: a 2D screen under it, or the kitchen. Away from the kitchen `PadUI` moves the
  rings itself. In VR the same pointers hit the panel (`VRView.panel_px`).
- **The Quest** (the owner: "Lets start fully going all out on the vr"; a Quest 3S). A second export preset, "Quest":
  OpenXR with Meta's vendor plugin (`addons/godotopenxrvendors`), hand tracking and the hand interaction profile,
  OpenXR switched on only for the `quest` feature. `XRRig` (`scripts/fp/xr_rig.gd`) reads the headset (`head()`,
  `hand(i)`: aim, fingertip, palm, pinch, grip, stick, buttons; tracked hands measure the pinch between thumb and
  finger) and holds the XROrigin3D and XRCamera3D in the window (OpenXR draws it). VRView's "openxr" backend: no
  phone eyes, the window shows the kitchen's World3D, the rig's origin is `FPWorld.xr_origin()` so its camera is
  exactly the game's head (the head pose goes through the same path as AR: `immersive`, position from `ar_ref`,
  through `_xr_ref()`: standing (`Game.s.xr_height`), the headset's floor is the kitchen's floor so the counters are
  at their real heights for anyone's height; seated, your eyes are put at `SEAT_EYE`, the bench at a desk's height).
  The lifted dough sits where your real hands hold it (`PizzaBase.hold_h`); both hands under it as it lands catch it
  (`Bench.xr_catch`) and it is back in your hands to throw again.
  The hands (`FPWorld._xr`): rigged hands (`VRHand`, the model "hand.rig.*": bones named as OpenXR's hand joints,
  its origin where a controller's handle sits in a closed fist). On a controller it goes on OpenXR's grip pose turned
  palm-in (`on_grip`) and its fingers curl from the trigger (index) and the grip (the other three); with hand tracking
  it goes on the palm joint (`on_palm`) and each finger bone turns toward your real joints (`track`). With a controller
  your fingertip is the model's index fingertip (`_xr_tip`); the grip (a tracked hand's fist, `XRRig.fist`) takes hold of
  what is within `GRAB_REACH` of the palm (`_xr_grab`, `_act_near`): a handful from a pan, a log, a handful of flour
  carried in the fist (`xr_held`) and let go where the hand is (`_xr_let_go`); the ladle itself, held handle-up in the
  fist with its bowl below (`_xr_hold_ladle`): its bowl is that hand's touch (`_ladle_bowl`), dipped in the sauce pan
  it scoops (`_xr_ladle_dip`), its hook empty while held; the launching peel from its stand (`_make_peel_stand`), held
  forward from the fist, blade flat (placed in the controller's grip frame, so it lies right in either hand): its blade
  under a pizza on the landing or the deck takes it on (`peel_carry`), and over the deck a sharp pull back or the
  trigger slides it off there (`_xr_peel`), onto the board once baked; anything else tapped; a fingertip within 1.2 cm of a working surface is
  a press there (`_xr_touch`, a ray straight down onto it: the same per-finger bench code as thumbs, so two
  fingertips stretch); a pinch is a ray from the hand (`_xr_point`): the panel first (PadUI's mouse), then the
  kitchen (`_press` with a ray); buttons in `_xr_buttons`. Pointer ids XRP + hand. AR's camera mode on the headset is
  Meta's passthrough (`XRRig.passthrough`: the alpha-blend environment and a see-through window behind the kitchen,
  the `shell` hidden); ARCore is never started on the headset. Tests: `XRRig.test` is a
  stand-in headset (head and hands in the headset's space); the stand-in draws through the phone eyes.
- **Nothing flat in a headset** (the owner: the phone's touch controls are "really jarring" on the Quest). With a
  real headset (`XRRig.running()`) `Main` turns on `Kit.paper()`: the palette becomes paper (cream, dark ink;
  `Kit.on_paper`) and no screen floats in front of you. In service (`ServiceScreen._no_screen`) the top bar, the
  station buttons, the stick, the put-down button and the busy panel go: you look round (the time is the clock above
  the pass), B or Y puts down what is in your hand or stops what you are tied up with. The recipe card stands in a
  holder on the counter right of the bench (`FPWorld.hang_card`, an `FPSurface`). The telephone (`fp.wallphone`,
  it shakes while a call is waiting: lift it to answer) and the delivery app's tablet (`fp.apptablet`, "N new
  orders: tap to accept") are on the right wall. Between services the phone is gone too: the paperwork is a rack of
  pigeonholes on the left wall by the back door (`fp.pigeonholes`, `FPWorld.PAPERS`: the diary, the order book, the
  KitBox catalogue, the menu folder, the kitchen's manuals, the front of house, the staff rota, the premises), the
  stock sheet is the fridge, the checklist is the clipboard by the pass, the dough plan the trays. Close your hand on
  one (or tap it) and that Hub page comes out in that hand on a clipboard (`VRView._paper`: the page's part of the
  game's screens on a quad, `paper_page`, 1000 px of them across, some 47 cm, an open folder); a fingertip of the
  other hand presses its buttons; open your hand, or press its "Put it back", and it goes back. A dialog is a sheet
  on a clipboard in front of you, within reach (`paper_kind` "dialog"); the title and its menus are a sheet at eye
  level. What the game says (a message, what you are busy with, how the pizza you sent came out, what Marco says) is
  words in the room (`VRView._caption`, a `Label3D` a little below where you look, following lazily). Marco's
  lessons point at things in the room instead of buttons, and a line you read carries on by itself once you have had
  time to read it (`Tutor.read_secs`) or at once on A or X; his words name the rack, the fridge and the clipboard
  instead of the phone. The phone build keeps its phone (below).
- **AR** (`scripts/fp/ar_mode.gd`, setting `ar`: off / move / camera; the owner: "an AR mode ... still using the phone
  to control"). ARCore comes from the godot_arcore plugin (`addons/ARCorePlugin`, built by
  `tools/android/build_arcore.sh`). The game keeps drawing the kitchen itself: it reads only the phone's pose (the
  "head" tracker), the camera's field of view and the camera picture (a CameraFeed as the 3D background,
  `BG_CAMERA_FEED`). The pose drives the head like VR does (`FPWorld.immersive`), plus position (`ar_pos`, from where
  the phone was at the start or the last Start); the station lean is off (you lean). The camera mode hides `shell`
  (the room, the street, the dining room's walls). The plugin is changed so it asks for ARCore and the camera only
  when the game turns AR on (`requestAR`, `arStatus`), and AR is optional in the manifest. Next: walking for real (ARCore's tracking moving the body), a VR-sized HUD if the panel is hard to read, and
  the Quest (OpenXR) with tracked hands driving the same two hands.
- **The clock on the wall** (`fp.timeclock`, above the hatch or the pass, in every scene): you clock in on it to open,
  clock out early in service, and clock out at night to lock up. Its hands show the game's time. The owner wants a
  clock in each scene for this, rather than buttons on the screen.
- **The HUD is deliberately sparse**: the time is a readout (no open or close buttons), the recipe card is short
  unless you ask for More, and nothing floats in the room (below). Keep it that way.
- **No floating words in the room** (the owner: "get rid of all the floating signs and words and give them the real
  world tool that is used, like a red LED number on the fridge to show temp or a temp gauge"). Nothing hangs in the
  air over the kit, the jobs, the pizzas or the people: `tests/test_indicators.gd` fails on any `Label3D` that turns
  to face you, keeps its size near or far, or shows through things. How things stand shows on the real thing, as it
  would in a kitchen: the fridge controller's red figures (blinking HI over 8 °C) and the needle of the dial
  thermometer on its door (-30 °C at the lower left round to +50 °C at the lower right); the freezer's display (HI
  when the ice holds its lid off the seal) and the ice bulging out of its lid; a bag thawing under the tap; a deck
  oven's display, its dial, its power lamp (green) and heat lamp (amber, while the elements are on) and the elements
  glowing in the chamber; a gas deck's flames; a wood oven's fire, its door and the heap of ash on its fire bed; the
  dust furring the fridge's condenser grille; the mixer's red fault lamp blinking; the boxes folded on the shelf, the
  balls in the tray, the crates while a delivery waits, the dirt on the floor, the sign at the hatch. The pans' names
  are in marker on masking tape along the rail's front; each ladle's size is stamped on its grip. In the oven an
  infrared thermometer (`fp.ir_gun`) comes out in your left hand while you move a pizza, its LCD reading the deck
  where its laser's red dot is. The customers show what they want by how they stand, wait and look at you. Words go
  only on things that carry words: tickets, the tablets, the sign, displays, tape and stamps. The one exception for
  now is the captions in a headset (`VRView._caption`).
- **The surfaces**: the marble bench, the cutting board, the oven mouth and the prep tablet each show the game's 2D
  control (Bench, OvenView, the prep list) rendered onto a flat quad, with touches projected through. Every mechanic
  already works in 3D this way.
  - **The pizza is now 3D on the bench and the board** (`scripts/fp/pizza_3d.gd`, `shaders/pizza.gdshader`). It is
    rebuilt live from the pizza's data whenever it changes: the dough is a mesh round `PizzaBase` (a dome as a ball,
    then a flat middle and a puffy cornicione wherever the rim is still unpressed); sauce and cheese come from a
    one-pixel-per-cell map of `sauce_amt` / `cheese_amt` and are drawn per pixel (glossy sauce, raw shreds, melted
    pools with golden blisters); toppings are instanced meshes per shape from `Pizza.tops`; the crust browns sector
    by sector from `Pizza.bake` with leopard spots when pushed; cuts are grooves; it steams on the board; a pan pizza
    sits in its pan. The bench and board quads are now see-through overlays drawn on top (`FPSurface.overlay()`,
    `Bench.draw3d`), so the size guides and your fingertips still show and touches map exactly as before.
  - **The oven is 3D too.** Every oven model is hollow: you look through the mouth into a chamber (soot-dark brick or
    steel) with a stone deck and its heat source: glowing elements (electric), a row of blue burners (gas), a fire bed
    with charred logs (wood), a turning hearth (rotary). `OvenView`'s 400 x 320 deck map now lies flat on the deck as
    an overlay (`draw3d`, its mouth line at the oven mouth, every oven real size so a pizza is 30 cm), so sliding, turning and pulling work
    exactly as before, and `FPWorld._sync_oven` puts a `Pizza3D` on each deck spot (it browns live: the bake is a
    shader uniform, so a full oven costs no mesh rebuilds). Pizzas waiting sit on the landing shelf out front; the
    one you are moving rides on a peel; you judge each pizza by how it looks (nothing floats over it); live flames and a flickering
    light grow with how well a wood fire is fed. Between services a door closes the mouth.
  - **The wood oven is simulated, and you hold real peels.** Inside the dome is a low firebrick vault over a round
    floor (clean over the fire, sooty toward the mouth), with the fire against the left wall. `oven.gd` runs the fire:
    each log catches (about 12 s on hot coals, 30 s on a cold hearth), flares, burns down over about 70 s and leaves
    coals; the dome heats toward what the fire gives, slowly (it holds its heat for minutes when the fire dies); the
    deck is a 20 x 13 grid of temperatures, hottest by the fire and over the coals, cooler toward the mouth, and it
    cools under every pizza and recovers after. Each pizza bakes from where it sits: its underside from the deck under
    it, each edge from the dome plus the flame's radiant heat, strongest on the edge squarely facing the fire and
    falling off with distance. So pizzas by the fire bake in about 8 s but char on that side unless turned; by the
    mouth they take about 12 s and colour evenly. You put a pizza anywhere on the floor (not on the fire, not on
    another pizza, not in the wall): it rides in on the launching peel (`fp.peel`), with your hand on the handle and a
    green or red ring where it will land; dragging its edge brings in the turning peel (`fp.peel.turning`). A faint
    heat haze lies over the deck, and with an infrared thermometer its LCD reads the deck wherever you move a pizza
    (in your left hand, its red laser dot on the deck), and the dome and deck are on the side card.
  - **Lighting the oven is a morning job.** Tap the closed oven (its door shut on a cold oven): three logs and ten
    minutes, then it climbs to about 450 °C over two hours (the dial over the mouth shows how hot it is now), and it burns two
    logs an hour from your stock until you open. Light it late and service starts with a cool oven; never light it and
    you start cold and must build the fire with customers waiting. In service the Oven button says FEED THE FIRE when
    it is burning down (it counts a log that is still catching, so you do not pile them on), and an oven tender
    feeds it for you.
  - **Ash builds up in the wood oven** (`oven.gd`, ASH_LOG). Every log burns down to about 15 g of ash, so a day's
    fire leaves 0.3-0.4 kg on the hearth. Up to 0.4 kg it does no harm; deeper, the bed chokes the air the fire draws
    (`draught()`: the flames burn lower, by up to a third at about four days' ash) and the oven comes up slower in the
    morning. The ash stays from day to day (`Game.s.oven_ash`) until you rake it out cold, first thing, before
    lighting: a tap on the oven while there is a heap of ash on its fire bed (it grows with the ash: `ash_heap` in the model;
    five minutes), or the Jobs
    page; it is on the opening checklist when there is enough to matter. Working for the boss, the boss's oven is not
    yours to keep.
  - **The dome goes black, then white** (`oven.gd`, "the dome's soot"; `dome_soot`). A fire burning in a cool chamber
    burns dirty: its smoke lays soot on the dome, black within a couple of minutes of lighting a cold oven. Once the
    dome's face passes about 370 °C the soot burns off over some eight minutes and the dome turns white: the
    pizzaiolo's sign that the oven is hot through, about an hour and ten minutes after lighting it cold, sooner lit on
    last night's heat (which barely blackens it), later over a deep ash bed (`soot_at`). It stays white while the oven
    is kept hot; let the fire die and throw fresh logs on a dome that has cooled under 300 °C and it smokes grey again
    till it is back up. The fire's line in service says how the dome looks (black with soot, clearing, white: the
    by-eye reading without an infrared thermometer); in 3D the chamber's lining darkens with it (lean in to see it).
  - **Wet firewood** (`oven.gd`, "wet wood"; `Stock.WOOD_W`, `dry_wood`). A log is part water: kiln-dried ash about 14%
    of its weight, beech and olive 12, the cheap air-dried logs off a yard about 25. Burning, the water has to boil
    off first, so a kilo of wood gives 18.5 MJ less the water's share and what boiling it takes (`lhv`: 15.6 MJ
    kiln-dried, 13.3 air-dried), and the cooler flame radiates less again (`wet_heat`, to the power 1.5: about four
    fifths of the heat at 25%). A damp log is slow to catch (nearly twice as long at 25%), burns longer and smokes:
    from about 22% it holds even a hot dome grey ("grey with smoke" on the fire's line), soaking wet black. Lit with
    damp logs the oven takes about a quarter longer to come up, and runs cooler fed with them; the first damp log
    thrown on in a service hisses and says so. Each log keeps its water from the delivery (`"w"` on its lot, the
    lighting record and the log on the fire); stacked in the dry store the logs drift a night at a time toward what
    its air holds (the equilibrium moisture: about 9% at 50% humidity, 15% at 75, 25% saturated), slowly (a time
    constant of 40 days): air-dried logs dry out in a well-aired store in a month or two, kiln-dried ones in a
    store with its vents shut go damp. Buying at the value standard gets the air-dried logs.
  - **The wood oven keeps its heat overnight** (`oven.gd`, "the night"; `Game.s.oven_night`). At close the chamber's
    heat (`held()`: the dome's and the floor's, about 450 °C after a service) is written down and it cools from closing
    time by Newton's law: left open, the mouth and the flue draw the room's air through it (a time constant of 4 hours)
    and it is barely warm, 60-80 °C, by seven the next morning; with the iron door shut on the embers it cools through
    its insulation only (14 hours) and is still at 200-270 °C. Lit warm, the dome comes up from there (`warm_dome(...,
    t0)`, `start_day(..., t0)`) and is hot enough for pizza (430 °C) in about an hour instead of an hour and forty
    minutes (`ready_minutes`); not lit, it opens with only that heat and no fire. Shutting it is on the closing
    checklist: a tap on the oven after close (two minutes; it tells you the morning's heat either way), the Jobs page,
    or a fornaio or pizzaiolo on the staff does it at close. In 3D the embers glow on the open hearth after close,
    fading, until the door goes on; an oven left open all night is still open in the morning; the dial over the mouth
    reads what is left.
  - **The ovens' dial thermometers are live** (the model's `temp_needle`, turned by `fp_world._sync_display`): 0 °C at
    the lower left round to 500 °C at the lower right, the red band 300-400 °C. A dome oven's reads the dome, a deck
    oven's its deck, in the morning and in service.
  - **A deck oven is switched on in the morning, and its deck has a temperature** (`oven.gd`, "a deck oven's heat").
    Each has a thermostat and comes up to it as a real one does ("set" and "warm" in `upgrades.json`): the electric
    decks to 330 °C in about 45 minutes, the gas deck to 320 °C in half an hour, the rotating hearth to 400 °C in an
    hour. Tap the closed oven (a minute; on the phone, the Jobs page; on the opening checklist): its green power
    lamp comes on and the amber heat lamp stays lit while it heats, its dial shows the heat, and the electric's own
    display (the model's point `temp_display`) reads it in red figures, dark while it is off. Everything bakes at (heat - 100) / (set - 100) of its proper speed,
    so a cold oven barely colours a pizza. Never switched on, you open cold (it goes on then, and the day's notes say
    so); working for the boss, or on a training day, it was on before you came in. Each cold pizza draws the deck
    down while its base is raw (two going in take it down some 5 °C in their first minute), and it climbs back as it
    empties: kept full on a busy night it runs about 30 °C under its setting and bakes that much slower. The side
    card in service shows the deck's heat and its setting.
  - Keep the touch mapping: either keep the quad as an invisible hit plane (`FPSurface.to_px`), or raycast onto the new
    mesh and convert to the same bench coordinates.
- **No step buttons.** The owner wants the pizza free: "Don't need the base is ready button, get rid of the buttons.
  The dough is ready to go in the oven the moment the dough touches the table. Ingredients can be put on whenever,
  wherever." So the pizza has no stages. An empty hand shapes (two empty hands stretch), a held topping goes on where
  the holding hand goes, turning to the oven carries the pizza on the peel, and the pass, bin, sheeter and log stack are
  objects in the room. Keep it that way: no buttons for steps.
- **Tappable 3D objects**: the pass, the bin, the dough sheeter and the logs beside a wood oven; the gastro pans on the rail (their food: a sauce's glossy surface, grated cheese shredded, other toppings heaped in the pieces they have on a pizza, `Pizza3D.piece_mesh`, one MultiMesh a pan; the fill level; the topping in your hand highlighted), the portion
  ladles on their rack, the paper tickets on the ticket rail (with a patience strip), customers with their markers,
  tables, delivery-app riders and the delivery crates by the back door. Each is a StaticBody3D with an `act` meta;
  keep that when you swap in a model.
- **Models**: every prop calls `Art.model("fp.<key>")` and falls back to a placeholder. All 50 keys now have a
  model in the art style above, generated in Blender by the scripts in `tools/models/` (`tools/models/README.md`): the van
  interior with its propped-up hatch, the street of shops outside, the restaurant kitchen (tiled) and dining room
  (beams, lamps, pictures, windows, plants), the counter with its marble top and chilled rail, the side counter and
  ladle rail, all four ovens (electric and gas decks, a mosaic wood dome, a rotary), the prep station, fridge,
  freezer, dry store, mop, boxes, mixer, trays, crates, pans, eight colour-coded ladles, tickets, tables with
  chairs, six customers, the rider, the hands and a mouse. They are deliberately simple and clean. Improve on them
  freely: drop `assets/models/fp-<key>.glb` and it replaces the generated `.gltf` with no code change, or edit the
  scripts and rebuild. The keys, sizes and positions are in `ART_KEYS.md`.
- **Customers** are placed from the simulation's 2D positions (`FPWorld._to3d`) and move with shared, motion-captured
  moves: Quaternius' Universal Animation Library (CC0, the packs in `assets/source/quaternius`), the moves a
  pizzeria needs in one file (`fp.people.anims`, built by `tools/models/anims.py`). Every person (customers, the
  rider, the crew) is one skinned mesh on the library's skeleton (its 65 bones, Unreal-style names, and a `mouth`),
  each bone lying along that person's own limb, so one set of moves plays on a kid, a granny and Marco alike; only
  the turns and the hips' height are played, the hips scaled to each body's legs (`PeopleAnim`, `Skeleton3D.
  motion_scale`). `FPWorld._walker` and `_act` pick the move from what the party is doing: walking in and out
  (faced the way they go, the walk sped to their pace; a takeaway carries its box out in both hands), ordering
  (talking), their order taken (a nod), waiting (arms folded once impatient), taking their pizza or paying (a reach
  across the counter), complaining (shaking the head), the rider on the phone; at a table each walks to a chair,
  sits down (lifted onto the seat as the hips come down), talks, eats (a bite now and then: an IK arm brings the
  hand to the mouth, `PeopleAnim.add_bite`) and gets up to go. Whoever wants something from you turns their head to
  you (`LookAtModifier3D`, within a natural reach). People cross the room at a walking pace (`WALK_MAX`), a little
  behind the service's own positions, and finish walking out after the service has let them go. New moves: add
  them to `MOVES` in `anims.py` (any of the library's), rebuild `people.anims`, and play them by name.
- **Your hands** change pose with what you hold: `fp.hand.<side>` open (shaping dough), `.pinch` (a topping), `.grip`
  (the ladle; the peel in the oven). They rest low in the frame and reach to wherever you touch.
- **Between services** (`scripts/fp/kitchen_screen.gd`): the morning and evening happen in the same 3D kitchen with
  no service running. Every job is a prop that shows how it stands, with nothing floating over it: the delivery crates, prep tubs, sink with dirty tubs,
  pans on the rail, mixer or bowl, proving trays, mop and bucket, spray, box of traps, pizza boxes on the shelf, the
  fridge with its thermometer, the freezer, the dry store shelves, the checklist clipboard and the OPEN / LOCK UP sign.
  Tapping one runs the job (`KitchenScreen.job`).
- **The phone** (the owner: "make the in game phone more tactile"): the management screens (`Hub`) are a real phone
  you hold (`KitchenScreen._build_phone`). The Phone button takes it out of your pocket and it slides up into your
  hands (a click and a buzz); a dark frame round its screen, the camera in the frame, the buttons on its edge; the
  status bar along the top (`PhoneStatus`: the game's time, the signal, the battery running down through the day);
  a home screen of apps, one for each page (`Hub.phone`, tab "apps", `PhoneApp`: a drawn icon, a red badge with the
  jobs left on the checklist, the boss's apps locked in the story); an open app has a back arrow, and the home bar
  along the bottom (tapped, or swiped up) goes home. Every press on it clicks and buzzes. Tap round it, or Put the
  phone away, and it goes back. Something in the kitchen that is a page (the stores, the checklist, the dough plan)
  opens the phone at its app. In a headset there is no phone: the pages are paper (above).
- **The wall telephone** (both builds): phone orders ring on the telephone on the right wall (`fp.wallphone`, it
  shakes while it rings; the ring comes from it in VR). Its handset lifts off (`FPWorld._handset`): in a headset you
  take it in your fist (grip) and hold it to your ear; on a screen a tap lifts it to your ear (it shows in the
  corner of your view). Lifted while it rings, you have answered: the caller's voice is in the handset, and in a
  headset the call only goes on while it is at your ear (`ServiceScreen.ear_away`). Heard out, they have ordered:
  on a screen it goes back on the hook by itself, in a headset you hear the dial tone and put it back. Put back (a
  tap on it, its cradle, or Hang up on the busy card) before they have finished, they are gone (a missed call).
  Let go of it away from the phone and it drops onto the trays under it, off the hook, the caller waiting. Nobody
  calling, it is the dial tone. Its coiled cord is drawn between the phone and the handset, thinning as it
  stretches (`FPWorld._hs_cord`). Sounds: pickup, hangup, voice and dialtone.
- **The floor and the mop** (`scripts/fp/floor_dirt.gd`, `FPWorld._xr_mop`). The kitchen's dirt is on its floor in
  every mode: a patch for each 5% the kitchen (Hygiene "boh") is under clean, at most 18, on the floor you walk on
  between the counters, in the same places all day (seeded by the day), all in one draw call. Cleaned another way (the
  cleaning sheet, the staff) the patches go. In a headset you take the mop out of its bucket by its handle (a grip
  anywhere from its socket to its grip): a clean's worth of detergent goes in the water (with under half of it, it is
  water only and the kitchen never comes up past 70%). Its head goes on the floor out along where your hand points, as
  far as the handle reaches below your fist (1.05 m from the head to your hand); lift your hand and it hangs. Pushed
  over a patch the dirt fades under it, two passes with the detergent, four with water, and you feel it come up. Let
  go and it is back in its bucket, and the kitchen is as clean as the share of the dirt you got up (as the cleaning
  sheet counts it, with its caps for no spray and for the cloths you have); between services the minutes go on the
  clock. On a screen the cleaning is still the sheet.
- **Still flat** (next to bring into 3D): the hands-on minigames open as 2D sheets over the world: prep (knife,
  grater, picking, pouring, stirring), cleaning (on a screen), unpacking deliveries onto shelves, traps on the floor
  plan, folding boxes, and making dough. They work and are scored; each would be better done on the 3D prop it starts
  from (the knife through the mushroom on the prep board, crates unpacked onto the real shelves, traps placed on the
  real floor, the dough in the real mixer).
- The classic 2D layout is still there (on the phone's Today page, "Service in 3D: off") for testing; keep it working.
- Performance: the Compatibility renderer, four small SubViewports for the surfaces, unshaded quads. Keep inside the
  phone budget above (draw calls first), bake lighting where you can, and check frame time on a low-end Android phone
  with Show performance on.

### 1. Dough forming (the centrepiece)

`scripts/pizza_base.gd` is the dough. It is an outline of 24 sectors around the centre. Each sector has a radius
(`r`) and a rim width (`rim`: the puffy edge that has not been pressed yet). The ball has a fixed weight, so
opening it wider makes it thinner (`thickness_mm()`). Each dough recipe in `data/doughs.json` sets the target
diameter (`size_cm`), rim (`crust_cm`) and method (`hand`, `roll`, `press`). `score()` judges size and rim.

Techniques are methods on `PizzaBase`, called from `scripts/bench.gd` (touch input):

| Method | Gesture now |
| --- | --- |
| `press(p)` | one finger: fingertip press, pushes gas to the rim |
| `stretch(p0, p1)` | two fingers spreading apart (each finger calls it) |
| `rotate(by)` | two fingers twisting |
| `slap(dir, strength)` | one finger flicked fast outward from the crust (the press waits a moment, `PRESS_WAIT`, to see it is not a slap); stretches most along the flick, turns it, keeps the crust |
| `lifted` | two fingers held still on it (`LIFT_HOLD`): up on your knuckles (`height()` lifts the 3D pizza) |
| `drape(turn)` | lifted, the line between your two fingers turning (measured once a frame): it turns, and stretches by its weight, most where it is thick |
| `toss(turns, airtime)` | lifted, a finger let go fast (`TOSS_SPEED`): the spin is how far your hands turned it over the last `SPIN_OVER` seconds (`Bench.spin()`). Under 0.6 turns a second it flops; over a limit set by how thin it is (`thickness_mm()` against the recipe's) it tears (`tears`, holes the shader cuts and `score()` marks down); else it grows evenly. `fly(dt)` brings it down |
| `roll(p, mv)` | rolling pin, one or two fingers |
| `pan(p, mv)` | pushing into a pan |
| `sheet(evenness)` | the dough sheeter button |

A controller's hands move more slowly than fingers, so their speed counts `Bench.PAD_K` times (`Bench.pad_hand`, set by
`FPWorld`). In a headset `FPWorld._xr_dough` holds the lifted dough in your real hands: turning them is `Bench.twist`,
raising them fast tosses it, lowering it to the marble sets it down. Tests fix the gesture clock with `Bench.test_dt`
(and `FPWorld.pad_dt`).

To add a technique (docking with a roller, edge pinching, the stretch over the backs of the hands), add a method that
edits `r`, `rim`, `rot` and `thk`, and a gesture in `bench.gd` that calls it.

Thickness across the middle is `thk`: NR rings out from the centre in each of the NS sectors, 1 = the average (the
average itself is `thickness_mm()`). `press` thins where the fingertip works, by how far it moved (`_thin`), and some
of the dough goes outward; under `THROUGH` it tears (one hole per spot). `stretch` thins along the line of the pull,
most in the middle. `drape`, a good `toss`, `slap`, `roll`, `pan` and `sheet` even it out (`_even_out`); a flop
roughens it. A toss tears at the thinnest place. `evenness()` (every part counts the same) goes into `score()` (15%),
`middle_vs_out()` picks the review's note ("Thin in the middle, thick round the edge", "Thick in the middle", "Thick and
thin patches", or "An even base"). `Pizza3D` raises or sinks the middle by it and passes it in the vertex colour's
alpha so the shader draws thin dough darker (it browns quicker) and thick dough paler; `PizzaDraw` draws thin and thick
patches.

The crust each pizza needs is `crust` (data/doughs.json `crust_cm`); `crust_at(i)` says how each part of the edge is
doing ("ok" within 30%, "thin", "flat" under 30%, "thick"), the bench draws it round the edge (`Bench._crust_guide`,
with a dotted line where the crust starts), and `score()` marks it. `press` flattens the crust 40% of the way at a time
(a slip costs a little). `edge(p, mv)`, a finger run along the edge (`Bench._edge_stroke`: in the crust band, moving
round not in or out), works the dough up into the crust. Marco's day-one guide is hands-on: press to the line, mend
the crust where it is amber or red, stretch to the ring, check it, each step ticking on when the base is right, with a
live line of what is still to fix (`Tutor._crust_line`, `_check_line`). The first base of each style brings his tip
on how it should come out (`Service._style_tip`, `Tutor.tip`).

Flour is `PizzaBase.flour`: the ball starts at 0.6, pressing, stretching, the slap and the knuckles use it up, and
`dust()` (the tub of flour by the bench, `Service.dust`) adds `DUST`. Under `STICKY` it sticks to the marble: pressing
and stretching thin it 1.7 times as fast and the slap barely moves it (the bench says so once a dusting). Over `BURNS`
at the oven the extra burns on the floor: a taste penalty and "Burnt flour underneath: bitter". The shader's `flour`
dusts raw dough with pale, matte specks. Still to come: the dough's look under the fingers as it is worked.

**The dough's temperature off the mixer** (`Stock.mix_temp`, `water_for`, `mix_speed`, `friction`, `tap_c`, `DDT`,
`FRICTION`, `TAP_C`; the water row in `DoughGame`). Yeast works by its temperature, so a baker aims a dough that proves
overnight in the fridge at about 23 °C coming off the mixer (the desired dough temperature) and gets it there with the
water: the flour is at the kitchen's temperature, the kneading warms it (the sum's friction: hands 4 °C, a planetary
mixer 14, a spiral 12; by hand while the mixer is broken), and the dough comes out at a third of room + flour + water +
friction. The cold tap is 11 °C in spring, 17 in summer, 13 in autumn, 7 in winter. Before the water goes in you pick
it: iced (2 °C), the cold tap, tepid (25) or hand-warm (35), or, with a probe thermometer, mixed to exactly what the
sum asks for; the card says what it will come off at. Over 27 °C it races before the fridge cools it, as heavy yeast
does (ready tomorrow and over a day early); over 30 it is slack and sticky to ball as well (up to 12 off its quality);
under 19 it is slow (two nights). Too much yeast and too cold water cancel out. So a heatwave with a spiral mixer wants
iced water and a winter morning kneading by hand wants it hand-warm. The lot keeps the temperature it came off at
(`mt`). Cooks making the dough for you get it right.

**The kitchen warms through service** (`Stock.kitchen_at`, `oven_warms`, `warm_to`; `kitchen_heat` in upgrades.json's
ovens). The kitchen's morning temperature is the season's and the weather's (`kitchen_c`). A working oven heats it: from
opening it climbs toward that plus the oven's share (a wood oven or a rotating hearth about 6 °C, a gas deck 4, an
electric deck 3), 63% of the way in 45 minutes, and after close it falls back over an hour. The dough out on the side
and the food in pans on an unchilled counter warm toward the kitchen as it is (Newton's law, stepped through the
changing room), so by a wood oven on a summer evening a tray tempers sooner and over-proves sooner.

**Dough in a warm fridge** (`Stock.fridge_dough_c`, `fridge_proof`, `fridge_dough_day`; a dough lot's `fx` and `fc`).
The dough's days are counted at about 3 °C. A fridge reading over 5 °C (its vents shut, packed too full, a clogged
coil, a split seal, the compressor gone) warms the dough in it by as much, and the yeast works about twice as fast for
every 10 °C: each night it gains the days' worth it has proved beyond its age (`fx`), and once that passes a whole day
the lot is a day further on, ready sooner, over-proved and binned sooner; it keeps that when the fridge is mended. The
morning's notes say how many balls went a day further on. A tray taken out of a warm fridge starts at its temperature
(`fc`) and comes up to working heat sooner.

**Tempering the dough** (`Stock`: a dough lot's `out`; `PizzaBase.temp`, `over`, `give()`). Dough is cold-proved in
the fridge, and a ball straight out of it (3 °C) is tight: it springs back. A tray comes out onto the side to temper a
couple of hours before its balls are opened. A ball warms toward the kitchen's temperature by Newton's cooling
(`Stock.dough_temp`: 63% of the way in 90 minutes for a 250 g ball, longer for a bigger one by its surface against its
weight; the kitchen is 21 °C in spring and autumn, 24 in summer, 18 in winter, warmer on a sunny day or in a heatwave,
cooler in a cold snap or snow) and is ready to open at 15 °C (`temper_minutes`: about an hour and a half in spring).
Out of the fridge it keeps proving, the yeast twice as quick for every 10 °C at the dough's own temperature
(`dough_over`): after about five hours at 21 °C it is over-proving, slack and weak. Out of the fridge it takes no
fridge room. `take_dough` takes from a tray on the side first (the one out longest). On the bench `give()` scales
every stretch, press, slap, drape, toss, the pin and the pan: a third at fridge-cold, all of it from 15 °C, more when
over-proved; over-proved dough also tears sooner (`through()`, and a lower spin limit for a toss). A ball on its last
day in the fridge (`ripe`) gives 15% more than a young one and is a little weaker: the longer cold prove relaxes it. A fridge-cold ball
bakes up dense and pale and an over-proved one flat (the ball's quality drops). The first time in a service you open
one cold, cool or over-proved, a message says so. On your own you take the first three hours' dough out about two
hours before opening (the opening checklist; the trays by the counter in 3D, the Jobs page) and a tray more through
service (the trays, or the card's button: what the next two and a half hours need); the open box on the bench holds
the balls out on the side. A pizzaiolo, a head chef or a prep cook on your staff keeps trays coming out, and so does
the boss's crew. At close what is left goes back in the fridge, a little the worse for it (the closing checklist; a
kitchen porter or the crew does it); left out overnight it is binned.

**Sticking to the peel** (`Pizza.wet`, `soak()`, `stick()`, `drag()`; `Service._soak`, `_launch`). Once the sauce is
on, it soaks into the raw base underneath (`wet`, counted in real seconds: quicker on the faster paces). A pizza
dressed and launched straight away slides off the peel; one left sitting, on the bench or on the shelf by the oven,
goes wet underneath and sticks. The flour under it buys time (`SOAK`: about a minute with none, three to four minutes
well dusted), and the wet takes the flour up as it sits. The first time one starts to stick you are told, with how to
save it: flour thrown under the lifted edge (the bench flour, on a sauced pizza of any dough) slides it again. Launched
stuck you have to jerk the peel back to get it off: the edge nearest you holds on, so the base drags out long that way
and narrows across, the toppings slide back toward you, and stuck fast it tears where it held (`stuck`, and the
review: "Stuck to the peel going in"). Not on a training day (Marco talks you through it), and not when somebody else
launches it (Marco on the first days, a fornaio).

**A slow bake dries it out** (`Pizza.oven_min`, `dried()`; `slow` in doughs.json). Water leaves a pizza the whole
time it bakes, but it colours only as fast as the heat lets it, so the same colour got slowly costs it more of its
water. Each pizza counts its minutes in the oven; past its style's `slow` (a Neapolitan 3.2 minutes, wholemeal 3.5, New
York 4.5, gluten-free 5, Roman thin and deep pan 6) it comes out dry, fully at twice that: a hard, crackery crust and
oily cheese ("Dried out: 5 minutes in a cool oven", up to 14 off its taste). A deck oven up to heat bakes a Neapolitan
in under three minutes and a hot wood oven in under two; one switched on too late, or a wood fire let die or fed damp
logs, takes it past.

**The underside** (`Pizza.floor`, `UNDER_PALE`, `UNDER_DARK`, `UNDER_BURNT`). The base bakes from the floor under it
and the top from the dome and the flames; in a balanced oven they are done together. A floor far hotter than the dome
(the fire raked over it, a deck soaking up heat while the dome has dropped) chars the base before the top is done: the
review says "Burnt underneath" and it is bitter (up to 20 off its taste; "Dark underneath" a little over). Lifting the
pizza off the floor on the peel, or doming it, lets the top catch up. A floor too cool for the dome (a fire lit late,
the deck not yet soaked through) leaves it "Pale and soft underneath" (up to 10 off).

**The heated pass** (`Service.on_pass`, `pass_secs`, `_held`, `_pass_step`). A pizza sent out stands on the pass until
it is run to the table or collected; in 3D the first one waiting sits on the shelf under the strip warmer, steaming. The
hot shelf and the infrared lamp keep it hot, but they dry it: after three minutes (`DRY_S`, in real seconds) the cheese
skins over and the rim goes leathery, two points of taste a minute (and half that of look) up to twenty, and the bell
goes again once so somebody runs it; it has stopped steaming by then. A boxed takeaway keeps its heat but steams itself
soft after four minutes (`SOFT_S`, a point and a half a minute up to fifteen). What it is when it is handed over is what
they eat, and the review says so ("Dried out under the lamp", "Gone soft in the box").

**Deliveries cool on the road** (`Service.arrive_temp`, `T_OUT`, `BAG_TAU`, `BOX_TAU`, `TRIP`; `Weather.air`, `road`).
A pizza leaves the oven at about 85 °C and cools toward the air outside by Newton's law. Each delivery is 6-24 minutes
from the pass to the door (longer in snow and storms: `Weather.road`). In a closed insulated bag it holds its heat
(a time constant of some 70 minutes: still over 55 °C after the longest drive on an ordinary day); a box alone on the
seat loses it in about 22 minutes' time constant, quicker in the cold. The air is the season's, warmer or colder with
the weather (`Weather.air`: about 13 °C in spring, 21 in summer, -1 on a snowy winter day). Under 55 °C the customer
calls it lukewarm and it tastes a little off; under 45 cold, a point of taste a degree up to 18 ("Arrived lukewarm (49
°C)", "Arrived cold (29 °C)"). Your drivers take a hot bag when there are enough for them (KitBox: one per driver);
the app's riders bring their own. Drinks and cold food do not mind the ride.

**Draining the fresh mozzarella** (`Stock.weeps`, `wet_left`, `wetness`, `DRAIN_TAU`; `Pizza.whey`, `floor_k()`). Fior
di latte and buffalo (the cheese's grades 3 to 5) are high-moisture: torn and put straight on a pizza they weep whey
into it as it bakes. Torn and left in the fridge in their tub they drain: a third of the free whey is left after three
hours, none overnight (`DRAIN_TAU` 150 minutes); buffalo weeps more. A grated blend or a low-moisture block (grades 1
and 2) never weeps. A tub records when it was torn (`at`) and the pan it fills carries that; in service the stock sees
the service's own clock (`Stock.live_min`). A pizza takes about an eighth of the cheese's weight in whey times how wet
it still is: past four grams (`Pizza.SOUPY`) the middle goes soupy (the review says so, a point and a half of taste a
gram up to fifteen), the underside bakes slower (`floor_k`: the water boils off first) and in 3D the middle stays
pale. Torn, you are told to give it a few hours: tear it first thing, or the night before.

**Toppings out of the fridge** (`Stock.out_mins`, `fill_to`, `out_need`, `pan_temp`, `rail_expire`, `OUT_LIMIT`,
`OUT_FILL`, `PAN_TAU`; `"ambient"` in `data/ingredients.json`). On a counter with no chilled rail (the folding table,
the stainless bench) the pans sit at the kitchen's temperature: cold food warms toward it with a time constant of 75
minutes (`pan_temp`, above 8 °C within the first hour). The food-safety rule is the one real kitchens keep: cold food
may be out of the fridge four hours, all told, and then what is left is binned. A pan's clock is its oldest food's: a
pan topped up before it ran out keeps the old food's time, so you let it run down and fill it fresh (a prep cook does,
and bins the last spoonfuls of a pan out two hours or more rather than top them up: `Stock.dregs`, "old pan").
The time adds up: a pan that goes back in a tub at close takes its minutes out with it (`been`), and filled from that
tub the next day it starts with them gone; one that has had its four hours is binned at close. So such a pan is filled
with what about three hours' trade will take (`out_need`: the day's covers, the menu's share of it, never less than
four pizzas' worth), not to the top. Pans filled in the morning wait in the cool box till opening, when their clock
starts. Hard cheese, dry-cured pepperoni and salami, anchovies, olives, capers, pickles, raw sliced veg and herbs keep
at room temperature (`"ambient": true`) and fill the pan. The Prep tab shows each timed pan's time out and its
temperature; at four hours it is binned in service ("…had four hours out of the fridge: binned"), in the waste log as
"four hours out". A refrigerated prep counter keeps everything at about 4 °C: full pans, no clock.

**The oven floor** (`Oven.dust`, `soot`, `land`, `brush`, `_char`, `_ash_puff`; `Pizza.deck_black`). Flour falls off
every pizza as it is slid in: a couple of grams (`SPILL`, more off a well-floured base) in a ring round where it lands,
thicker on the side the peel came out, none under it. On the deck it chars: black in about half a minute at 430 °C,
minutes on a deck oven at its setting, not at all on a cold one; every log thrown on puffs a little ash over the floor
round the fire. A pizza laid down picks up three quarters of the black under it (`PICK`): a few specks nobody minds
(`Pizza.BLACK_OK`), but a spot used again and again without brushing gets blacker each time, and past that the bottom
is bitter (up to twelve points of taste and eight of look) and the review says to brush the floor between pizzas. The
first time a pizza goes down on black you are told. Drag over the bare deck (not a pizza) and the oven brush sweeps it:
brass bristles 20 cm across (`BRUSH_R`), most of what it passes over in one stroke, never from under a pizza; in 3D the
brush is in your hand on the deck, in a headset it leans by the oven with the peels and you sweep with its head down
on the deck. The specks are drawn on the deck (`OvenView._dirt`, pale flour and black). Without a brush you are told;
an oven tender (or Marco) keeps the floor brushed, and the crew brush before they launch (without a brush in the
kitchen their pizzas come out black underneath). Every oven needs one; the van starts with one.

### 2. The pizza and the bake

In the 3D kitchen the pizza on the bench and the board is `Pizza3D` (see section 0); in the oven and the classic
2D layout, `scripts/pizza_draw.gd` draws a `Pizza` in layers: base, sauce (`sauce_amt`, a grid of how thick it was spread),
cheese (`cheese_amt`), toppings (`tops`, each with position and angle), browning, cuts. Browning comes from
`Pizza.bake`: 12 values round the edge, 1.0 = done, 1.4 = burnt, plus `floor` for the underside.
The wood oven makes the side facing the fire brown first, so those 12 values differ. Show it: leopard spotting,
blistered rim, melted and browned cheese, charring on the side that faced the flame. Keep the layer order.

### 2a. The pace (owner, December 2026)

The owner wants the cooking real, with time to work several pizzas at once, and a day that is busy enough solo after
the tutorial without being overbearing. Service is an eight-hour shift up to closing time; the clock runs fast.
`Day.PACES` (`scripts/day.gd`) has three, chosen in Settings (`Pace:`):
- **Real** (the main one): the oven, the fire, the staff's hands and how long people wait run in real time, except
  that electric decks bake twice as quick (the van's in about 80 s, a wood-fired pizza 60-90 s, gas about 2 minutes);
  the clock runs 16 times as fast in the van (the shift lasts 30 minutes) down to 12 in the big rooms (40 minutes).
- **Fast**: everything twice as quick (15 to 20 minutes).
- **Full shift**, a secret (five quick taps on Pace): the clock 1:1 as well and electric decks at their true speed,
  eight real hours, with as many people a minute as Real (so many more over the day; `Day.covers_mult`).

With electric decks at twice their speed the wood oven is no quicker than the van's deck: its edge is capacity,
the fire and the leopard spots.

The kitchen's times in the code and data (bake seconds in `upgrades.json`, the fire in `oven.gd`, staff and patience
in `service.gd`) are written at the quick **test** pace the bots play (the venue's whole day in five minutes);
`Day.slow()` stretches them (7.5 times for Real) and `Day.oven_slow(kind)` an oven's (3.75 for an electric deck at
Real). The oven takes it as `Oven.tempo`, the service as `ServiceScreen.k`; the clock is `Day.clock_x()`. The bots
set `Day.pace_override = "test"`; `test_pace` plays the real ones.

### 3. The oven

`scripts/oven_view.gd` shows the deck and handles dragging pizzas in, spinning them by the edge and dragging them out.
`scripts/oven.gd` has the heat model (types and numbers are in `data/upgrades.json` under `ovens`).
Wanted (2D layout): an oven front for each type, the fire (feeding a log could be dragging a log in), a peel to load
and turn pizzas, heat shimmer, and a clear "done" moment. In 3D these exist (section 0): the hollow ovens, the peels,
burning logs, the heat haze.

### 4. Front of house

`scripts/front_scene.gd` draws the customers, queue, tables and markers. The simulation in `service.gd` already moves
every customer (`parties[].pos` and `.target`), seats them, and tracks waiting, eating and paying. Wanted: a scene per
venue (van on a street, kiosk in a market, then dining rooms), walking, sitting and eating animations, speech
bubbles, the hatch, and the pizza being handed over. Layout rules for the backgrounds are in `ART_KEYS.md`.

### 4a. Story mode

`scripts/story.gd` runs the career: pizzaiolo at Bella Napoli (fictional), senior pizzaiolo, then your own van.
The boss is Marco and the crew are Luca, Sofia, Tom, Aisha and Kofi (all fictional). Right now they speak through
text in dialogs and on the Today page. They need faces, a few lines of personality, and small scenes for the
moments that matter: the first morning, each shift review, the promotion, and handing in your notice.

**The first week** (`Story.PLAN`). Day 1 the player only stretches the bases and Marco does the rest; day 2 they
stretch and top; day 3 Marco stretches and they top and work the oven; from day 4 they make whole pizzas beside him,
busier every day. As senior the first two shifts are quieter and day 10 is a normal service. Marco's parts happen in
`ServiceScreen` (`helps`, `_marco_stretches`, `_marco_tops`, `_marco_finishes`): next, Marco could be seen
doing them (taking the base from the bench, topping it at his station, cutting at the pass).

**Guides and the training day** (`scripts/tutor.gd`). Marco guides the first shift (a real one) and briefs days 2 to
4; before the first senior shift he gives a training day on the back of house. Right now he is a text box at the bottom of the screen with his name, a
"Skip training" button, and a yellow cone and ring (`FPWorld.set_highlight`) floating over the thing to touch. A HUD
button can be lit with a yellow border instead. Ideas, keeping the same steps and checks:
- Marco as a person standing in the kitchen who points, or his hands demonstrating (pressing the dough, the ladle
  spiral), with his lines voiced or as speech bubbles.
- A nicer marker: a glow on the object itself, or a hand icon tapping it.
- A small celebration when a step is done (the step already plays the `up` sound).
Each step's text is in `_day1()` and `_senior()` (and `Story.briefing()`); its check is a plain function on the game state, so the
wording and the look can change freely without touching the checks.

### 4b. The counter and the hands-on jobs

The bench is the marble top of the pizza counter, with the rail of gastro pans above it (`scripts/rail_view.gd`).
Prep (`prep_task.gd`: knife, grater, picking, pouring, stirring), cleaning (`clean_task.gd`) and unpacking deliveries
(`shelf_task.gd`) are hands-on minigames with placeholder drawing. They need real art and animation: the knife
through a mushroom, cheese shredding off the grater, a tub filling, a day-dot sticker going on the lid.

### 5. The back of house between services

The morning and evening are a list of jobs on the clock (`scripts/jobs_page.gd`, rules in `scripts/day.gd`):
deliveries at the back door, the prep list, cleaning, traps, rotating the stores, and the vents on the Stores page.
They work as buttons now. They would be far more immersive as scenes: a walk-in fridge and dry store you can see
filling up (with frost when the vents are too open and condensation when too closed), crates to unpack onto shelves
(new stock behind old), a prep bench with knife work for slicing and grating, mops and spray, traps to set by hand.
The data each scene needs is already there: lots per shelf with dates and the in-front flag, fill level, temperature
and humidity, cleanliness per area, pest level, traps down and sprung.

**Looking after the kit** (`scripts/upkeep.gd`). A fridge with a compressor (not the van's ice cool box) has its
condenser coil on top behind the louvred grille, and flour dust clogs it in about a month: clean it (the grille in 3D,
the Jobs page's kit card, the opening checklist when it is due; a quarter of an hour). Past the month the fridge runs
1.5 °C warmer for every month more, and any night it may stop (one in a hundred at first, one in twenty a month later):
the condenser fan motor, the thermostat, or after two months the compressor. You see it on the fridge: the dust
grows on the grille, and the controller's display reads the cabinet (it blinks HI over 8 °C). A mixer (not the bowl) wants the
engineer's service every three months; overdue, on a night after it has kneaded a batch it may give out (the shear pin
or a gear of a planetary, the belt or bearings of a spiral). Kept up, neither breaks. Broken, the fridge warms toward
the kitchen (its food loses days of life overnight, and the log reads out of range) and the mixer leaves you kneading by
hand, a kilo at a time (its red fault lamp blinks). The engineer comes three hours after you call him (first thing the next morning if that is past
seven in the evening), for the call-out ($45) and the part (a share of what the machine cost), and cleans the coil or
services the mixer while he is there. A new fridge or mixer starts clean. While you work for the boss, the kit is the
boss's.

**The kit wearing out** (`Upkeep`: the oven, the dishwasher, the door seals; `Oven.fault`). A deck oven wants the
engineer once a year (the game's year, four seasons): an electric deck has its elements tested and its thermostat
checked against his probe; a gas deck has its gas safety check (the burners and jets cleaned, the pilot and its
thermocouple, the flue). Book it from the Jobs page's kit card. A wood oven has nothing to service (its ash is the
morning's job). Overdue, any night something may go (one night in a hundred at first, about one in eight long overdue),
and it shows the way a real oven shows it. On an electric deck a top element burns out: the elements under the ceiling
stay dark and the tops bake at under half the speed. Or a bottom element: the stone is heated from above only, so it
stops at about 240 °C, the bases bake pale and slow, and the amber heat lamp never goes out. Long overdue, the
contactor's contacts weld shut: the elements never switch off, the needle climbs 90 °C past the setting and everything
bakes fast. On a gas deck the pilot's thermocouple wears: lit, the pilot holds 20 to 40 minutes, then the safety valve
shuts the gas, the flames go out (the burner along the back and the flame window under the landing go dark) and the
deck cools. You light it again with the knob under the landing (held in, the igniter clicked, a count of thirty; on the
flat screen the oven's card has the button too). Or its jets choke with flour: lazy yellow flames, a slow oven 45 °C
short of its setting. A rotating hearth's jets choke too, and long overdue its drive motor goes: the hearth stands still
and you turn the pizzas. The engineer mends it for the call-out and the part ($25 for a thermocouple, $70 for an element)
and services the oven while he is there. A dishwasher (from the undercounter one up) has its filters and wash arms
pulled out and rinsed every night (five minutes, on the closing checklist). Three nights without, and the scraps get
through toward the pump: any night after, the drain pump may jam or the arms' jets block. Then you wash up in the
sink, the tables turn as slowly as with the three-compartment sink, and the night's clean-down takes longer, until the
engineer has been. The door seals of the fridge and the freezer want a wipe every week (ten minutes, on the closing
checklist when it is due). Grime and flour dry in their folds and harden, and a fortnight on one may split. A split
fridge seal lets warm air in (it runs 2.5 °C warmer). A split freezer seal lets the damp in: it runs 2 °C warmer, and a
chest freezer's ice builds three times as fast. The engineer fits a new seal; a new fridge or freezer comes with one.

**Frozen food and the freezer** (`Stock.defrost`, `Day.thaw_list`, `Upkeep.frost`, `scripts/freezer_card.gd`). Frozen
sausage, chicken, meatballs, prawns and the seafood mix (an ingredient with `thaw` in `data/ingredients.json`; not the
ice cream, which is served frozen) cannot be prepped frozen solid. The day before, their bags come out of the freezer
onto a labelled tray in the fridge (a couple of minutes) and thaw overnight: prawns and seafood in 6 hours, meat in 8,
whatever the amount (the bags lie flat). Once thawed they keep a day (meat two) and never go back in the freezer; not
used in time, they are binned ("thawed, not used in time" in the waste log). Out of the freezer they take room in the
fridge. Forgot? A bag under cold running water in the prep sink thaws in 20 to 50 minutes a kilo, but must be used
that day. `Day.thaw_list(day)` works out what a day's prep list needs, in whole bags. It is on the closing checklist
("Take tomorrow's frozen food out to thaw"); a kitchen porter does it at close, and in the boss's kitchen his crew
does. The prep list, the counter and the Prep tab say when something is still frozen (with the cold-water button) or
thawing (and when it is ready). A chest freezer (not the frost-free upright, nor the walk-ins) grows ice on its walls,
about 6 mm in six weeks (faster in the damp of summer): each millimetre takes 2 litres of room, and past 6 mm the ice
holds the lid off its seal, so it runs warm (out of range in the log over -15 °C, its display blinking HI) and the
frozen food loses its life overnight. Defrosting it is the evening's job (half an hour and a minute for every 10 litres
of food to box up), on the closing checklist when it is due. In the kitchen you lift the freezer's lid for all of this
(its controller on the front logs the temperature); the ice bulges out of the lid's seal, and a bag thawing in the
sink lies under the running tap.

### 5a. KitBox, the equipment website

`scripts/shop_page.gd` is a catering-supplies website inside the game: header with the basket and checkout, a category
bar, product cards, "What you need" and "Your orders". It should feel like browsing a real supplier's site on a phone:
product photos (`kit.<id>`), a logo, a basket badge, a delivery banner. The utensils also deserve to be seen in use:
the peel sliding under a pizza, the wheel or rocker slicing, the ladle pooling and spreading sauce, the colour-coded
boards at the prep station, day-dots on the tubs. What each item does in the rules is in `scripts/equip.gd`.

### 5b. Traps, boxes, extras and the delivery app

- Pest control is laid out on a floor plan of each premises (`scripts/trap_task.gd`, `data/floorplans.json`). It needs
  real plans (`plan.<n>`), traps and droppings. Keep the doors, drains, pipe holes and air bricks where the data puts them.
- Folding a pizza box (`scripts/fold_task.gd`) is four drags; it wants a box blank that folds up in four stages.
- Sides, desserts and drinks (`data/extras.json`) appear on tickets and the Menu page. Garlic bread and the chocolate
  pizzetta use the pizza drawing; salad, tiramisu, ice cream and drinks would benefit from small plated/served images.
- The delivery app is a fictional brand (Hungrr, teal). Its tablet is a pulsing button in the service top bar and its
  riders wait out front. A proper tablet pop-up with a ping, and a rider on a scooter, would sell it.

### 6. Screens and UI

The game opens on the title screen (`scripts/title_screen.gd`): the owner's painting of the van
(`assets/ui/title.jpg`) with smoke, sparks, twinkling fairy lights, a flickering oven, a shine across the sign and a
slow drift, and a chalkboard menu (Continue, New game: story or free play, Settings, Quit on a computer). Wanted:
music and a little sound (the fire crackling, chalk on the board), and a few more paintings to rotate (morning,
rain, the restaurant) at the same framing.

All colours, buttons, panels and labels come from `scripts/kit.gd`. Turning that into a Godot `Theme` restyles
every screen at once. The supplier catalogue, stores and recipe cards are data-heavy; keep them readable on a phone.

### 7. Sound and feel

Every action has a sound, and the kitchen has a background: the extractor's hum, a crackling wood fire (louder at
the oven) and the dining room's murmur (louder when you face the customers). They are generated by
`tools/sfx/make_sfx.py` (the list is in `tools/sfx/README.md`) in a toy-kitchen style: soft, warm, short. A hand-made
`.wav` with the same name replaces a generated one. There is music too, generated the same way (`make_music.py`: a
waltz on mandolin and guitar), on the title screen and quietly between services; in service the room is the
soundtrack. On a phone the game vibrates: a tick as you press the dough, a buzz when a pizza starts to burn. Sound,
music and vibration each have a switch in Settings. A composer's real score would be the natural upgrade: drop a
`music.ogg` over the generated one.

### 8. Operation Pizza (the post-game) and Delphinos Intergalactic

The owner (December 2026): "Operation Pizza, the galaxy has heard of your pizza and they are hungry. Given new
ingredients by each planet's race that visits and opens a new tab to buy the ones you've been given. After a while,
the earth is swarmed with ships and you need to set up a new shop so earth isn't so crowded. Delphinos Intergalactic.
I want there to be an artificial gravity lever in the kitchen, this kitchen is larger as we need alien cookware, but
I imagine the gravity going as you're making pizzas and you have to flip the lever quickly otherwise the physics will
fuck it all up when it comes back down. Multiplayer and solo is needed and we will use the difficulty scale that
Overcooked uses."

**The visits** (`scripts/galaxy.gd`, `data/galaxy.json`). A week after the Flagship Trattoria opens, the Evening Post
reports lights over the trattoria. Every five days a ship comes down and one race's envoy eats with you. The night
before, their crate of ingredients goes into the kitchen (grade 3, free), so you can make the pizza they came for. On
the day, the envoy and an aide come in with the customers (`Galaxy.envoy_party`, like the critic) and order it. Served,
they thank you and their trading post opens: a supplier with `race`, a tab of its own on the suppliers page, selling
only what they gave you. Not served, they try again two days later. The five races, all ours:
- the Glorbak of Moss-Prime (slow, polite, ancient): bog truffle, lumen moss; the Swamp Royale
- the Krett of Cinder (volcanic, hot-tempered): magma pepper, ember salt; the Eruption
- the Vessari of the ice moon Hyrr: rimecheese (melts only in a properly hot oven), glacier kelp; the Frostbite
- the Pollin of the gas giant Aerion: floatfruit (foam-light, the first thing to fly off when gravity goes), nectar;
  the Skyline
- the Mek of the Foundry Ring (machines who measure everything): ion olives, chrome pepper; the Circuit

The alien ingredients are ordinary catalogue items with `cat: "alien"` and a `race`; `tools/galaxy_data.py` writes
them, the five pizzas and the five trading posts into the data files (run it again after changing them).

**The swarm.** When all five races have been, Earth's sky is full of ships and the Planetary Council asks you to take
the trade off-world: Delphinos Intergalactic, a kitchen on an orbital station. It is bigger than the flagship's (room
for two to four cooks and the alien cookware), and its shifts are levels (below). The earthly restaurants carry on.

**The gravity lever** (`scripts/gravity.gd`). The station's gravity generator fails now and then in service. It runs
down in a second and the kitchen floats. Pull the lever on the wall and it comes back over three seconds on a smooth
ramp, so what floated comes down gently where it drifted to. Leave it, and after about ten seconds the backup
generator catches it hard: back in a tenth of a second, overshooting to one and a half g, and everything in the air
lands at over a metre a second. The physics is the real thing:
- Weightless, nothing is pushed off its surface; the station's fans move it (a draft of about a tenth of a metre a
  second toward the hood: no gravity, so no hot air rising). Drag brings each loose thing up to the air's speed, light
  flat things in a second or two (a basil leaf), a dough base in about a minute.
- Friction needs weight, so dry things slide and lift. A piece sat in wet sauce is held by the sauce's surface tension,
  far more than any draft pulls on it: sauce first and your toppings ride out a failure on the base. A base near the
  bench's edge drifts past it and comes down on the floor.
- Coming down: the lever's ramp lands things at a third of a metre a second from 5 cm up, the slam at over a metre.
- Fire needs gravity: a flame draws its air by its hot gases rising. Weightless, the wood oven's fire goes round,
  blue and starved (15% of its heat), while the hot logs keep giving off gas that does not burn. When gravity comes
  back the air rushes in and that gas goes up at once: a flare that scorches whatever is in the oven. Pull the lever
  quickly and there is little gas to flare.
In service (built): an alarm sounds and a red bar across the top says "GRAVITY OFF: pull the lever"; the lever is on the
back wall above the chest freezer, behind you as you work (yellow and black hazard frame, a chrome handle with a red
knob, an amber beacon that flashes while the kitchen floats). Tap it (in a headset, reach out and touch it), or tap the
bar. Toppings and spoons cannot be put down weightless (they would float off). The pizza on the bench drifts in 3D as
the rules move it; when things settle, the toppings that blew off are gone and their grams with them, and a base that
went over the edge is in the bin and its order goes back to be started again. The wood oven's flame and the gas ovens'
burners read `Gravity.fire()`.
Next: sauce that will not leave the ladle weightless, flour lifting off the bench in a cloud, the mess to clean
after a slam, and grabbing the lever by its handle in VR (now a tap on it).

**Stars, like Overcooked** (`scripts/stars.gd`). Each Intergalactic level is a shift of fixed length with its own menu.
Every pizza served scores points (20, and 4 a topping, scaled by the customer's stars) plus its tip; every order lost
costs 10. The score against the level's targets earns one to three stars, and a fourth, much harder. The targets are for
one player and go up with more (x1.5 for two, x1.9 for three, x2.3 for four: more hands, but one oven door and one
lever). Stars open the next levels. A level's shift is a service in the kitchen (your own until the station is built)
with only the level's pizzas on the menu: orders come in over the comms (no queue at the door, no extras or changes, no
critics), a finished pizza goes up to the ship by itself when it reaches the pass, and an order left too long is lost.
The kitchen starts stocked, cleaned and lit, the shift's clock and score are across the top, and at the end a card shows
the stars. A level is a sandbox: nothing it uses or earns (cash, stock, days) touches the restaurant; only its stars are
kept. The Galaxy tab (in the hub and on the phone; in a headset, from a card in the diary) lists the levels. Assist
mode, a switch on the Galaxy page you can flip at any time: customers wait half as long again, the shift runs a quarter
longer, each pizza scores a quarter more, and a level you are stuck on can be skipped; the targets stay the same. (These
are Overcooked's rules as we understand them; its exact numbers are not published, so ours are first-pass and in
`data/galaxy.json`.)

**Solo and co-op.** Solo you run the whole kitchen as now. Co-op is two to four cooks on one shift, each in their
own headset (or on their own phone), on the same Wi-Fi: one hosts, the others join (Godot's high-level multiplayer
over ENet, the host found on the local network by a beacon, no server to pay for). The Galaxy page's "Cook together"
card does it: Host a kitchen, or Join one it has heard on the Wi-Fi; a cook with no name goes by their place (Chef 1
is the host, then Chef 2, 3, 4). The host picks the shift and everyone's kitchen starts it, from the same random
numbers. It is a shared brigade: each cook works their own bench and oven, run in their own headset, because dough in
your hands cannot wait for the network; what the kitchen shares goes through the host. That is the order rail (take
an order and it is yours on everyone's rail, with your name on it; if two take one at once the host's first wins and
the other pizza is a spare), the clock, the score, the gravity (it fails on the host and fails for everyone) and the
lever (anyone's pull brings it back for all). A cook's finished pizza goes to the host's pass as plain data (how it
looks and tastes, what went on it) and scores there; only the host takes orders over the comms or loses one, and
only the host ends the shift. If the host's headset goes, the shift ends for the others with the score it had. The
code is `Coop` (the network: `act()` sends a cook's call to the host, which takes only the calls in `Coop.ACTS`) and
the co-op section of `ServiceScreen` (`net_snapshot`, `net_call`, `_net_apply`). Online play (over the internet,
needing a relay server) can come after, and so can seeing the other cooks' hands in the room.

Decisions taken without asking (the owner can change any of them): co-op on the same Wi-Fi first; up to four
players; Overcooked's stars with player scaling and Assist mode rather than an Easy/Normal/Hard switch; Operation
Pizza starts a week after the flagship opens.

## Test on a real phone

- Two-finger stretching has only been tested with simulated touch events. Check it on Android and iOS devices.
- Check that drawing a pizza (many small circles) stays smooth on a low-end phone, especially at the flagship with
  many pizzas in the oven. If it does not, bake layers to textures.
- Orientation is set to sensor landscape.
- Vibration needs the VIBRATE permission in the Android export; check the ticks feel light, not buzzy.

## Not built yet (fair game)

- A tutorial for free play (story mode has the training days; free play explains itself in text on each screen).
- A settings screen, save slots, cloud saves.
- Showing pizzas made by staff on the bench (they are simulated, not drawn).
- Delivery drivers on the road, and the van driving to the cash & carry.

## Balance

Prices are close to real UK/US catering prices, so food cost runs at roughly 12-25% of the menu price, as it does in
a real pizzeria. The money in the game is in waste, portion control, grade choices and staffing. All of it is first-pass
tuning in the JSON files and is safe to adjust.
