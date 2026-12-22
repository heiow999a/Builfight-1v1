# Backt Farbe/Normale/Rauheit und schreibt Netze samt Knochengewichten als kompakte Binärdatei für Godot
import subprocess, json, numpy as np, struct
from PIL import Image
G = '/home/claude/gfig'; M = '/home/claude/gd/modelle'; S = json.load(open('/home/claude/gd/tools/figur/skelett.json')); B = [b[0] for b in S['bones']]; P = {b[0]: np.array(b[4]) for b in S['bones']}
def seg(p, a, b):
    ab = b-a; t = np.clip(((p-a)@ab)/(ab@ab), 0, 1); return np.linalg.norm(p-(a+t[:, None]*ab), axis=1)
def weights(p):
    W = np.zeros((len(p), len(B))); ix = B.index; x, y, z = p.T; ax = np.abs(x)
    sm = lambda a, b, v: (lambda t: t*t*(3-2*t))(np.clip((v-a)/(b-a), 0, 1))
    torso = np.ones(len(p)); arm = sm(.15, .245, ax)*(y > 1.36)*(y < 1.62)*(z > -.08)*(z < .165); arm = np.where(ax > .26, (y > 1.3)*1., arm)
    for s, S_ in ((-1, 'Left'), (1, 'Right')):
        m = arm*(x*s > 0); fo = sm(.40, .475, ax); ha = sm(.655, .70, ax); W[:, ix(S_+'Arm')] += m*(1-fo); W[:, ix(S_+'ForeArm')] += m*fo*(1-ha); W[:, ix(S_+'Hand')] += m*ha
        sh = (1-arm)*(x*s > 0)*sm(.10, .2, ax)*sm(1.40, 1.5, y)*(y < 1.62)*(z < .19)*.45; W[:, ix(S_+'Shoulder')] += sh; torso = torso-sh*1
    torso = torso-arm
    leg = 1-sm(.90, 1.04, y); leg = np.where((z > .17) & (y > .97), 0, leg); belt = (y > .97)&(y < 1.115)&(ax > .12)&(z < .17); leg = np.where(belt, leg*.35, leg)
    for s, S_ in ((-1, 'Left'), (1, 'Right')):
        side = sm(-.03, .03, x*s); m = leg*side*(torso > 0); kn = 1-sm(.54, .645, y); an = 1-sm(.125, .2, y); toe = (1-sm(-.125, -.07, z))*(y < .16); W[:, ix(S_+'UpLeg')] += m*(1-kn); W[:, ix(S_+'Leg')] += m*kn*(1-an); W[:, ix(S_+'Foot')] += m*kn*an*(1-toe); W[:, ix(S_+'ToeBase')] += m*kn*an*toe
    torso = torso*(1-leg); back = (z > .20)&(y > .97); vest = (y > 1.17)&(y < 1.55)
    h = sm(1.555, 1.61, y)*(ax < .2)*(z < .2); nk = sm(1.50, 1.56, y)*(ax < .1)*(1-h)*(z < .15); W[:, ix('Head')] += torso*h; W[:, ix('Neck')] += torso*(1-h)*nk; r = torso*(1-h)*(1-nk)
    a = np.where(back, 1, sm(1.05, 1.14, y)); b = np.where(back, 1, sm(1.13, 1.24, y)); c = np.where(back, .75, sm(1.24, 1.4, y))
    W[:, ix('Hips')] += r*(1-a); W[:, ix('Spine')] += r*a*(1-b); W[:, ix('Spine1')] += r*b*(1-c); W[:, ix('Spine2')] += r*c
    o = np.argsort(-W, axis=1)[:, :4]; w = np.take_along_axis(W, o, 1); w = np.maximum(w, 0); w /= w.sum(1, keepdims=True)+1e-9; return o, w
def tang(v, uv, t, n):
    e1, e2 = v[t[:, 1]]-v[t[:, 0]], v[t[:, 2]]-v[t[:, 0]]; d1, d2 = uv[t[:, 1]]-uv[t[:, 0]], uv[t[:, 2]]-uv[t[:, 0]]; r = d1[:, 0]*d2[:, 1]-d2[:, 0]*d1[:, 1]; sg = np.where(r < 0, -1., 1.); T = (e1*d2[:, 1:2]-e2*d1[:, 1:2])*sg[:, None]; T /= np.linalg.norm(T, axis=1, keepdims=True)+1e-12
    A = np.zeros_like(v); H = np.zeros(len(v))
    for k in range(3): np.add.at(A, t[:, k], T); np.add.at(H, t[:, k], sg)
    A -= n*(A*n).sum(1, keepdims=True); A /= np.linalg.norm(A, axis=1, keepdims=True)+1e-9; return np.c_[A, np.where(H < 0, -1, 1)]
for f, n, size in ((0, 'soldat', 2048), (0, 'soldat_fern', 512), (1, 'gewehr', 1024), (2, 'flinte', 512), (3, 'hacke', 256), (4, 'sack', 256), (5, 'rad', 512)):
    0 and subprocess.run(['/tmp/sdf', 'backen', str(f), f'{G}/{n}.txt', str(size), f'/tmp/{n}'], check=True)
    c, no, r = [Image.open(f'/tmp/{n}_{k}.ppm') for k in 'cnr']; ca = np.asarray(c).astype('f4'); ra = np.asarray(r).astype('f4')/255; na = np.asarray(no)
    ca = ca*(.35+.65*ra[..., :1]**.8); Image.fromarray(ca.clip(0, 255).astype('u1')).save(f'{M}/{n}_c.png'); Image.fromarray(np.dstack([na[..., 0], na[..., 1], (ra[..., 1]*255).astype('u1')])).save(f'{M}/{n}_n.png')
    if f in (1, 2, 5, 3): Image.fromarray((ra[..., 2]*255).astype('u1')).resize((size//2, size//2)).save(f'{M}/{n}_m.png')
    d = np.loadtxt(f'{G}/{n}.txt', skiprows=1).reshape(-1, 3, 8); a = d.reshape(-1, 8).round(5); u, inv = np.unique(a, axis=0, return_inverse=True); t = inv.reshape(-1, 3); v, nn, uv = u[:, :3], u[:, 3:6], u[:, 6:8].copy()
    # Tangentenhändigkeit je Dreieck trennen
    e = d[:, 1:, 6:8]-d[:, :1, 6:8]; hd = e[:, 0, 0]*e[:, 1, 1]-e[:, 1, 0]*e[:, 0, 1] < 0; key = t*2+hd[:, None]; uk, ti = np.unique(key, return_inverse=True); t = ti.reshape(-1, 3); v, nn, uv = v[uk//2], nn[uk//2], uv[uk//2]
    tg = tang(v, uv, t, nn); uv[:, 1] = 1-uv[:, 1]; b = b''
    if f == 0: o, w = weights(v)
    with open(f'{M}/{n}.bin', 'wb') as q:
        q.write(struct.pack('<iii', len(v), len(t)*3, 1 if f == 0 else 0)); q.write(v.astype('<f4').tobytes()+nn.astype('<f4').tobytes()+tg.astype('<f4').tobytes()+uv.astype('<f4').tobytes()+t[:, [0, 2, 1]].astype('<i4').tobytes())
        if f == 0: q.write(o.astype('<i4').tobytes()+w.astype('<f4').tobytes())
    print(n, len(v), len(t), 'ohne Gewicht:', 0 if f else int((w.sum(1) < .9).sum()))
