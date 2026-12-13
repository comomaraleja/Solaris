extends Node
## DevLink (autoload "DevLink"): canal WebSocket entre el juego y la doc web, solo en debug.
##
## El juego aloja un servidor en 127.0.0.1:8765; la web (o `tools/devlink_cli.mjs`) se conecta
## como cliente. Es bidireccional: la web manda comandos y el juego emite eventos.
## El protocolo completo está en docs/DEVLINK.md.
##
## En un build de release queda inerte (no abre el puerto), pero sigue existiendo para que
## las llamadas `DevLink.emit_event(...)` del resto del juego no fallen.

const DEFAULT_PORT := 8765
const HOST := "127.0.0.1"

var port := DEFAULT_PORT

var _tcp := TCPServer.new()
var _peers: Array[WebSocketPeer] = []
var _greeted := {}  # WebSocketPeer → true, una vez enviado el hello
var _overlay: DebugOverlay


func _ready() -> void:
	# Inerte en release y también cuando corre una herramienta (`--script tools/...`):
	# ahí el árbol tiene un script propio y no es el juego.
	if not OS.is_debug_build() or get_tree().get_script() != null:
		set_process(false)
		set_process_unhandled_input(false)
		return
	var args := _user_args()
	port = int(args.get("devlink-port", DEFAULT_PORT))
	var err := _tcp.listen(port, HOST)
	if err != OK:
		push_warning("DevLink: no pude abrir %s:%d (%s). ¿Hay otro juego abierto?" % [HOST, port, error_string(err)])
		set_process(false)
	else:
		print("DevLink: escuchando en ws://%s:%d" % [HOST, port])
	_overlay = DebugOverlay.new()
	add_child(_overlay)
	World.zone_entered.connect(func(id): emit_event("zone_entered", {"id": String(id)}))
	World.zone_exited.connect(func(id): emit_event("zone_exited", {"id": String(id)}))
	# Cuando cambia el estado, se empuja un `state` (junto, si cambian varias cosas en el mismo frame).
	GameState.inventory_changed.connect(func(_id, _n): _queue_state())
	GameState.flag_set.connect(func(_f): _queue_state())
	GameState.quest_step_completed.connect(func(_q, _s): _queue_state())
	# `-- --goto=<id>`: arrancar el juego ya posicionado (lo usa el launcher, ver la spec 9.3).
	if args.has("goto"):
		_goto_on_start.call_deferred(StringName(args["goto"]))


func _exit_tree() -> void:
	_tcp.stop()


func _process(_dt: float) -> void:
	while _tcp.is_connection_available():
		var ws := WebSocketPeer.new()
		ws.accept_stream(_tcp.take_connection())
		_peers.append(ws)
	for ws in _peers:
		ws.poll()
		if ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
			if not _greeted.has(ws):
				_greeted[ws] = true
				_send(ws, "hello", {"commit": BuildInfo.commit(), "dirty": BuildInfo.dirty(), "version": BuildInfo.version()})
			while ws.get_available_packet_count() > 0:
				_handle(ws, JSON.parse_string(ws.get_packet().get_string_from_utf8()))
	for ws in _peers.filter(func(p): return p.get_ready_state() == WebSocketPeer.STATE_CLOSED):
		_greeted.erase(ws)
	_peers = _peers.filter(func(p): return p.get_ready_state() != WebSocketPeer.STATE_CLOSED)


## Emite un evento a todas las webs conectadas.
func emit_event(event: String, data: Dictionary = {}) -> void:
	for ws in _peers:
		if ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
			_send(ws, event, data)


func _send(ws: WebSocketPeer, event: String, data: Dictionary, req = null) -> void:
	ws.send_text(JSON.stringify({"event": event, "req": req, "data": data}))


func _handle(ws: WebSocketPeer, msg) -> void:
	if typeof(msg) != TYPE_DICTIONARY:
		return
	var req = msg.get("req")
	match msg.get("cmd", ""):
		"ping":
			_send(ws, "pong", {}, req)
		"goto":
			var id := StringName(str(msg.get("id", "")))
			if World.teleport_to(id):
				var snap := World.snapshot()
				_send(ws, "teleported", {"id": String(id), "position": snap.get("position", [])}, req)
			else:
				_send(ws, "error", {"msg": "no sé dónde queda '%s'" % id}, req)
		"inspect":
			_send(ws, "state", _full_state(), req)
		"scenario":
			_send(ws, "error", {"msg": "scenario todavía no está implementado (fase 6)"}, req)
		var other:
			_send(ws, "error", {"msg": "comando desconocido: '%s'" % other}, req)


# El estado completo que se manda en `inspect` y en los `state` espontáneos.
func _full_state() -> Dictionary:
	var state := GameState.snapshot()
	state["player"] = World.snapshot()
	state["quest_status"] = GameState.quest_status()
	return state


var _state_queued := false

func _queue_state() -> void:
	if _state_queued:
		return
	_state_queued = true
	await get_tree().process_frame
	_state_queued = false
	emit_event("state", _full_state())


func _goto_on_start(id: StringName) -> void:
	# Esperar a que la escena principal y el jugador existan.
	await get_tree().process_frame
	await get_tree().process_frame
	if not World.teleport_to(id):
		push_warning("DevLink: --goto no encontró '%s'" % id)


# Argumentos de usuario de la forma `--clave=valor` (los que van después de `--`).
func _user_args() -> Dictionary:
	var result := {}
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--") and "=" in arg:
			var parts := arg.substr(2).split("=", true, 1)
			result[parts[0]] = parts[1]
	return result
