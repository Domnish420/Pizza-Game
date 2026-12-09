# Art keys

Every picture in the game is asked for by key through `Art.tex(key)` (`scripts/art.gd`).
Drop a PNG at `assets/<key with dots replaced by dashes>.png` and the game draws it instead of the
placeholder shape. No code changes. Example: key `bg.van` loads `assets/bg-van.png`.

Sizes are in game units: the front-of-house scene is 640 x 320, the bench and board are 320 x 320,
the oven is 400 x 320. Supply images at 3x those sizes or larger.

## The title screen (`scripts/title_screen.gd`)

`assets/ui/title.jpg` is the painting the game opens on: a 16:9 picture (any size; 1920 x 1080 or larger looks
sharpest), shown filling the screen with a little cropped off the edges as it drifts. The code animates on top of
it at fixed spots in the picture, in its own pixels (constants at the top of `title_screen.gd`, for the current
1024 x 572 picture): the chimney's opening `CHIMNEY` (smoke, sparks, glow), the oven's mouth `OVEN` (flicker), the
eight fairy-light bulbs `BULBS`, the sign's four corners `SIGN` (the shine, and the tap target) and the pool of light
on the cobbles `POOL`. The chalkboard menu sits over the left third, so keep that part of a new picture quiet. A new
painting with the same framing only needs those coordinates moved.

## 3D models for the first-person world (`scripts/fp/fp_world.gd`)

Every key below has a first-pass model, generated in Blender by the scripts in `tools/models/` (see
`tools/models/README.md`). They are `assets/models/fp-<key with dots as dashes>.gltf` + `.bin`, sharing the textures in
`assets/models/tex/`. To replace one, drop `assets/models/fp-<key>.glb` next to it: a `.glb` is loaded before the
`.gltf`, so yours wins with no code change. Delete the generated `.gltf` and `.bin` once you are happy with yours.

Follow the art style in `DESIGN.md` (chunky, rounded, warm colours, painted-in shadows). Shading baked into
vertex colours (`COLOR_0`) is multiplied into the material colour by the game, so bake ambient occlusion there
rather than into textures.

Metres, Y up, the player stands at the origin facing -Z with eyes at 1.62 m. Room and fixture models are placed at
the origin, so model them in room coordinates; small props are placed at their own position, so model them around
their own origin (base at y = 0). If no model exists for a key, the game builds a placeholder shape instead.

| Key | What it is |
| --- | --- |
| `fp.room.van`, `fp.room.kitchen` | The van interior (serving hatch in the front wall at z = -1.12, x -0.8..0.8, y 1.05..1.85, back door in the left wall at z 0.35..1.15) and the restaurant kitchen (open above the counters to the dining room). Walls at x ±1.64 (the right one with the dome oven's opening in it, `oven_hole`) and z 1.3, floor at y 0, ceiling at 2.25. Includes the extraction hood over the oven |
| `fp.wall.patch`, `fp.wall.patch_van` | The right wall's patch (tiled in the kitchen, clad in the van), filling the dome oven's opening (`oven_hole`) when the oven is a deck oven |
| `fp.street` | Outside the van and kiosk: pavement level with the customers' feet at y -0.42, the road beyond, shops across it at z -15.9 |
| `fp.dining` | The dining room beyond the pass (shop and up): x -5.2..4.2, z -14.1..-1.12, 3 m high. Keep the floor clear: the game puts tables at x -3.3..2.3, z -2..-13 |
| `fp.counter` | The pizza counter: stainless base, marble top at y 0.92 (x -0.81..0.81, z -1.12..-0.32), the chilled rail of pans along the back (z -1.13..-0.87), the sneeze guard and the ticket rail at y 1.96 |
| `fp.counter.side` | The counter on the right (x 0.81..1.63, z -1.12..-0.28) with the wooden board (500 × 500, its middle at (1.065, 0.935, -0.72), `common.BOARD`) and the ladle rail on the wall at y 1.3, z -1.075, a hook for each ladle size at `common.LADLE_X` (spaced by their bowls, clear of the pass) |
| `fp.oven.electric`, `fp.oven.electric2`, `fp.oven.gas`, `fp.oven.wood`, `fp.oven.rotary` | The oven on the right, real size. **Deck ovens** (Termoforno: `electric` the compact, `electric2` the twin-deck, `gas`) stand on steel stands in front of the right wall, their backs at x 1.6, between the side counter (z -0.28) and the freezer (z 0.72), each built round its deck (`tools/models/common.py` DECKS, which the game's `FPWorld.DECKS` must match: `tests/test_deck_ovens.gd` checks): the compact's deck 680 x 385 mm, its top at y 0.95, its front edge (the mouth line) at x 1.08, across z -0.22..0.46, the chamber 170 mm tall; the twin-deck's working (upper) deck 680 x 705 at y 0.96 from x 0.79, the lower deck shut with its door closed; the gas deck's 920 x 705 at y 0.95 from x 0.79 across z -0.24..0.68, 200 mm tall, a burner along the back. The mouth is the chamber's full width and height, framed in stainless; the electrics' control column (dial, display, two knobs, lamp) is on the right (the working deck's display has the point `temp_display` on its face, where the game writes the deck's heat: the model's display is blank), the gas's knobs and flame window under the landing; a landing shelf (280 deep, its top 22 mm under the deck) in front of each mouth where waiting pizzas sit; the TERMOFORNO badge over the mouth. Every oven's dial thermometer (the electrics' on the working deck's column, the gas's over the mouth, the dome's on the half-dome) has its needle as a part of its own: the point `temp_needle` at its pivot, the needle (`temp_needle_mesh`) up its +Y, which the game turns about +X to the heat (0 °C at -135°, 500 °C at +135°). The electrics' top column has two dark lamp lenses with the points `lamp_power` and `lamp_heat` in front of them (the game lights them green and amber); their elements are a part of their own (`elements`, which the game makes glow while heating), and the gas deck's flames too (`flames`, shown while it is lit; the game turns them lazy yellow when its jets are choked). The gas deck's point `pilot` is at its pilot knob and igniter on the panel under the landing (the game's tap target for lighting it again). The game lays its deck map on the deck at 0.15/46 m a unit each way, so its pizzas are a real 30 cm. **Dome ovens** (wood, rotary) are real size and built into the right wall (`tools/models/common.py`: DXM, DYD, DR...): a round deck 1.2 m across at y 1.05, its centre at (1.97, 0.2), behind the mouth line at x 1.35; the mouth 520 mm wide, 190 mm to the springing and 270 mm to the crown of its shallow arch; the vault (crown 0.43 above the deck) is behind the wall, which has an opening its shape (`oven_hole`); in the room you see a mosaic half-dome over the opening, the entrance arch with its voussoirs and brass keystone, the brick base (x 1.31..1.62, z -0.28..0.68) with a log store in it (z -0.08..0.48, y 0.12..0.62) and the marble landing (x 0.99..1.39, top 1.04) on two corbels where waiting pizzas sit. The game maps its deck map's floor ellipse (`Oven.FLOOR_C`, `FLOOR_R`) onto the round deck (0.6/197.9 m a unit across, 0.6/121.3 m into the oven: `fp_world._oven_place`), so keep the two in step. Every oven is hollow; keep the chamber's lining inside out (single-sided, seen from within, a part named `chamber`). Nothing may stand in front of the mouth. The wood oven's lining is pale firebrick with soot painted into its vertex colours (clean over the fire and across the crown, black toward the mouth); its fire bed (ash, embers and charred logs) is against the left side at about (1.95, 1.05, -0.23), and the game burns its own logs on it. The ash raked to the side of the bed is a part of its own (`ash_heap_mesh` under the point `ash_heap` on the deck, a 0.2 m heap at scale 1 for 0.4 kg of ash), which the game scales with the ash in the oven and hides when it is raked out |
| `fp.prep` | The prep station on the left: counter (x -1.63..-1.01, z -1.1..0.2), sink, tubs, shelf; the prep tablet's screen is at (-1.6, 1.42, -0.42), 0.86 x 0.63, facing +X |
| `fp.crates` | A delivery stacked inside the back door, placed at (-1.2, 0, 0.72) |
| `fp.customer.0` .. `fp.customer.5` | The customers, soft clay-toy style (`docs/people-style-reference.jpg`), facing +Z: 0 a kid in a backwards cap, big glasses and a hoodie (about 1.4 m; the game never has the kid order at the front), 1 a granny in a floral cardigan and pink skirt, 2 a young woman with a high ponytail, gold hoops and a mint sweater, 3 a teen with purple hair, a beanie and a varsity jacket, 4 a tall businessman in a brown suit, 5 a big-bellied papa with a moustache, braces and checked trousers. Adults are about 1.85-2.05 m with their faces at about 1.6 m. Each is one skinned mesh (a few materials) on an armature named `rig` with the Universal Animation Library's 65 bones (Unreal-style names: `root`, `pelvis`, `spine_01`..`03`, `neck_01`, `Head`, `clavicle_l`, `upperarm_l`, `lowerarm_l`, `hand_l`, the fingers, `thigh_l`, `calf_l`, `foot_l`, `ball_l`, and the same `_r`), each bone's frame the library's own turned to lie along this body's limb (`tools/models/ual_rest.json`), plus a `mouth` bone (an empty under `Head` in front of the mouth, where a bite goes). A model from elsewhere works if it keeps those bone names and frames; the game plays the shared moves (`fp.people.anims`) on it and places a seated figure by its hips |
| `fp.people.anims` | The people's moves (no mesh to see): the library's skeleton with the moves the game plays, by name: Idle, Idle_Talking, Idle_FoldArms, Idle_No, Idle_TalkingPhone, Yes, Walk, Walk_Carry, Interact, PickUp_Table, Consume, Sitting_Enter, Sitting_Idle, Sitting_Talking, Sitting_Eat (seated, taking bites with the left hand), Sitting_Exit. Built from Quaternius' packs in `assets/source/quaternius` (CC0) |
| `fp.staff.marco`, `fp.staff.luca` | The crew at Bella Napoli, built like the customers (the same skeleton and moves): Marco the boss, a big-bellied chef in a white double-breasted jacket, red neckerchief and cuffs, a tall toque, a big moustache, checked trousers and a rolling pin in his right hand; Luca the junior, curly ginger hair under a folded paper hat, a striped tee and a flour-dusted apron, rolled jeans. The game stands Marco out past the pass at (2.15, 0, -1.95) while you are his pizzaiolo, and Luca at the end of the prep counter at (-1.02, 0, 0.38) once you are senior; they face you and their heads follow you (Marco stands by and talks while he teaches; Luca reaches for things and picks them up) |
| `fp.oven_door.electric`, `fp.oven_door.electric2`, `fp.oven_door.gas`, `fp.oven_door.iron` | The doors that shut the oven's mouth between services, placed like the ovens (scene coordinates, facing -X): a deck oven's brushed stainless door 50 mm bigger than its mouth all round, against the mouth's frame, with a smoked window, a tubular handle along its top and drop-down hinges; a dome oven's black iron plate cut to the mouth's shape and 50 mm bigger all round, standing on the landing just in front of the mouth's iron frame (front face x 1.308), with rivets, one wooden grip bar and an air vent |
| `fp.rider` | The delivery-app rider, built like a customer: a red cycle helmet with a chin strap, a yellow quilted puffer jacket, a green backpack whose straps run over the shoulders, down the chest and back under the arms (with a chest strap), rolled jeans, red sneakers and a phone in the right hand |
| `fp.table` | A dining table (top surface at 0.765 m; plates go at x ±0.17) with four chairs 0.62 m out, facing it |
| `fp.pan` | One gastronorm pan, 0.1 m wide x 0.2 deep, rim at y +0.03. The game stretches its width to fit the slot; the fill is drawn by code |
| `fp.ladle.1` .. `fp.ladle.8` | Portion ladles by size in oz, hanging from the hook at the origin (each on its own hook on the ladle rail at y 1.3: `common.LADLE_X`), bowl at the bottom facing +Z |
| `fp.ticket` | A paper order ticket, 0.19 x 0.26 m, centred on its origin and facing +Z; the text and the colour bars are drawn by code just in front of it |
| `fp.hand.right`, `fp.hand.left` | A chunky cartoon hand, just the hand (no forearm or sleeve: arms got in the way of the work), the wrist rounded off, palm down, attached to the camera, pointing forward (-Z), fingertips at the origin |
| `fp.hand.right.pinch`, `fp.hand.left.pinch`, `fp.hand.right.grip`, `fp.hand.left.grip` | The same hands posed: finger and thumb pinched together (holding a topping), and a fist round a handle (the ladle, the peel). The game shows whichever fits what you hold |
| `fp.mouse` | A mouse running across the floor |
| `fp.pass` | The heated pass (Caldoluce 400) where finished pizzas go out (tap target): a 400 × 300 heated shelf under an 18-inch strip warmer (457 × 150 × 65) on a gantry 350 above it, along the right wall at (1.47, 0.92, -0.885), long side along Z, its front toward -X. The warmer is flush with the shelf's back end and reaches 57 mm past its front, over the dough boxes |
| `fp.bin` | The scraps bin at the left end of the counter, at (-0.62, 0.92, -0.78) |
| `fp.sheeter` | A tabletop dough sheeter (only with the sheeter upgrade), at (-0.62, 0.92, -0.45) |
| `fp.peel` | The launching peel: a perforated aluminium blade 0.33 m square with a rounded front, its centre at the origin and its top at y 0.004, the neck and a long oak handle running back toward you along -X to x -1.1. The game scales it to the pizza riding on it and puts your right hand on the handle as far back as is still in view |
| `fp.peel.turning` | The turning peel: a round perforated blade 0.2 m across centred at the origin, a thin aluminium shaft back along -X to x -1.2 with an oak grip on its end. The game holds it at the edge of the pizza you are turning |
| `fp.oven_brush` | The oven brush: a 200 mm beech head across Z with brass bristles under it (their tips at y 0, the head's middle at the origin) and a steel scraper on its back edge, an aluminium handle sloping up and back along -X to an oak grip at about x -1.22, y 0.31. The game holds it on the deck where you sweep, and stands it by the oven in a headset |
| `fp.cutter.wheel` | The pizza wheel: a steel wheel 0.1 m across standing upright (its axle along Z), the bottom of its rim at the origin, in a fork running back to a red handle along -X, rising toward its end (to x -0.2). The wheel is its own part, `wheel_mesh` under the empty `wheel` at the axle, so the game can roll it. In a headset it lies behind the board and you cut with it in your hand |
| `fp.logs` | Logs in a rack in the wood oven's log store, under the landing, at (1.43, 0.12, 0.2); keep it within 0.5 m wide (z) and 0.45 m high |
| `fp.fridge` | Upright fridge against the back wall, door facing -Z, door front at local z -0.405, 680 x 810 x 2010 (placed at -0.6, 0, 0.855). Its controller's display is blank: the game writes the cabinet's temperature in red figures at the point `temp_display` (facing -Z). The point `coil` is the middle of the louvred grille over the condenser coil, where the game lays its dust |
| `fp.ir_gun` | The infrared thermometer: a yellow pistol-grip body 130 mm long, the lens at the front (-Z), the grip sloping back under it, the LCD on the back facing +Z with the point `lcd` on its glass (the game writes the reading there) and the point `laser` under the lens. The game puts it in your left hand pointed at the deck while you move a pizza in a wood oven |
| `fp.thermometer` | The fridge thermometer on the door, face toward -Z (placed at -0.43, 1.45, 0.44). Its needle is a part of its own (`temp_needle_mesh` under the point `temp_needle`, up its +Y), which the game turns about +Z: -30 °C at -120° (the lower left as you face it, the blue band), +50 °C at +120° |
| `fp.freezer` | Chest freezer (only when the premises has one), at (1.25, 0, 1.0), against the back wall. The game writes its temperature on the controller at the point `temp_display` (facing -Z); the point `frost` is the middle of the front where the lid meets the cabinet, where the game grows the ice out of the seal |
| `fp.drystore` | Dry store shelving with flour sacks, tins and jars (placed at 0.42, 0, 1.045) |
| `fp.mop` | The kitchen's mop bucket (Mopmate, 570 x 340 over its rim at 430, on four castors) with its side-press wringer over the +X end (the lever's grip at 820) and a mop on a 1.4 m handle leaning on the wall behind (+Z), a part of its own the game takes out into your hand in a headset (the point `mop` at the bottom of its head, its handle up its +Y, leaning 6.4°; its mesh `mop_mesh` kept apart); the long side, with the name moulded in it, toward -Z. Placed in the back-left corner at (-1.29, 0, 1.105), under the extinguisher |
| `fp.spray` | Spray bottle of sanitiser |
| `fp.trapbox` | A trade carton of twelve wooden snap traps (240 x 110 x 100), its lid up on its +Z edge, printed on +Z and its +X end; on the floor by the back door's hinge at (-1.44, 0, 0.27), between the prep counter and the door frame |
| `fp.boxes` | The folded pizza boxes: a stainless wall shelf (720 × 360) over the side counter, its top at (1.2, 1.56, -0.91), with one folded 12-inch box (318 × 318 × 44), the part `folded_mesh` under the point `folded` (the first column's base); the second column stands on the point `col1`. The game stacks as many boxes as are folded, one on another (a MultiMesh, 15 to a column) |
| `fp.mixer`, `fp.bowl` | The dough mixer (any mixer upgrade) or the mixing bowl, on the prep counter at (-1.325, 0.92, -0.93), front toward +X. The mixer's fault lamp is a dark lens at the point `fault_lamp`; the game lights it red when the mixer is broken |
| `fp.dough_trays` | The dough proving: three half-size dough boxes (400 × 300 × 100, translucent) stacked, six 250 g balls in each, a lid on top, the long side along Z, at the side counter's end (1.468, 0.92, -0.473) |
| `fp.dough_tray` | The dough box you take balls from, open on the bench's right end at (0.61, 0.92, -0.71), the long side along X, its lid under it. One ball is the part `ball_mesh` under the point `ball0`; the others go on `ball1`..`ball5`: the game shows the balls ready (up to six) |
| `fp.box_bundle` | The flat pizza boxes: a strapped bundle of 12-inch box blanks (800 × 500, 3 mm each) standing on its long edge between the fridge and the dry store at (-0.255, 0, 0.86), 100 mm thick at scale 1 running toward +X; the game scales it in X by the count |
| `fp.clipboard`, `fp.sign` | The checklist clipboard and the sign at the hatch that tells the customers OPEN / OPEN AT 11:30 / CLOSED (the text is drawn by code 4 cm in front of the sign) |
| `fp.timeclock` | The clock you clock in and out on, on the wall above the hatch (the pass in a restaurant) at 0, 2.11, -1.087, facing +Z, its back on the wall at z 0 and the dial's centre at the origin, about 26 cm across. The game turns the parts named `hand_h` and `hand_m` about their own origins (the dial's centre; they point to 12 at rest), so keep those names and pivots |
| `fp.gravlever` | Operation Pizza: the artificial gravity lever, on the left wall by the counter (-1.62, 1.35, -0.45) in a Delphinos Intergalactic shift, facing +Z, its back on the wall at z 0 and the origin at the middle of its back, about 21 x 40 cm. The game swings the part named `handle` about X (pointing up at rest: gravity on; out and down when the gravity trips) and lights `beacon_mesh` when it fails, so keep those names and the pivot |
| `fp.pigeonholes` | The paperwork rack: a wooden rack of eight cells, two across and four down (cells 11.5 cm wide, 15 cm tall, 13 cm deep, 1 cm wood), facing +Z with its back on the wall at z 0 and the origin at the middle of its back. On the left wall above the sink by the back door, at -1.62, 1.635, 0.19, turned to face +X. In each cell, left to right, top row first: the diary, the order book, the KitBox catalogue, the menu folder, the kitchen's manuals, the front of house, the staff rota, the premises, with a brass label under each. The game puts one tap box in each cell (`FPWorld.PH`), so keep the cell sizes or change both |
| `fp.wallphone` | The kitchen's telephone on the right wall (1.62, 1.62, -0.45, turned to face -X; over the dough boxes, where a dropped handset lands): a cream body about 17 × 21 cm, its red handset in the cradle on the left, the keypad on the right; facing +Z, its back on the wall at z 0. The handset is its own part (`handset_mesh` under a node named `handset` at the middle of its grip, (-0.04, 0, 0.078)): you lift it off. The game draws its coiled cord from the socket under the body (-0.04, -0.112, 0.03) to the jack under the mouthpiece (0, -0.104, 0 in the handset's space). The game shakes it while a call waits |
| `fp.apptablet` | The delivery app's tablet in a steel holder on the right wall (1.62, 1.52, -0.75, turned to face -X; over the pass), about 26 × 18 cm, facing +Z, its back on the wall at z 0. The game writes how many orders are waiting 2.2 cm in front of its screen |

## Front of house, classic 2D layout (`scripts/front_scene.gd`)

| Key | Size | What it is |
| --- | --- | --- |
| `bg.van` | 640x320 | Street scene, van on the left with its hatch facing right at about (232,170). Customers queue to the right along y=228 and wait for food along y=292 |
| `bg.kiosk` | 640x320 | Covered market, kiosk on the left, same layout as the van |
| `bg.shop` | 640x320 | Room from above: the pass along the left wall (x < 54), door bottom right, tables placed by code in x 195-625, y 22-257 |
| `bg.pizzeria`, `bg.restaurant`, `bg.flagship` | 640x320 | Same layout as the shop, bigger and smarter rooms |
| `customer.0` .. `customer.5` | 30x52 | A standing customer, front view, six looks |
| `seated.0` .. `seated.5` | 18x18 | A seated guest seen from above, six looks |
| `table.clean`, `table.food`, `table.dirty` | 44x34 | A table from above: laid, with pizzas on it, with dirty plates |
| `bubble.order`, `bubble.food`, `bubble.seat`, `bubble.bill`, `bubble.clear`, `bubble.delivery` | 30x30 | The marker over anyone (or any table, or the back door) that needs you |
| `bubble.complaint` | 30x30 | A customer complaining |
| `bubble.rider` | 30x30 | A delivery-app rider waiting for an order |
| `rider` | 34x52 | A delivery-app rider in a helmet with an insulated bag on their back, front view (the app is fictional: Hungrr, teal) |
| `crates` | 36x28 | A delivery stacked at the back door (bottom left of the van scene, by the pass in dining rooms) |
| `mouse` | 22x12 | A mouse running across the floor, facing right |

## Kitchen bench and cutting board (`scripts/bench.gd`, `scripts/pizza_draw.gd`)

| Key | Size | What it is |
| --- | --- | --- |
| `bench.bg` | 320x320 | The marble top of the pizza counter, floured, top-down |
| `board.bg` | 320x320 | Wooden cutting board, top-down |
| `pan` | 220x220 | Round deep pizza pan, top-down (deep-pan and gluten-free bases) |
| `pin` | 150x26 | Rolling pin, top-down, horizontal |
| `top.<id>` | 24x24 | One piece of a topping, top-down. Ids: parmesan, gorgonzola, ricotta, pecorino, goatcheese, burrata, taleggio, pepperoni, ham, prosciutto, salami, spicysalami, sausage, nduja, pancetta, guanciale, chicken, meatball, speck, mortadella, anchovy, tuna, prawn, seafood, salmon, mushroom, porcini, pepper, onion, olive, artichoke, rocket, spinach, cherrytom, sundried, aubergine, courgette, sweetcorn, pineapple, chilli, jalapeno, garlic, potato, friarielli, caper, truffle, basil, oregano, rosemary, honey, pistachio, chocspread (a dollop of chocolate hazelnut spread) |
| `dough.blob` | 180x180 | A ball of dough, for the kneading step |
| `rail` | full width x 78 | The chilled rail of the pizza counter under its glass sneeze guard, seen from the front |
| `pan` | about 90x60 | One stainless gastronorm pan, empty |
| `fill.<id>` | about 90x40 | The food in a pan (grated mozzarella, sliced mushrooms, sauce...), drawn to how full it is |
| `clean.boh`, `clean.foh` | 640x280 | The surface being scrubbed: stainless and marble in the kitchen, the counter or tables in front |

The base, sauce, cheese, browning and cuts are drawn by code because they change shape as you work.
See `PizzaDraw.draw()`; each layer is a separate block and can be swapped for shaders or textures one at a time.

## Pest control and boxes (`scripts/trap_task.gd`, `scripts/fold_task.gd`)

| Key | Size | What it is |
| --- | --- | --- |
| `plan.0` .. `plan.5` | 640x320 | Floor plan of each premises from above (van, kiosk, shop, pizzeria, restaurant, flagship). Rooms, walls, doors, drains, pipe holes and air bricks must sit where `data/floorplans.json` puts them |
| `trap`, `trap.sprung` | 24x14 | A snap trap or bait station from above, set and sprung |
| `droppings` | 8x8 | Mouse droppings |
| `box.flat` | 320x320 | A flat pizza box blank from above, with its front, sides and lid flaps |
| `box.folded` | 110x9 | A closed pizza box seen from the side, for the stack by the pass |

## Oven (`scripts/oven_view.gd`)

| Key | Size | What it is |
| --- | --- | --- |
| `oven.electric`, `oven.gas`, `oven.wood`, `oven.rotary` | 400x320 | Looking into the oven from the front: the deck, with the landing shelf along the bottom (y > 256). Wood and rotary ovens have the fire on the left at about (58,129) |
| `oven.fire` | 80x120 | The flame. It is scaled by how hot the fire is |

Pizza spots on the deck are laid out by code (`Oven._init`).

## KitBox, the equipment website (`scripts/shop_page.gd`)

| Key | Size | What it is |
| --- | --- | --- |
| `kit.logo` | 150x44 | The KitBox logo for the site header (a fictional catering-supplies site, so make it our own brand) |
| `kit.<id>` | 84x84 | Product photo on a white or pale background, like a catering catalogue. All 53 ids are in `data/equipment.json`: ladle_1, ladle_2, ladle_3, ladle_4, ladle_6, ladle_8, peel, turner, wheel, rocker, scraper, pin, docker, pan_tin, dough_tray, oven_brush, ir_thermo, serving_board, knife, board_green, board_red, board_yellow, board_blue, board_white, board_brown, board_purple, knife_purple, grater, rotary, blender, colander, fry_pan, saucepan, bowl, jug, scales, probe, gn16, gn13, fridge_thermo, daydots, mop_boh, mop_foh, spray, cloths, plate, cutlery, glass, delivery_bag, first_aid, fire_blanket, extinguisher, handwash |

## Icons (`scripts/kit.gd`)

| Key | Size | What it is |
| --- | --- | --- |
| `icon.<id>` | 22x22 | Ingredient icon in the supplier catalogue and stock lists. All 89 ids are in `data/ingredients.json`, including the drinks (cola, lemonade, water, coffee, milk, beer, redwine, whitewine, prosecco, aperitivo, gin, vermouth) and desserts (chocspread, tiramisu, gelato) |

## Sound (`scripts/art.gd`)

`assets/sfx/ding.wav` (new order), `cash.wav` (paid), `bad.wav` (customer left), `tap.wav`, `up.wav` (level up, dough done).
