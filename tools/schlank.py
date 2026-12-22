#!/usr/bin/env python3
"""Einmaliger Lauf: verkleinert Bilder in den Requisiten (Farbe 512, Relief/Rauheit 256) und große Modellbilder."""
import json, struct, glob, io, sys
from PIL import Image
for f in sorted(glob.glob('requisiten/*.glb')):
    d = open(f, 'rb').read(); l = struct.unpack('<I', d[12:16])[0]; j = json.loads(d[20:20 + l]); b = d[28 + l:]; neu = {}
    for i in j.get('images', []):
        v = j['bufferViews'][i['bufferView']]; o = v.get('byteOffset', 0); im = Image.open(io.BytesIO(b[o:o + v['byteLength']])).convert('RGB'); g = 512 if 'diff' in i['name'] else 256
        if im.size[0] > g: im = im.resize((g, g), Image.LANCZOS)
        q = io.BytesIO(); im.save(q, 'JPEG', quality=93); neu[i['bufferView']] = q.getvalue(); i['mimeType'] = 'image/jpeg'
    aus = b''
    for n, v in enumerate(j['bufferViews']):
        o = v.get('byteOffset', 0); x = neu.get(n, b[o:o + v['byteLength']]); aus += b'\0' * (-len(aus) % 4); v['byteOffset'] = len(aus); v['byteLength'] = len(x); aus += x
    aus += b'\0' * (-len(aus) % 4); j['buffers'][0]['byteLength'] = len(aus); t = json.dumps(j, separators=(',', ':')).encode(); t += b' ' * (-len(t) % 4)
    open(f, 'wb').write(struct.pack('<III', 0x46546C67, 2, 28 + len(t) + len(aus)) + struct.pack('<II', len(t), 0x4E4F534A) + t + struct.pack('<II', len(aus), 0x004E4942) + aus)
def klein(p, g): im = Image.open(p); im.resize((g, g), Image.LANCZOS).save(p, **({'quality': 93} if p.endswith('jpg') else {}))
klein('modelle/soldat_n.png', 1024); klein('modelle/gewehr_n.png', 512)
for n in ('gras_n', 'erde_n', 'asphalt_n', 'ziegel_c', 'fels_c'): klein(f'tex/{n}.jpg', 512)
