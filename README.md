# Delphinos Pizzeria (Godot 4)

A hands-on pizza-making and restaurant-management game for phones, played in landscape.
You start alone in a pop-up pizza van and grow it into a flagship trattoria.

Every system is built and playable, in a 3D first-person kitchen with generated models (`tools/models/`).
`DESIGN.md` has the owner's vision, the art style and how the code is split; `ART_KEYS.md` lists every image and
model the game asks for; `ROADMAP.md` is what is built and what is next.

## Run it

1. Install Godot 4.7.2 or newer (standard build, no C#). To build for Android, see `tools/android/` (an APK with AR).
2. Open `project.godot` and press Play.
3. On a computer the left mouse button is one finger and the right button (or Shift + left) is two fingers.

The project is 1280x720, landscape, Compatibility renderer, so it exports to Android, iOS and the web.

## Test it

Bots play the real game and check that it behaves: `tests/run.sh` runs them all (about 16 minutes without a GPU),
`tests/run.sh wood_oven look_stick` runs just those. Each writes its log and screenshots to `tests/out/<name>/`. See
`tests/README.md` for what each one covers and how to write one. `gdlint scripts/ tests/` lints the GDScript (`pip
install gdtoolkit`; the rules are in `gdlintrc`).

## The title screen

The game opens on the owner's painting of the van (`assets/ui/title.jpg`), brought to life in code
(`scripts/title_screen.gd`): smoke and sparks rise from the oven's chimney, the fairy lights twinkle, the oven
flickers and lights the cobbles, a shine crosses the sign every few seconds, and the picture drifts slowly. Tap the
sign for a puff from the chimney. The menu is a chalkboard: **Continue** (your saved day, with its day, place and
cash), **New game** (the story or free play; it asks before replacing a save), **Settings** (the 3D kitchen, the retro
look, sound, graphics, and Controls: how you look round, look speed, the stick's side) and **Quit** on a computer. The phone's Today app has a Title screen button.

## The crew

At Bella Napoli you can see the people you work with: Marco, the boss, stands out past the pass in his toque
while you are his pizzaiolo, watching every pizza go out, tapping his rolling pin and waving you on through your
training day; once you are senior, Luca works at the end of the prep counter. They turn their heads to follow you.

## Story or free play

**New game** offers two starts. **Story** starts you as a pizzaiolo at Bella Napoli, under Marco
(`scripts/story.gd`, `Story.PLAN`). Your first week builds the job up a piece at a time:

| Day | You | Marco | How busy |
| --- | --- | --- | --- |
| 1 | stretch the bases | tops, bakes, cuts and sends them | very quiet |
| 2 | stretch and top | bakes, cuts and sends | quiet |
| 3 | top and work the oven | stretches them first; cuts and sends | quiet |
| 4 | whole pizzas, ticket to pass | makes his own beside you | slow |
| 5 to 7 | whole pizzas | the same | busier every day |

On days 1 to 3 Luca does the morning prep and sets up the counter, and Marco only picks up a ticket himself if it has
waited too long; from day 4 the prep and the counter are yours. Each shift is reviewed (how many pizzas for how busy
the day was, how good they were, the portions, the checklists) and paid into your savings. After day 7, if your days
4 to 7 averaged 55 or more, you are promoted to senior pizzaiolo, and the next day is a training day on the back of
house. Your first senior shift (day 8) is still quieter, the next busier, and from day 10 it is a normal restaurant
service. Seven senior shifts averaging 70 and a good hygiene inspection, and your savings buy a van: you go it alone.
**Free play** starts straight away in the van.

**Marco guides you** (`scripts/tutor.gd`, autoload `Tutor`). Your first shift is guided and counts: he has you look
around, open, take the first ticket, press and stretch the dough, and hand it to him at the oven, then leaves you to
it. On the mornings of days 2 to 4 he briefs you on what has changed, and the recipe card says what is yours today.
A box at the top says what to do next and a yellow marker floats over the thing to touch (or a button lights up);
each step finishes when you have actually done it. The senior's training day covers the fridge and freezer
temperatures, the delivery at the back door, a sprung trap, the counter, the phone, then the evening: cleaning down,
washing up, the dough, the order, tomorrow's prep sheet and the evening temperature. That one does not count: when it
ends (or you skip it) the game goes back to exactly how it was, ready for the real shift.

## A day

The day runs on a clock. You start at 07:00 and the venue opens at its opening time (11:30 for the van).

**Morning (Jobs page).** Deliveries arrive at the back door at their own times and wait there until someone checks
them in: unpack them by hand onto the shelves (new stock behind the old), or stack them in front to save time and let
the old stock go off at the back. Do the prep list by hand (slice, grate, pick, pour, stir) into 2 and 4 litre tubs
with day-dot labels, then set up the counter: fill the gastro pans on the rail from the tubs. Clean by hand, lay traps,
set the fridge and dry-store vents, wash up the tubs. Every job takes minutes; run past opening time and you open late.

`ROADMAP.md` has the story mode (starting as an employed pizzaiolo) and everything still to come.

**The whole day is 3D and first person.** Between services you are in the same kitchen (`scripts/fp/kitchen_screen.gd`)
and every job is something in the room: the crates at the back door (put the delivery away), the tubs on the prep
counter (prep), the sink (wash up), the pans on the rail (set up the counter), the mixer (make dough), the proving
trays, the mop and the spray (clean), the box of traps (pest control on the floor plan), the pizza boxes on the shelf
(fold them), the fridge thermometer (the temperature log), the fridge and dry store (stores and vents), the clipboard
(the checklist) and the clock above the hatch (clock in to open, clock out to lock up and go home). Labels over them
say how each stands; the sign at the hatch tells the customers whether you are open. Ordering, KitBox, the menu, staff and premises are on your phone (the Phone button).

**Your phone.** The Phone button takes your phone out of your pocket: it slides up into your hands, a phone with its
frame, its camera, the time, the signal and the battery (which runs down through the day). Its home screen has an app
for each page (Today, Jobs with a badge for the jobs left, Suppliers, KitBox, Stores, Dough, Menu, Kitchen, Front,
Staff, Property; in the story, Marco's apps are locked until the place is yours). Tap an app to open it; the back
arrow, or the bar along the bottom (tap it or swipe up), takes you home. Every press clicks and buzzes. Tap round the
phone, or Put the phone away, to put it back.

**The telephone on the wall.** Phone orders ring on the telephone on the right wall; it shakes while it rings. Tap it
and you lift the handset to your ear (you see it in the corner, its coiled cord running back to the phone): you have
answered, and you hear the caller. Once they have ordered it goes back on the hook by itself. Tap the handset while
they are still talking and you have hung up on them: they go elsewhere. Lift it with nobody calling and it is just
the dial tone.

**You clock in and out on the clock.** Every scene has a clock on the wall above the hatch (above the pass in a
restaurant), and its hands show the time. Tap it in the morning to clock in and open ("Clock in · open at 11:30"
beside it), during service to clock out early (it asks first; at closing time the day ends by itself), and at night to
clock out, lock up and go home. There are no open or close buttons: the time on the screen and on the phone is only a
readout. (The classic 2D layout, kept for testing, has no room to look round, so there its time is the button.)

**Your hands.** The phone's Today page keeps how you are getting on at the bench and the oven: how many bases you have
opened, how good your last ones were, and nine milestones from your first base to a chef's pizza (round and right, even
all over, the slap, a toss, tossed twice, a crust leopard-spotted all round, five good bases in a row, and Chef's hands:
a pizza of your own, opened by hand, looking 90 or better). Your rank goes from Beginner to Chef's hands. Nothing waits
behind them: every technique is yours from the first base.

**Sound.** Every action has its own sound (the dough's pat, the ladle, cheese going on, the peel on the stone, the
pizza wheel, the pass bell, the till), and the kitchen has a background: the extractor's hum, the wood fire
crackling (louder at the oven) and the customers' murmur. A gentle waltz plays on the title screen and between
services. On a phone, the game vibrates: a tick as you press the dough, a buzz when a pizza starts to burn. The sounds
and music are generated by `tools/sfx/`; Sound, Music and Vibration each switch off in Settings or on the phone.

**Looking around: the phone is your head.** On a phone you look round by moving the phone, as if it were your
head: turn to the oven and you are at the oven. The station you turn to and stay on for a moment is the one you work
at (a glance past one does not count), and the view stays where the phone points; it never snaps. While a thumb is
working on something (the dough, the board, the oven's deck, the prep tablet) the view holds still, so the dough does
not slide under your thumb when the phone moves in your hands. The station buttons along the top turn you to a
station without turning round (the phone's direction now points there: handy when you are sitting down), and
dragging on the room still looks round. A station that needs you while you look elsewhere pulses (the oven red when a
pizza is burning, gold when one is ready or needs turning; the board with a pizza on it; the front with customers
waiting).

**Both thumbs are hands, always independent.** Your left thumb is your left hand and your right thumb your right
(by the half of the screen it lands on). The hand that taps a pan or a ladle holds what it picked up: it shows in
that hand, and puts it on where that thumb goes, while the other hand works on its own. So one thumb can press the
dough out while the other scatters the cheese; with nothing held, two thumbs stretch the dough; on the board, an
empty hand swipes the wheel.

**A game controller** (Bluetooth on the phone, or plugged into a computer): the sticks are your hands. The right
stick moves your right hand over what you are looking at and the right trigger puts it down (hold it and move the
stick to press, spread, stretch or slide, the way a thumb on the screen would); the same on the left. Clicking a stick
in is that hand's thumb: it lets go of what the hand holds. The shoulder buttons turn you to the next station round
(left or right); your head (the phone) still looks round. A white dot shows where each hand would touch. Point a hand
at anything on the 2D screens (the top bar, the phone, a job's sheet like cleaning or folding boxes, a dialog; in VR
the floating panel) and it becomes a ring there: the trigger presses, drags and lets go just as a finger would
(scrubbing, kneading, folding all work), and the d-pad scrolls. The title and the other menus work the same way:
the sticks move the rings, the triggers click. In a dialog the main button has a gold ring: A presses it, the d-pad
moves between buttons. Touch the screen and the controller's hands rest.

**Phone VR** (Settings > Controls > VR viewer, or on the phone): put the phone in a Cardboard-style headset. The
kitchen is drawn for each eye, bent for the lens; your head is your head (turn, nod and tilt: it follows at once), and
turning to a station puts you there, as on the screen. The game moving you on never swings you round; the shoulder
buttons turn you to the next station, and Start makes where you are looking your station again. The game's screens
(the top bar, the recipe card, Marco's guide) float on a panel in front of you at eye level: look down to work, up to
read. A dialog, and the menus away from the kitchen, come to where you are looking. A gold dot shows where you are
looking on the panel: the viewer's button (or A) clicks the button under it, so every menu works from inside the
headset. Your hands are a game controller (see above); without one, the viewer's button, looking past the panel's
buttons, is your right hand at the middle of your view (a white dot shows where). Back on the controller, or holding a
finger on the screen for two seconds, leaves VR. With AR on (below), walking moves you too.

**The Quest** (`tools/android/build.sh debug Quest`, a separate app, "Delphinos Pizzeria VR"): the game is in VR from the
start, through OpenXR. Your head is your head: turn, lean, walk round the van for real (the station you turn to is
where you work). Your hands are rigged hands: on the Touch controllers they hold the handles the way your hands do
(palms in, index finger forward), the trigger curls the index finger and the grip closes the hand; with hand tracking
they follow your own fingers. Standing (Settings > Headset), the counters are at their real heights whatever your height; seated,
the kitchen comes down so the bench is at a desk's height. Your hands are your hands, tracked or holding the Touch
controllers:
- touch the marble with a fingertip and that is a finger on the dough: press it out; two fingertips stretch it. The
  same on the cutting board, the oven's deck and the prep tablet
- the grip (or a fist, with tracked hands) takes hold of what is at your palm: at a pan, a handful of that topping
  (open your hand over the pizza and it drops there; anywhere else it goes back); a log from the stack (let go of it
  at the oven's mouth and it goes on the fire); a handful of flour from the tub (let go over the bench to dust it); a
  ladle from its hook, the ladle itself in your fist: dip its bowl in the sauce pan to scoop, touch it to the pizza to
  pour, circle it round to spread, let go and it hangs back up; the launching peel, leaning on the oven left of the
  mouth (take it by the end of its handle): slide its blade under a pizza (waiting on the landing, or on the deck) and
  it is on the peel; over the deck, a sharp pull back (or the trigger) slides it off right there; peeled out, it
  slides off onto the cutting board. The turning peel (if you have one), leaning right of the mouth: slide its blade
  under a pizza's edge on the deck and that side lifts; push it forward and the pizza turns away from that side, pull
  it back and it turns the other way; lift it away to set it down. Slide it on in under the middle and raise it and
  the pizza is up at the dome (the top finishes, the base stops) as high as you hold it; lower it to set it down. The
  pizza wheel lies behind the cutting board: roll it across the pizza and lift it, and that is a cut (the wheel turns
  as it rolls, and you feel it).
  Anything else you can tap (a ticket, the pass, the bin, the clock) answers to a grab as to a tap
- pinch (or pull the trigger) at something out of reach: a pan on the rail (that hand takes what is in it), a
  ticket, a customer, the pass, the clock. A thin beam shows what the hand points at
- nothing floats flat in front of you: no phone, no buttons, no top bar. The time is the clock above the pass; the
  recipe card stands in a holder on the counter right of the bench; the telephone on the right wall shakes when a
  call comes in: take the handset off it (grip) and hold it to your ear. The caller only talks while it is at your
  ear; once they have ordered you hear the dial tone, and you hang up by putting it back in its cradle (put it back
  early and they are gone; let go of it elsewhere and it drops onto the trays, off the hook, the caller waiting).
  The delivery app's tablet beside it says how many orders wait (tap it to accept)
- the paperwork is a rack of pigeonholes on the left wall by the back door: the diary, the order book, the KitBox
  catalogue, the menu folder, the kitchen's manuals, front of house, the staff rota, the premises. The stock sheet is
  the fridge, the checklist the clipboard by the pass, the dough plan the trays. Close your hand on one and it comes
  out in your hand on a clipboard: poke its buttons with a fingertip of the other hand (drag along it, draw back to
  let go), or point and pinch; open your hand (or press "Put it back") and it goes back
- a question from the game comes on a clipboard in front of you, within reach: poke its buttons the same way
- what the game says (a message, how your pizza came out, what you are busy with, Marco) is written in the room a
  little below where you look. A line of Marco's you just read carries on by itself, or at once on A or X
- sounds come from where they happen: the fire crackles in the oven, the bell rings at the pass, the customers
  murmur beyond the hatch, a delivery knocks at the back door, your hands' taps and slaps are at your hands (in the
  phone's VR viewer too)
- the thumbstick turns you to the next station round; B (right) or Y (left) puts down what that hand holds, or
  stops what you are tied up with; the menu button makes where you stand and look your station again
- the controllers buzz as your hands touch and pinch
- AR's "the kitchen in your room" (Settings > Controls > AR) is the headset's passthrough: your real room through
  its cameras, with the counters, the oven and the customers standing in it

**AR** (Settings > Controls > AR, Android phones with ARCore): the phone's camera works out where the phone is in
your room, so walking, leaning and crouching move you in the kitchen, on the screen and in a VR viewer. Two ways:
*walk round the kitchen* (the van all round you, your real steps move you) and *the kitchen in your room* (the
camera's picture behind the counters, the oven and the customers, without the van's walls). Start puts you back where
you stood, facing your station. The first time, the phone asks to install Google Play Services for AR and to use the
camera; nothing is asked unless AR is turned on.

On a computer (or with Look set to the stick) a thumb stick in the bottom-left corner turns your head instead (push
further to turn faster; let go near a station to settle on it, tap it to look back at your station), and the
station buttons sit beside it.

**Controls** (Settings > Controls, or on the phone): Look (automatic: the phone on a phone, the stick on a computer;
move the phone; stick + phone; stick only), look speed (slow, normal, fast; it is also how far the view turns for a
turn of the phone), invert up and down, the look stick on the left or the right (for a left hand: the station buttons
move to the left edge), and bigger buttons. While you hold a topping or the cheese, a **Put down** button in the
bottom corner under the thumb holding it frees your hand in one tap. On the board, a cut close to the middle goes
through it (cut assist; a knife is still ragged).

**Graphics and performance** (Settings): Graphics High, Medium or Low (Low draws the kitchen at 70% with no edge
smoothing, for old phones), and Show performance, which puts frames a second, the slowest frame, draw calls,
triangles and video memory in the corner, for testing on real phones.

**A quiet screen.** Your hands are just hands (no arms reaching into the work). The recipe card is short by default:
the pizza, its size, the grams and the one thing to do next; More opens the full card (with the explanations, the
cost so far and today's served and dough counts). Names over things show only when they matter: the pans' names at
the counter, the pass when a pizza is ready to go, the bin when you have a pizza in hand, a table when it needs
clearing or someone is waiting to be seated.

**Service is 3D and first person** (`scripts/fp/`): you stand at the counter in the van or the kitchen, seen from a
chest-mounted wide camera, with the hatch or the pass ahead, the oven and cutting board on your right and the prep
station on your left. The phone (or the stick) and the station buttons turn your head (see Looking around above). Tap
customers, tickets on the ticket rail, the pans on the rail and the ladles on their rack where they are; the bench,
board, oven and prep tablet take your fingers directly, so two-finger stretching happens on the marble in front of
you. The classic 2D layout can be switched back on from the Today page.

The stations (the same in both layouts):
- **Front**: customers walk up to the hatch and queue (van, kiosk), or wait at the door to be seated, order at the
  table, eat and ask for the bill (shop and bigger). Tap anyone with a marker: ORDER, FOOD UP, SEAT, BILL, CLEAR.
- **Bench**: the marble top of the pizza counter, with the rail of gastro pans above it. Tap a ticket and the dough ball
  is on the bench. There are no steps and no "base is ready" button: shape it, top it and take it to the oven in
  whatever order you like.
  - While you shape a base, a band round its edge shows the crust as it is (green right, amber pressed thin, red pressed
    flat, blue too thick) and a dotted line inside the edge shows where the crust starts: press inside it. Pressing on
    the crust flattens it a little at a time; run a finger round the edge, along it, to work the dough back up into
    the crust. The first time you open a new dough style, Marco says what its base should be like.
  - An empty hand works the dough, every technique there from the first base, however you like to do it:
    - one finger presses it out (leave a rim); two stretch and twist it. Work it evenly: pressing one spot over and
      over thins it there (it shows darker, the bench's line says how even it is) and in the end goes right through
      (a hole); stretching along one line thins that line; on your knuckles, tossed, rolled or sheeted it evens out;
    - flour: the ball comes floured (it looks dusty), and working it uses the flour up; with too little it sticks to
      the marble, thins and tears more readily, and you are told. Tap the tub of flour by the bench (in the flat
      layout, Flour) to dust it. Dust it too much and the extra burns under it in the oven: bitter, and the review
      says so;
    - a quick flick outward from the crust slaps it: it stretches and turns a little, and the crust is kept;
    - hold two fingers still on it a moment and it comes up onto your knuckles (in 3D it rises off the marble); turn
      your fingers round each other and it turns, and its own weight stretches it evenly; let go gently and it goes back
      down;
    - turn it and flick your fingers off as you let go: it is tossed, spinning as fast as you were turning it, and comes
      down bigger and rounder. No turn and it flops, out of shape; far too fast a spin for how thin it already is and it
      tears (a hole in the base, and the review says so). A finger on the bench as it comes down catches it.
    - With a controller the triggers are your fingers: both held still lift it, the sticks steering your hands round
      turn it, and letting go of the triggers with the sticks pushed hard tosses it; the trigger on the crust and the
      stick snapped outward slaps it. In a headset: two fingertips held still on the dough lift it, and it is where
      your hands hold it; turn your real hands round and throw it up; hands under it as it comes down catch it; lower
      it to the marble to set it down.
    - Caught on two fingers (or both real hands) it is back on your knuckles, to turn and throw again; a soft shadow
      on the marble shows where it is while it is up.
    Thin bases: roll with the pin (or tap the sheeter). Deep pan: push into the pan.
  - Tap a pan on the rail to pick that topping up, with the hand you want to hold it in; that hand then puts it on,
    anywhere, any time, while the other hand stays free for the dough. Tap the pan again (or Put down) to have both
    hands free.
  - Sauce goes on with a portion ladle: tap the sauce pan to scoop (a 2 oz ladle holds exactly 2 oz), drop it in the
    middle, spread it out with the back of the ladle in circles. Pick the size on the ladle rack; tap the ladle you
    hold to hang it back. A standard pizza takes 2 oz, a New York one 3 oz.
  - The moment the dough is on the bench it can go in the oven: turn to the oven and it comes with you on the peel
    (turn back without loading it and it comes back). Starting the next ticket sends the one on the bench to the shelf
    by the oven.
- **Oven**: drag the pizza off the shelf onto the deck: it goes in on the peel. Drag it out when it is done. To turn
  it, touch its edge: the turning peel slides under and lifts that side. Then push forward or pull back: the lifted
  edge goes where you push it and the pizza pivots (lifted on the left, pushing turns it to the right and pulling to
  the left; lifted on the right, the other way round). While it is held up it browns less underneath. Hold a pizza's
  middle still a moment and the peel takes all of it up to the dome ("doming"): the top and the cheese finish quickly
  and the base stops cooking; let go and it is back down where it was. Wood ovens: put
  it where you like on the floor (hot by the fire, gentler by the mouth), and tap the stack of logs beside the mouth
  when the Oven button says FEED THE FIRE. The flames blister the crust in leopard spots where they hit it: turn the
  pizza as it bakes so every side meets the fire and the spots go all round (left alone, one side spots and then
  scorches); the review notices.
- **Board**: swipe across with an empty hand to slice; anything you pick up goes on wherever you put it (sauce or
  cheese after the oven is judged as uncooked; finishing toppings belong here). Tap the pass behind the board to send
  it out. The bin is at the end of the counter.
- **Prep**: the rail and the tubs. Refill an empty pan from the tubs; when the tubs run out, prep more (you are tied
  up while you do it), let a prep cook or pizzaiolo do it, or 86 the pizzas that need it. Deliveries that turn up
  mid-shift wait here at the back door.

Customers ask for changes ("no basil", "extra mozzarella", "add olives", "well done") and some have allergies:
the ticket becomes its own recipe card, and getting an allergy wrong is serious (refund, a hit to your rating and an
early inspection). Unhappy customers complain at the hatch or the table: remake, refund, free drink or apologise.
Some pay cash and you count out the change. Phone orders are collected later. Regulars come back for their usual and
remember how you treated them. Now and then a food critic eats incognito.

**Evening.** Clean down, make tomorrow's dough, order tomorrow's stock, lock up. Work past midnight and you start late.
Overnight the fridge and dry store climate does its work, pests come in or get caught, out-of-date stock is binned,
and invoices are paid when they fall due.

## Systems

- **Buying by weight.** 71 lines, each in up to five grades (Value to Artisan) and pack sizes, all priced per kg or
  litre. Bigger packs are always cheaper per kg. Flour only comes in 25 kg sacks. Better grades cost more, keep
  differently, taste better and earn bigger tips.
- **Suppliers.** Ten businesses, opening as you level: cash & carry (click and collect at 7), wholesaler, greengrocer,
  butcher, dairy, miller, fishmonger, Italian importer, farm collective, and a packaging, fuel & hygiene merchant.
  Everything is ordered the day before. Each supplier has its own range, grades, pack sizes, delivery days, arrival
  window (later in winter, on Mondays, in summer traffic...), minimum order, delivery fee and payment terms.
  Prices move daily, produce is cheaper in season, and each supplier runs weekly offers.
- **Stock.** Every delivery is a dated lot with a grade and a cost, used in shelf order: anything stacked in front
  first, then oldest first. Out-of-date stock is binned. The fridge, freezer and dry store hold so many litres;
  whatever does not fit when it is put away is wasted. Chilled deliveries left at the back door spoil.
- **Ventilation.** The fridge and dry store each have vents. The fuller a store, the more airflow it needs. Too little:
  the fridge runs warm and food spoils days early, the dry store gets damp and flour goes mouldy. Too much: the fridge
  freezes leaves and soft cheese, and the dry store lets bugs and mice in.
- **Hygiene and pests.** The kitchen and front of house get dirty through service and are cleaned with time and
  chemicals. Pests come in when it is dirty, when the dry store is over-ventilated and in cold weather; pest proofing
  keeps them out. Every premises has a floor plan (`data/floorplans.json`) with the ways mice get in: gaps under
  doors, drains, pipe holes, air bricks. You place each trap on the plan: one flat against a wall close to a way in
  that mice use catches them; one in the open catches almost nothing. Droppings build up where they are getting in.
  Sprung traps need resetting. Mice chew the dry stock and customers who see one leave.
  An inspector visits every couple of weeks and gives a 0-5 hygiene rating that changes footfall; 0 or 1 closes you.
- **Prep.** Toppings have to be prepped before service (grated, sliced, cooked, drained), with a yield and a short
  life once prepped, into 2 and 4 litre tubs that take fridge space and need washing once empty. Doing it by hand
  well is quicker and gives a better yield and a better-looking pizza.
- **The counter.** Every topping comes out of a gastro pan on the counter rail. The rail grows with the prep-station
  upgrades (6 pans on a folding table up to 28 across two marble-top pizza counters); a bigger menu needs a bigger rail.
  An unchilled rail goes back into tubs every night.
- **Recipe cards.** 48 pizzas, each with grams per ingredient on a named dough. The card shows the cost to make
  and the food-cost percentage. Everything you put on a pizza is weighed out of stock as you apply it.
- **The waste log.** The Stores page keeps the last week: each day's food used, what was binned, its share (a
  well-run kitchen keeps it under 3%) and the main reason (pizzas binned, out of date, overproofed dough, frozen in
  the fridge, damp, mice, left out too long, no room, dough mistakes), then the week's total and where it went.
- **The allergen chart.** The Menu page shows the 14 allergens UK law asks you to declare against everything you sell
  tonight, worked out from each ingredient's allergens and the dough it is made on (the gluten-free dough has none).
- **Stock control.** The Stores page has a par sheet (what today and tomorrow need against what you hold and have on
  order) and a usage report (what was used against what the recipe cards allow, and what was binned).
- **Dough.** Six recipes in baker's percentages. Weigh every ingredient, knead, ball. Made the night before;
  binned after three days. Its quality and flour grade carry into every pizza.
- **Ovens.** Electric deck (2 pizzas, even heat) to start, then twin-deck electric, gas (hotter at the back),
  wood-fired (live fire to feed, turn every pizza), and rotating hearths (they turn for you). A wood oven is lit in the
  morning (tap it: about two hours to reach 450 °C) and kept fed; logs catch, burn down and leave coals, the deck is
  hottest by the fire, and each pizza bakes from the spot it sits on.
- **Customers.** Each party judges look, taste, service and value out of 5. Taste is lifted by ingredient grade
  against what your price level promises. Tips depend on all of it. Reviews move your rating, which moves footfall.
- **Pizza boxes.** Boxes come flat. Fold a stack before you open (by hand, four folds a box, or quickly); takeaway
  pizzas and baked sides go into a folded box at the pass. With none folded, one is folded on the spot while the
  customer waits. The kitchen porter or prep cook folds them in the morning, counter staff in quiet moments.
- **Sides, desserts and drinks** (`data/extras.json`). Garlic bread (with or without mozzarella) and a chocolate
  hazelnut pizzetta are made on the bench and baked like a pizza, spread with a ladle of garlic butter or finished
  on the board. A rocket and parmesan salad, tiramisu and ice cream (with a scoop) are plated cold. Drinks need the
  drinks upgrades: cans and bottled water from the fridge, espresso and cappuccino made at the machine, lager and wine
  by the glass, spritz and Negroni at the bar. Customers add them to their order; at a table, dessert is ordered after
  the meal. Each one uses stock you buy (a drinks wholesaler opens at level 3) and can be switched off on the Menu page.
- **Delivery app** (`data/delivery_app.json`, a fictional app called Hungrr). Join from the kiosk on. During service
  orders ping on a tablet: accept them in time or they count as missed. A rider is booked to collect each one, waits a
  short while, and leaves without it if it is not ready. The app keeps 30% of every order, and its rating of you
  (moved by reviews, lateness, missed and cancelled orders) sets how many orders it sends. Counter staff accept
  orders for you, but not when the kitchen is swamped. Pause it on the Front page or from the service screen.
- **Menus.** 14 menus, each run for 14 days and booked in advance.
- **The van** trades at a different pitch each day: high street, business park, farmers' market, taproom, seafront.
- **Weather and what is on in town** (`scripts/weather.gd`). Each day has its weather (sunny, cloudy, rain, a storm, a
  heatwave in summer, a cold snap or snow in winter; it comes in spells) and now and then something on: a market day,
  the big match on TV, a street festival, roadworks outside, a bank holiday, a rival's half-price offer. Rain keeps
  people off the street and has them order in, a heatwave sells cold drinks, a market day fills the street. It is
  fixed by the game's seed, so the phone shows today's and a three-day forecast to make dough for (in the evening,
  tomorrow's); the first week is always fair and quiet. In the 3D kitchen rain falls outside the hatch (and drums on
  the van's roof) and snow drifts down.
- **Staff.** Pizzaioli (portion more accurately as they train, and prep when there is no prep cook), prep cook (checks
  in deliveries, does the prep, preps mid-shift, makes the dough), oven tender, kitchen porter (puts deliveries away,
  keeps the kitchen clean, resets traps), head chef, counter staff, servers (and clean the dining room), drivers,
  host, bartender, general manager (orders tomorrow's stock).
- **Premises.** Van, market kiosk, takeaway shop, pizzeria, high street restaurant, flagship.
- **Utensils and small equipment (KitBox).** Every utensil is bought, one at a time or by the pack, from KitBox, the
  in-game catering-supplies website (`data/equipment.json`, 53 products at typical catering-supplier prices): checkout
  is paid by card and a courier delivers the next working day, free over $50. You own a count of each, everyone working
  at once needs their own, and each one matters:
  portion ladles in every size (1 to 8 oz; see sauce above); a pizza peel to load and pull pizzas (staff wait for one
  if there are too few); a turning peel to turn pizzas in gas and wood ovens; a pizza wheel or rocking cutter (with
  only a knife the slices are ragged); a bench scraper (even dough balls); a rolling pin for thin bases unless a sheeter
  does it; a dough docker (no bubbles in rolled bases); deep pan tins (one per deep-pan pizza from bench to board);
  proving trays (12 dough balls each: no tray space, no dough); an oven brush (no ash on wood-fired bases); an infrared
  thermometer (the exact oven heat); serving boards (dine-in pizzas look better).
  For prep, a chef's knife and the right colour-coded chopping board (green veg, brown roots, white dairy, yellow cooked
  meat, red raw meat, blue fish; the inspector checks), a box or rotary grater (rotary is much quicker), a colander,
  a frying pan or saucepan for cooked prep, a stick blender (sauce takes far longer without one), a mixing bowl (mixing
  dough with no mixer), a measuring jug and scales (without them you weigh by eye), a probe thermometer for cooked food,
  and the purple allergen board and knife (staff rarely get allergy orders wrong with them).
  Gastronorm pans for the counter rail (a new counter needs its own size of pan), a thermometer per fridge and freezer
  (no thermometer, no temperature log), day-dot labels (one per tub; unlabelled tubs fail inspections), mops for the
  kitchen and dining room, spray bottles and cleaning cloths (used up as you clean). Plates, cutlery and glasses (you
  can only seat as many guests as you can lay places for; some get broken), insulated delivery bags (one per driver or
  deliveries arrive cold), and the first aid kit, fire blanket, extinguisher and hand-wash station the inspector checks.
  The KitBox page has a "What you need" tab worked out from your counter, menu and staff.

## Code map

| File | What it does |
| --- | --- |
| `data/*.json` | All game data: ingredients, suppliers, doughs, pizzas, sides/desserts/drinks (extras), menus, venues, floor plans, upgrades and ovens, staff, equipment (KitBox), the delivery app |
| `scripts/data.gd` | Loads the JSON (autoload `Data`) |
| `scripts/stock.gd` | Lots, rotation, the makeline, the back door, storage and ventilation, dough trays, the books (autoload `Stock`) |
| `scripts/market.gd` | Supplier catalogues, prices, baskets, orders and arrival times, invoices, par sheet, the manager's ordering (autoload `Market`) |
| `scripts/day.gd` | The clock outside service, arrivals, prep list, staff morning and close-down work (autoload `Day`) |
| `scripts/hygiene.gd` | Cleanliness, traps, pests, mouse sightings, inspections (autoload `Hygiene`) |
| `scripts/game.gd` | Save file, calendar, money, XP, pitches, menus, upgrades, staff, the night (autoload `Game`) |
| `scripts/art.gd` | Art and sound lookup by key (autoload `Art`) |
| `scripts/pizza_base.gd` | The dough base being opened: press, stretch, rotate, slap, drape, toss, roll, pan, sheet; thickness across it |
| `scripts/skills.gd` | Your hands: milestones from your first base to a chef's pizza, and your rank |
| `scripts/pizza.gd` | One pizza: weighed toppings, bake state, and how a customer judges it |
| `scripts/oven.gd` | Oven heat, fire, deck spots |
| `scripts/service.gd` | A day's trading: customers, tickets, staff, reviews, the day's accounts |
| `scripts/front_scene.gd`, `bench.gd`, `oven_view.gd`, `pizza_draw.gd` | Drawing and touch input for each part of service |
| `scripts/title_screen.gd` | The animated title screen and its chalkboard menu |
| `scripts/hub.gd`, `jobs_page.gd`, `suppliers_page.gd`, `stores_page.gd`, `dough_game.gd` | The management screens |
| `scripts/prep_task.gd`, `clean_task.gd`, `shelf_task.gd` | Prepping, cleaning and unpacking by hand |
| `scripts/rail_view.gd` | The rail of gastro pans above the bench (2D layout) |
| `scripts/fp/fp_world.gd`, `fp_view.gd`, `fp_surface.gd` | The 3D first-person kitchen: room, camera, look, touch, 3D props and job props, and the station surfaces |
| `scripts/fp/pizza_3d.gd`, `shaders/pizza.gdshader` | The pizza in 3D on the bench, in the oven and on the board, built live from its data (dough, sauce, cheese, toppings, browning, cuts, steam) |
| `scripts/fp/kitchen_screen.gd` | Between services in 3D: the jobs you tap in the room, the checklist, the phone with the management screens |
| `scripts/orders.gd` | Order notes and allergies turned into a recipe card per ticket |
| `scripts/checks.gd` | Opening and closing checklists, the temperature log (autoload `Checks`) |
| `scripts/story.gd` | The career: the employer, the crew, shift reviews, promotions, going solo (autoload `Story`) |
| `tools/models/` | The Blender scripts that generate every 3D model into `assets/models/` (see `tools/models/README.md`) |
| `scripts/tutor.gd` | The training days before the first pizzaiolo and first senior shift: Marco's steps, the marker, put the game back after (autoload `Tutor`) |
| `scripts/weather.gd` | Each day's weather and what is on in town, from the game's seed: how many walk in, order in and buy drinks; the forecast (`Weather`) |
| `scripts/equip.gd` | Utensils and small equipment: what you own, what each one does, what you need, KitBox orders and parcels (autoload `Equip`) |
| `scripts/shop_page.gd` | The KitBox catering-supplies website |
| `scripts/galaxy.gd`, `data/galaxy.json`, `tools/galaxy_data.py` | Operation Pizza: the alien races' visits, their gifts and trading posts, the swarm that opens Delphinos Intergalactic |
| `scripts/gravity.gd` | The orbital kitchen's artificial gravity: failures, the lever, things drifting and landing, the fire starving and flaring |
| `scripts/stars.gd` | Overcooked-style stars for the Intergalactic levels: targets by player count, Assist mode, unlocking |
| `scripts/coop.gd` | Co-op over the Wi-Fi: hosting, joining, finding a host, players' hands acting on the host's rules, the kitchen's state |
| `scripts/trap_task.gd`, `fold_task.gd` | Laying traps on the floor plan, folding boxes by hand |
| `scripts/kit.gd`, `main.gd`, `meter.gd` | UI helpers, screen switching, gauges |

`web-prototype/` holds the first HTML version, kept for reference only.
