extends Node
# Zusammen spielen per Raumcode. Die Geräte verbinden sich direkt (WebRTC); der freie PeerJS-Server vermittelt nur den Aufbau.
signal status(t: String)
signal liste
signal getrennt(t: String)
const PRE := "sturmfront-g2-"
const ICE := {"iceServers": [{"urls": ["stun:stun.l.google.com:19302"]}, {"urls": ["turn:eu-0.turn.peerjs.com:3478", "turn:us-0.turn.peerjs.com:3478"], "username": "peerjs", "credential": "peerjsp"}]}
var ws: WebSocketPeer; var mp: WebRTCMultiplayerPeer; var code := ""; var host := false; var an := false; var fern := {}; var von := {}; var puls := 0.0; var offen := false; var namen := {}; var kits := {}; var naechste := 2; var zeit := 0.0; var spiel: Node; var ich_da := false
var lokal := false # nur Prüflauf: zwei Prozesse auf einem Rechner über ENet statt WebRTC, gleiche Nachrichten
func aktiv() -> bool: return an and (mp != null or lokal)
func sendbar() -> bool: # es gibt mindestens eine offene Leitung
	if not aktiv(): return false
	if lokal: return multiplayer.get_peers().size() > 0
	for k: int in fern: if (fern[k] as WebRTCPeerConnection).get_connection_state() == WebRTCPeerConnection.STATE_CONNECTED and k in multiplayer.get_peers(): return true
	return false
func meister() -> bool: return not aktiv() or host
func ich() -> int: return multiplayer.get_unique_id() if aktiv() else 1
func _ready() -> void:
	multiplayer.peer_connected.connect(_da)
	multiplayer.peer_disconnected.connect(_weg, CONNECT_DEFERRED)
func _da(i: int) -> void:
	if host: status.emit("Mitspieler verbunden")
	elif i == 1: ich_da = true; hallo.rpc_id(1, G.name_ich, Profil.kit()); status.emit("Verbunden")
func _weg(i: int) -> void:
	alt.append(fern.get(i)); namen.erase(i); kits.erase(i); fern.erase(i)
	for q: String in von.keys(): if von[q] == i: von.erase(q)
	if not host and i == 1: verlassen(true); getrennt.emit("Der Gastgeber hat das Spiel verlassen.")
	elif host: _namen_senden(); getrennt.emit("")
	if spiel: spiel.spieler_weg(i)
func _ws(id: String) -> void: ws = WebSocketPeer.new(); offen = false; var e := ws.connect_to_url("wss://0.peerjs.com/peerjs?key=peerjs&id=%s&token=%s&version=1.5.4" % [id, _zuf(10).to_lower()]); if e != OK: status.emit("Keine Internetverbindung")
func _zuf(n: int) -> String:
	var s := ""; for i in n: s += "ABCDEFGHJKMNPQRSTUVWXYZ23456789"[randi() % 31]
	return s
func hosten(c := "") -> void:
	verlassen(); host = true; an = true; code = c if c != "" else _zuf(5); mp = WebRTCMultiplayerPeer.new(); mp.create_server(); multiplayer.multiplayer_peer = mp; namen = {1: G.name_ich}; kits = {1: Profil.kit()}; naechste = 2; _ws(PRE + code.to_lower()); status.emit("Raum wird geöffnet …"); liste.emit()
func beitreten(c: String) -> void:
	verlassen(); host = false; an = true; ich_da = false; code = c.strip_edges().to_upper(); zeit = 25.0; _ws(PRE + "g-" + _zuf(12).to_lower()); status.emit("Suche Raum %s …" % code)
func verlassen(tot := false) -> void: # tot: die Gegenseite ist schon weg. Im Browser dann nichts mehr schließen, sonst ruft er ins Leere und das Spiel bleibt stehen
	var still := tot and OS.has_feature("web")
	if ws: ws.close()
	ws = null; an = false; host = false; namen = {}; von = {}; ich_da = false
	if not still: for k: int in fern: (fern[k] as WebRTCPeerConnection).close()
	if fern.size() or mp: alt.append([fern.values(), mp]) # Browser: Rückrufe laufen kurz nach, Objekte nicht sofort freigeben
	fern = {}
	var m := mp; mp = null; multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new(); if m and not still: m.close()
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
			else: # der Beitretende schickt das Verbindungsangebot, wie bei PeerJS üblich
				var i := randi_range(2, 2000000000); mp = WebRTCMultiplayerPeer.new(); mp.create_client(i); vid = "dc_" + _zuf(10).to_lower(); var c := _verb(i, PRE + code.to_lower(), vid); fern[1] = c; mp.add_peer(c, 1); multiplayer.multiplayer_peer = mp; c.create_offer()
		"ID-TAKEN": if host: code = _zuf(5); _ws(PRE + code.to_lower()); liste.emit()
		"EXPIRE": if not host and not ich_da: verlassen(); getrennt.emit("Raum %s wurde nicht gefunden." % code)
		"OFFER":
			if not host or namen.size() >= 4 or von.has(src) or not p.get("sdp") is Dictionary: return
			var i := int((p.get("metadata", {}) as Dictionary).get("nr", 0)); if i < 2 or fern.has(i): return
			von[src] = i; var c := _verb(i, src, str(p.get("connectionId", ""))); fern[i] = c; mp.add_peer(c, i); c.set_remote_description("offer", p.sdp.sdp)
		"ANSWER": if not host and fern.has(1) and p.get("sdp") is Dictionary: status.emit("Raum gefunden, verbinde …"); (fern[1] as WebRTCPeerConnection).set_remote_description("answer", p.sdp.sdp)
		"CANDIDATE":
			var k: int = von.get(src, 0) if host else 1
			if fern.has(k) and p.get("candidate") is Dictionary: (fern[k] as WebRTCPeerConnection).add_ice_candidate(str(p.candidate.sdpMid), int(p.candidate.sdpMLineIndex), str(p.candidate.candidate))
var vid := ""; var alt: Array = []
func _verb(i: int, an_: String, v: String) -> WebRTCPeerConnection:
	var c := WebRTCPeerConnection.new(); c.initialize(ICE)
	c.session_description_created.connect(func(t: String, s: String) -> void:
		c.set_local_description(t, s); var p := {"sdp": {"type": t, "sdp": s}, "type": "data", "connectionId": v}
		if t == "offer": p.merge({"metadata": {"nr": i}, "label": v, "reliable": true, "serialization": "binary"})
		_senden(t.to_upper(), an_, p))
	c.ice_candidate_created.connect(func(mid: String, idx: int, s: String) -> void: _senden("CANDIDATE", an_, {"candidate": {"candidate": s, "sdpMid": mid, "sdpMLineIndex": idx}, "type": "data", "connectionId": v})); return c
func kit_neu() -> void: # neue Ausrüstung den Mitspielern mitteilen
	if not aktiv(): return
	if host: kits[1] = Profil.kit()
	elif sendbar(): hallo.rpc_id(1, G.name_ich, Profil.kit())
func _namen_senden() -> void: liste.emit(); if host and sendbar(): namen_neu.rpc(namen)
@rpc("any_peer", "reliable") func hallo(n: String, k: Array) -> void: if host: var i := multiplayer.get_remote_sender_id(); namen[i] = n.left(16); kits[i] = k; _namen_senden()
@rpc("authority", "reliable") func namen_neu(n: Dictionary) -> void: namen = n; liste.emit()
@rpc("authority", "reliable") func start(m: String, s: int, n: Dictionary, k: Dictionary) -> void: namen = n; kits = k; get_tree().current_scene.beginnen(m, s)
@rpc("any_peer", "unreliable_ordered") func lage(d: PackedFloat32Array) -> void: if spiel: spiel.netz_lage(multiplayer.get_remote_sender_id(), d)
@rpc("authority", "unreliable_ordered") func bots(d: PackedFloat32Array) -> void: if spiel: spiel.netz_bots(d)
@rpc("any_peer", "reliable") func tat(a: Array) -> void: if spiel: spiel.netz_tat(multiplayer.get_remote_sender_id(), a)
@rpc("any_peer", "unreliable_ordered") func fahrt(d: PackedFloat32Array) -> void: if spiel: spiel.netz_fahrt(multiplayer.get_remote_sender_id(), d)
func alle(a: Array) -> void: if sendbar(): tat.rpc(a)
func chef(a: Array) -> void: # an den Gastgeber, notfalls direkt
	if not meister():
		if sendbar(): tat.rpc_id(1, a)
	elif spiel: spiel.netz_tat(ich(), a)
