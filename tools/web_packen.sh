#!/bin/bash
# Web-Ausgabe verdichten: der Browser entpackt selbst (siehe head_include), GitHub Pages packt .pck nicht. Aufruf: web_packen.sh <ordner>
cd "$1" || exit 1
for f in index.wasm index.pck paket/*.pck; do [ -f $f ] && gzip -9 -n -f $f; done; ls -la . paket
