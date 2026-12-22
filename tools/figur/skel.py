# Skelett aus den Laufdaten: globale Ruhelage in T-Haltung, Blick nach -Z, Größe 1,86 m, ohne Skalierung in den Knochen
import json, numpy as np
S = json.load(open('/home/claude/p3/skel.json')); B = S['b']; n = len(B); names = [b[0] for b in B]; par = [b[1] for b in B]
def qm(q):
    x, y, z, w = np.array(q, float) / np.linalg.norm(q); return np.array([[1-2*(y*y+z*z), 2*(x*y-z*w), 2*(x*z+y*w)], [2*(x*y+z*w), 1-2*(x*x+z*z), 2*(y*z-x*w)], [2*(x*z-y*w), 2*(y*z+x*w), 1-2*(x*x+y*y)]])
def mq(m):
    w = np.sqrt(max(0, 1+m[0,0]+m[1,1]+m[2,2]))/2; x = np.sqrt(max(0, 1+m[0,0]-m[1,1]-m[2,2]))/2; y = np.sqrt(max(0, 1-m[0,0]+m[1,1]-m[2,2]))/2; z = np.sqrt(max(0, 1-m[0,0]-m[1,1]+m[2,2]))/2
    return [float(np.copysign(x, m[2,1]-m[1,2])), float(np.copysign(y, m[0,2]-m[2,0])), float(np.copysign(z, m[1,0]-m[0,1])), float(w)]
def fk(rot, scale=1.0):
    P, R, K = [None]*n, [None]*n, [None]*n
    for i in range(n):
        r = qm(rot.get(names[i], B[i][3])); p = np.array(B[i][2], float); s = B[i][4][0]
        if par[i] < 0: P[i], R[i], K[i] = p, r, s
        else: j = par[i]; P[i] = P[j] + R[j] @ (p * K[j]); R[i] = R[j] @ r; K[i] = K[j] * s
    return np.array(P), np.array(R)
T = {k: np.array(v[1][:4])/1e4 for k, v in S['c']['TPose']['t'].items()}
P, R = fk(T); ix = {k: i for i, k in enumerate(names)}
l = P[ix['LeftArm']] - P[ix['RightArm']]; l[1] = 0; f = np.cross(l, [0, 1, 0]); print('vorn', f/np.linalg.norm(f))
a = np.pi - np.arctan2(f[0], f[2]); Q = np.array([[np.cos(a), 0, np.sin(a)], [0, 1, 0], [-np.sin(a), 0, np.cos(a)]])
k = 1.80 / (P[ix['HeadTop_End']][1] - P[ix['LeftToeBase']][1]); o = P[ix['Hips']].copy(); P = (P - o) * k
P = P @ Q.T; R = np.array([Q @ r for r in R]); P[:, 1] += .035 - P[ix['LeftToeBase']][1]
keep = [i for i in range(n) if names[i] != 'Character']; m = {i: q for q, i in enumerate(keep)}; out = dict(bones=[], clips={})
for i in keep:
    j = par[i]
    if j in m: lp, lr = R[j].T @ (P[i]-P[j]), R[j].T @ R[i]
    else: lp, lr = P[i], R[i]
    out['bones'].append([names[i], m.get(j, -1), [round(float(x), 5) for x in lp], [round(x, 5) for x in mq(lr)], [round(float(x), 5) for x in P[i]]])
root = Q @ qm(B[0][3])
for c in ('Idle', 'Walk', 'Run'):
    C = S['c'][c]; t = {}
    for b, (cnt, q) in C['t'].items():
        q = np.array(q).reshape(-1, 4)/1e4
        if b not in names: continue
        if b == 'Hips': q = np.array([mq(root @ qm(x)) for x in q])
        idx = np.round(np.linspace(0, len(q)-1, min(len(q), 24))).astype(int); q = q[idx].copy()
        for z in range(1, len(q)):
            if q[z] @ q[z-1] < 0: q[z] *= -1
        t[b] = [round(float(v), 4) for v in q.ravel()]
    out['clips'][c] = dict(d=C['d'], t=t)
json.dump(out, open('skelett.json', 'w'), separators=(',', ':'))
for b in out['bones']: print(b[0], b[4])
