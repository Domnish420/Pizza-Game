class_name Coop
extends Node
## Co-op: two to four players in one kitchen, each in their own headset, on the same Wi-Fi (Operation Pizza and
## beyond; see DESIGN.md, section 8). One player hosts, the others join. There is no server to pay for: Godot's
## high-level multiplayer over ENet, and the host found on the local network by a beacon it broadcasts.
##
## The host runs the rules (the service, the ovens, the gravity): `target` is whatever holds them. Everyone's hands
## make the same calls the 3D world already makes on the rules, through `act()`: on the host it calls the rules
## straight away, on a player it is sent to the host, which calls them on that player's behalf (the player's peer id
## first, so the rules know whose hands they were). Only the calls in `ACTS` are taken from the network. The host
## sends everyone what they need to draw the kitchen (`target.net_snapshot()`) ten times a second; a joined player's
## rules do not run, they draw `state`.
##
## Each Coop node has its own multiplayer (`multi`), so a test can run a host and a player in one process.

signal roster_changed
signal state_changed
signal joined
signal left(reason: String)
signal level_started(id: String, players: int, rng_seed: int)

const PORT := 47010
const BEACON_PORT := 47011
const MAX_PLAYERS := 4
const SEND_EVERY := 0.1
const BEACON_EVERY := 1.0
const GAME := "delphinos-pizzeria"
const VERSION := 1
## the calls a player's hands may make on the host's rules
const ACTS := ["claim_id", "rail_tap", "do_action", "pull_lever", "serve_id", "bin_id"]

var multi := SceneMultiplayer.new()
var peer: ENetMultiplayerPeer
var role := ""                  # "", "host" or "player"
var my_name := "Chef"
var players := {}               # peer id -> {name, slot}
var target: Object              # the host's rules
var state := {}                 # the last snapshot from the host (a player's)
var beacon_to := "255.255.255.255"
var beacon_port := BEACON_PORT
var port := PORT
var acts_taken := 0
var _beacon: PacketPeerUDP
var _send_t := 0.0
var _beacon_t := 0.0

func _enter_tree() -> void:
	multi.server_relay = false            # players only ever talk to the host (and are not told about each other by the engine)
	get_tree().set_multiplayer(multi, get_path())
	multi.peer_connected.connect(_on_peer_connected)
	multi.peer_disconnected.connect(_on_peer_disconnected)
	multi.connected_to_server.connect(_on_connected)
	multi.connection_failed.connect(func(): _stop.call_deferred("Could not reach the host."))
	multi.server_disconnected.connect(func(): _stop.call_deferred("The host has gone."))

func _exit_tree() -> void:
	leave()

## the game's own co-op node (at /root/Coop, the same path on every device, so their calls find each other)
static func shared() -> Coop:
	var root: Window = (Engine.get_main_loop() as SceneTree).root
	var c := root.get_node_or_null("Coop") as Coop
	if c == null:
		c = (load("res://scripts/coop.gd") as GDScript).new()
		c.name = "Coop"
		root.add_child(c)
	return c

## the co-op session going on, or null when playing alone
static func active() -> Coop:
	var root: Window = (Engine.get_main_loop() as SceneTree).root
	var c := root.get_node_or_null("Coop") as Coop
	return c if c != null and c.playing() else null

func name_of(id: int) -> String:
	return String(players.get(id, {}).get("name", "Chef"))

func me() -> int:
	return multi.get_unique_id() if role != "" else 1

func hosting() -> bool:
	return role == "host"

func playing() -> bool:
	return role != ""

func count() -> int:
	return players.size()

# ---------- hosting and joining ----------

func host(player_name: String = "Chef", on_port: int = PORT) -> Error:
	leave()
	peer = ENetMultiplayerPeer.new()
	port = on_port
	var err := peer.create_server(port, MAX_PLAYERS)     # (one spare connection, so a fifth is told the kitchen is full)
	if err != OK: return err
	multi.multiplayer_peer = peer
	role = "host"
	my_name = player_name if player_name != "" and player_name != "Chef" else "Chef 1"
	players = {1: {"name": my_name, "slot": 0}}
	_beacon = PacketPeerUDP.new()
	_beacon.set_broadcast_enabled(true)
	_beacon_t = BEACON_EVERY                   # (the first beacon at once: whoever is looking hears it straight away)
	roster_changed.emit()
	return OK

func join(address: String, player_name: String = "Chef", on_port: int = PORT) -> Error:
	leave()
	peer = ENetMultiplayerPeer.new()
	port = on_port
	var err := peer.create_client(address, port)
	if err != OK: return err
	multi.multiplayer_peer = peer
	role = "player"
	my_name = player_name
	return OK

func leave() -> void:
	if peer != null:
		peer.close()
		peer = null
	if multi != null: multi.multiplayer_peer = null
	if _beacon != null:
		_beacon.close()
		_beacon = null
	role = ""
	players = {}
	state = {}

func _stop(reason: String) -> void:
	leave()
	left.emit(reason)

func _on_connected() -> void:
	_hello.rpc_id(1, my_name, VERSION)

func _on_peer_connected(_id: int) -> void:
	pass                                    # (they say hello once connected; the roster waits for that)

func _on_peer_disconnected(id: int) -> void:
	if not hosting(): return
	players.erase(id)
	_send_roster.call_deferred()     # (after every hang-up the network has for us this frame, not halfway through them)

func _free_slot() -> int:
	var used := []
	for id in players: used.append(int(players[id].slot))
	for s in MAX_PLAYERS:
		if not used.has(s): return s
	return -1

@rpc("any_peer", "reliable")
func _hello(player_name: String, version: int) -> void:
	if not hosting(): return
	var id := multi.get_remote_sender_id()
	var slot := _free_slot()
	if version != VERSION or slot < 0:
		_refused.rpc_id(id, "That kitchen is full." if slot < 0 else "That host is running another version of the game.")
		get_tree().create_timer(3.0).timeout.connect(func():       # (they hang up on hearing it; if not, cut them off)
			if _connected(id) and not players.has(id): peer.disconnect_peer(id))
		return
	if player_name == "" or player_name == "Chef": player_name = "Chef %d" % (slot + 1)     # (cooks without a name: by number)
	players[id] = {"name": player_name.substr(0, 24), "slot": slot}
	_send_roster()
	if is_instance_valid(target) and target.has_method("net_snapshot"): _state.rpc_id(id, target.net_snapshot())

@rpc("authority", "reliable")
func _refused(reason: String) -> void:
	_stop.call_deferred(reason)            # (not inside the network's own callback: it still has to answer it)

## (only to the players on the roster: not to one being turned away or one already hanging up)
func _send_roster() -> void:
	for id in players:
		if id != 1 and _connected(id): _roster.rpc_id(id, players)
	roster_changed.emit()

func _connected(id: int) -> bool:
	var p := peer.get_peer(id) if peer != null else null
	return p != null and p.get_state() == ENetPacketPeer.STATE_CONNECTED

@rpc("authority", "reliable")
func _roster(p: Dictionary) -> void:
	var first := players.is_empty()
	players = p
	if players.has(me()): my_name = String(players[me()].name)       # (the name the host gave us)
	roster_changed.emit()
	if first: joined.emit()

# ---------- acting on the rules ----------

## a player's hands calling the rules: on the host straight away, on a player through the host
func act(method: String, args: Array = []) -> void:
	if not ACTS.has(method): return
	if role == "player": _act.rpc_id(1, method, args)
	else: _apply(1, method, args)

@rpc("any_peer", "reliable")
func _act(method: String, args: Array) -> void:
	if not hosting(): return
	var id := multi.get_remote_sender_id()
	if not players.has(id) or not ACTS.has(method): return
	_apply(id, method, args)

func _apply(id: int, method: String, args: Array) -> void:
	if not is_instance_valid(target): return
	if target.has_method("net_call"):                   # (the service: it decides what each call does)
		acts_taken += 1
		target.net_call(id, method, args)
		return
	if not target.has_method(method): return
	acts_taken += 1
	target.callv(method, [id] + args)

# ---------- starting a level together ----------

## (the host) a level is starting: everyone in the kitchen starts it too, from the same random numbers
func start_level(id: String, n: int, rng_seed: int) -> void:
	if not hosting(): return
	for pid in players:
		if pid != 1 and _connected(pid): _start.rpc_id(pid, id, n, rng_seed)

@rpc("authority", "reliable")
func _start(id: String, n: int, rng_seed: int) -> void:
	level_started.emit(id, n, rng_seed)
	# the game's own session: the host has started a level, so this kitchen starts it too (by its path, not its
	# name: the tests load this script before the game's autoloads are there to be named)
	var game := get_node_or_null("/root/Game")
	if name == "Coop" and game != null: game.coop_level.call_deferred(id, n, rng_seed)     # (not inside the network's callback: the screen changes)

## (the host) send everyone the kitchen now, not at the next tick (the shift has just ended)
func push_now() -> void:
	if not hosting() or not is_instance_valid(target) or not target.has_method("net_snapshot"): return
	var snap: Dictionary = target.net_snapshot()
	for pid in players:
		if pid != 1 and _connected(pid): _state.rpc_id(pid, snap)

# ---------- the kitchen's state ----------

@rpc("authority", "unreliable_ordered")
func _state(s: Dictionary) -> void:
	state = s
	state_changed.emit()

func _process(delta: float) -> void:
	if role == "": return
	if not hosting(): return
	_send_t += delta
	if _send_t >= SEND_EVERY and players.size() > 1 and is_instance_valid(target) and target.has_method("net_snapshot"):
		_send_t = 0.0
		var snap: Dictionary = target.net_snapshot()
		for id in players:
			if id != 1 and _connected(id): _state.rpc_id(id, snap)
	_beacon_t += delta
	if _beacon_t >= BEACON_EVERY and _beacon != null:
		_beacon_t = 0.0
		var msg := JSON.stringify({"game": GAME, "v": VERSION, "name": my_name, "port": port, "players": players.size(), "max": MAX_PLAYERS})
		_beacon.set_dest_address(beacon_to, beacon_port)
		_beacon.put_packet(msg.to_utf8_buffer())

# ---------- finding a host on the Wi-Fi ----------

## listens for hosts' beacons: `poll()` it each frame and read `found` (address -> {name, port, players, max, seen})
class Finder:
	extends RefCounted
	var udp := PacketPeerUDP.new()
	var found := {}
	var listening := false

	func start(port: int = BEACON_PORT) -> Error:
		var err := udp.bind(port)
		listening = err == OK
		return err

	func poll() -> void:
		if not listening: return
		while udp.get_available_packet_count() > 0:
			var pkt := udp.get_packet()
			var ip := udp.get_packet_ip()
			var m = JSON.parse_string(pkt.get_string_from_utf8())
			if typeof(m) != TYPE_DICTIONARY or m.get("game", "") != GAME: continue
			found[ip] = {"name": str(m.get("name", "")), "port": int(m.get("port", PORT)), "players": int(m.get("players", 1)),
				"max": int(m.get("max", MAX_PLAYERS)), "v": int(m.get("v", 0)), "seen": Time.get_ticks_msec()}

	func stop() -> void:
		udp.close()
		listening = false
