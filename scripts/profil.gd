class_name Profil
# Spielerprofil: Royals, Erfahrung, Besitz, Ausrüstung, Statistik. Liegt auf dem Gerät.
static var royals := 500; static var xp := 0; static var pb := ""; static var besitz := {skin = [""], gleiter = [""], hacke = [""], tanz = ["t00"]}; static var an := {skin = "", gleiter = "", hacke = ""}; static var tz: Array = ["t00"]; static var st := {}; static var geladen := false; static var neu_ := {}
const LEER := {runden = 0, siege = 0, kills = 0, top10 = 0, zeit = 0.0, rekord = 0, duelle = 0, duellsiege = 0, beste = 0, verdient = 0}
static func laden() -> void:
	if geladen: return
	geladen = true; st = LEER.duplicate(); var c := ConfigFile.new(); if c.load("user://profil.cfg") != OK: return
	royals = c.get_value("p", "royals", 500); xp = c.get_value("p", "xp", 0); pb = c.get_value("p", "pb", ""); tz = c.get_value("p", "tz", ["t00"]); var b: Dictionary = c.get_value("p", "besitz", {}); var a: Dictionary = c.get_value("p", "an", {}); var s: Dictionary = c.get_value("p", "st", {})
	for k: String in besitz: if b.has(k): besitz[k] = b[k]
	for k: String in an: if a.has(k) and a[k] in besitz[k]: an[k] = a[k]
	for k: String in LEER: if s.has(k): st[k] = s[k]
	tz = tz.filter(func(x: String) -> bool: return x in besitz.tanz); if tz.is_empty(): tz = ["t00"]
static func sichern() -> void:
	if G.args.has("test"): return
	var c := ConfigFile.new(); for q: Array in [["royals", royals], ["xp", xp], ["pb", pb], ["tz", tz], ["besitz", besitz], ["an", an], ["st", st]]: c.set_value("p", q[0], q[1])
	c.save("user://profil.cfg")
static func kit() -> Array: laden(); return [an.skin, an.gleiter, an.hacke]
static func tanz(i: int) -> String: return tz[i] if i < tz.size() else "t00"
static func hat(art: String, id: String) -> bool: return id in besitz[art]
static func kaufen(art: String, id: String) -> bool:
	var e := Katalog.eintrag(art, id); if e.is_empty() or hat(art, id) or royals < int(e[2]): return false
	royals -= int(e[2]); besitz[art].append(id); sichern(); return true
static func anlegen(art: String, id: String) -> void:
	if not hat(art, id): return
	if art == "tanz": # bis zu 6 Tänze, nochmal tippen nimmt ihn heraus
		if id in tz: if tz.size() > 1: tz.erase(id)
		elif tz.size() < 6: tz.append(id)
		else: tz[5] = id
	else: an[art] = id
	sichern()
# ---------- Stufe: jede braucht etwas mehr Erfahrung
static func stufe() -> int: var l := 1; var r := xp; while r >= bedarf(l): r -= bedarf(l); l += 1; return l
static func bedarf(l: int) -> int: return 300 + 60 * mini(l, 40)
static func rest() -> int: var l := 1; var r := xp; while r >= bedarf(l): r -= bedarf(l); l += 1; return r
static func runde(modus: String, sieg: bool, platz: int, kills: int, zeit: float) -> Dictionary: # Belohnung nach Abschüssen und Platzierung
	laden(); var z: Array = []; var vor := stufe()
	if modus == "br":
		z.append(["Abschüsse × %d" % kills, kills * 20]); if sieg: z.append(["Sieg", 300])
		elif platz <= 10: z.append(["Top 10", 100])
		elif platz <= 25: z.append(["Top 25", 50])
		z.append(["Teilnahme", 15]); st.runden += 1; st.siege += int(sieg); st.top10 += int(platz <= 10); st.beste = platz if st.beste == 0 else mini(st.beste, platz)
	else: z.append(["Abschüsse × %d" % kills, kills * 15]); z.append(["Duell gewonnen", 80] if sieg else ["Teilnahme", 10]); st.duelle += 1; st.duellsiege += int(sieg)
	var s := 0; for q: Array in z: s += int(q[1])
	var e := 60 + kills * 40 + (400 if sieg else maxi(0, 100 - platz) * 2) + int(zeit * .4); royals += s; xp += e; st.kills += kills; st.rekord = maxi(st.rekord, kills); st.zeit += zeit; st.verdient += s; sichern(); return {zeilen = z, royals = s, xp = e, vor = vor, nach = stufe()}
