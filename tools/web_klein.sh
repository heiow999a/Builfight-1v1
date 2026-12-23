#!/bin/bash
# Nur für den Browser: iPhones geben einer Seite wenig Speicher und können teils nur 4096er Texturen. Vor dem Import aufrufen.
g() { sed -i "s/^process\/size_limit=.*/process\/size_limit=$1/; s/^compress\/high_quality=.*/compress\/high_quality=false/" $2; }
g 4096 himmel/himmel.jpg.import
for s in 00 21 22 23 24; do g 2048 teile/s${s}_c.jpg.import; g 1024 teile/s${s}_n.jpg.import; done
# Bodenreliefs: die Farbe trägt die Schärfe, das Relief darf halb so groß sein. Vier Bilder, spart 8 MB
for f in gras wald erde asphalt; do g 1024 tex/${f}_n.jpg.import; done
for f in tex/*_c.jpg.import tex/*_n.jpg.import; do sed -i 's/^compress\/high_quality=.*/compress\/high_quality=false/' $f; done
# Flugzeug, Hubschrauber und Gras: am Handybildschirm im Browser reicht die halbe Kantenlänge, spart rund 5 MB Download
for s in flieger kopter; do g 1024 teile/${s}_c.jpg.import; g 512 teile/${s}_n.jpg.import; g 256 teile/${s}_m.png.import; done
g 1024 tex/gras.png.import
