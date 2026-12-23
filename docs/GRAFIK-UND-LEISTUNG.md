# Build Royale 7.0: Grafik und Leistung

Alles hier ist im Projekt bereits umgesetzt. Diese Datei erklärt, wo was liegt, wie du es verstellst und wie du nachmisst.

## 1. Messwerte

Gemessen mit `--test=last` bei 1280 x 720, Ort „Dorf“. Aufrufe = Zeichenaufrufe im Hauptbild ohne Schatten (die zählt der Compatibility-Renderer nicht).

| | 6.0 Balanced | 7.0 Balanced | 7.0 Performance |
|---|---|---|---|
| Welt, Aufrufe | 745 | 214 | 152 |
| HUD, Aufrufe | 228 | 55 | 55 |
| Dreiecke im Bild | 393.000 | 240.000 | 201.000 |
| Dreiecke im Schatten | 222.000 | 131.000 | 61.000 |
| Erstladung im Browser | 138 MB | 41 MB | 41 MB |
| Nachgeladen in der Lobby | 0 | 17 MB | 17 MB |

Die Bildrate auf deinem Handy zeigt nur das Handy selbst: Optionen, Bildrate anzeigen.

## 2. Wo die Einsparung herkommt

| Maßnahme | Datei | Wirkung im Dorf |
|---|---|---|
| Ein Material für alles Gebaute (Textur-Array mit 16 Lagen) | `shaders/bau.gdshader`, `scripts/mats.gd`, `tools/flaechen.py` | Häuser 134 auf 27 Aufrufe |
| Alle Fernbäume in einem Netz, Bild je Baum über `INSTANCE_CUSTOM` | `Natur.fernnetz()`, `Welt._wald()` | 224 auf rund 35 |
| Stamm und Laub in einem Bild | `tools/gras.py`, `Natur.stamm()` | Nahbäume halbiert |
| Ein Grasnetz je 16-m-Kachel statt acht Sorten je 12 m | `shaders/gras.gdshader`, `Welt._gras_*` | 82 auf 19 |
| Boden in zwei Stufen | `Welt.gelaende_netz()` | 108.000 auf 27.000 Dreiecke |
| Fernhäuser je Gebiet zusammengefasst, Shader blendet nahe aus | `shaders/fernhaus.gdshader`, `Welt._fernhaus()` | 41 auf 5 |
| Zäune je 128-m-Feld statt einmal für die ganze Karte | `Welt._bauwerke()` | nur Sichtbares |
| Ruhige HUD-Teile in eigener Bildfläche, neu nur bei Änderung | `Hud._ruhe_takt()` | 228 auf 55 |
| Möbel aus Baustoffen statt eigener Modelle | `Haus._moebel()` | Requisiten 87 auf 27 |

## 3. Die vier Häuser

Alle stehen auf dem Baugitter (5,12 x 3,84 m), sind begehbar und Wand für Wand zerstörbar.

| Haus | Typen | Erkennbar an |
|---|---|---|
| 1 Stadtvilla | `dorfhaus` | weißer Putz, Holzlamellen, Stehfalz-Turm, Glasbalkon, Kragdach, Solar, Klimagerät |
| 2 Satteldach | `backstein` | heller Putz, Holzfeld, große dunkle Fenster, Stehfalzdach |
| 3 Schwarzhaus | `blechhaus`, `kate` | dunkle Stehfalzfassade, Holz, asymmetrisches Dach |
| 4 Kubus | `kontor`, `flach` | Klinker, Sichtbeton oder Weißputz, breite Verglasung, Dachterrasse |

- **Bauweise ändern:** `SPEC` in `scripts/haus.gd` (Zellen, Etagen, Wand, Dachart, Dachstoff).
- **Fassade ändern:** `_fassade()` legt je Wandfeld den Baustoff fest.
- **Farbe ändern:** `STOFF` in `scripts/mats.gd`, zum Beispiel `putz = [0, Vector2(.4, .4), Color(1, .99, .97)]` (Lage, Wiederholungen je Meter, Tönung).
- **Neue Oberfläche:** Lage in `tools/flaechen.py` ändern, neu erzeugen, importieren.
- **Stufen:** nah Hülle mit Innenleben und Glas; ab 40 bis 83 m nur Hülle mit dunklen Scheiben; ab 125 bis 260 m Farbflächen.

## 4. Import-Einstellungen

| Was | Modus | Mipmaps | Warum |
|---|---|---|---|
| `tex/flaechen_c/n.jpg` | 2D-Array 4 x 4, VRAM Compressed | an | scharf und klein im Grafikspeicher |
| Figuren, Requisiten, Gelände | VRAM Compressed (ETC2) | an | kein Flimmern in der Ferne |
| `bilder/*` (HUD, Shop) | Lossy, 0,9 | an | Blockkompression macht Symbole pixelig |
| `himmel/himmel.png` | Lossy, 0,88 | aus | keine Stufen im Blau |

Die `.import`-Dateien dafür liegen im Repo, der Bau übernimmt sie automatisch.

## 5. Projekt-Einstellungen

```ini
[rendering]
renderer/rendering_method="gl_compatibility"
renderer/rendering_method.mobile="gl_compatibility"
textures/vram_compression/import_etc2_astc=true
textures/vram_compression/import_s3tc_bptc=true
textures/default_filters/anisotropic_filtering_level=2
lights_and_shadows/directional_shadow/size=2048
lights_and_shadows/directional_shadow/size.mobile=1024
lights_and_shadows/directional_shadow/soft_shadow_filter_quality=2
lights_and_shadows/directional_shadow/soft_shadow_filter_quality.mobile=1
anti_aliasing/quality/msaa_3d=1
anti_aliasing/quality/msaa_3d.mobile=1
mesh_lod/lod_change/threshold_pixels=1.5
occlusion_culling/use_occlusion_culling=false
```

Was im Browser nicht geht, und was stattdessen läuft:
- **Forward+ und TAA:** gibt es unter WebGL2 nicht. Stattdessen MSAA 2x, am PC in „Quality“ 4x.
- **Occlusion Culling:** die Web-Vorlage von Godot enthält den nötigen Baustein nicht. Stattdessen kurze Sichtweiten je Gruppe und das Ausblenden der Innenräume.
- **Echtzeit-GI:** bewusst aus. Das Raumlicht wird beim Laden je Eckpunkt berechnet (`Haus.raum()`).

## 6. Bildrate halten (`scripts/leistung.gd`)

Zeit je Bild: 16,7 ms bei 60, 8,3 ms bei 120.
1. Zu langsam über 0,8 s: 3D-Auflösung runter bis 64 %. Das HUD bleibt scharf.
2. Reicht nicht: Gras, Schattenweite, Netzstufen und MSAA in drei Sparstufen.
3. Reicht für 90/120 immer noch nicht: sauber auf 60 begrenzen, nach 90 s neuer Versuch.
4. Vier Sekunden stabil: in kleinen Schritten zurück nach oben.

Gegen Ruckler: Gras entsteht mit höchstens 0,6 ms je Bild, Shader und Skins werden hinter dem Ladebild einmal gezeichnet, Bauteile je Form nur einmal erzeugt.

## 7. Ladepakete im Browser

| Paket | Inhalt | gepackt |
|---|---|---|
| `index.wasm.gz` | Spiel-Engine | 9 MB |
| `index.pck.gz` | Karte, Häuser, Waffen, Fahrzeuge, Skins 1 bis 4, Hacken, Symbole | 31 MB |
| `extra.pck.gz` | Skins 5 bis 20, alle Gleiter | 17 MB, lädt in der Lobby |

Die Karte selbst wird auf dem Gerät berechnet, da gibt es nichts nachzuladen. Der Browser entpackt mit `DecompressionStream` (Safari ab 16.4, Chrome ab 80). Bis ein Skin da ist, zeigt `scripts/nachlader.gd` einen Ersatz.

## 8. Selbst testen

```bash
git clone -b godot https://github.com/heiow999a/Builfight-1v1.git
cd Builfight-1v1
godot --headless --import .
godot --path . -- --test=last --qual=0 --touch=1
godot --path . -- --test=haeuser --aus=/tmp
```

- `--test=last --gruppen=1` zeigt, welche Gruppe wie viele Aufrufe kostet.
- `--qual=0|1|2` steht für Performance, Balanced, Quality.
- Budget je Bild auf dem Handy: höchstens 250 Aufrufe und 250.000 Dreiecke, davon Schatten unter 80.000.
- Bauen: `version.txt` ändern und auf `godot` pushen. Das Ergebnis liegt danach im Zweig `godot-bau`.

## 9. Stand 10.1: Welt, Karte, Rundenbeginn

Gemessen mit `--test=last --qual=1 --touch=1` (Hauptbild ohne Schatten, HUD extra):

| Ort | Aufrufe | Dreiecke |
|---|---|---|
| Dorf | 213 | 231.000 |
| Straße | 214 | 214.000 |
| Stadt | 219 | 212.000 |
| Wald | 189 | 211.000 |
| Innenraum | 189 | 224.000 |

| Was | Wo |
|---|---|
| Große Karte: Zoom, Verschieben, Marker | `scripts/karte.gd` (Bild, Eingabe), `scripts/kartensicht.gd` (Rechnung), Test `--test=karte` |
| Rundenbeginn als Zustandsautomat | `scripts/auftakt.gd`, Kulisse `scripts/insel.gd`, Test `--test=auftakt` (Bilder mit `--bilder=1`) |
| Flugzeug und Hubschrauber | `tools/modelle/`, geladen von `scripts/modelle.gd` |
| Gesicht der Orte: Pläne, Landmarken, Felder | `scripts/gebiete.gd`, Fassadenstile in `Haus.STIL` |
| Baumarten und Gras | `scripts/natur.gd`, Bilder aus `tools/rinde.py`, `tools/gras.py`, `tools/fernbild.py` |
| Fertige CC0-Modelle einsetzen | `docs/ASSETS.md` |
| Texturen prüfen (Mipmaps, Kompression, Säume) | `python3 tools/import_pruefen.py` |
| Vergleichsbilder zu den Zielbildern | `--test=ziel --nur=insel,karte,heli,wald,wald3,haus,luft,orte,boden` |

Nach einer Änderung an den Bäumen `--test=fernbild` und `tools/fernbild.py` laufen lassen, sonst wechselt der Baum in der Ferne die Form.
