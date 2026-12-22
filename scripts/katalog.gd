class_name Katalog
# Alles, was man besitzen kann: [Kennung, Name, Preis, Stufe (0 bis 4), Zusatz]
const SKINS := [["", "Rekrut", 0, 0, "Standard"], ["s01", "Neonfuchs", 1500, 3, "weiblich"], ["s02", "Vektor", 1200, 2, "männlich"], ["s03", "Pulse", 800, 1, "weiblich"], ["s04", "Strafraum", 750, 1, "männlich"], ["s05", "Kickflip", 700, 1, "weiblich"], ["s06", "Ronin Null", 1900, 4, "männlich"], ["s07", "Kirsche", 1600, 3, "weiblich"], ["s08", "Frostkönig", 2200, 4, "männlich"], ["s09", "Magma", 1800, 3, "männlich"], ["s10", "Astra", 1300, 2, "weiblich"], ["s11", "Chrom", 1400, 3, "männlich"], ["s12", "Toxin", 1550, 3, "weiblich"], ["s13", "Kürbisgraf", 1250, 2, "männlich"], ["s14", "Panda Paul", 950, 2, "männlich"], ["s15", "Karat", 1700, 3, "weiblich"], ["s16", "Glitch", 1350, 2, "männlich"], ["s17", "Bubblegum", 850, 1, "weiblich"], ["s18", "Knochenjäger", 1100, 2, "männlich"], ["s19", "Valkyra", 2000, 4, "weiblich"], ["s20", "Galaxia", 2400, 4, "weiblich"], ["s21", "Wüstenfuchs", 900, 2, "männlich"], ["s22", "Waldläufer", 900, 2, "männlich"], ["s23", "Nachtfalke", 1400, 3, "weiblich"], ["s24", "Schneeeule", 1400, 3, "weiblich"]]
const GLEITER := [["", "Fallschirm", 0, 0, "Standard"], ["g01", "Deltaflügel", 500, 1, ""], ["g02", "Drachenschwingen", 1400, 4, ""], ["g03", "Morphofalter", 1000, 3, ""], ["g04", "Manta", 850, 2, ""], ["g05", "Roter Doppeldecker", 1100, 3, ""], ["g06", "Regenschirm", 450, 1, ""], ["g07", "Neonboard", 950, 3, ""], ["g08", "Papierflieger", 300, 0, ""], ["g09", "Nachtflug", 800, 2, ""], ["g10", "Ballonbündel", 550, 1, ""], ["g11", "Quadrokopter", 900, 2, ""], ["g12", "Sternjäger", 1300, 4, ""], ["g13", "Hai-Alarm", 1050, 3, ""], ["g14", "Goldadler", 1500, 4, ""], ["g15", "Untertasse", 1150, 3, ""], ["g16", "Kürbisballon", 700, 2, ""], ["g17", "Herbstblatt", 350, 0, ""], ["g18", "Kastendrachen", 400, 1, ""], ["g19", "Pizzastück", 600, 2, ""], ["g20", "Phönix", 1600, 4, ""]]
const HACKEN := [["", "Spitzhacke", 0, 0, "Standard"], ["h01", "Feueraxt", 400, 1, ""], ["h02", "Mondklinge", 1100, 4, ""], ["h03", "Seelensense", 950, 3, ""], ["h04", "Vorschlaghammer", 350, 0, ""], ["h05", "Eiskristall", 850, 3, ""], ["h06", "Photonklinge", 1200, 4, ""], ["h07", "E-Gitarre", 800, 3, ""], ["h08", "Klappspaten", 250, 0, ""], ["h09", "Dreizack", 900, 3, ""], ["h10", "Maulschlüssel", 300, 0, ""], ["h11", "Urzeitkeule", 450, 1, ""], ["h12", "Schlagschuss", 420, 1, ""], ["h13", "Zuckerstange", 500, 1, ""], ["h14", "Sägeblatt", 700, 2, ""], ["h15", "Drachenkralle", 1000, 4, ""], ["h16", "Schiffsanker", 650, 2, ""], ["h17", "Nagelschläger", 550, 2, ""], ["h18", "Blitzableiter", 750, 2, ""], ["h19", "Bratpfanne", 600, 2, ""], ["h20", "Sternenstab", 1050, 4, ""]]
const PREIS_T := [0, 300, 700, 500, 450, 550, 650, 250, 350, 600, 750, 900, 200, 620, 480, 220, 280, 330, 800, 580, 1000]; const STUFE_T := [0, 0, 3, 2, 1, 2, 2, 0, 1, 2, 3, 4, 0, 2, 2, 0, 1, 1, 3, 2, 4]
static func taenze() -> Array:
	var a := []
	for i in 21: var k := "t%02d" % i; a.append([k, Tanz.D[k][0], PREIS_T[i], STUFE_T[i], "Standard" if i == 0 else ""])
	return a
static func liste(art: String) -> Array: return taenze() if art == "tanz" else {skin = SKINS, gleiter = GLEITER, hacke = HACKEN}[art]
static func eintrag(art: String, id: String) -> Array:
	for e: Array in liste(art): if e[0] == id: return e
	return []
static func bild(art: String, id: String) -> Texture2D:
	var n := {skin = "p" + (id if id != "" else "s00"), gleiter = id if id != "" else "g00", hacke = id if id != "" else "h00", tanz = "p" + id}[art] as String; var p := "res://bilder/%s.png" % n; return lade(p)
static var _merk := {} # Bilder festhalten, sonst verschwinden sie nach dem Zeichnen
static func lade(p: String) -> Texture2D:
	if not _merk.has(p): _merk[p] = load(p) if ResourceLoader.exists(p) else null
	return _merk[p]
