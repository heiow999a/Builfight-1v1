extends Node
# Zusammen spielen per Raumcode. Die Geräte verbinden sich direkt (WebRTC); der freie PeerJS-Server vermittelt nur den Aufbau.
signal status(t: String)
signal liste
signal getrennt(t: String)
const PRE := "sturmfront-g1-"
const ICE := {"iceServers": [{"urls": ["stun:stun.l.google.com:19302"]}, {"urls": ["turn:eu-0.turn.peerjs.com:3478", "turn:us-0.turn.peerjs.com:3478"], "username": "peerjs", "credential": "peerjsp"}]}
var ws: WebSocketPeer; var mp: WebRTCMultiplayerPeer; var code := ""; var host := false; var an := false; var fern := {}; var von := {}; var puls := 0.0; var offen := false; var namen := {}; var naechste := 2; var zeit := 0.0; var spiel: Node; var ich_da := false
func aktiv() -> bool: return an and mp != null
func meister() -> bool: return not aktiv() or host
func ich() -> int: return multiplayer.get_unique_id() if aktiv() else 1
func _ready() -> void:
	multiplayer.peer_connected.connect(_da)
	multiplayer.peer_disconnected.connect(_weg)
func _da(i: int) -> void:
	if host: status.emit("Mitspieler verbunden")
	elif i == 1: ich_da = true; hallo.rpc_id(1, G.name_ich); status.emit("Verbunden")
func _weg(i: int) -> void:
	namen.erase(i); fern.erase(i)
	if not host and i == 1: verlassen(); getrennt.emit("Der Gastgeber hat das Spiel verlassen.")
	elif host: _namen_senden(); getrennt.emit("")
	if spiel: spiel.spieler_weg(i)
func _ws(id: String) -> void: ws = WebSocketPeer.new(); offen = false; var e := ws.connect_to_url("wss://0.peerjs.com/peerjs?key=peerjs&id=%s&token=%s&version=1.5.4" % [id, _zuf(10).to_lower()]); if e != OK: status.emit("Keine Internetverbindung")
func _zuf(n: int) -> String:
	var s := ""; for i in n: s += "ABCDEFGHJKMNPQRSTUVWXYZ23456789"[randi() % 31]
	return s
func hosten(c := "") -> void:
	verlassen(); host = true; an = true; code = c if c != "" else _zuf(5); mp = WebRTCMultiplayerPeer.new(); mp.create_server(); multiplayer.multiplayer_peer = mp; namen = {1: G.name_ich}; naechste = 2; _ws(PRE + code.to_lower()); status.emit("Raum wird geöffnet …"); liste.emit()
func beitreten(c: String) -> void:
	verlassen(); host = false; an = true; ich_da = false; code = c.strip_edges().to_upper(); zeit = 25.0; _ws(PRE + "g-" + _zuf(12).to_lower()); status.emit("Suche Raum %s …" % code)
func verlassen() -> void:
	if ws: ws.close()
	ws = null; an = false; host = false; namen = {}; von = {}; ich_da = false
	for k: int in fern: (fern[k] as WebRTCPeerConnection).close()
	fern = {}; if mp: mp.close()
	mp = null; multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
func _senden(typ: String, an_: String, p: Dictionary) -> void: if ws and offen: ws.send_text(JSON.stringify({"type": typ, "dst": an_, "payload": p}))
func _process(dt: float) -> void:
	if ws == null: return
	ws.poll(); var z := ws.get_ready_state()
	if z == WebSocketPeer.STATE_OPEN:
		puls += dt
		if puls > 5: puls = 0; ws.send_text('{"type":"HEARTBEAT"}')
		while ws and ws.get_available_packet_count() > 0: _nachricht(ws.get_packet().get_string_from_utf8())
	elif z == WebSocketPeer.STATE_CLOSED and host and an: ws = null; status.emit("Vermittlung getrennt, verbinde neu …"); await get_tree().create_timer(3).timeout; if host and an: _ws(PRE + code.to_lower())
	if not host and an and not ich_da: zeit -= dt; if zeit < 0: verlassen(); getrennt.emit("Raum nicht gefunden oder Verbindung blockiert. Code prüfen und noch einmal versuchen.")
func _nachricht(t: String) -> void:
	var m: Variant = JSON.parse_string(t); if not m is Dictionary: return
	if G.args.has("test"): print("  WS< ", t.left(120))
	var d: Dictionary = m; var src: String = d.get("src", ""); var p: Dictionary = d.get("payload") if d.get("payload") is Dictionary else {}
	match d.get("type", ""):
		"OPEN":
			offen = true
			if host: status.emit("Raum offen. Code: " + code)
			else: _senden("OFFER", PRE + code.to_lower(), {"beitritt": 1})
		"ID-TAKEN": if host: code = _zuf(5); _ws(PRE + code.to_lower()); liste.emit()
		"EXPIRE": if not host: verlassen(); getrennt.emit("Raum %s wurde nicht gefunden." % code)
		"OFFER":
			if host and p.has("beitritt"):
				if namen.size() >= 4 or von.has(src): return
				var i := naechste; naechste += 1; von[src] = i; var c := _verb(i, src); fern[i] = c; mp.add_peer(c, i); c.create_offer()
			elif not host and p.has("sdp"): var i := int(p.nr); mp = WebRTCMultiplayerPeer.new(); mp.create_client(i); var c := _verb(1, src); fern[1] = c; mp.add_peer(c, 1); multiplayer.multiplayer_peer = mp; c.set_remote_description("offer", p.sdp); status.emit("Raum gefunden, verbinde …")
		"ANSWER": if von.has(src): (fern[von[src]] as WebRTCPeerConnection).set_remote_description("answer", p.sdp)
		"CANDIDATE": var k: int = von.get(src, 1); if fern.has(k): (fern[k] as WebRTCPeerConnection).add_ice_candidate(p.mid, int(p.idx), p.sdp)
func _verb(i: int, an_: String) -> WebRTCPeerConnection:
	var c := WebRTCPeerConnection.new(); c.initialize(ICE)
	c.session_description_created.connect(func(t: String, s: String) -> void: c.set_local_description(t, s); _senden("OFFER" if t == "offer" else "ANSWER", an_, {"sdp": s, "nr": i}))
	c.ice_candidate_created.connect(func(mid: String, idx: int, s: String) -> void: _senden("CANDIDATE", an_, {"mid": mid, "idx": idx, "sdp": s})); return c
func _namen_senden() -> void: liste.emit(); if host: namen_neu.rpc(namen)
@rpc("any_peer", "reliable") func hallo(n: String) -> void: if host: namen[multiplayer.get_remote_sender_id()] = n.left(16); _namen_senden()
@rpc("authority", "reliable") func namen_neu(n: Dictionary) -> void: namen = n; liste.emit()
@rpc("authority", "reliable") func start(m: String, s: int, n: Dictionary) -> void: namen = n; get_tree().current_scene.beginnen(m, s)
@rpc("any_peer", "unreliable_ordered") func lage(d: PackedFloat32Array) -> void: if spiel: spiel.netz_lage(multiplayer.get_remote_sender_id(), d)
@rpc("authority", "unreliable_ordered") func bots(d: PackedFloat32Array) -> void: if spiel: spiel.netz_bots(d)
@rpc("any_peer", "reliable") func tat(a: Array) -> void: if spiel: spiel.netz_tat(multiplayer.get_remote_sender_id(), a)
func alle(a: Array) -> void: if aktiv(): tat.rpc(a)
func chef(a: Array) -> void: # an den Gastgeber, notfalls direkt
	if not meister(): tat.rpc_id(1, a)
	elif spiel: spiel.netz_tat(ich(), a)
