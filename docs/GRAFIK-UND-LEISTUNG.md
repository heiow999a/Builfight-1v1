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
renderer/rendering_method.mobile="mobile"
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
1. Zu langsam: 3D-Auflösung runter bis 60, 66 oder 72 % (Performance, Balanced, Quality). Das HUD bleibt scharf.
2. Reicht nicht: drei Sparstufen, zuerst Kantenglättung, dann Gras, Schattenweite und Netzstufen.
3. Reicht für 90/120 immer noch nicht: sauber auf 60 begrenzen, nach 90 s neuer Versuch.
4. Vier Sekunden stabil: Auflösung in kleinen Schritten zurück. Nach 20 s eine Sparstufe zurück; war das zu früh, verdoppelt sich die Wartezeit.
5. Wärme (Android 10+): ab „mäßig“ höchstens 60 Bilder und Sparstufe 1, ab „stark“ 45 und Stufe 2, ab „kritisch“ 30 und Stufe 3.

Startwert der 3D-Auflösung auf Handys: 74, 86 oder 100 %.

| Gerät | Verfahren | Kantenglättung |
|---|---|---|
| Android, iPhone-App | Vulkan `mobile` | MSAA 2x/4x |
| dieselben mit „Ultra-Effekte“ (nach Neustart) | Vulkan `forward_plus` | MSAA, FSR, SSAO, SSR |
| Android ohne Vulkan | OpenGL | `scripts/kantenfilter.gd`, sobald MSAA wegen des Speicherlecks aus sein muss |
| Browser | WebGL2 | MSAA |

`mobile` statt `forward_plus`: Beide sehen im Spiel praktisch gleich aus, `mobile` spart aber den Tiefen-Vorlauf, die Umgebungsverdeckung und den großen HDR-Puffer. Umgeschaltet wird über `user://renderer.cfg` (`G.verfahren_merken()`).

Rechenzeit: Figuren ab 11 m rechnen ihre Haltung jedes zweite Bild, hinter der Kamera jedes sechste. Stehende Fahrzeuge schlafen. Beute und Kisten liegen in 8-m-Feldern. Bauformen entstehen in der Lobby. Trümmer, Funken und Rauch kommen aus festen Vorräten (`scripts/effekte.gd`).

## 7. Ladepakete im Browser

| Paket | Inhalt | gepackt |
|---|---|---|
| `index.wasm.gz` | Spiel-Engine | 9,4 MB |
| `index.pck.gz` | Karte, Häuser, Waffen, Fahrzeuge, Rekrut, Hacken, Symbole | 40 MB |
| `paket/s01` bis `s24`, `g01` bis `g20` | alle anderen Skins und Gleiter, je ein Paket | zusammen 34 MB, lädt in der Lobby |

`tools/web_klein.sh` verkleinert nur für den Browser Himmel, Soldaten und Bodenreliefs. Bis ein Skin da ist, zeigt `scripts/nachlader.gd` den Rekruten. `tools/nachladen.cjs` prüft im echten Browser, dass alle 44 Pakete ankommen (letzter Schritt in `web.yml`).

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

### Prüfläufe

`godot --headless --path . --audio-driver Dummy -- --test=NAME`

| Name | prüft |
|---|---|
| `treffer` | Spitzhacke und Schüsse treffen, was unter dem Fadenkreuz liegt |
| `truhe` | Zustände, Flugbahnen, Landung, Sperre, Doppelöffnen, Aufräumen |
| `match` | ganze Runden bis Sieg, Niederlage und zurück in die Lobby, dazu Knoten, Objekte, Speicher |
| `beweg` | jedes Bild aller Übergänge auf T-Pose und Gelenksprünge; mit Grafik Bildfolgen |
| `effekt` | Obergrenzen für Trümmer und Wackeln; mit Grafik Bildfolgen |
| `fahrt` | Fahrverhalten, Drift, Aufprall, Hubschrauber |
| `netz` | zwei Prozesse (`--rolle=host` und `--rolle=gast`): keine Doppelvergabe |
| `anzeige` | Touch-Knöpfe auf acht Bildschirmformen, Totzonen, Leistungsregler |
| `takt` | Rechenzeit je Abschnitt und je Ereignis |

`python3 tools/einzeiler.py` sucht Einzeiler, die still das Falsche tun: `if a: if b: x` mit einem `else` in der nächsten Zeile gehört zum inneren `if`.
