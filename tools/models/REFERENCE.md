# Real-world reference for the kitchen

The owner wants the kitchen as near 1:1 to a real pizzeria kitchen as we can make it (December 2026). This sheet is
what the models are built to: for each piece of kit, the real thing's measurements (from manufacturers' and suppliers'
listings, December 2026), its anatomy (the parts a real one has, as a checklist when modelling), what our model got
wrong, and the made-up brand it carries in the game.

The brands are invented. A model may follow the shape of a type of machine closely (they are made in the same few
shapes by many firms), but it never carries a real maker's name, logo or badge.

## The makers in the game

| Brand | Makes | Badge |
|---|---|---|
| **Ardente Forni** (Naples) | the wood-fired dome oven, the rotary oven | cast brass plate on the arch: ARDENTE, a flame |
| **Termoforno** | the electric and gas deck ovens | black enamel badge, red letters |
| **Gelida** | the refrigerated pizza counter, the upright fridge | blue script on a stainless plate |
| **Polaria** | the chest freezer | white lid badge, grey letters |
| **Impasto** | the spiral dough mixer | cast name in the column, white on grey |
| **Stendi** | the dough sheeter | stamped plate on the side |
| **Caldoluce** | the heated pass and its heat lamp | black screen-print on the housing |
| **Aera** | the extraction canopy | riveted plate on the canopy's end |
| **Filosteel** | the chrome wire shelving | none (as real shelving) |
| **Palata** | peels, the turning peel, the pizza wheel | laser-etched on the blade's neck |
| **Mopmate** | the mop bucket and wringer | moulded in the side |
| **Tempora** | the time clock | printed under the dial |
| **Mulino Rocca** | flour (00, in 25 kg paper sacks) | red band on the sack |
| **Pelati Sole** | tinned tomatoes (2.5 kg tins) | yellow and red label |

## The pieces

Sizes are width x depth x height in millimetres unless said; "game" is where ART_KEYS.md puts it.

### Wood-fired dome oven (Ardente)
- Real: inside diameter 1000-1400 mm (a 1200 mm oven bakes 5-6 pizzas), dome inside height 330-420 mm, mouth about
  450-500 wide x 230-270 high, deck 1050-1100 from the floor; outside about 1600-1800 across.
- Anatomy: the base (block or steel stand, a log store in it), the hearth slab, the deck of clay tiles (biscotto) in a
  floor round the fire, the low dome (refractory brick, then insulation, then the finish shell), the mouth with its iron
  frame, the entrance (a short tunnel) with the flue rising at the front outside the fire chamber, the landing shelf (a
  stone ledge under the mouth), the facade (mosaic or tiles) with a stone or brick arch and a maker's badge, the door
  (iron, with a handle) for the night, a thermometer in the facade.
- Ours: real size, built into the right wall: a round deck 1200 mm across at 1050 from the floor, the vault 430 high
  inside behind the wall (you see into it through the mouth), the mouth 520 wide with upright jambs 190 high and a
  shallow arch to 270; in the kitchen a mosaic half-dome over the wall's opening, the entrance arch (stone voussoirs,
  a brass keystone, the iron mouth frame), the brick base with its log store, a marble landing on two corbels, the
  flue, the badge and a thermometer; the iron door cut to the mouth. The game's deck map is stretched onto the round
  deck (fp_world `_oven_place`), so pizzas are their real 28-30 cm in it.

### Deck ovens (Termoforno): the compact and twin-deck electric, the gas deck
- Real: a single deck for 2-4 pizzas is about 950 x 950 x 400 (deck 620 x 620), stainless or black enamel front, a
  drop-down door with a glass window and a long bar handle, thermostat dials (deck and top), a power lamp; on a stand.
  A pizza deck's chamber is 140-200 mm tall (electric 150-180, gas 180-220), so the mouth is low and you bend to see
  in. Decks are sized in 30 cm pizzas: 2 side by side 680 x 385, 2 x 2 680 x 705, 3 x 2 920 x 705 (or 2 x 3 deep).
  Twin-deck ovens stack two decks about 400 mm apart; gas decks have their burners under the deck (and a row at the
  back on many), the controls and a flame window in a panel under the door, and a flue. They take 30-60 minutes to
  come up to 300-350 °C from cold (electric about 45, gas about 30; a big rotating hearth an hour), and a loaded deck
  drops 20-40 °C under a full load of cold dough and recovers in a few minutes.
- Ours (`tools/models/fixtures.py` `deck_oven`, sizes in `common.py` DECKS): the compact electric for the van, a
  deck 680 x 385 at 950 mm, the chamber 170 tall; the twin-deck, its upper deck 680 x 705 at 960 (the game works it;
  the lower deck stays shut, its door closed); the gas deck, 920 x 705 at 950, 200 tall, a burner along the back,
  in charcoal enamel with a flue into the hood. Each: a hollow stainless cabinet, the mouth framed in stainless, the
  control column on the right (thermometer, display, top and deck knobs, power lamp) or the gas panel under the
  landing, a 280 mm landing shelf in front, a steel stand on castors with a tray shelf, the black badge with red
  letters, and its own door (`oven_door.<key>`). They fit the right wall between the side counter and the freezer
  (the gas deck's side walls are thin to fit its 920 deck). The game lays its deck map on the deck at 0.15/46 m a
  unit (fp_world `DECKS`), so pizzas are a real 30 cm in all three.

### Refrigerated pizza counter (Gelida)
- Real: 1450-1600 x 800 x 1000-1040 with two doors (Coldline TZ13/1M 1450 x 800 x 1040, Tefcold PT1200 1510 x 800 x
  1000); a granite or marble worktop about 30 mm thick, a refrigerated topping rail of GN 1/3 or 1/4 pans with a glass
  sneeze guard and a lid; stainless 0.9 mm sheet.
- Anatomy: the cabinet (stainless, rounded vertical corners), two doors (magnetic gaskets, a full-height recessed
  handle or a bar handle, self-closing hinges), the digital controller (a small display and three buttons), a louvred
  grille in front of the compressor, adjustable feet (150 mm) or castors, the stone top, the rail (pans, a hinged
  stainless lid that lifts back), the glass guard on posts.
- Ours: built to it (1600 x 800, 1020 high: two doors with bar handles, the controller, the louvres, the marble
  top, the rail and its guard).

### Upright fridge (Gelida)
- Real: 600 litres, 680 x 810 x 2010 (GN 2/1 inside), single stainless door with a recessed or bar handle and a lock,
  the controller in the top panel over a louvred grille, adjustable feet.
- Ours: built to it (680 x 810 x 2010), the thermometer on its door.

### Chest freezer (Polaria)
- Real: about 200 litres, 800 x 560 x 850, white, a counterbalanced lid with a handle and a lock, a thermostat dial
  low on the right end and a vent grille.
- Ours: 720 x 560 x 850 (about 150 litres: the 800 mm one is too long for the back right corner beside the door).

### Spiral dough mixer (Impasto)
- Real: a 10 litre mixer (5 kg of flour) is 280-300 x 540-590 x 550-620, bowl 260 diameter x 200 deep, fixed head,
  painted steel or stainless.
- Anatomy: the base with the motor, the column at the back, the head over the bowl, the spiral hook and the breaker
  bar, the bowl, the safety guard (a stainless wire lid that lifts), the timer and the start/stop buttons on the head.
- Ours: built to it (300 x 550 x 620), on the prep counter, front to the room.

### Dough sheeter (Stendi)
- Real: for 26-40 cm bases about 540-600 x 450-550 x 620-780, two pairs of rollers (420 mm), thickness levers, a chute.
- Ours: built to it, on the bench (two roller pairs, the levers, the chute).

### Heated pass (Caldoluce)
- Real: an infrared strip warmer 457 or 610 mm (18" or 24") long, 150 deep, 65 high, 250-400 over the food on a
  gantry or under a shelf, over a heated shelf (300-360 deep); lit.
- Ours: the 18-inch (457 x 150 x 65) on a chrome gantry 350 over a 400 x 300 heated shelf, along the right wall
  behind the dough (the side counter is 840 x 860: a 24-inch one does not fit beside the board).

### Extraction canopy (Aera)
- Real: stainless (1.2 mm), a perimeter grease gutter with a drain tap, baffle filters 400 x 500 x 48 or
  495 x 495 x 48 set at an angle, a vapour-proof light, the duct out of the top.

### Wire shelving (Filosteel)
- Real: 900 x 450 x 1800, four shelves, 25 mm chrome posts with grooves every 25 mm, split plastic sleeves holding the
  shelves, levelling feet; the wire grid about 30 mm apart.

### Gastronorm pans (generic stainless 18/10)
- GN 1/1 530 x 325; 1/2 325 x 265; 1/3 325 x 176; 1/4 265 x 162; 1/6 176 x 162; 1/9 176 x 108. Depths 20-200
  (topping rails usually 100 or 150). The size is stamped in the rim.

### Peels (Palata)
- Real: launching peel 330 x 330 perforated anodised aluminium on a 1500 mm handle (1860 overall); turning peel a
  round 200-230 mm blade on a 1500-1800 mm handle.

### Dough trays
- Real: 600 x 400 x 100 (inside 570 x 370 x 90), white or clear polypropylene, stackable, a lid on the top one;
  6 x 250 g balls a tray (they spread as they prove). The half size, 400 x 300 x 100, is common in small kitchens.
- Ours: the half size (a 600 x 400 does not fit on the side counter or the bench beside the rail): three stacked at
  the side counter's end with six balls each, and one open on the bench's right end with the balls ready in it (a
  proved 250 g ball about 116 across and 52 high).

### Pizza boxes (Kiln & Carton)
- Real: a 12-inch box (for a 30 cm pizza) is 318 x 318 x 44 folded, E-flute kraft; it comes flat as a blank about
  800 x 500, 3 mm thick, in sleeves of 25 or bundles of 100, strapped.
- Ours: the folded ones stacked one on another in two columns on a shelf over the side counter (15 a column under
  the ceiling), the flat ones in a bundle standing on edge between the fridge and the dry store.

### Mop bucket (Mopmate)
- Real: about 30 litres, 340 x 570 x 820 with the side-press wringer, yellow, four castors.
- Ours: 570 x 340 over the rim at 430, tapering to its base, the lever's grip at 820; a mop on a 1.4 m handle in the
  wringer. It stands in the back-left corner (the only floor free for it), under the extinguisher and beside the latch
  side of the back door, so it narrows the way out to about 580.

### Fire extinguisher
- Real: 6 litre foam: 160 diameter x 520 high; a red body with a cream band naming its type, a gauge, a hose, on a
  wall bracket with an ID sign above.
- Ours: that, on the back wall in the left corner over the mop bucket, its foot at 500 and the top of its lever at
  1020; the sign (FIRE, FOAM) above it. A box of snap traps is a trade carton of twelve, 240 x 110 x 100.
