class_name PruefNetz
extends RefCounted
# Zwei Prozesse auf einem Rechner (ENet statt WebRTC, sonst derselbe Weg): bekommt Beute nur einer, öffnet eine Truhe nur einmal, sehen beide dasselbe?
# Aufruf: --test=netz --rolle=host und in einem zweiten Prozess --test=netz --rolle=gast
var p: Pruef; var m: Node3D; var s: Spiel; var host := false; var schlecht := 0
func _init(q: Pruef) -> void: p = q; m = q.m; host = G.args.get("rolle", "host") == "host"
func ok(n: String, w: bool, mehr := "") -> void:
	if not w: schlecht += 1
	print("NETZ ", "Gastgeber" if host else "Gast     ", " ", "ok     " if w else "FEHLER ", n, " ", mehr)
func warte(sek: float) -> void: await m.get_tree().create_timer(sek).timeout
func bis(f: Callable, sek := 20.0) -> bool:
	var t := 0.0
	while t < sek and not f.call(): await warte(.05); t += .05
	return f.call()
func treffen(n: float) -> void: # Gleichschritt über Markierungen auf der Karte: beide warten, bis der andere so weit ist
	s.tat_alle(["mark", Vector2(n, 0)]); await bis(func() -> bool: return s.marken.size() == 2 and s.marken.values().all(func(x: Vector2) -> bool: return x.x >= n), 30.0)
func bild_kisten() -> int: return hash(s.kisten.keys().map(func(n: int) -> Array: return [n, s.kisten[n].auf, (s.kisten[n].p as Vector3).snapped(Vector3.ONE * .01)]))
func bild_beute() -> int:
	var l := s.beute.keys(); l.sort(); return hash(l.map(func(n: int) -> Array: return [n, s.beute[n].art, s.beute[n].n, s.beute[n].st, (s.beute[n].p as Vector3).snapped(Vector3.ONE * .02)]))
func mein(art: String) -> int: return s.ich.slots.filter(func(x: Dictionary) -> bool: return x.get("art", "") == art).size()
func lauf() -> void:
	var e := ENetMultiplayerPeer.new(); Netz.verlassen()
	if host: e.create_server(28997, 3)
	else: await warte(1.0); e.create_client("127.0.0.1", 28997)
	Netz.lokal = true; Netz.an = true; Netz.host = host; m.multiplayer.multiplayer_peer = e; if host: Netz.namen = {1: G.name_ich}; Netz.kits = {1: Profil.kit()}
	if not await bis(func() -> bool: return Netz.namen.size() == 2, 60.0): ok("Verbindung", false); return
	if host: await warte(.5); m.modus = "br"; m._start()
	await bis(func() -> bool: return m.spiel != null, 30.0); s = m.spiel; G.args["auto"] = "1"; ok("Runde läuft", s != null and s.akt.size() >= 2, str(s.akt.keys())); s.set_physics_process(true); await warte(.5); s.ich.modus = "boden"; if host: s.ferne.clear()
	if host: for id: int in s.akt.keys(): if s.akt[id].bot: s.akt[id].queue_free(); s.akt.erase(id)
	var nr := 0; for n: int in s.kisten: if s.kisten[n].node is Truhe: nr = n; break
	s.ich.global_position = s.kisten[nr].p + Vector3(0, .1, 0) + Vector3(sin(s.kisten[nr].w), 0, cos(s.kisten[nr].w)) * (1.1 if host else 1.6); s.ich.velocity = Vector3.ZERO; await treffen(1)
	print("NETZ PRÜF %s Kisten %d Beute %d Zone %s" % ["host" if host else "gast", bild_kisten(), bild_beute(), s.ziel_z.snapped(Vector2.ONE)])
	# 1. Beide öffnen dieselbe Truhe gleichzeitig
	var vor := s.beute.size(); await treffen(1.5)
	for i in 3: Netz.chef(["oeffne", nr])
	await warte(1.0); await treffen(2); var neu := s.beute.size() - vor; ok("Truhe nur einmal geöffnet", neu >= 5 and neu <= 6, "%d Stücke" % neu); print("NETZ PRÜF %s nach Truhe %d" % ["host" if host else "gast", bild_beute()])
	# 2. Beide greifen dieselbe Waffe, jeder zehnmal
	var wn := 0; for n: int in s.beute: if Waffen.ist_waffe(s.beute[n].art): wn = n
	var art: String = s.beute[wn].art; await warte(1.2); await treffen(3)
	for i in 10: Netz.chef(["will", wn])
	await warte(1.0); await treffen(4); print("NETZ WAFFE %s hat %d" % ["host" if host else "gast", mein(art)]); ok("Waffe liegt nicht mehr da", not s.beute.has(wn))
	# 3. Beide werfen gleichzeitig je drei Dinge ab: Nummern dürfen sich nicht überschneiden
	s.geworfen.clear(); vor = s.beute.size(); await treffen(4.5)
	for i in 3: s.leg_alle(s.ich.global_position + Vector3(4 + i, 0, 3 if host else -3), ["verband" if host else "platte", 1 + i, 0])
	await warte(1.0); await treffen(5); ok("sechs Dinge liegen da", s.beute.size() - vor == 6, str(s.beute.size() - vor)); print("NETZ PRÜF %s nach Abwurf %d" % ["host" if host else "gast", bild_beute()])
	# 4. Tasche: beide wollen alles
	if host: s.tat_alle(["tasche", 77, s.ich.global_position + Vector3(.3, 0, 0), [["praezision", 1, 3], ["m:schwer", 5, 0], ["platte", 1, 0]]])
	await bis(func() -> bool: return s.taschen.has(77)); var a0: int = s.ich.vorrat.schwer; var sn := mein("praezision"); await treffen(6)
	for i in 3: Netz.chef(["twill", 77, 2 - i, ["praezision", "m:schwer", "platte"][2 - i]])
	await warte(1.0); await treffen(7); print("NETZ TASCHE %s Sniper %d Munition %d" % ["host" if host else "gast", mein("praezision") - sn, s.ich.vorrat.schwer - a0]); ok("Tasche leer", not s.taschen.has(77))
	# 5. Beide steigen gleichzeitig ins selbe Quad: einer fährt, einer sitzt hinten
	var f: Fahrzeug = s.fahrz[1]; s.ich.modus = "boden"; s.ich.global_position = f.global_position + Vector3(1.4 if host else -1.4, .2, 0); await warte(.5); await treffen(8); s.einsteigen(1); await warte(1.0); ok("beide sitzen auf verschiedenen Plätzen", f.sitze[0] != 0 and f.sitze[1] != 0 and f.sitze[0] != f.sitze[1], str(f.sitze)); print("NETZ PRÜF %s Sitze %d" % ["host" if host else "gast", hash(f.sitze)]); await treffen(9)
	s.aussteigen(); await warte(.7); await treffen(10); ok("beide abgestiegen", f.sitze == [0, 0], str(f.sitze))
	# 6. Zone und Schaden
	if host: s.pt = 0.0
	await warte(1.0); await treffen(11); print("NETZ PRÜF %s Zone %s %.0f" % ["host" if host else "gast", s.ziel_z.snapped(Vector2.ONE), s.ziel_r]); if not host: Netz.chef(["schaden", 1, 30.0])
	await warte(.8); await treffen(12); var g: Akteur = s.akt[1]; ok("im selben Team kein Schaden", g.hp + g.sch >= 100.0, "%.0f" % (g.hp + g.sch)); print("NETZ ", "Gastgeber" if host else "Gast", " Fehler: ", schlecht); await warte(1.0 if not host else 2.5); Netz.lokal = false
