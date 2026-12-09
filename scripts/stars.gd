class_name Stars
## Star ratings for Delphinos Intergalactic's shifts, the way Overcooked scores its levels (data/galaxy.json).
##
## Each level is a shift of fixed length with its own menu. Every pizza served scores points (more for more toppings,
## scaled by how the customer rated it) plus its tip; every order lost costs points. The score against the level's
## targets gives one to three stars, and a fourth, much harder, for the best. The targets are for one player; with
## more players they go up by `scale` (four players do more than one, but not four times as much: there is still one
## oven door and one lever). Stars open the next levels (`need`, counted over your best on each).
##
## Assist mode, on in Settings at any time, makes it gentler without changing the targets: customers wait longer,
## the shift runs longer, each pizza scores more, and a level you are stuck on can be skipped (the next one opens as
## if you had earned what it needs).

static func data() -> Dictionary:
	return Galaxy.data()

static func levels() -> Array:
	return data().levels

static func level(id: String) -> Dictionary:
	for lv in levels():
		if lv.id == id: return lv
	return {}

static func st() -> Dictionary:
	var g := Galaxy.st()
	if not g.has("best"): g.best = {}
	if not g.has("skipped"): g.skipped = []
	return g

# ---------- assist ----------

static func assist() -> bool:
	return bool(Game.s.get("assist", false))

static func patience_mult() -> float:
	return float(data().assist.patience) if assist() else 1.0

static func time_mult() -> float:
	return float(data().assist.time) if assist() else 1.0

static func score_mult() -> float:
	return float(data().assist.score) if assist() else 1.0

# ---------- the targets ----------

static func scale(players: int) -> float:
	var sc: Array = data().scale
	return float(sc[clampi(players, 1, sc.size()) - 1])

## the scores for 1, 2, 3 and 4 stars with this many players (rounded to fives, as a scoreboard shows them)
static func targets(lv: Dictionary, players: int = 1) -> Array:
	var out := []
	for s in lv.stars: out.append(int(round(float(s) * scale(players) / 5.0)) * 5)
	return out

## stars for this score: 0 to 4
static func rate(score: int, lv: Dictionary, players: int = 1) -> int:
	var n := 0
	for s in targets(lv, players):
		if score >= s: n += 1
	return n

## the shift's length in seconds, with assist
static func shift_secs(lv: Dictionary) -> float:
	return float(lv.secs) * time_mult()

# ---------- scoring ----------

## a served pizza: its points (base plus a few for each topping, scaled by the customer's stars out of five, and by
## assist) and its tip
static func pizza_points(rec: Dictionary, stars: float, tip: float) -> int:
	var P: Dictionary = data().points
	var base := float(P.pizza) + float(P.per_top) * float(rec.get("tops", []).size())
	var q := clampf(stars / 5.0, 0.4, 1.0)
	return int(round(base * q * score_mult())) + int(round(tip * float(P.tip)))

static func lost_points() -> int:
	return int(data().points.lost)

# ---------- progress ----------

static func best(id: String) -> int:
	return int(st().best.get(id, 0))

static func total() -> int:
	var n := 0
	for id in st().best: n += int(st().best[id])
	return n

## record a finished shift; returns the stars it earned
static func record(id: String, score: int, players: int = 1) -> int:
	var lv := level(id)
	if lv.is_empty(): return 0
	var n := rate(score, lv, players)
	if n > best(id): st().best[id] = n
	return n

## is this level open to play: enough stars in all, or the one before it skipped in assist mode
static func open(id: String) -> bool:
	if not Galaxy.swarmed(): return false
	var ls := levels()
	for i in ls.size():
		if ls[i].id != id: continue
		if total() >= int(ls[i].need): return true
		return i > 0 and st().skipped.has(ls[i - 1].id)
	return false

## assist mode only: skip a level you are stuck on
static func skip(id: String) -> bool:
	if not assist() or not open(id) or st().skipped.has(id): return false
	st().skipped.append(id)
	return true
