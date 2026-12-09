class_name Weather
extends RefCounted
## The weather and what is on in town, day by day: they change who comes. Rain keeps people off the street and has
## them order in; a heatwave sells cold drinks; a market day fills the street; a big match empties it and fills the
## delivery app. Every day's is fixed by the game's seed, so the phone can forecast the next few days and you can make
## dough for them (Game.covers and Game.calc use it, so the plan and the boss's dough follow it too). The first week is
## always fair and quiet: it is for learning the job. In the 3D kitchen it rains or snows outside the hatch.

const KINDS := {
	"sun": {"name": "Sunny", "walk": 1.12, "deliv": 0.9, "drinks": 1.25, "say": "more people out walking, and thirsty"},
	"cloud": {"name": "Cloudy", "walk": 1.0, "deliv": 1.0, "drinks": 1.0, "say": "an ordinary day"},
	"rain": {"name": "Rain", "walk": 0.8, "deliv": 1.3, "drinks": 0.9, "say": "fewer walking in, more ordering in"},
	"storm": {"name": "Storm", "walk": 0.6, "deliv": 1.5, "drinks": 0.85, "say": "hardly anyone out; the phones and the app busy"},
	"heat": {"name": "Heatwave", "walk": 0.95, "deliv": 0.95, "drinks": 1.6, "say": "everyone wants a cold drink"},
	"cold": {"name": "Cold snap", "walk": 0.85, "deliv": 1.25, "drinks": 0.85, "say": "people stay in and order"},
	"snow": {"name": "Snow", "walk": 0.65, "deliv": 1.35, "drinks": 0.8, "say": "a quiet street; deliveries go slower but there are more"},
}
## how likely each weather is in each season (Spring, Summer, Autumn, Winter)
const CHANCE := [
	{"sun": 3.0, "cloud": 4.0, "rain": 3.0, "storm": 0.5},
	{"sun": 5.0, "cloud": 2.0, "rain": 1.5, "storm": 0.5, "heat": 1.5},
	{"sun": 2.0, "cloud": 4.0, "rain": 3.5, "storm": 1.0},
	{"sun": 1.5, "cloud": 3.5, "rain": 2.5, "cold": 2.0, "snow": 1.0},
]
const STAYS := 0.45                     # the chance a day's weather is the day before's (weather comes in spells)
const EVENTS := [
	{"id": "market", "name": "Market day", "walk": 1.3, "deliv": 1.0, "say": "the street market is on: more people passing"},
	{"id": "match", "name": "The big match", "walk": 0.85, "deliv": 1.5, "say": "a football match on TV tonight: people order in"},
	{"id": "festival", "name": "Street festival", "walk": 1.55, "deliv": 0.9, "say": "the street is full for the festival"},
	{"id": "roadworks", "name": "Roadworks", "walk": 0.75, "deliv": 0.9, "say": "the road is dug up outside: fewer people pass"},
	{"id": "holiday", "name": "Bank holiday", "walk": 1.3, "deliv": 1.2, "say": "a bank holiday: a weekend crowd"},
	{"id": "rival", "name": "A rival's offer", "walk": 0.85, "deliv": 0.85, "say": "the place round the corner is doing half-price pizzas"},
]
const EVENT_CHANCE := 0.12
const CALM_DAYS := 7                    # the first week: fair, and nothing on

static var test = null                  # tests: {"kind": ..., "event": ...} for every day

static func _seed() -> int:
	if not Game.s.has("seed"): Game.s.seed = randi() % 1000000
	return int(Game.s.seed)

static func _rng(day: int, salt: String) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash([_seed(), day, salt])
	return r

static func _day(day: int) -> int:
	return int(Game.s.day) if day < 0 else day

## the day's weather ("sun", "rain", ...)
static func kind(day: int = -1) -> String:
	if test != null: return String(test.get("kind", "cloud"))
	var d := _day(day)
	if d <= CALM_DAYS: return "sun" if _rng(d, "w").randf() < 0.5 else "cloud"
	# a spell: often the same as yesterday (looked back a few days at most, and not into another season)
	var back := 0
	while back < 6 and _rng(d - back, "stay").randf() < STAYS and d - back - 1 > CALM_DAYS and Game.season(d - back - 1) == Game.season(d): back += 1
	var dd := d - back
	var ch: Dictionary = CHANCE[Game.season(dd)]
	var total := 0.0
	for k in ch: total += float(ch[k])
	var x := _rng(dd, "w").randf() * total
	for k in ch:
		x -= float(ch[k])
		if x <= 0.0: return k
	return "cloud"

## what is on in town that day, or {} (nothing)
static func event(day: int = -1) -> Dictionary:
	if test != null:
		var id: String = String(test.get("event", ""))
		for e in EVENTS:
			if e.id == id: return e
		return {}
	var d := _day(day)
	if d <= CALM_DAYS: return {}
	var r := _rng(d, "e")
	if r.randf() >= EVENT_CHANCE: return {}
	return EVENTS[r.randi() % EVENTS.size()]

static func _calm(day: int) -> bool:
	return test == null and _day(day) <= CALM_DAYS

## how many walk in, against an ordinary day
static func walk(day: int = -1) -> float:
	if _calm(day): return 1.0
	return float(KINDS[kind(day)].walk) * float(event(day).get("walk", 1.0))

## how many order in (delivery and the app), against an ordinary day
static func deliv(day: int = -1) -> float:
	if _calm(day): return 1.0
	return float(KINDS[kind(day)].deliv) * float(event(day).get("deliv", 1.0))

## how many cold drinks sell, against an ordinary day
static func drinks(day: int = -1) -> float:
	if _calm(day): return 1.0
	return float(KINDS[kind(day)].drinks)

static func wet(day: int = -1) -> bool:
	return kind(day) in ["rain", "storm"]

## the air outside (°C): the season's, warmer or colder with the weather
const AIR := [13.0, 21.0, 12.0, 5.0]
const AIR_WX := {"sun": 3.0, "cloud": 0.0, "rain": -2.0, "storm": -3.0, "heat": 11.0, "cold": -7.0, "snow": -6.0}
static func air(day: int = -1) -> float:
	return AIR[Game.season(day)] + float(AIR_WX.get(kind(day), 0.0))

## how much longer the roads take today (snow and storms slow the drivers)
static func road(day: int = -1) -> float:
	return {"snow": 1.35, "storm": 1.15}.get(kind(day), 1.0)

## a line for the phone: "Rain: fewer walking in, more ordering in. Market day: ..."
static func line(day: int = -1) -> String:
	var k: Dictionary = KINDS[kind(day)]
	var out := "%s: %s" % [k.name, k.say if not _calm(day) else "a fine day to learn the job"]
	var e := event(day)
	if not e.is_empty(): out += ". %s: %s" % [e.name, e.say]
	return out

## the next few days, for planning dough: [[day, line]]
static func forecast(days: int = 3) -> Array:
	var out := []
	for k in range(1, days + 1):
		var d: int = int(Game.s.day) + k
		out.append([d, line(d)])
	return out
