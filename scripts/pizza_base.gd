class_name PizzaBase
extends RefCounted
## The shape of a dough base while it is being opened out on the bench.
##
## The dough is an outline of NS sectors around its centre. Each sector has:
##   r    how far the dough reaches (bench units)
##   rim  how wide the still-puffy, unpressed edge is. A ball starts all rim; pressing flattens it from the middle out.
## The dough has a fixed weight, so the bigger you open it the thinner it gets. Across the middle (inside the crust)
## it is thicker or thinner in places: `thk`, NR rings out from the centre in each sector, 1 = the average. Working one
## spot thins it there and pushes the dough outward (pressed through, it tears); stretching thins it along the pull;
## its own weight on your knuckles, a toss, the pin and the sheeter even it out.
##
## How it gives depends on the ball (`give`): fridge-cold dough is tight and springs back, so every stretch gains a
## third of what a tempered ball's does and a toss hardly opens it; at 15 °C and up it opens freely. Over-proved dough
## is slack: it gives too easily, goes thin in patches and a fingertip or a spin goes through it sooner. A ball on its
## last day in the fridge gives a little more than a young one and is a little weaker.
##
## Techniques are the methods below. Each one only edits r / rim / rot (and tears), so new ones can be added here and
## called from Bench without touching anything else. Every technique is there from the first day, for anyone: none is
## locked, none is the right one. What counts is the base you end up with (round, the right size, an even thickness,
## the crust you want, no holes), however you got there; a chef gets there quicker and better.
##   press()    fingertips, one finger: flattens where you press and pushes the gas out to the rim
##   stretch()  one hand pulling outward while the other holds: use it once per finger of a two-finger spread
##   rotate()   turning the dough on the bench
##   drape()    lifted on your knuckles and turned: gravity stretches it evenly, the thick parts most; keeps the crust
##   slap()     the Neapolitan slap: flipped over the back of your hand and slapped down further out; keeps the crust
##   toss()     thrown up spinning: it spreads out evenly; too little spin and it flops, too much for how thin it is
##              and it tears
##   roll()     a pass of the rolling pin: lengthens along the pin's travel and flattens the rim
##   pan()      pushing dough out to the wall of a pan
##   sheet()    one pass through a dough sheeter

const NS := 24
const NR := 5            # rings across the middle, from the centre to the inside of the crust
const THROUGH := 0.22    # thinner than this against the average and a fingertip goes right through
const STICKY := 0.12     # less flour than this and it sticks to the marble: it thins and tears more readily
const BURNS := 1.3       # more than this and the extra burns on the oven floor under it: bitter
const DUST := 0.45       # a dusting of flour on the bench

var r := []
var rim := []
var rot := 0.0
var R := 106.0          # target radius, bench units
var crust := 14.0       # target rim width, bench units
var mass := 260.0       # grams
var cm := 0.14          # real centimetres per bench unit
var method := "hand"    # hand / roll / press
var max_r := 1.15       # how far past the target it will go before it would tear
var tears: Array = []   # where it has torn through: Vector3(angle round the dough, how far out (0 centre .. 1 the
                        #   crust), how big (1 a toss's tear)), turning with the dough: holes in the base
var thk := []           # NS * NR (sector i, ring j at i * NR + j): how thick the middle is there against its average
var lifted := false     # off the bench, on your knuckles (to drape it, or to toss it)
var air := 0.0          # seconds still in the air after a toss
var air0 := 0.0         # how long that toss is in the air in all
var spin := 0.0         # how fast it is turning, in turns a second (lifted or in the air)
var last := ""          # the last toss's verdict: "stretched", "flop", "tore" ("" none yet)
var flour := 0.6        # how floured it is: the ball comes dusted, working it uses it up, dusting the bench adds more
var used := {}          # the techniques it has been opened with ("slap", "drape", "toss": true) (Skills)
var catches := 0        # times it was caught on your knuckles after a toss
var recorded := false   # Skills has counted it (once, as it goes to the oven)
var temp := 18.0        # the ball's temperature (°C): straight from the fridge about 3, tempered 15 and up
var over := 0.0         # how over-proved it is (0 none, 1 well over)
var ripe := 0.0         # how far through its days in the fridge the ball is (0 its first usable day .. 1 its last):
                        #   the longer the cold prove, the more the gluten relaxes: it gives more, and is a little weaker
var hold_h := 0.12      # how high it is held above the bench when lifted (metres): on your knuckles, or in a headset
                        #   where your real hands hold it; a toss goes up from there and comes down there

func _init(d: Dictionary) -> void:
	R = float(d.R)
	method = d.shape
	mass = float(d.ball)
	cm = float(d.size_cm) / (2.0 * R)
	crust = float(d.crust_cm) / cm
	var r0: float = R * (0.5 if method == "press" else 0.42)
	for i in NS:
		r.append(r0)
		rim.append(r0)
	for c in NS * NR: thk.append(1.0)

# ---------- how it handles ----------
## how readily it gives when worked, against a tempered ball (1): a third at fridge-cold, more when over-proved
func give() -> float:
	return clampf(0.35 + (temp - 4.0) * 0.06, 0.35, 1.0) * (1.0 + 0.3 * minf(over, 2.0)) * (1.0 + 0.15 * ripe)

## thinner than this against the average and it goes right through (over-proved dough is weaker)
func through() -> float:
	return THROUGH + 0.07 * minf(over, 2.0) + 0.03 * ripe

## the dough's state in a few words ("" when it is as it should be)
func feel() -> String:
	if over >= 0.5: return "over-proved: slack and weak, it tears easily"
	if temp < 9.0: return "fridge-cold: tight, it springs back"
	if temp < 15.0: return "still cool: a little tight"
	return ""

# ---------- reading the shape ----------
func _ang(i: int) -> float:
	return i * TAU / NS + rot

func _lerp_at(arr: Array, ang: float) -> float:
	var f := fposmod((ang - rot) / TAU, 1.0) * NS
	var i := int(f) % NS
	var k: float = f - floor(f)
	return arr[i] * (1.0 - k) + arr[(i + 1) % NS] * k

func rad_at(ang: float) -> float:
	return _lerp_at(r, ang)

func rim_at(ang: float) -> float:
	return min(_lerp_at(rim, ang), rad_at(ang))

## the outline as points around (0,0); k scales it, inset pulls it in by the rim (for the crumb inside the crust)
func outline(k: float = 1.0, inset: float = 0.0, n: int = 72) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n:
		var a := i * TAU / n
		var rad: float = rad_at(a)
		if inset > 0.0: rad = max(rad - max(rim_at(a), 3.0) * inset, 0.0)
		pts.append(Vector2.from_angle(a) * rad * k)
	return pts

func mean_r() -> float:
	var t := 0.0
	for x in r: t += x
	return t / NS

func mean_rim() -> float:
	var t := 0.0
	for i in NS: t += min(rim[i], r[i])
	return t / NS

func area_cm2() -> float:
	var a := 0.0
	for i in NS:
		a += 0.5 * r[i] * r[(i + 1) % NS] * sin(TAU / NS)
	return a * cm * cm

func diameter_cm() -> float:
	return 2.0 * mean_r() * cm

## average thickness in millimetres (dough is close to 1 g per cubic centimetre)
func thickness_mm() -> float:
	return mass / max(area_cm2(), 1.0) * 10.0

func crust_cm() -> float:
	return mean_rim() * cm

func target_thickness_mm() -> float:
	return mass / (PI * R * R * cm * cm) * 10.0

# ---------- flour ----------
## the bench dusted with flour under it
func dust() -> void:
	flour = minf(flour + DUST, 2.2)

## too little flour: it sticks to the marble
func sticky() -> bool:
	return flour < STICKY

func _use_flour(k: float) -> void:
	flour = maxf(flour - k, 0.0)

# ---------- how thick it is across the middle ----------
## how much of the middle ring j is (rings further out are bigger)
func _ring_w(j: int) -> float:
	return (j + 0.5) / NR

## how far the middle reaches at an angle (inside the crust)
func inner_at(ang: float) -> float:
	return maxf(rad_at(ang) - rim_at(ang), 0.0)

## where cell (i, j) sits (dough-local, as the outline)
func cell_pos(i: int, j: int) -> Vector2:
	var a := _ang(i)
	return Vector2.from_angle(a) * inner_at(a) * _ring_w(j)

## how thick it is at an angle and a distance out (u: 0 the centre .. 1 the inside of the crust), against the average
func thick_at(ang: float, u: float) -> float:
	var f := fposmod((ang - rot) / TAU, 1.0) * NS
	var i := int(f) % NS
	var i2 := (i + 1) % NS
	var k: float = f - floor(f)
	var g := clampf(u * NR - 0.5, 0.0, NR - 1.0)
	var j := mini(int(g), NR - 1)
	var j2 := mini(j + 1, NR - 1)
	var l: float = g - j
	return lerpf(lerpf(thk[i * NR + j], thk[i * NR + j2], l), lerpf(thk[i2 * NR + j], thk[i2 * NR + j2], l), k)

## keep the average at 1
func _norm() -> void:
	var m := 0.0
	var sw := 0.0
	for i in NS:
		for j in NR:
			m += thk[i * NR + j] * _ring_w(j)
			sw += _ring_w(j)
	m /= sw
	if m <= 0.001: return
	for c in thk.size(): thk[c] /= m

## evened out by k (0 none .. 1 all even)
func _even_out(k: float) -> void:
	k = clampf(k, 0.0, 1.0)
	if k <= 0.0: return
	for c in thk.size(): thk[c] = lerpf(thk[c], 1.0, k)

## worked thinner round p (dough-local) within rad, by k: the dough goes elsewhere, some of it into the next ring
## outward; where it goes right through it tears. True if it did.
func _thin(p: Vector2, rad: float, k: float) -> bool:
	var hole := -1
	for i in NS:
		for j in NR:
			var dist := cell_pos(i, j).distance_to(p)
			if dist >= rad: continue
			var c := i * NR + j
			var take: float = thk[c] * k * (1.0 - dist / rad)
			thk[c] -= take
			if j < NR - 1: thk[c + 1] += take * 0.3 * _ring_w(j) / _ring_w(j + 1)    # (some of it pushed outward)
			if thk[c] < through():
				if hole < 0 or thk[c] < thk[hole]: hole = c
				thk[c] = through() + 0.15
	_norm()
	if hole < 0: return false
	# one hole where it went through (none more if there is one there already)
	var i0 := floori(float(hole) / NR)
	var at := cell_pos(i0, hole % NR)
	for h in holes():
		if (h[0] as Vector2).distance_to(at) < R * 0.15: return false
	tears.append(Vector3(i0 * TAU / NS, _ring_w(hole % NR), 0.65))
	return true

## how evenly thick the middle is: 1 even all over .. 0 thick and thin patches (every part counts the same: a thin
## middle is as bad as a thin patch further out, though it is smaller)
func evenness() -> float:
	var v := 0.0
	for c in thk.size(): v += pow(thk[c] - 1.0, 2)
	return clampf(1.0 - (sqrt(v / thk.size()) - 0.06) * 3.5, 0.0, 1.0)

## the middle against further out: under 1, thinner in the middle (pressed there too much); over 1, thicker
func middle_vs_out() -> float:
	var a := 0.0
	var b := 0.0
	for i in NS:
		a += thk[i * NR] + thk[i * NR + 1]
		b += thk[i * NR + NR - 2] + thk[i * NR + NR - 1]
	return a / maxf(b, 0.001)

## the thinnest place: {c (cell), v (how thick against the average)}
func thinnest() -> Dictionary:
	var best := 0
	for c in thk.size():
		if thk[c] < thk[best]: best = c
	return {"c": best, "v": thk[best]}

## 0..1 scores: size (right diameter and round), crust (rim as the recipe wants it), even (thickness across the
## middle), total
func score() -> Dictionary:
	var sz := 0.0
	var cr := 0.0
	for i in NS:
		sz += clamp(1.0 - max(0.0, abs(r[i] - R) / R - 0.04) * 2.8, 0.0, 1.0)
		var w: float = min(rim[i], r[i])
		if crust < 1.0: cr += clamp(1.0 - max(0.0, w - 3.0) / (R * 0.12), 0.0, 1.0)
		else: cr += clamp(1.0 - max(0.0, abs(w - crust) / crust - 0.3) * 1.1, 0.0, 1.0)
	sz /= NS
	cr /= NS
	var holes := clampf(tears.size() * 0.2, 0.0, 0.6)       # a hole in the base: sauce through it, a sorry pizza
	var ev := evenness()
	return {"size": sz, "crust": cr, "even": ev, "tears": tears.size(), "total": maxf(0.0, sz * 0.55 + cr * 0.3 + ev * 0.15 - holes)}

# ---------- techniques ----------
## fingertip press at a point (dough-local coordinates). tip = fingertip radius; amt how far the fingertip moved
## pressing (a pat: a little). Working one spot thins it there; pressed right through, it tears (true if it did).
func press(p: Vector2, tip: float = 16.0, amt: float = 4.0) -> bool:
	var d := p.length()
	var ang := p.angle()
	if d > rad_at(ang) + tip * 0.5: return false
	var tore := _thin(p, tip * 1.3, minf(amt, 20.0) * 0.005 * (1.7 if sticky() else 1.0))     # (stuck, it tears more readily)
	_use_flour(minf(amt, 20.0) * 0.0004)
	var span: float = PI * 1.1 if d < tip else atan(tip / d) * 1.7
	for i in NS:
		var da: float = abs(angle_difference(ang, _ang(i)))
		if da > span: continue
		var w: float = 1.0 - 0.5 * da / span
		var target: float = clamp(r[i] - (d + tip * 0.7), 0.0, rim[i])
		var flat: float = (rim[i] - target) * w * 0.4             # (a press near the edge flattens it a little at a time)
		rim[i] -= flat
		r[i] = min(r[i] + flat * 0.3 * give(), R * max_r)
	return tore

## working round the edge: a finger run along the edge (not across it) works the dough up into the crust there, the
## way a pizzaiolo shapes the cornicione; it takes a little of the base's reach to do it
func edge(p: Vector2, mv: Vector2) -> void:
	var amt := minf(mv.length(), 12.0)
	if amt <= 0.0: return
	used.edge = true
	var want := maxf(crust * 1.15, 4.0)
	var ang := p.angle()
	for i in NS:
		var da: float = absf(angle_difference(ang, _ang(i)))
		if da > 0.45: continue
		var w := 1.0 - da / 0.45
		var add := minf(amt * 0.14 * w, maxf(want - rim[i], 0.0))
		rim[i] += add
		r[i] = maxf(r[i] - add * 0.2, rim[i] + 2.0)
	_use_flour(amt * 0.0003)

## the crust at sector i against what the recipe wants: "ok", "thin" (pressed down), "flat" (pressed flat), "thick"
func crust_at(i: int) -> String:
	var w: float = minf(rim[i], r[i])
	if crust < 1.0: return "ok" if w <= 3.0 + R * 0.06 else "thick"
	if w < crust * 0.3: return "flat"
	if w < crust * 0.7: return "thin"
	if w > crust * 1.3: return "thick"
	return "ok"

## how many sectors round the edge have a crust in this state
func crust_count(state: String) -> int:
	var n := 0
	for i in NS:
		if crust_at(i) == state: n += 1
	return n

## one finger pulling the dough from p0 to p1 while it is held somewhere else
func stretch(p0: Vector2, p1: Vector2) -> void:
	var gain := p1.length() - p0.length()
	if gain <= 0.0 or p0.length() > rad_at(p0.angle()) + 18.0: return
	gain *= give()                                 # (cold, it springs most of the way back)
	var ang := p1.angle()
	for i in NS:
		var da: float = abs(angle_difference(ang, _ang(i)))
		var w: float = exp(-pow(da / 0.6, 2)) * 0.8 + 0.1
		r[i] = min(r[i] + gain * w * (0.2 if r[i] > R else 1.0), R * max_r)
		# the pull thins it along its line through the middle (both ways), most near the centre
		var dl: float = minf(da, PI - da)
		for j in NR:
			thk[i * NR + j] *= 1.0 - minf(gain, 10.0) * 0.006 * exp(-pow(dl / 0.5, 2)) * (1.0 - 0.15 * j) * (1.7 if sticky() else 1.0)
	_norm()
	_use_flour(minf(gain, 10.0) * 0.0015)

func rotate(by: float) -> void:
	rot = fposmod(rot + by, TAU)

## how thick the dough is round the edge compared with the average, sector by sector (1 = average): where it reaches
## less, the same dough is thicker
func _thick(i: int, mr: float) -> float:
	return clampf(1.0 + (mr - r[i]) / maxf(mr, 1.0) * 2.5, 0.3, 2.0)

## lifted on your knuckles and turned by `turn` (radians): its own weight stretches it, the thicker parts most, so it
## evens out; the crust is left alone
func drape(turn: float) -> void:
	var t := absf(turn)
	if t < 0.0005 or not lifted: return
	used.drape = true
	_use_flour(t * 0.004)
	rotate(turn)
	var mr := mean_r()
	for i in NS:
		r[i] = minf(r[i] + t * 2.2 * give() * _thick(i, mr) * (0.25 if r[i] > R else 1.0), R * max_r)
	_even_out(t * 0.08 * minf(give(), 1.0))

## the Neapolitan slap: flipped over the back of your hand and slapped down further out, turning a little as it goes
## (dir: the way you slapped it; strength 0..1). It stretches along the slap and a little all round, and keeps its crust.
func slap(dir: Vector2, strength: float) -> void:
	var s := clampf(strength, 0.0, 1.0)
	if s <= 0.0: return
	used.slap = true
	if sticky(): s *= 0.5                          # (stuck to the marble, it barely moves)
	s *= give()
	_use_flour(0.04)
	var phi := dir.angle()
	for i in NS:
		var w: float = 0.35 + 0.65 * pow(cos(_ang(i) - phi), 2)
		r[i] = minf(r[i] + s * 9.0 * w * (0.25 if r[i] > R else 1.0), R * max_r)
	rotate(0.5 * s * (1.0 if dir.x >= 0.0 else -1.0))
	_even_out(0.08 * s)

## thrown up spinning at `turns` a second for `airtime` seconds: it spreads out evenly as it spins (faster spins and
## longer in the air, more), the thicker parts most, and the crust stays. Too little spin and it just flops, a little
## out of shape. Too fast for how thin it already is and it tears. Returns "stretched", "flop" or "tore".
func toss(turns: float, airtime: float) -> String:
	lifted = false
	spin = turns
	air = airtime
	air0 = airtime
	var sp := absf(turns)
	if sp < 0.6:
		for i in NS: r[i] = maxf(r[i] + randf_range(-3.0, 3.0), 5.0)
		for c in thk.size(): thk[c] *= randf_range(0.85, 1.15)
		_norm()
		last = "flop"
		return last
	# it tears at its thinnest place: 1 = as thin there as the recipe wants it all over
	var thin := thinnest()
	var th := thickness_mm() / maxf(target_thickness_mm(), 0.1) * minf(float(thin.v), 1.0)
	var limit := (1.6 + 2.2 * clampf(th - 0.6, 0.0, 1.5)) / (1.0 + 0.35 * minf(over, 2.0))   # the spin it takes before it tears (turns a second; less if over-proved)
	if sp > limit:
		var a := randf() * TAU                                       # (round the dough itself: it turns with it)
		var u := 0.55
		if float(thin.v) < 0.85:
			a = floori(float(thin.c) / NR) * TAU / NS
			u = _ring_w(int(thin.c) % NR)
		tears.append(Vector3(a, u, 1.0))
		for i in NS:
			if absf(angle_difference(a, i * TAU / NS)) < 0.6: r[i] *= 0.85   # it goes ragged where it tore
		last = "tore"
		return last
	var grow := sp * airtime * 10.0 * give()
	var mr := mean_r()
	for i in NS:
		r[i] = minf(r[i] + grow * _thick(i, mr) * (0.3 if r[i] > R else 1.0), R * max_r)
	_even_out(grow * 0.015)
	used.toss = true
	last = "stretched"
	return last

## the holes torn in it, as [where (round the middle, as the outline), how wide (radius)], bench units
func holes() -> Array:
	var out := []
	for tv in tears:
		var a: float = tv.x + rot
		out.append([Vector2.from_angle(a) * maxf(inner_at(a), rad_at(a) * 0.5) * tv.y, R * 0.12 * tv.z])
	return out

## in the air: it comes down after its time, spinning as it goes. True on the frame it lands.
func fly(dt: float) -> bool:
	if air <= 0.0: return false
	rotate(spin * TAU * dt)
	air -= dt
	if air > 0.0: return false
	air = 0.0
	spin = 0.0
	return true

## how high it is above the bench now (metres): lifted on your knuckles, or the arc of a toss
func height() -> float:
	if air > 0.0 and air0 > 0.0:
		var u := 1.0 - air / air0
		return hold_h + 4.0 * (0.4 * air0 * air0) * u * (1.0 - u)
	return hold_h if lifted else 0.0

## the rolling pin, centred at p, moved by mv
func roll(p: Vector2, mv: Vector2) -> void:
	var ln := mv.length()
	if ln < 0.5 or p.length() > rad_at(p.angle()) + 30.0: return
	var phi := mv.angle()
	for i in NS:
		var w: float = pow(cos(_ang(i) - phi), 2)
		r[i] = min(r[i] + ln * w * 0.2 * lerpf(1.0, give(), 0.5) * (0.2 if r[i] > R else 1.0), R * max_r)
		rim[i] = max(0.0, rim[i] - ln * (0.25 + w * 0.5))
	_even_out(ln * 0.003)

## pushing dough toward the wall of the pan; it cannot go past the wall
func pan(p: Vector2, mv: Vector2) -> void:
	var ln := mv.length()
	if ln < 0.5: return
	var ang := p.angle()
	for i in NS:
		var da: float = abs(angle_difference(ang, _ang(i)))
		var w: float = exp(-pow(da / 0.7, 2))
		r[i] = min(r[i] + ln * w * 0.35 * give(), R)
		rim[i] = max(0.0, rim[i] - ln * w * 0.6)
	_even_out(ln * 0.002)

## through the dough sheeter: evenness 0..1 is how good the machine is
func sheet(quality: float) -> void:
	for i in NS:
		r[i] = R * (1.0 + randf_range(-1.0, 1.0) * (1.0 - quality) * 0.5)
		rim[i] = 0.0
	for c in thk.size(): thk[c] = 1.0 + randf_range(-1.0, 1.0) * (1.0 - quality) * 0.25
	_norm()
