# Tests

Bots that play the real game and check it behaves. Each one loads the game's autoloads (and the main scene, when it
needs the screen), plays by calling the same methods a touch would, and checks what must hold. They need Godot 4.7
and a display; `run.sh` gives them a virtual one with `xvfb-run`.

```
tests/run.sh                      # all of them, quickest first
tests/run.sh day look_stick       # just these (the name is the part after test_)
GODOT=~/Godot_v4.7.2 tests/run.sh   # a Godot binary that is not on the PATH
```

Each bot's log and screenshots go to `tests/out/<name>/` (not committed). A bot passes when it exits 0, its last line
is `PASS: n checks, 0 failed`, and the log has no script errors or engine errors from our code (Godot's own leak
warnings at exit are ignored). A failure prints the checks that failed and the errors.

| Test | What it plays | About |
| --- | --- | --- |
| `stores` | The rules without the screen: bulk pricing, the prep list, ordering (minimums, delivery windows), fridge and dry-store vents, deliveries and rotation, mice, the inspector, traps | 5 s |
| `kitbox` | Equipment and the KitBox site: the starting kit, boards and knives for prep, cloths, checkout and the parcel, every phone page | 10 s |
| `pace` | The pace in Settings: Real by default, an eight-hour shift up to closing on a clock 16 times as fast in the van (30 minutes) and 12 in the big restaurant (40); the oven cards' times (electric decks twice as quick); tapped Fast (15 minutes), tapped again Real; five quick taps find the full shift (eight real hours, the electric deck at its true speed, more people, the clock 1:1 in service); in a real service the clock runs 16 minutes a minute, the electric deck bakes in about 80 s, the queue waits minutes, a wood-fired pizza takes 60-90 s and a log burns for minutes. All the other bots play at the quick test pace (`Day.pace_override`) | 10 s |
| `wood_oven` | The wood oven's physics: the fire, the dome, the deck, pizzas baking faster by the fire and charring unless turned, leopard spots on one side unturned and all round turned (few by the mouth), feeding it, lighting it in the morning | 5 s |
| `deck_ovens` | The deck ovens at real size: the compact electric (deck 680 x 385, 2 pizzas), the twin-deck (680 x 705, 2 x 2) and the gas deck (920 x 705, 3 x 2): the game lays its deck where the models build it, each pizza 30 cm, every spot on the deck and none overlapping, a pizza slid in goes to the nearest spot, from the oven station you see the back of every pizza through the low mouth, the waiting pizzas on the landing, its own door between services, it fits between the side counter and the freezer; screenshots of each full and shut | 35 s |
| `peel` | The turning peel in a wood oven in 3D: touching the edge lifts that side (it tilts up in 3D), pushing turns it right and pulling left (the other way lifted on the right), lifted it browns less underneath, its middle held still takes it up to the dome (the top finishes quicker, the base stops, back down where it was), turned every second it leopard-spots all round and the review says so | 15 s |
| `dough` | Opening a base by hand in 3D with real touches: a fingertip presses it, a flick outward from the crust slaps it (the crust kept), two fingers held still lift it onto your knuckles (it rises in 3D), turning them stretches it evenly, turning and flicking off tosses it spinning (up in 3D with its shadow, down bigger and rounder, caught by a finger; caught on two it is back on your knuckles and thrown again), no turn flops, gently let go sets it down, a thin base spun too fast tears (a hole, and the review says so); thickness: pressed out evenly it is even, a fingertip working the middle leaves it thin there and thick round it (the review says so), on your knuckles it evens out, keep on at one spot and it goes through; flour: the ball comes floured, worked a while it sticks (and you are told), stuck it thins more readily, the tub dusts it, too much burns under it (the review says so) | 2-3 min |
| `crust` | The crust made learnable: Marco's tip on a new style, green all round when right, a press on the crust flattens it a little at a time, amber then red, his line says where, a finger run along the edge mends it without pressing, his check line | 15 s |
| `skills` | Your hands: a beginner at first; a base slapped, tossed, caught and tossed again, round and even, earns six milestones (a pizzaiolo); a base counts once; a poor one breaks a run, five good ones in a row; leopard spots all round and a chef's look: Chef's hands; a word when you earn one; kept in the save; on the phone | 10 s |
| `traps` | Pest control on the floor plan: traps by the entry points catch more, droppings, laying a trap on the plan | 5 s |
| `boxes` | Folding pizza boxes by hand, in order | 5 s |
| `people` | The people move: every customer, the rider and the crew is one skinned mesh on the animation library's skeleton (its 65 bones and a mouth), in a few draw calls; the shared moves play on all of them (feet on the floor, walking left foot then right, sitting with the hips at the knees, the phone at the head) with a screenshot of the cast in each; in a dining-room service: a customer walks in facing the way they go, orders at the counter talking and looking at you, nods, folds their arms when kept waiting; a party of three walks to a table and each sits on a chair; ready to order one turns their head to you; eating, a bite brings the hand to the mouth; they get up and walk out, and are gone; a takeaway takes its pizza and carries the box out in both hands; the rider waits on the phone | 1 min |
| `kitchen` | The realistic kitchen in a dining-room service: the wood oven at real size (a round deck 1.2 m across, 1.05 m up behind the mouth, a pizza 30 cm), the steel, tiles, marble and oak carry their texture maps (surface normals, metal), the room's reflection probe, the AgX tonemap with colours as they are; the rail's pans hold their food (toppings in pieces, the sauce a glossy bed); a screenshot of every station, the rail, the counter's steel, the tiled wall and the canopy | 45 s |
| `look_stick` | The look stick: turn, settle on a station, stay put elsewhere, tap to recentre | 25 s |
| `phone_look` | Looking with the phone (a fake gyroscope): turning to a station puts you there without snapping, a glance does not count, the view holds still while a thumb works, the station buttons face you to a station; each thumb a hand: the left thumb presses the dough while the right scatters the cheese, the held topping shows in its hand, the put-down button under that thumb, the thumb that taps a pan holds it | 25 s |
| `pad` | A game controller (a stand-in): the sticks move the hands, a trigger on a pan picks it up with that hand, the left hand presses the dough while the right spreads the cheese, a stick click lets go, both triggers held still lift the dough, steering the sticks turns it, letting go with the sticks pushed tosses it, the stick snapped outward from the crust slaps it, the shoulders turn to the next station; on the 2D screens: the Phone button in the top bar, putting the phone away, scrubbing a cleaning sheet; a dialog focuses its main button; a touch puts the hands away; the title's menu with the rings | 40 s |
| `vr` | Phone VR with a stand-in headset: two eyes an eye's width apart into the kitchen, the screens on a panel, the head turning (and tilting) the view at once, turning to a station, the game moving you on not turning you, the shoulders and Start, into service, the viewer's button as your right hand, a dialog where you look, leaving VR, the title on the panel in a quiet room, looking at New game and clicking it with the viewer's button | 25 s |
| `ar` | AR with a stand-in phone: walking and crouching move you, turning to a station, Start puts you back, the camera mode (camera picture behind, walls gone), AR in a VR viewer, AR off | 30 s |
| `quest` | The Quest with a stand-in headset: VR from the start, the headset's camera is the game's head, walking, the rigged hands (on the controllers palm-in round the handles, the trigger curling the index finger, the grip a fist; tracked hands following the fingers, open and in a fist), the thumbstick turns, a fingertip presses the dough and lifts off, a pinch at the cheese pan, both fingertips at once (cheese and dough), B puts down, standing the bench at its real height for a tall player and seated at a desk's height, both fingertips held still lift the dough (up where your hands hold it), turning your hands stretches it and throwing it up tosses it, hands under it catch it, lowered to the marble it is set down, nothing flat in a headset (no phone, no buttons over the kitchen or the service), the paperwork rack: a hand closed on the diary takes it out in that hand, it moves with the hand, a fingertip of the other hand pokes its "Put it back", taken out again and let go it goes back; Marco's words in the room and A carrying on; the recipe card in its holder; a message as words in the room; looking round at the oven; buzzing; a question on a clipboard within reach, a ring near its button and a poke answers it; passthrough for the kitchen in your room, the title by pointing; sounds placed in the room (the bell at the pass, the fire at the oven, a tap at your hand) | 25 s |
| `grab` | Grabbing with the whole hand in a headset: the peel from its stand (its blade under the pizza on the landing takes it on, the trigger slides it off over the deck where the blade is, slid under it again it comes out, onto the cutting board, the peel back on its stand; the turning peel lifts a pizza's left side, pushed forward it turns right, pulled back left, lifted away it is set down, slid on in under the middle and raised it is up at the dome, lowered it is down; the pizza wheel from behind the board, rolled across the pizza (the wheel turning) and lifted, cuts it); the ladle itself from its hook (dipped in the sauce pan it scoops, touched to the pizza it pours, circled it spreads, let go it hangs back up); the grip at the cheese pan takes a handful (the hand a fist round it), opened over the pizza it drops there, opened elsewhere it goes back; a handful of flour dusts the bench; a log let go at the oven's mouth goes on the fire; the wall phone's handset (the grip takes it off the hook and answers; away from your ear the call waits, at your ear it goes on and the voice comes from it; let go away from the phone it drops onto the trays, off the hook; put back early the caller is lost; heard out they order, then the dial tone); a tracked hand's fist grabs too | 80 s |
| `controls` | Look speed and invert, the stick on the right with bigger buttons, the put-down button (on screen), cut assist, a burning pizza pulsing the Oven button, the performance overlay, Graphics: Low | 40 s |
| `clock` | The clock above the hatch: its hands keep time; tapped like a finger, it clocks you in (opens), asks before clocking out early in service, and clocks you out at night (locks up); the on-screen time is only a readout | 20 s |
| `telephone` | The wall telephone on a screen: a tap on the ringing phone lifts the handset to your ear (in the corner of your view, its coiled cord running back) and you have answered; the caller's voice is on the line; heard out, they order and it goes back by itself; a tap on it while they talk hangs up (they are gone); nobody calling, the dial tone; busy with something else it stays put; Hang up on the busy card loses them too | 35 s |
| `smartphone` | The phone in your hand: the Phone button takes it out and it slides up; a frame, the status bar (time, signal, battery); a home screen of apps, a badge with the jobs left; an app opens with a real tap (a click and a buzz), its back arrow and the home bar (tapped or swiped up) go home; tap round it or Put the phone away; a job in the kitchen opens its app; in the story the boss's apps are locked | 15 s |
| `sound` | Every sound the code asks for exists and loads; the fire crackles by a lit wood oven and the room hums, both fade when you leave the kitchen; the music plays on the title and between services, not in service; mute silences everything; vibration follows its setting; a pizza starting to burn is announced once | 20 s |
| `weather` | Each day's weather fixed by the seed, the first week calm, snow only in winter and heat only in summer, spells, events now and then, the three-day forecast; rain means fewer walk in and more order in, a heatwave sells drinks, a market day fills the street, a storm on match night fills the app; the phone's Today and Forecast lines and tomorrow's in the evening; rain falling outside the hatch and heard, snow drifting down | 15 s |
| `senior_training` | The senior's training day: every back-of-house job moves Marco's guide on, and it finishes | 1 min |
| `day` | A whole day in the van in 3D: the morning jobs, a full service shaped by touch, the phone, a complaint, the evening, dough, locking up, the next delivery | 1-2 min |
| `day_2d` | The same day in the classic 2D layout | 1-2 min |
| `day_wood` | The same day with a wood oven | 1-2 min |
| `first_week` | The story's first week with Marco: who does what each day, busier each day, the promotion | 10-12 min |

## Writing one

Make `tests/test_<name>.gd`:

```gdscript
extends "res://tests/bot.gd"
## What this plays, in a sentence or two.

func run() -> void:
	G.new_game()                      # the autoloads are G, S (Stock), D (Data), Dy (Day), H (Hygiene),
	await open_game()                 # M (Market), E (Equip), St (Story), T (Tutor); m is the main scene
	m.show_hub("home")
	await frames(10)
	check(G.s.day == 1, "a new game starts on day 1", G.s.day)
	await shot("home")                # tests/out/<name>/home.png
```

`await until(func(): return x, seconds)` waits for something that follows a short delay in the game (a station
picked after you look at it for a moment) without guessing how long a frame takes on a slow machine.
`check(ok, what, got)` records a check and prints `got` beside it, so a failure says what happened. Check what must
always hold (a pizza by the fire bakes faster than one by the mouth), not exact numbers that tuning will change. A
variant of another test can extend it and change a setting before calling `super()` (see `test_day_2d.gd`).
Add the name to `ORDER` in `run.sh` to place it in the run; tests not listed run last.
