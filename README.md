# Build Royale (Godot 4.6)

Battle Royale mit Bausystem, spielbar auf Android (APK) und im Browser (auch Safari auf dem iPhone).

- `scripts/g.gd` Raster und Einstellungen, `haus.gd` Häuser, `welt.gd` Karte, `docs/GRAFIK-UND-LEISTUNG.md` Grafik, Leistung und Anleitung, `natur.gd` Pflanzen
- `scripts/spiel.gd` Runden, Waffen, Bots, Sturm; `bauten.gd` Bausystem; `netz.gd` Raumcode (WebRTC)
- `scripts/mats.gd` und `shaders/` Materialien und Raumlicht
- `tools/` Aufbereitung der Assets, Modell von Soldat und Waffen
- `version.txt` ändern löst den Bau aus, Ergebnis im Zweig `godot-bau`

## Herkunft der Assets
Texturen, Himmel, Requisiten, Pflanzen, Repetiergewehr und Pistole: Poly Haven (polyhaven.com), CC0. Soldat, Sturmgewehr, Schrotflinte und Spitzhacke: eigene Modelle. Baustoffe in `tex/flaechen_*`: selbst berechnet (`tools/flaechen.py`), Beton, Bauholz, Fels und Rost aus Poly Haven. Laufbewegungen: Mixamo (Adobe), aus dem bisherigen Spiel übernommen.
