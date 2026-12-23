class_name PruefTakt
extends RefCounted
# Rechenzeit der Spiellogik: Mittel, 99. Perzentil und größter Wert je Abschnitt, dazu einzelne teure Ereignisse (Bot taucht auf, Truhe, Bauen, Explosion).
# Zeiten gelten für diesen Rechner; ein Handykern braucht grob das Drei- bis Vierfache.
var p: Pruef; var m: Node3D; var s: Spiel; var z := {}
func _init(q: Pruef) -> void: p = q; m = q.m
func miss(n: String, f: Callable) -> void:
	var t := Time.get_ticks_usec(); f.call(); t = Time.get_ticks_usec() - t; if not z.has(n): z[n] = PackedFloat32Array()
	z[n].append(t / 1000.0)
func aus(titel: String) -> void:
	print("TAKT ", titel)
	for n: String in z:
		var l: PackedFloat32Array = z[n]; var q := l.duplicate(); q.sort(); var su := 0.0
		for x in l: su += x
		print("  TAKT %-34s %5d mal, Mittel %6.3f ms, 99 %%: %6.3f, größter %6.3f" % [n, l.size(), su / l.size(), q[int((l.size() - 1) * .99)], q[-1]])
	z = {}
func lauf() -> void:
	m.beginnen("br", 77); s = m.spiel; var a := s.ich; await p.phys(6); G.args["auto"] = "1"; G.adm.unl = true; G.adm.god = true; a.modus = "boden"; a.global_position = Vector3(6, m.welt.hoch(6, 3) + .1, 3); s._voll(a); s.kpos = a.kopf(); a.sol.schirm_auf(false)
	s.set_process(false); s.set_physics_process(false); m.hud.set_process(false); var dt := 1.0 / 60.0
	for i in 14: var b := s._bot_neu(-7000 - i, "Nah", 900 + i); b.global_position = Vector3(6 + cos(i * .9) * (8 + i * 2), 0, 3 + sin(i * .9) * (8 + i * 2)); b.global_position.y = m.welt.hoch(b.global_position.x, b.global_position.z) + .2
	for i in int(G.args.get("bilder", "900")):
		await m.get_tree().physics_frame; a.wunsch = Vector2(.2, -1); a.gier += .006; a.hp = 100
		miss("Physiktakt gesamt", func() -> void: s._physics_process(dt)); miss("Bildtakt gesamt", func() -> void: s._process(dt)); miss("HUD Rechnen", func() -> void: m.hud._process(dt))
	aus("im Dorf mit %d Bots in der Nähe" % s.akt.values().filter(func(x: Akteur) -> bool: return x.bot).size())
	for i in 200: # Anteile einzeln
		await m.get_tree().physics_frame; miss("Bots", func() -> void: s._bots(dt)); miss("Fahrzeuge", func() -> void: s._fz_takt(dt)); miss("Türen", func() -> void: s.tuer_t = 1.0; s._tueren(dt)); miss("eigene Figur laufen", func() -> void: a.laufen(dt, m.welt.hoch(a.global_position.x, a.global_position.z)))
		miss("Haltung eine Figur", func() -> void: a.sol._takt = 0; a.sol._neu = true; a.sol.schritt(dt)); miss("Selbst sammeln", s._selbst_sammeln); miss("naechstes()", s.naechstes); miss("Kamera", func() -> void: s.kamera(dt)); miss("Gras", func() -> void: m.welt.gras_um(s.kam.global_position)); miss("Chams, Zielhilfe", func() -> void: s._chams(); s._aim(dt)); miss("Trümmer und Funken", func() -> void: s.fx._process(dt)); miss("Hackziel", s.hackziel)
		miss("alle Figuren zeigen", func() -> void: for id: int in s.akt: s.akt[id].zeigen(dt, 1.0))
		miss("Schritte aller", func() -> void: for id: int in s.akt: s._schritte(s.akt[id]))
		miss("Vorbereiten Bauform", func() -> void: s.bau.vorbereiten(1))
	aus("Anteile"); var wach := 0
	for n: int in s.fahrz: var f: Fahrzeug = s.fahrz[n]; if f.velocity != Vector3.ZERO or f.ruhe <= 1.0: wach += 1; if wach < 6: print("  TAKT wach: ", f.art, " ", n, " v=", f.velocity.length(), " Räder ", f.am_grund, " ruhe ", f.ruhe, " Ort ", f.global_position.round())
	print("  TAKT Fahrzeuge wach ", wach, " von ", s.fahrz.size())
	for i in 24: await m.get_tree().physics_frame; miss("Bot taucht auf", func() -> void: var b := s._bot_neu(-5000 - i, "T", 900 + i); b.global_position = a.global_position + Vector3(6 + i, .2, 4); b.merk()); miss("Bot erstes Bild", func() -> void: s.akt[-5000 - i].zeigen(dt, 1.0))
	for i in 24: await m.get_tree().physics_frame; miss("Bot verschwindet", func() -> void: s.akt[-5000 - i].queue_free(); s.akt.erase(-5000 - i))
	for k: int in s.kisten.keys().filter(func(x: int) -> bool: return not s.kisten[x].auf).slice(0, 40): await m.get_tree().physics_frame; miss("Truhe öffnen", func() -> void: s.tat_alle(["kiste", k, k]))
	var B0 := Vector2i(-31, 11)
	for i in 40: await m.get_tree().physics_frame; miss("Bauteil setzen", func() -> void: s.tat_alle(["bau", ["w", "b", "r"][i % 3], [B0.x + i % 8, B0.y + i / 8, 0, i % 4], "holz"]))
	for k: String in s.bau.teile.keys():
		await m.get_tree().physics_frame; miss("Bauteil Treffer", func() -> void: s._teilschaden(k, 60, a.global_position))
		if not s.bau.teile.has(k): continue
		miss("Bauteil zerstören", func() -> void: s._teilschaden(k, 999, a.global_position))
	var hk: Array = m.welt.fest.st.keys().filter(func(x: String) -> bool: return x[0] == "H"); 
	for i in 30:
		await m.get_tree().physics_frame; var k: String = hk[(i * 977) % hk.size()]
		if not m.welt.fest.lebt(k): continue
		miss("Haus erster Treffer", func() -> void: s._teilschaden(k, 20, a.global_position)); miss("Haus zweiter Treffer", func() -> void: s._teilschaden(k, 20, a.global_position)); miss("Hausteil zerstören", func() -> void: s._teilschaden(k, 9999, a.global_position))
	for i in 5: await p.phys(20); var fk: int = s.fahrz.keys()[0]; miss("Fahrzeug explodiert", func() -> void: s._fz_schaden(fk, 9999))
	for i in 10: await m.get_tree().physics_frame; miss("Tasche fällt", func() -> void: s._ausruestung(a.global_position + Vector3(i, .3, 5), [["gewehr", 30, 2], ["m:mittel", 60, 0]]))
	aus("Einzelereignisse"); G.adm.unl = false; G.adm.god = false
