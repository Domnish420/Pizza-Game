class_name Galaxy
## Operation Pizza, the post-game (data/galaxy.json). A week after the Flagship Trattoria opens, the galaxy hears of
## your pizza. Every few days a ship comes down and one race's envoy eats with you: on the day of the visit their
## crate of ingredients is in the kitchen (so you can make the pizza they came for), the envoy and an aide come in
## with the day's customers and order it, and that night their trading post opens, a tab of its own on the
## suppliers page selling what they gave you. When every race has visited, Earth is crowded with their ships and
## Delphinos Intergalactic opens in orbit (`swarmed`), where the shifts are levels scored in stars (`Stars`).
##
## The state lives in Game.s.galaxy: {since: the day the flagship was first open, visited: [race ids, in order],
## next: the day of the next visit (-1 none yet), today: the race visiting today ("" none), envoy: the envoy's
## stars today (-1 not served yet)}.

static var _data := {}

static func data() -> Dictionary:
	if _data.is_empty():
		var f := FileAccess.open("res://data/galaxy.json", FileAccess.READ)
		_data = JSON.parse_string(f.get_as_text())
	return _data

static func st() -> Dictionary:
	if not Game.s.has("galaxy"): Game.s.galaxy = {"since": -1, "visited": [], "next": -1, "today": "", "envoy": -1.0}
	return Game.s.galaxy

static func races() -> Array:
	return data().races

static func race(id: String) -> Dictionary:
	for r in races():
		if r.id == id: return r
	return {}

static func visited(id: String) -> bool:
	return st().visited.has(id)

## the race that comes next, or {} once they all have
static func next_race() -> Dictionary:
	for r in races():
		if not visited(r.id): return r
	return {}

## has the galaxy heard of you yet?
static func started() -> bool:
	return int(st().since) >= 0 and int(Game.s.day) - int(st().since) >= int(data().unlock.days)

## every race has been: Earth is crowded with ships, and the orbital kitchen opens
static func swarmed() -> bool:
	return st().visited.size() >= races().size()

## the trading post opens once its race has visited
static func supplier_open(sup: Dictionary) -> bool:
	return not sup.has("race") or visited(sup.race)

## the race visiting today, if any
static func visiting() -> Dictionary:
	return race(st().today) if st().today != "" else {}

## the night: notes for the morning. Marks the day the flagship first opened, schedules the visits, makes the one
## due tomorrow (its crate goes into the kitchen tonight), and welcomes today's race if their envoy was served.
static func night() -> Array:
	var g := st()
	var notes := []
	if int(g.since) < 0 and int(Game.s.venue) >= int(data().unlock.venue): g.since = Game.s.day
	if g.today != "":
		notes.append_array(welcome(g.today, float(g.envoy)))
		g.today = ""
		g.envoy = -1.0
	if int(g.since) < 0 or swarmed(): return notes
	var tomorrow := int(Game.s.day) + 1
	if int(g.next) < 0 and tomorrow - int(g.since) >= int(data().unlock.days):
		g.next = tomorrow
		notes.append("The Evening Post: \"LIGHTS OVER THE TRATTORIA. Astronomers report ships in orbit. One of them is asking for a table.\"")
	if int(g.next) == tomorrow:
		var r := next_race()
		if not r.is_empty():
			g.today = r.id
			for id in r.gift: Stock.add(id, float(r.gift[id]), 3, 0.0)
			notes.append("A ship from %s is coming down tomorrow. The %s have sent ahead a crate: %s. Their envoy wants the %s." % [r.world, r.name, gift_text(r), Data.REC[r.pizza].name])
	return notes

static func gift_text(r: Dictionary) -> String:
	var parts := []
	for id in r.gift:
		var q := float(r.gift[id])
		parts.append("%s of %s" % ["%s kg" % str(snappedf(q / 1000.0, 0.1)) if q >= 1000.0 else "%d g" % int(q), Data.ING[id].name.to_lower()])
	return ", ".join(parts)

## the envoy has eaten (stars -1 if they never got served): they become visitors, their trading post opens, and the
## next ship is due in `every` days
static func welcome(id: String, stars: float) -> Array:
	var g := st()
	var r := race(id)
	if r.is_empty() or visited(id): return []
	var notes := []
	if stars < 0.0:
		g.next = int(Game.s.day) + 2                   # they never got their pizza: they come back the day after tomorrow
		notes.append("The %s envoy left without eating. They will try again." % r.name)
		return notes
	g.visited.append(id)
	notes.append("The %s envoy: \"%s\" The %s is open on the suppliers page." % [r.name, r.thanks, Data.SUP[r.supplier].name])
	if swarmed():
		notes.append("Earth's sky is full of ships. The Planetary Council asks you to take the trade off-world: Delphinos Intergalactic, in orbit, is yours to open.")
		g.next = -1
	else:
		g.next = int(Game.s.day) + int(data().every)
	return notes

## a party at the door is the envoy (with an aide) on a visit day, once
static func envoy_party(p: Dictionary) -> bool:
	var r := visiting()
	if r.is_empty() or st().get("envoy_in", -1) == Game.s.day: return false
	st().envoy_in = Game.s.day
	p.race = r.id
	p.n = 2
	return true

## what the envoy thought, recorded when their bill is settled
static func served(p: Dictionary, stars: float) -> void:
	if p.get("race", "") != "" and p.race == st().today: st().envoy = stars
