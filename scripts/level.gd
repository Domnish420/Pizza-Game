class_name Level
extends RefCounted
## One Delphinos Intergalactic shift, played as a level (Operation Pizza; `Stars`, data/galaxy.json).
##
## A level is a service with a fixed length and its own menu, in the orbital kitchen whose gravity fails now and then
## (`gravity`, failing as often as the level says). The score starts at nothing: each pizza served adds its points and
## tip, each order lost takes points off (never below nothing). When the time is up the shift ends and its stars are
## recorded against your best. The service runs the kitchen as usual and tells the level what happened (`served`,
## `lost`); the level keeps the clock, the score and the gravity. In co-op the host's level is the one that counts,
## and its `net_snapshot()` goes to everyone with the kitchen's state.

var lv: Dictionary
var players := 1
var score := 0
var n_served := 0
var n_lost := 0
var t := 0.0
var secs := 0.0
var gravity: Gravity
var done := false
var stars := 0                 # stars earned, once done
var best_before := 0

func _init(id: String, n_players: int = 1, rng_seed: int = 0) -> void:
	lv = Stars.level(id)
	players = clampi(n_players, 1, 4)
	secs = Stars.shift_secs(lv) if not lv.is_empty() else 0.0
	gravity = Gravity.new(rng_seed)
	var gv: Dictionary = lv.get("gravity", {})
	gravity.mean_gap = float(gv.get("gap", 0.0))
	gravity.slam_after = float(gv.get("slam", 10.0))
	best_before = Stars.best(lv.get("id", ""))

func valid() -> bool:
	return not lv.is_empty()

## the pizzas on this level's menu
func recipes() -> Array:
	var out := []
	for id in lv.get("menu", []):
		if Data.REC.has(id): out.append(Data.REC[id])
	return out

## customers' patience, with assist
func patience_mult() -> float:
	return Stars.patience_mult()

## how many times longer the kitchen's work takes than at the test pace: a level plays at the Fast pace whatever the
## setting (or the bots' quicker one)
static func slow(setting: float) -> float:
	return minf(setting, float(Stars.data().pace))

## seconds between orders coming in over the comms, at the test pace (the service stretches it by the pace); more
## players bring them sooner
func order_gap() -> float:
	return float(Stars.data().orders.gap) / Stars.scale(players)

## how long an order waits, at the test pace, before its ship gives up on it
func order_wait() -> float:
	return float(Stars.data().orders.wait)

## orders waiting at once, at most
func max_open() -> int:
	return int(Stars.data().orders.open) + players - 1

func step(dt: float) -> void:
	if done: return
	t += dt
	gravity.step(dt)
	if t >= secs: finish()

func left() -> float:
	return maxf(0.0, secs - t)

## the clock on the wall: minutes and seconds left
func clock_text() -> String:
	var s := int(ceil(left()))
	return "%d:%02d" % [floori(s / 60.0), s % 60]

func served(rec: Dictionary, customer_stars: float, tip: float) -> int:
	if done: return 0
	var pts := Stars.pizza_points(rec, customer_stars, tip)
	score += pts
	n_served += 1
	return pts

func lost() -> int:
	if done: return 0
	var before := score
	score = maxi(0, score + Stars.lost_points())
	n_lost += 1
	return score - before

## the stars the score would earn now
func stars_now() -> int:
	return Stars.rate(score, lv, players)

## the next star's target, or -1 with all four
func next_target() -> int:
	var tg := Stars.targets(lv, players)
	for s in tg:
		if score < s: return s
	return -1

func finish() -> int:
	if done: return stars
	done = true
	stars = Stars.record(lv.id, score, players)
	return stars

## what the results card says
func summary() -> String:
	var line := "%s: %d points, %d pizza%s served, %d order%s lost. %s" % [lv.name, score, n_served, "" if n_served == 1 else "s", n_lost, "" if n_lost == 1 else "s",
		"No stars." if stars == 0 else "%d star%s." % [stars, "" if stars == 1 else "s"]]
	if stars > best_before and best_before > 0: line += " A new best."
	var nt := next_target()
	if nt > 0: line += " %d points for the next star." % nt
	return line

func net_snapshot() -> Dictionary:
	return {"id": lv.get("id", ""), "t": t, "secs": secs, "score": score, "stars": stars_now(), "next": next_target(),
		"g": gravity.g, "gstate": gravity.state, "fire": gravity.fire(), "done": done}
