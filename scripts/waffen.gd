class_name Waffen
# Waffen und Dinge für die 5 Plätze. rueck: Hochschlag, seit: Seitenzug, muster: wie gleichmäßig er zieht, holt: wie viel davon zurückfedert
const W := {
	hacke = {name = "Spitzhacke", sch = 20.0, takt = .55, weit = 2.9, mag = 0, streu = 0.0, kopf = 1.0, n = 1, bau = 50.0, mun = ""},
	gewehr = {name = "Sturmgewehr", sch = 29.0, takt = .15, weit = 240.0, mag = 30, streu = .013, kopf = 1.6, n = 1, bau = 29.0, laden = 2.2, auto = true, rueck = .0125, seit = .0035, muster = .7, holt = .45, mun = "mittel"},
	flinte = {name = "Pump", sch = 10.5, takt = .95, weit = 45.0, mag = 5, streu = .055, kopf = 1.5, n = 9, bau = 9.0, laden = 3.0, auto = false, rueck = .062, seit = .006, muster = 0.0, holt = .85, mun = "schrot"},
	smg = {name = "SMG", sch = 17.0, takt = .075, weit = 110.0, mag = 32, streu = .026, kopf = 1.5, n = 1, bau = 18.0, laden = 1.8, auto = true, rueck = .0062, seit = .0072, muster = -.2, holt = .30, mun = "leicht"},
	praezision = {name = "Sniper", sch = 105.0, takt = 1.55, weit = 480.0, mag = 1, streu = .001, kopf = 2.2, n = 1, bau = 80.0, laden = 2.4, auto = false, rueck = .085, seit = .010, muster = 0.0, holt = .90, mun = "schwer"},
	pistole = {name = "Pistole", sch = 25.0, takt = .19, weit = 120.0, mag = 16, streu = .013, kopf = 1.8, n = 1, bau = 20.0, laden = 1.4, auto = false, rueck = .018, seit = .004, muster = .2, holt = .70, mun = "leicht"},
	verband = {name = "Verband", takt = .3, n = 1, mun = "", ding = 5}, platte = {name = "Schutzplatte", takt = .3, n = 1, mun = "", ding = 3}}
const MUN := {leicht = ["Leichte Munition", 32, Color(.86, .80, .55)], mittel = ["Mittlere Munition", 30, Color(.55, .80, .52)], schwer = ["Schwere Munition", 5, Color(.50, .68, .95)], schrot = ["Schrotpatronen", 6, Color(.92, .45, .36)]}
const STUFE := [["Gewöhnlich", Color(.62, .65, .68), 1.0, 1.0], ["Ungewöhnlich", Color(.36, .76, .28), 1.06, .94], ["Selten", Color(.20, .56, .95), 1.12, .88], ["Episch", Color(.66, .32, .92), 1.18, .82], ["Legendär", Color(.96, .60, .14), 1.25, .76]] # Name, Farbe, Schaden, Ladezeit
const DINGE := {verband = "Verband", platte = "Schutzplatte"}
static func ist_waffe(a: String) -> bool: return W.has(a) and W[a].mun != ""
static func wuerfel(r: RandomNumberGenerator, gut := 0.0) -> int: # Seltenheit auswürfeln
	var u := r.randf() * (1.0 - gut * .55); return 4 if u < .035 else (3 if u < .12 else (2 if u < .30 else (1 if u < .58 else 0)))
static func zufall(r: RandomNumberGenerator) -> String: var u := r.randf(); return "gewehr" if u < .30 else ("flinte" if u < .56 else ("smg" if u < .80 else ("praezision" if u < .90 else "pistole")))
