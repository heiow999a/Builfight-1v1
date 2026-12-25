class_name PruefEingabe
extends RefCounted
# Löst jede Funktion einmal mit dem Controller und einmal mit den Fingern aus und schaut, ob sie wirkt
var p: Pruef; var m: Node3D; var s: Spiel; var h: Hud; var gut := 0; var nein: Array[String] = []; var weg := ""
func _init(q: Pruef) -> void: p = q; m = q.m
func ok(n: String, w: bool) -> void:
	if w: gut += 1
	else: nein.append(weg + ": " + n)
func pad(kn: Array, l := Vector2.ZERO, r := Vector2.ZERO, bilder := 3) -> void:
	var k: Array[bool] = []; k.resize(16)
	for i: int in kn: k[i] = true
	Hud.pad_test = {k = k, l = l, r = r, aktiv = kn.size() > 0 or l != Vector2.ZERO or r != Vector2.ZERO}; await p.warte(bilder)
func tipp(i: int, halten := 2) -> void: await pad([i], Vector2.ZERO, Vector2.ZERO, halten); await pad([])
func finger(q: Vector2, an: bool, nr := 3) -> void:
	var e := InputEventScreenTouch.new(); e.index = nr; e.pressed = an; e.position = h.get_global_transform_with_canvas() * q; h._finger(e); await p.warte(2)
func wisch(q: Vector2, nr := 3) -> void: var e := InputEventScreenDrag.new(); e.index = nr; e.position = h.get_global_transform_with_canvas() * q; h._wisch(e); await p.warte(2)
func knopf(n: String) -> void:
	h._layout()
	if not h.knoepfe.has(n): nein.append(weg + ": Knopf fehlt: " + n); return
	var q: Vector2 = h.knoepfe[n][0]; await finger(q, true); await finger(q, false)
func frisch() -> void:
	var a := s.ich; s.edit_zu(); s.baut = false; p.leer(s); p.hin(Vector3(-150, 0, 60), 0); a.slots = [{art = "gewehr", st = 2, mag = 10}, {art = "flinte", st = 1, mag = 5}, {art = "verband", n = 3}, {}, {}]; a.vorrat = {leicht = 40, mittel = 90, schwer = 5, schrot = 12}; a.mat = {holz = 200, ziegel = 100, metall = 60}; a.hp = 60; a.heilzeit = 0; a.ladezeit = 0; a.takt = 0; s.waehlen(0, true); s.waehlen(1, true)
	for n: int in s.taschen.keys(): s.taschen[n].node.queue_free()
	s.taschen.clear(); for n: int in s.beute.keys(): if s.beute[n].p.distance_to(a.global_position) < 9: s.beute[n].node.queue_free(); s.beute.erase(n)
	h.such_t = 0; await p.phys(8); await p.warte(2)
func tasche(nr: int) -> void: s.tat_alle(["tasche", nr, s.ich.global_position + Vector3(.9, 0, -.6), [["smg", 32, 3], ["pistole", 16, 0], ["platte", 1, 0]]]); await p.warte(12)
func lauf() -> void:
	m.beginnen("br", 31); s = m.spiel; h = m.hud; await p.phys(4); G.args.erase("auto"); s.fertig = true
	for id: int in s.akt.keys(): if s.akt[id].bot: s.akt[id].queue_free(); s.akt.erase(id)
	s.ferne.clear(); var a := s.ich
	if G.args.has("nurbild"):
		await frisch(); await tasche(901); G.pad = true; Hud.pad_test = {}; h.sack_auf(); await pad([], Vector2.ZERO); await p.bild("e_inventar"); h.sack_zu(); await p.warte(6); await p.bild("e_tasche"); Hud.pad_test = {}; G.pad = false; G.touch = true; h.sack_auf(); await p.warte(3); await p.bild("e_inventar2"); h.sack_zu()
		await frisch(); G.touch = true; var x := s._bot_neu(-7000, "Lauter", 900); x.set_physics_process(false); h.laut_da(x, a.global_position + Vector3(10, 0, 0), "schritt"); x.id = -7001; h.laut_da(x, a.global_position + Vector3(-18, 0, 6), "schritt"); h.laut_da(x, a.global_position + Vector3(0, 0, -40), "schuss"); for lk: String in h.laute: h.laute[lk].t = 9.0
		await p.warte(3); await p.bild("e_laute"); h.sack_zu(); G.pad = false; G.touch = true
		G.E.renn = false; G.E.rutsch_k = false; await p.warte(40); await p.bild("e_knopf_aus"); G.E.renn = true; G.E.rutsch_k = true; h.lauf_fest = true; await p.warte(6); await p.bild("e_knopf_an"); m.optionen(); await p.warte(4); m.opt.zeige(0); await p.warte(6); await p.bild("e_opt"); m.opt.hud_an(); await p.warte(6); await p.bild("e_schieben"); G.E.renn = false; G.E.rutsch_k = false; return
	# ---------- Controller
	G.edit_auto = false; weg = "Controller"; await frisch(); await pad([], Vector2.ZERO); await tipp(9); ok("Pause", h.pausiert); await tipp(0); ok("Weiter", not h.pausiert)
	G.adm.speed = 100.0; var o := a.global_position; await pad([], Vector2(0, -1)); await p.phys(40); ok("Laufen", a.global_position.distance_to(o) > 1.5); ok("Rennen", a.sprint); if not a.sprint: print("PAD ", h.pw, " ", a.zielen, " ", h.lauf_fest, " ", h.stick_an, " ", a.modus)
	await pad([])
	var g0 := a.gier; await pad([], Vector2.ZERO, Vector2(1, 0), 6); ok("Umsehen", absf(a.gier - g0) > .02); await pad([])
	await tipp(0); await p.phys(6); ok("Springen", a.global_position.y > s.welt.hoch(a.global_position.x, a.global_position.z) + .15); await p.phys(60); await tipp(11); ok("Ducken", a.ducken); await tipp(11)
	await pad([6]); ok("Zielen", a.zielen); await pad([6, 7]); await p.phys(12); ok("Schießen", a.sl().mag < 10); await pad([]); ok("Zielen aus", not a.zielen)
	a.ladezeit = 0; await tipp(2); ok("Nachladen", a.ladezeit > 0); a.ladezeit = 0; await tipp(5); ok("Nächste Waffe", a.platz == 2); await tipp(4); ok("Vorige Waffe", a.platz == 1); await tipp(3); ok("Hacke", a.platz == 0); await tipp(3); ok("Zurück zur Waffe", a.platz > 0)
	await tipp(14); ok("Verband wählen", a.waffe == "verband"); await p.phys(24); await pad([7]); await p.phys(6); ok("Verband benutzen", a.heilzeit > 0); await pad([]); a.heilzeit = 0
	await tipp(1); ok("Baumodus an", s.baut)
	for q: Array in [[7, "w"], [6, "r"], [5, "b"], [4, "d"]]:
		p.leer(s); p.hin(Vector3(-150, 0, 60), 0); await p.phys(6); a.neig = -.1; await tipp(q[0]); await p.phys(16); var da := false; for k: String in s.bau.teile: if s.bau.teile[k].typ == q[1]: da = true
		ok("Bauen " + q[1], da)
	var ba := s.bau_art; await tipp(13); ok("Material wechseln", s.bau_art != ba); p.leer(s); await p.phys(6); await tipp(7); await p.phys(10); await tipp(10); ok("Edit öffnen", s.edit.size() > 0); await pad([5]); ok("Edit Feld", s.edit.size() > 0 and s.edit.mask != 0); await pad([]); await tipp(7); ok("Edit zurücksetzen", s.edit.size() == 0 or s.edit.mask == 0); await tipp(10); ok("Edit fertig", s.edit.is_empty()); s.baut = true; await tipp(3); ok("Baumodus aus", not s.baut)
	await frisch(); s.tat_alle(["leg", a.global_position + Vector3(0, .1, -1.2), ["smg", 32, 2]]); await p.warte(14); await tipp(2); ok("Waffe aufheben", a.slots.any(func(x: Dictionary) -> bool: return x.get("art", "") == "smg"))
	await frisch(); await tasche(901); ok("Tasche erkannt", h.naechst.size() and h.naechst[0] == "t"); await tipp(13); ok("Tasche auswählen", h.twahl == 1); await tipp(2); ok("Ausgewähltes genommen", a.slots.any(func(x: Dictionary) -> bool: return x.get("art", "") == "pistole") and not a.slots.any(func(x: Dictionary) -> bool: return x.get("art", "") == "smg"))
	await tipp(15); ok("Inventar auf", h.sack); await p.bild("e_inventar"); ok("Beute im Inventar", h.snah.size() == 2 and h.swahl == "n0"); await tipp(0); ok("Beute im Inventar nehmen", a.slots.any(func(x: Dictionary) -> bool: return x.get("art", "") == "smg"))
	h.swahl = "c0"; await tipp(0); await tipp(15); ok("Auswahl rechts", h.swahl == "c1"); await tipp(0); ok("Plätze tauschen", a.slots[0].art == "flinte" and a.slots[1].art == "gewehr"); await tipp(2); ok("Ablegen", a.slots[1].is_empty())
	await tipp(13); ok("Auswahl runter", int(h.swahl.substr(1)) >= 5); h.swahl = "c9"; var ho: int = a.mat.holz; await tipp(2); await p.phys(30); ok("Holz teilen", a.mat.holz == ho - 50); h.swahl = "c6"; await tipp(3); await p.phys(20); ok("Munition alles ablegen", a.vorrat.mittel == 0); await tipp(1); ok("Inventar zu", not h.sack)
	await frisch(); await pad([12]); ok("Tanzrad", h.tanzwahl); await pad([12], Vector2.ZERO, Vector2(0, -1)); await pad([]); ok("Tanz", a.sol.tanz != ""); s.tanzen("")
	await tipp(8); ok("Karte auf", h.gk.visible); await p.warte(2); await tipp(8); ok("Karte zu", not h.gk.visible); h.gk.zu(); await tipp(9); await tipp(4); ok("Pause ohne Karte", not h.gk.visible and not h.knoepfe.has("kart")); await tipp(0); ok("Weiter nach Pause", not h.pausiert); Hud.pad_test = {}; print("CONTROLLER ok=", gut, " Fehler=", nein)
	# ---------- Finger
	gut = 0; nein = []; weg = "Touch"; G.pad = false; G.touch = true; await frisch(); G.touch = true; G.E.renn = false; G.E.rutsch_k = false; G.adm.speed = 100.0; h._layout(); o = a.global_position; var st: Vector2 = h.pl.stick[0]; await finger(st, true, 5); await wisch(st + Vector2(0, -80) * h.S, 5); await p.phys(40); ok("Laufen", a.global_position.distance_to(o) > 1.5); var tl := Vector2(a.velocity.x, a.velocity.z).length(); ok("Laufen ohne Sprint", not a.sprint and absf(tl - 5.6) < .3)
	await knopf("ducken"); await p.phys(4); ok("Ducken im Laufen rutscht nicht", a.ducken and not a.rutscht); await knopf("ducken")
	await knopf("renn"); await p.phys(60); var tsp := Vector2(a.velocity.x, a.velocity.z).length(); ok("Sprint an", a.sprint and absf(tsp - 7.6) < .3); print("TEMPO Laufen %.1f, Sprint %.1f" % [tl, tsp])
	o = a.global_position; await knopf("ducken"); await p.phys(12); ok("Ducken im Sprint rutscht", a.rutscht and a.ducken and Vector2(a.velocity.x, a.velocity.z).length() > 6.5); var rz := 0
	while a.rutscht and rz < 200: await p.phys(1); rz += 1
	print("RUTSCHEN %.1f m, %.2f s" % [a.global_position.distance_to(o), (rz + 12) / 60.0]); ok("Steht nach dem Rutschen auf", not a.ducken and rz < 80); await p.phys(50); ok("Sprintet danach weiter", Vector2(a.velocity.x, a.velocity.z).length() > 7.0)
	G.E.rutsch_k = true; await p.phys(30); await knopf("ducken"); await p.phys(4); ok("Eigener Knopf: Ducken duckt nur", a.ducken and not a.rutscht); await knopf("ducken"); await p.phys(70); await knopf("rutsch"); await p.phys(5); ok("Eigener Knopf rutscht", a.rutscht); await p.phys(90); ok("und steht auf", not a.ducken); G.E.rutsch_k = false
	await finger(st, false, 5); await p.phys(20); ok("Losgelassen bleibt er stehen", Vector2(a.velocity.x, a.velocity.z).length() < .3)
	await finger(st, true, 5); await wisch(h.pl.renn[0] - st, 5) ; await finger(h.pl.renn[0], false, 5); await p.phys(60); ok("Läuft ohne Finger weiter", h.lauf_fest and Vector2(a.velocity.x, a.velocity.z).length() > 7.0); await knopf("renn"); await p.phys(40); ok("Knopf hält an", not h.lauf_fest and G.E.renn and Vector2(a.velocity.x, a.velocity.z).length() < .3); await knopf("renn"); ok("Sprint aus", not G.E.renn); await frisch()
	g0 = a.gier; var mi := h.size * Vector2(.62, .35); await finger(mi, true); await wisch(mi + Vector2(120, 0)); ok("Umsehen", absf(a.gier - g0) > .02); await finger(mi, false); a.gier = 0
	await knopf("sprung"); await p.phys(6); ok("Springen", a.global_position.y > s.welt.hoch(a.global_position.x, a.global_position.z) + .15); await p.phys(60); await knopf("ducken"); ok("Ducken", a.ducken); await knopf("ducken"); await knopf("ziel"); ok("Zielen", a.zielen); await knopf("ziel"); await finger(h.knoepfe.feuer[0], true); await p.phys(12); ok("Schießen", a.sl().mag < 10); await finger(h.knoepfe.feuer[0], false); a.ladezeit = 0; await knopf("laden"); ok("Nachladen", a.ladezeit > 0); a.ladezeit = 0
	await knopf("s2"); ok("Platz 2", a.platz == 2); await knopf("s0"); ok("Hacke", a.platz == 0); await knopf("s3"); await p.phys(24); await finger(h.knoepfe.feuer[0], true); await p.phys(4); ok("Verband", a.heilzeit > 0); await finger(h.knoepfe.feuer[0], false); a.heilzeit = 0
	await knopf("bau"); ok("Baumodus an", s.baut)
	for i in 4:
		p.leer(s); p.hin(Vector3(-150, 0, 60), 0); await p.phys(6); a.neig = -.1; await knopf("b%d" % i); await p.phys(16); var da := false; for k: String in s.bau.teile: if s.bau.teile[k].typ == ["w", "b", "r", "d"][i]: da = true
		ok("Bauen %d" % i, da)
	ba = s.bau_art; await knopf("mat"); ok("Material wechseln", s.bau_art != ba); p.leer(s); await p.phys(6); await knopf("b0"); await p.phys(10); await knopf("edit"); ok("Edit öffnen", s.edit.size() > 0); await knopf("feuer"); await knopf("reset"); await knopf("edit"); ok("Edit fertig", s.edit.is_empty())
	await frisch(); G.touch = true; await tasche(902); await knopf("l1"); ok("Tasche antippen", a.slots.any(func(x: Dictionary) -> bool: return x.get("art", "") == "pistole")); await knopf("sack"); ok("Inventar auf", h.sack); await knopf("n0"); ok("Beute im Inventar nehmen", a.slots.any(func(x: Dictionary) -> bool: return x.get("art", "") == "smg")); await p.bild("e_inventar2"); await knopf("c0"); await knopf("c1"); ok("Plätze tauschen", a.slots[0].art == "flinte"); await knopf("c9"); ho = a.mat.holz; await knopf("sab"); await p.phys(30); ok("Holz teilen", a.mat.holz == ho - 50); await knopf("szu"); ok("Inventar zu", not h.sack)
	await knopf("tanz"); await knopf("t0"); ok("Tanz", a.sol.tanz != ""); s.tanzen(""); await knopf("karte"); ok("Karte auf", h.gk.visible); h.gk.zu(); await knopf("pause"); ok("Pause", h.pausiert); await knopf("weiter"); ok("Weiter", not h.pausiert)
	print("TOUCH ok=", gut, " Fehler=", nein)
	# ---------- Geräuschanzeige und Fallzeit
	await frisch(); var e: Akteur = s._bot_neu(-7000, "Lauter", 900); var li := []
	for q: Array in [[12.0, "schritt"], [20.0, "schritt"], [30.0, "schritt"], [45.0, "schuss"], [60.0, "schuss"]]: h.laute = {}; h.laut_da(e, a.global_position + Vector3(q[0], 0, 0), q[1]); li.append([q[0], q[1], h.laute.size()])
	h.laute = {}; h.laut_da(e, a.global_position + Vector3(10, 0, 0), "schritt"); e.id = -7001; h.laut_da(e, a.global_position + Vector3(-18, 0, 6), "schritt"); h.laut_da(e, a.global_position + Vector3(0, 0, -40), "schuss"); e.id = -7000; G.touch = false; await p.warte(1); await p.bild("e_laute"); e.queue_free(); s.akt.erase(-7000); print("GERÄUSCHE Entfernung, Art, angezeigt: ", li)
	for neig: float in [-.35, -1.3]: # normal und im Sturzflug
		a.global_position = Vector3(-150, 260, 60); a.modus = "fall"; a.luft_t = 0; a.velocity = Vector3(0, -6, 0); var ts := s.t; var tg := 0.0
		while a.modus != "boden" and s.t - ts < 60: a.neig = neig; await p.phys(1); if a.modus == "gleit" and tg == 0: tg = s.t
		print("FALLZEIT Blick %.1f: gesamt %.1f s, davon am Gleiter %.1f s" % [neig, s.t - ts, s.t - tg])
