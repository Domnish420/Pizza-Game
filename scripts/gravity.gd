class_name Gravity
extends RefCounted
## Artificial gravity in Delphinos Intergalactic, the orbital kitchen (Operation Pizza).
##
## The station's gravity generator fails now and then in service. It spins down in about a second, and the kitchen
## floats. Pull the lever on the wall and it comes back gently (a jerk-free ramp over SOFT_UP seconds), so whatever
## floated comes down slowly where it drifted to. Leave it, and after `slam_after` seconds the backup generator
## catches it hard: gravity snaps back in a tenth of a second, overshoots to SLAM_PEAK g and settles, and everything
## in the air lands at speed.
##
## The physics, as it is:
## - Weightless, nothing is pushed off its surface: a thing at rest stays at rest. What moves it is the air. The
##   station has no rising hot air (no weight, no buoyancy), so its air is the fans': a draft of about a tenth of a
##   metre a second toward the extraction hood (`draft`, in metres a second along the bench, across it, and up).
## - Drag pulls each loose thing toward the air's speed, F = 1/2 rho Cd A v^2, so light flat things (a basil leaf)
##   catch the draft in a second or two and a dough base takes most of a minute (`tau`).
## - Friction needs weight (mu m g), so weightless, a dry thing on a dry surface slides and lifts with the draft.
##   A piece sat in wet sauce is held by the sauce's surface tension (about 0.05 N a metre of its edge), far more than
##   the draft's drag on it (thousandths of that), so sauced toppings stay on the base and go wherever the base goes.
## - Coming back down: from height h under a ramp to g over T seconds an object lands at g t^2 / 2T (t from
##   h = g t^3 / 6T): from 5 cm under the lever's ramp about a third of a metre a second; under the slam, sqrt(2 g h),
##   over a metre a second. Landing it bounces (restitution `bounce`) and, with weight back, friction stops it.
## - Fire needs gravity: a flame's fresh air is drawn in by its hot gases rising. Weightless, the flame goes round,
##   blue and starved, burning on what oxygen diffuses to it (ZERO_G_FIRE of its heat). The hot logs keep giving off
##   gas that does not burn; when gravity comes back the air rushes in and it all goes up at once (`fire()`).

const G0 := 9.81              # m/s^2
const RHO := 1.2              # air, kg/m^3
const SPIN_DOWN := 1.0        # seconds for the generator to run down
const SOFT_UP := 3.0          # seconds the lever's ramp takes
const SLAM_UP := 0.1          # seconds the backup takes to catch it
const SLAM_PEAK := 1.5        # g, the backup's overshoot
const SLAM_SETTLE := 0.25     # seconds for the overshoot to die away
const SAUCE_HOLD := 0.05      # N per metre of a piece's edge: wet sauce's surface tension
const ZERO_G_FIRE := 0.15     # a weightless flame's heat, of its heat in gravity
const FIRE_TAU := 2.0         # seconds a flame takes to starve (or to recover)
const FLARE_TAU := 1.5        # seconds the unburnt gas takes to burn off when the air comes back
const GAS_LEAK := 8.0         # seconds: the extraction drawing the unburnt gas out of the oven
const FLOOR_H := 0.9          # metres from the bench to the floor

var g := 1.0                  # the kitchen's gravity now, in g
var state := "on"             # on, down (running down), off, soft (the lever's ramp), slam (the backup)
var t := 0.0                  # seconds in this state
var slam_after := 10.0        # seconds weightless before the backup catches it (shorter on harder levels)
var mean_gap := 90.0          # seconds between failures, on average (0 = it never fails)
var next_fail := -1.0         # seconds until the next failure (-1 = not scheduled)
var draft := Vector3(0.08, 0.0, 0.04)
var things := []              # the loose things being followed (see `add`)
var air := 1.0                # the oven fire's share of its heat
var unburnt := 0.0            # the fire's gas that has not burnt, in seconds of its full heat
var flare := 0.0              # extra heat from that gas burning now, in shares of its full heat
var rng := RandomNumberGenerator.new()
var pulled := 0               # times the lever has been pulled
var slams := 0                # times the backup caught it hard

func _init(rng_seed: int = 0) -> void:
	if rng_seed != 0: rng.seed = rng_seed

## seconds for drag to bring a thing of this mass (kg) and area (m^2) to the speed of air moving at v (m/s)
static func tau(m: float, a: float, v: float, cd: float = 1.17) -> float:
	return m / maxf(0.5 * RHO * cd * a * absf(v), 1e-9)

## how far a thing at rest drifts in t seconds in air moving at v, drag bringing it up to speed in tau
static func drift(secs: float, v: float, tau_s: float) -> float:
	return v * (secs - tau_s * (1.0 - exp(-secs / maxf(tau_s, 1e-6))))

## the speed something lands at from height h when gravity ramps from nothing to `peak` g over `ramp` seconds
## (falling during the ramp: h = g t^3 / 6T; past it, the ordinary fall)
static func land_speed(h: float, ramp: float, peak: float = 1.0) -> float:
	var gg := peak * G0
	if ramp <= 0.0: return sqrt(2.0 * gg * h)
	var t1 := pow(6.0 * ramp * h / gg, 1.0 / 3.0)
	if t1 <= ramp: return gg * t1 * t1 / (2.0 * ramp)
	var h_ramp := gg * ramp * ramp / 6.0
	var v_ramp := gg * ramp / 2.0
	return sqrt(v_ramp * v_ramp + 2.0 * gg * (h - h_ramp))

## a piece of topping: its mass (kg) and how thin it is (m) give its area
static func piece_area(m: float, thick: float = 0.0025) -> float:
	return m / (1000.0 * thick)

## does wet sauce hold a piece of this mass and area against air moving past it at v?
static func held(a: float, v: float, cd: float = 1.17) -> bool:
	var edge := 2.0 * PI * sqrt(a / PI)
	return SAUCE_HOLD * edge > 0.5 * RHO * cd * a * v * v

# ---------- the generator ----------

func weightless() -> bool:
	return g < 0.3

func fail() -> void:
	if state != "on": return
	state = "down"
	t = 0.0

## the lever on the wall: brings gravity back gently, if it is off
func pull_lever() -> bool:
	if state != "down" and state != "off": return false
	state = "soft"
	t = 0.0
	pulled += 1
	return true

func _schedule() -> void:
	next_fail = -1.0 if mean_gap <= 0.0 else maxf(20.0, -mean_gap * log(maxf(rng.randf(), 1e-6)))

func step(dt: float) -> void:
	t += dt
	match state:
		"on":
			g = 1.0
			if mean_gap > 0.0:
				if next_fail < 0.0: _schedule()
				next_fail -= dt
				if next_fail <= 0.0:
					fail()
					next_fail = -1.0
		"down":
			g = maxf(0.0, 1.0 - t / SPIN_DOWN)
			if g <= 0.0:
				state = "off"
				t = 0.0
		"off":
			g = 0.0
			if t >= slam_after:
				state = "slam"
				t = 0.0
				slams += 1
		"soft":
			var x := clampf(t / SOFT_UP, 0.0, 1.0)
			g = x * x * x * (x * (x * 6.0 - 15.0) + 10.0)     # smootherstep: no jerk at either end
			if x >= 1.0: _back()
		"slam":
			if t < SLAM_UP: g = SLAM_PEAK * t / SLAM_UP
			else: g = 1.0 + (SLAM_PEAK - 1.0) * exp(-(t - SLAM_UP) / SLAM_SETTLE)
			if t > SLAM_UP + 5.0 * SLAM_SETTLE: _back()
	_fire(dt)
	for th in things: _move(th, dt)

func _back() -> void:
	state = "on"
	t = 0.0
	g = 1.0
	_schedule()

# ---------- the fire ----------

## the fire's heat now, as a share of its heat in gravity: starved weightless, and the unburnt gas flaring on top
## when gravity comes back
func fire() -> float:
	return air + flare

func _fire(dt: float) -> void:
	var want := ZERO_G_FIRE if weightless() else 1.0
	air += (want - air) * (1.0 - exp(-dt / FIRE_TAU))
	if weightless():
		unburnt += (1.0 - air) * dt * 0.6          # the hot logs keep giving off gas; most of it is not burning,
		unburnt *= exp(-dt / GAS_LEAK)              # and the extraction draws some of it off
		flare = 0.0
	else:
		var burn := unburnt * (1.0 - exp(-dt / FLARE_TAU))
		unburnt -= burn
		flare = burn / dt if dt > 0.0 else 0.0     # (seconds of full heat burnt per second: a share of its heat)

# ---------- loose things ----------

## follow a loose thing: `m` kg, `a` m^2 facing the air, at `p` (metres from its home, z up from the surface it sits
## on), held by wet sauce or not, on a surface that reaches `edge` metres from its home (beyond it, it falls further:
## `drop` metres, off the bench to the floor or off a pizza onto the bench)
func add(id: String, m: float, a: float, p: Vector3 = Vector3.ZERO, stuck: bool = false, edge: float = 1e9, drop: float = 0.0) -> Dictionary:
	var th := {"id": id, "m": m, "a": a, "p": p, "v": Vector3.ZERO, "stuck": stuck, "edge": edge, "drop": drop,
		"up": false, "off": false, "hit": 0.0, "landed": true}
	things.append(th)
	return th

func thing(id: String) -> Dictionary:
	for th in things:
		if th.id == id: return th
	return {}

func _move(th: Dictionary, dt: float) -> void:
	var p: Vector3 = th.p
	var v: Vector3 = th.v
	var floor_z := -float(th.drop) if th.off else 0.0
	var resting: bool = p.z <= floor_z + 1e-4 and v.z <= 1e-4
	if th.stuck and resting and not th.off: return            # held in the sauce, it goes where its base goes
	# drag toward the draft (linearised over the step, so it is stable for the lightest things)
	var rel: Vector3 = draft - v
	var k := 0.5 * RHO * 1.17 * float(th.a) * rel.length() / float(th.m)
	v = draft - rel * exp(-k * dt)
	var gz := g * G0
	if resting and gz > 0.0:
		var stop := 0.6 * gz * dt                                  # friction, mu 0.6, with weight on it
		var hv := Vector2(v.x, v.y)
		hv = hv.move_toward(Vector2.ZERO, stop)
		v = Vector3(hv.x, hv.y, maxf(v.z - gz * dt, 0.0))
	else:
		v.z -= gz * dt
	p += v * dt
	if p.z > floor_z + 1e-3:
		th.up = true
		th.landed = false
	if not th.off and Vector2(p.x, p.y).length() > float(th.edge) and float(th.drop) > 0.0:
		th.off = true                                              # past the edge: it comes down further
		floor_z = -float(th.drop)
	if p.z <= floor_z and v.z < 0.0:
		var speed := -v.z
		if not th.landed: th.hit = maxf(float(th.hit), speed)
		p.z = floor_z
		v.z = speed * 0.15 if speed > 0.3 else 0.0                # a little bounce, wet food barely any
		v.x *= 0.5
		v.y *= 0.5
		th.landed = true
	th.p = p
	th.v = v

## everything back on its surface and still?
func settled() -> bool:
	if g < 0.99: return false
	for th in things:
		if th.p.z > (-float(th.drop) if th.off else 0.0) + 1e-3 or Vector3(th.v).length() > 0.01: return false
	return true

# ---------- a pizza ----------

## follow a raw pizza through a failure: its base on its surface (`edge` metres to the edge of the bench, peel or
## shelf from its centre), and each placed piece on it, held if it sits in sauce
func add_pizza(pz, edge: float) -> void:
	var r := 0.15
	var m := 0.26
	for tp in pz.tops: m += float(Data.ING[tp.t].get("piece", 3.0)) / 1000.0 if Data.ING.has(tp.t) else 0.003
	add("pz%d" % pz.id, m, PI * r * r, Vector3.ZERO, false, edge, FLOOR_H)
	var R := maxf(float(pz.base.mean_r()) if pz.base else 1.0, 0.01)
	for i in pz.tops.size():
		var tp: Dictionary = pz.tops[i]
		var g_piece: float = float(Data.ING[tp.t].get("piece", 3.0)) / 1000.0 if Data.ING.has(tp.t) else 0.003
		var leaf: bool = Data.ING.has(tp.t) and Data.ING[tp.t].get("cat", "") == "herb"
		var a := piece_area(g_piece, 0.0003 if leaf else 0.0025)
		var at := Vector3(float(tp.x) / R * r, float(tp.y) / R * r, 0.0)
		add("pz%d.%d" % [pz.id, i], g_piece, a, at, _sauced(pz, tp) and held(a, draft.length()), r, 0.0)

func _sauced(pz, tp: Dictionary) -> bool:
	if pz.sauce == "" or pz.cells.is_empty(): return false
	var best := -1
	var bd := 1e9
	for i in pz.cells.size():
		var dd: float = Vector2(pz.cells[i]).distance_to(Vector2(tp.x, tp.y))
		if dd < bd:
			bd = dd
			best = i
	return float(pz.sauce_amt.get(best, 0.0)) > 0.3

## once it has all come down: how the pizza fared. The base on the floor is lost; toppings that came down off it are
## lost (grams off the pizza, a mess on the bench); a base that landed hard is knocked out of shape.
func pizza_fate(pz) -> Dictionary:
	var base: Dictionary = thing("pz%d" % pz.id)
	var out := {"floor": false, "lost": [], "hit": 0.0, "moved": 0.0}
	if base.is_empty(): return out
	out.floor = base.off
	out.hit = base.hit
	out.moved = Vector2(base.p.x, base.p.y).length()
	for i in pz.tops.size():
		var th: Dictionary = thing("pz%d.%d" % [pz.id, i])
		if th.is_empty() or th.stuck: continue
		var rel := Vector2(th.p.x - base.p.x, th.p.y - base.p.y) if not th.off else Vector2(1e9, 0)
		if th.off or rel.length() > 0.15: out.lost.append(i)
	return out
