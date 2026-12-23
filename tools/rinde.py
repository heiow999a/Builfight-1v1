#!/usr/bin/env python3
"""Malt Rinden und Zweige in den freien Teil des Pflanzenbogens tex/laub.png (unten rechts): Birkenrinde 512x512, obere Kiefernrinde 256x512, dürrer Zweig 256x512, Birkenlaub hängend 256x512."""
import numpy as np, cv2
r = np.random.default_rng(4); B = cv2.imread('tex/laub.png', -1)
def rausch(h, w, fx, fy, ok=4, s=0):
    q = np.random.default_rng(s); o = 0; g = 0; a = 1.
    for k in range(ok): nx, ny = max(1, int(fx*2**k)), max(1, int(fy*2**k)); z = q.random((ny, nx)).astype('f4'); z = np.pad(z, ((2, 2), (2, 2)), 'wrap'); sx, sy = w/nx, h/ny; b = cv2.resize(z, (int((nx+4)*sx), int((ny+4)*sy)), interpolation=cv2.INTER_CUBIC); o = o+a*b[int(2*sy):int(2*sy)+h, int(2*sx):int(2*sx)+w]; g += a; a *= .5
    return o/g
# Birke: helle Papierrinde, feine waagrechte Korkwarzen, dunkle Augen und Risse, kachelt in x und y
H, W = 512, 512; f = rausch(H, W, 3, 12, 5, 1); g = rausch(H, W, 2, 4, 4, 2); c = np.float32([.80, .785, .75])*(.80+.32*f)[..., None]; c = c*(1-.18*np.clip((g-.5)*5, 0, 1))[..., None]+np.float32([.05, .02, 0])*np.clip((.45-g)*4, 0, 1)[..., None]
def strich(x, y, l, d, t):
    global c
    for ox in (-W, 0, W):
        for oy in (-H, 0, H):
            X, Y = x+ox, y+oy
            if X+l < 0 or X-l > W or Y+d*3 < 0 or Y-d*3 > H: continue
            y0, y1, x0, x1 = int(max(0, Y-d*3-2)), int(min(H, Y+d*3+3)), int(max(0, X-l-2)), int(min(W, X+l+3)); yy, xx = np.mgrid[y0:y1, x0:x1]; u = (xx-X)/l; m = np.clip((1-u*u), 0, 1)**.7; e = np.clip((m*d-np.abs(yy-Y-np.sin(xx*.07+Y)*d*.5))/1.2+.5, 0, 1)*(m > .02); c[y0:y1, x0:x1] = c[y0:y1, x0:x1]*(1-e*t)[..., None]+np.float32([.13, .115, .10])*(e*t)[..., None]
for _ in range(420): strich(r.uniform(0, W), r.uniform(0, H), r.uniform(4, 26), r.uniform(.5, 1.5), r.uniform(.25, .75))
for _ in range(16): strich(r.uniform(0, W), r.uniform(0, H), r.uniform(26, 64), r.uniform(2, 5.5), r.uniform(.7, .95))
for _ in range(5):
    x, y = r.uniform(0, W), r.uniform(0, H)
    for k in range(9): strich(x+r.normal(0, 4), y+(k-4)*4.4, 26*np.cos((k-4)/5.2)+2, 2.4, .8)
birke = c
# Kiefer oben: dünne orangefarbene Schuppen
H, W = 512, 256; a = rausch(H, W, 7, 6, 4, 6); b = rausch(H, W, 5, 9, 4, 7); v = np.minimum(np.abs(a-.5), np.abs(b-.5)); k = np.clip(v*26, 0, 1); kiefer = (np.float32([.47, .34, .245])*(.72+.55*rausch(H, W, 4, 6, 5, 8))[..., None]+np.float32([.10, .09, .08])*np.clip((a-.55)*5, 0, 1)[..., None])*(.55+.45*k)[..., None]
# dürrer Zweig und hängendes Birkenlaub mit Alpha, vierfach überabgetastet
def karte(mal, W=256, H=512, F=3):
    C = np.zeros((H*F, W*F, 3), 'f4'); A = np.zeros((H*F, W*F), 'f4'); mal(C, A, F, W, H); al = cv2.resize(A, (W, H), interpolation=cv2.INTER_AREA); co = cv2.resize(C, (W, H), interpolation=cv2.INTER_AREA)/np.maximum(al, 1e-3)[..., None]; m = al > .03; x = co*m[..., None]; ge = m.astype('f4')
    for s in (2, 6, 20): bl = cv2.GaussianBlur(x, (0, 0), s); bm = cv2.GaussianBlur(ge, (0, 0), s); q = ge < .01; x[q] = (bl/np.maximum(bm, 1e-4)[..., None])[q]; ge = np.maximum(ge, (bm > .02)*1.)
    x[ge < .01] = co[m].mean(0); return np.dstack([x, al])
def ast(C, A, F, p, w, l, d, tiefe, f):
    n = 9; q = np.array(p, float)
    for i in range(n):
        w += r.normal(0, .11); z = q+np.array([np.sin(w), -np.cos(w)])*l/n; t = max(.8, d*(1-.75*i/n)*F); cv2.line(C, tuple(np.int32(q*F*8)), tuple(np.int32(z*F*8)), (np.float32(f)*r.uniform(.75, 1.2)).tolist(), int(round(t)), cv2.LINE_AA, 3); cv2.line(A, tuple(np.int32(q*F*8)), tuple(np.int32(z*F*8)), 1., int(round(t)), cv2.LINE_AA, 3); q = z
        if tiefe and i > 0: ast(C, A, F, q, w+r.choice([-1, 1])*r.uniform(.5, 1.0), l*r.uniform(.28, .5)*(1-.4*i/n), d*.5, tiefe-1, f)
duerr = karte(lambda C, A, F, W, H: ast(C, A, F, (W/2, H-3), 0, H*.86, 5.5, 2, (.27, .23, .19)))
def laub(C, A, F, W, H):
    for s in range(15):
        x = W*(.5+.40*(s/14-.5)*2+r.normal(0, .03)); y = H*(.02+.30*abs(s/14-.5)+r.uniform(0, .12)); l = H*r.uniform(.40, .80); w = np.pi+r.normal(0, .10)+(s/14-.5)*.5; q = np.array([x, y]); n = int(l/6.5); 0
        for i in range(n):
            w += r.normal(0, .05)+(np.pi-w)*.06; z = q+np.array([np.sin(w), -np.cos(w)])*l/n; z[1] = min(z[1], H-10); cv2.line(C, tuple(np.int32(q*F)), tuple(np.int32(z*F)), (.22, .17, .12), 2, cv2.LINE_AA); cv2.line(A, tuple(np.int32(q*F)), tuple(np.int32(z*F)), 1., 2, cv2.LINE_AA); q = z
            for _ in range(3):
                g = r.uniform(5.5, 9.5); a = r.uniform(0, 2*np.pi); m = q+np.array([np.sin(a), np.cos(a)])*g*.8+r.normal(0, 2.5, 2); e = np.array([np.sin(a), np.cos(a)]); o = np.array([e[1], -e[0]]); br = r.uniform(.30, .46); poly = np.array([m-e*g*.5, m-e*g*.15+o*g*br, m+e*g*.6, m-e*g*.15-o*g*br])*F; col = np.float32([.35, .41, .22])*r.uniform(.60, 1.30)*np.float32([r.uniform(.9, 1.2), 1, r.uniform(.8, 1.2)]); cv2.fillConvexPoly(C, np.int32(poly*8), col.tolist(), cv2.LINE_AA, 3); cv2.fillConvexPoly(A, np.int32(poly*8), 1., cv2.LINE_AA, 3)
haeng = karte(laub)
def setz(x, y, I):
    h, w = I.shape[:2]; B[y:y+h, x:x+w, :3] = np.round(np.clip(I[..., 2::-1] if I.shape[2] == 3 else I[..., [2, 1, 0]], 0, 1)*255); B[y:y+h, x:x+w, 3] = 255 if I.shape[2] == 3 else np.round(np.clip(I[..., 3], 0, 1)*255)
setz(768, 1536, birke); setz(1280, 1536, kiefer); setz(1536, 1536, duerr); setz(1792, 1536, haeng); cv2.imwrite('tex/laub.png', B); cv2.imwrite('/tmp/bild_b/rinde.jpg', np.uint8(B[1536:, 512:, :3]*(B[1536:, 512:, 3:]/255.)+90*(1-B[1536:, 512:, 3:]/255.)))
import json; J = json.load(open('tex/laub.json')); e = .5/2048
for n, x, w in (('r_birke', 768, 512), ('r_kiefer', 1280, 256), ('duerr', 1536, 256), ('haeng', 1792, 256)): J[n] = [x/2048+e*2, .75+e*2, w/2048-e*4, .25-e*4]
json.dump(J, open('tex/laub.json', 'w'))
