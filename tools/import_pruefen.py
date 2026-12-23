#!/usr/bin/env python3
"""Meldet alles, was im Bild zu Pixelbrei führen kann: Texturen ohne Mipmaps, falsche Kompression, Nearest-Filter, zu schwache anisotrope Filterung, zu große Dateien.
Aufruf im Projektordner nach dem Import: python3 tools/import_pruefen.py  (Rückgabe 1 bei Abweichungen)"""
import os, re, sys, glob, struct
MODUS = {0: 'verlustfrei', 1: 'Lossy', 2: 'VRAM', 3: 'VRAM unkomprimiert', 4: 'Basis'}; fehler, hinweis, n = [], [], 0
# Ordner: (erlaubte Kompression, Mipmaps Pflicht, größte Kante)
REGEL = {'tex': ({2}, True, 4096), 'teile': ({2}, True, 4096), 'modelle': ({2}, True, 4096), 'requisiten': ({2}, True, 2048), 'bilder': ({1, 0}, True, 2048), 'himmel': ({1, 2}, None, 8192)}
AUSNAHME = {'tex/rausch.png': 'Rauschen darf verlustfrei sein', 'bilder/start.png': 'Startbild vor der Engine', 'bilder/icon_gross.png': 'nur für den Store'}
def groesse(p):
    try:
        import cv2; i = cv2.imread(p, -1); return i.shape[1], i.shape[0]
    except Exception: return 0, 0
for f in sorted(glob.glob('**/*.import', recursive=True)):
    if f.startswith(('.godot', 'tools')): continue
    t = open(f, encoding='utf8').read(); q = f[:-7]; o = q.split('/')[0]
    if 'importer="texture' not in t and 'importer="2d_array_texture' not in t or not os.path.exists(q): continue
    n += 1; w = lambda k, s=None: (lambda m: m.group(1) if m else s)(re.search(re.escape(k)+r'=(.*)', t)); mo = int(w('compress/mode', '0')); mi = w('mipmaps/generate', 'false') == 'true'; mode, pflicht, kante = REGEL.get(o, ({0, 1, 2}, None, 4096)); art = MODUS.get(mo, mo)
    if q in AUSNAHME: hinweis.append(f'{q}: {art}, Mipmaps {"an" if mi else "aus"} ({AUSNAHME[q]})'); continue
    if mo not in mode: fehler.append(f'{q}: Kompression {art}, erwartet {" oder ".join(MODUS[m] for m in sorted(mode))}')
    if pflicht and not mi: fehler.append(f'{q}: Mipmaps aus, flimmert in der Ferne')
    if w('detect_3d/compress_to', '0') not in ('0',) and mo != 2: fehler.append(f'{q}: detect_3d ändert die Kompression beim ersten Gebrauch')
    if mo == 2 and not all(x in open('project.godot').read() for x in ('import_etc2_astc=true', 'import_s3tc_bptc=true')): fehler.append('project.godot: ETC2/ASTC oder S3TC/BPTC fehlt')
    b, h = groesse(q); lim = int(w('process/size_limit', '0') or 0); g = max(b, h) if not lim else min(lim, max(b, h))
    if g > kante: fehler.append(f'{q}: {b}x{h} ist größer als {kante}')
    if mo == 2 and (b % 4 or h % 4): fehler.append(f'{q}: {b}x{h} ist nicht durch 4 teilbar')
for q in ('tex/laub.png', 'tex/fern.png', 'tex/gras.png'):  # helle Säume in der Ferne
    import cv2, json; I = cv2.imread(q, -1).astype('f4'); H, W = I.shape[:2]; J = json.load(open('tex/laub.json')) if 'gras' not in q else {}; fern_ = ('b0', 'b1', 'b2', 'b3', 'b4', 'b5', 'b6', 'b7', 'b8', 'b9', 'kraut0', 'kraut1', 'kraut2', 'kraut3', 'farn0', 'farn1')
    for k, r in (J.items() if J else {'alles': [0, 0, 1, 1]}.items()):
        if J and ((k in fern_) != ('fern' in q) or k[0] == 'f' and k.startswith(('ff', 'fk', 'fl')) or k.startswith('gras')): continue
        T = I[int(r[1]*H):int((r[1]+r[3])*H), int(r[0]*W):int((r[0]+r[2])*W)]; a = T[..., 3]
        if (a < 10).sum() > 50 and (a > 200).sum() > 50:
            d = abs(T[a < 10][:, :3].mean(0)-T[a > 200][:, :3].mean(0)).max()
            if d > 40: fehler.append(f'{q} {k}: Farbe hinter durchsichtigen Stellen weicht um {d:.0f} ab, gibt Säume in der Ferne')
p = open('project.godot').read(); m = re.search(r'anisotropic_filtering_level=(\d)', p)
if not m or int(m.group(1)) < 2: fehler.append('project.godot: anisotrope Filterung unter 4x')
if re.search(r'default_texture_filter=0', p): fehler.append('project.godot: 2D-Bilder mit Nearest-Filter')
for f in glob.glob('shaders/*.gdshader')+glob.glob('scripts/*.gd')+glob.glob('*.tscn'):
    for i, z in enumerate(open(f, encoding='utf8'), 1):
        if re.search(r'filter_nearest|FILTER_NEAREST|texture_filter = 1\b', z): fehler.append(f'{f}:{i}: Nearest-Filter')
        for u in re.findall(r'uniform sampler2D(?:Array)? (\w+)([^;]*);', z):
            if f.startswith('shaders') and 'filter' not in u[1]: fehler.append(f'{f}:{i}: {u[0]} ohne Filterangabe')
            elif f.startswith('shaders') and 'mipmap' not in u[1] and u[0] not in ('karte', 'hoehe', 'b'): fehler.append(f'{f}:{i}: {u[0]} ohne Mipmaps')
print(f'{n} Texturen geprüft, {len(fehler)} Abweichungen'); [print('  FEHLER ', z) for z in fehler]; [print('  Hinweis', z) for z in hinweis]; sys.exit(1 if fehler else 0)
