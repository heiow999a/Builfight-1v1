# Fertige CC0-Modelle einsetzen

Das Spiel läuft ohne ein einziges fremdes Modell: Für alles gibt es ein eingebautes. Legst du eine passende Datei an den unten genannten Ort, nimmt das Spiel sie beim nächsten Import von selbst, sonst bleibt das eingebaute. Du musst keinen Code ändern.

## 1. So funktioniert es

1. Modell als `.glb` nach `modelle/cc0/` legen, Dateiname genau wie in der Tabelle.
2. `godot --headless --import .` ausführen, Spiel starten.
3. Quelle und Lizenz in `LIZENZEN.txt` eintragen.

| Stelle im Code | Aufgabe |
|---|---|
| `Modelle.fremd(name)` in `scripts/modelle.gd` | prüft, ob `modelle/cc0/<name>.glb` da ist |
| `Modelle.netz(name)` | liefert das fremde Netz, sonst das eingebaute aus `teile/` |
| `Welt.requisit(name)` | Kleinteile: erst `modelle/cc0/`, dann `requisiten/` |
| `Natur.arten()` | Bäume: erst `modelle/cc0/baum_0.glb` bis `baum_9.glb`, dann gerechnet |
| `Gebiete.ersatz(name, …)` | Bauwerke der Orte: erst `modelle/cc0/`, dann aus Bauteilen |

Mehrere Teilnetze in einer Datei werden zusammengelegt, Materialien bleiben erhalten. Animationen und Skelette werden nicht übernommen.

**Pflicht für jede Datei**
- Maßstab 1 Einheit = 1 Meter, Ursprung am Boden in der Mitte (Ausnahmen stehen dabei).
- Oben ist y, die Front zeigt nach -z.
- Texturen höchstens 2048 x 2048, möglichst ein Material je Modell. Jedes weitere Material ist ein weiterer Zeichenaufruf.
- Nach dem Einbau `python3 tools/import_pruefen.py` und `--test=last` laufen lassen.

## 2. Was sich am meisten lohnt

| Vorrang | Datei in `modelle/cc0/` | Was | Quelle (Lizenz CC0) | Dreiecke höchstens | Besonderheit |
|---|---|---|---|---|---|
| 1 | `baum_3.glb`, `baum_4.glb` | hohe Kiefer 20 m und 16 m | Poly Haven, „Pine Tree 01“ | 1.500 | Original ist viel zu fein: in Blender auf Karten oder mit Decimate verkleinern |
| 1 | `baum_0.glb` bis `baum_2.glb` | Fichte 16, 21 und 9 m | Poly Haven, „Fir Tree 01“ | 1.500 | wie oben |
| 1 | `baum_5.glb`, `baum_6.glb` | Birke 14 und 11 m | bei Poly Haven habe ich keine Birke gefunden | 1.500 | eigenes Modell oder andere CC0-Quelle |
| 2 | `namaqualand_boulder_05.glb` | Findling | Poly Haven, Rubrik Nature | 1.200 | ersetzt den vorhandenen Stein |
| 2 | `boot.glb` | Fischerboot, 7 m lang | keine passende CC0-Datei bekannt | 4.000 | Ursprung auf der Wasserlinie |
| 2 | `container.glb` | Seecontainer 6,0 x 2,5 x 2,6 m | keine passende CC0-Datei bekannt | 1.500 | bekommt keine Farbe, je Farbe eine eigene Datei ist nicht vorgesehen |
| 3 | `bagger.glb` | Raupenbagger | keine passende CC0-Datei bekannt | 6.000 | |
| 3 | `kirche.glb`, `uhrturm.glb`, `leuchtturm.glb` | Landmarken | keine passende CC0-Datei bekannt | 8.000 | Höhe 25, 21 und 20 m |
| 3 | `windrad.glb`, `funkmast.glb`, `portalkran.glb` | Landmarken | keine passende CC0-Datei bekannt | 6.000 | stehen fest, das Windrad dreht sich dann nicht |
| 3 | `bank.glb`, `marktstand.glb`, `laterne.glb` | Straßenmöbel | Poly Haven, Rubriken Furniture und Lighting | 1.500 | |

Quellen: [Pine Tree 01](https://polyhaven.com/a/pine_tree_01), [Fir Tree 01](https://polyhaven.com/a/fir_tree_01), [Bäume](https://polyhaven.com/models/nature/trees), [Pflanzen](https://polyhaven.com/models/nature/plants), [Leuchten](https://polyhaven.com/models/lighting), [Modular Wooden Pier](https://polyhaven.com/a/modular_wooden_pier), [Lizenz](https://polyhaven.com/license).

Für Bäume danach einmal die Fernbilder neu machen, sonst wechselt der Baum in der Ferne die Form:

```bash
godot --path . -- --test=fernbild --aus=/tmp
python3 tools/fernbild.py /tmp
godot --headless --import .
```

## 3. Flugzeug und Hubschrauber

Beide sind eigene Modelle mit gebackenen Texturen (`tools/modelle/flugzeug.py`, `tools/modelle/hubschrauber.py`). Ein realistisches CC0-Modell dieser Art ist mir nicht bekannt. Falls du eines hast, braucht das Spiel bewegliche Teile als eigene Dateien:

| Datei | Teil | Ursprung | Dreiecke jetzt | höchstens |
|---|---|---|---|---|
| `flieger.glb` | Zelle mit Laderaum | Rumpfmitte, Räder bei y = -2,65, Laderaumboden y = -1,30, Rampenscharnier z = 6,0 | 13.100 | 25.000 |
| `flieger_r.glb` | Laderampe, 4,75 m lang | Scharnier, liegt nach +z | 490 | 2.000 |
| `flieger_p.glb` | Propeller, 2,12 m Halbmesser | Nabe, Achse z | 850 | 1.500 |
| `kopter.glb` | Rumpf mit Sitzen und Kufen | Boden unter der Mitte, Front nach -z | 7.600 | 15.000 |
| `kopter_g.glb` | Scheiben | wie `kopter.glb` | 230 | 500 |
| `kopter_r.glb` | Hauptrotor, 4,46 m Halbmesser | Nabe, Achse y | 1.500 | 2.500 |
| `kopter_h.glb` | Heckrotor, 0,93 m Halbmesser | Nabe, Achse x | 160 | 600 |

Sitze und Hände stehen in `Fahrzeug.ARTEN`. Bei einem anderen Rumpf müssen sie dazu passen.

## 4. Schon eingebaut

| Datei | Quelle |
|---|---|
| `requisiten/*.glb` (Fässer, Kisten, Leitwand, Auto unter Plane, Baumstamm, Findling, Reifen) | Poly Haven, CC0 |
| Nadel-, Laub-, Busch- und Farnbilder in `tex/laub.png`, `tex/fern.png` | Poly Haven, CC0 |
| Birkenrinde, Kiefernrinde, dürre Zweige, hängendes Birkenlaub, Gras | selbst gerechnet: `tools/rinde.py`, `tools/gras.py` |
| Fernbilder der Bäume | Aufnahmen der eigenen Modelle: `tools/fernbild.py` |
