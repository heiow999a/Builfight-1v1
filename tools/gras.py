#!/usr/bin/env python3
"""Zeichnet vier Grasbüschel (je 1024x512, zusammen 2048x1024) nach tex/gras.png: feine einzelne Halme, unregelmäßiger Fuß, einzelne dürre Halme und Rispen."""
import numpy as np, cv2
W, H, F = 1024, 512, 2; r = np.random.default_rng(12); bogen = np.zeros((H*2, W*2, 4), np.uint8)
gruen = np.float32([[.29, .35, .17], [.34, .39, .20], [.25, .31, .15], [.38, .41, .23], [.32, .36, .20]]); trocken = np.float32([[.56, .51, .33], [.49, .44, .28], [.62, .57, .40]])
for q in range(4):
    c = np.zeros((H*F, W*F, 3), 'f4'); a = np.zeros((H*F, W*F), 'f4'); n = [150, 115, 170, 100][q]; anteil = [.10, .20, .06, .34][q]; hoch = [.80, .92, .62, .98][q]
    for k in range(n):
        t = k/n; x0 = W*(.5+np.clip(r.normal(0, .21), -.44, .44)); fuss = H-2-abs(r.normal(0, 1))*H*.03-(1-t)*H*.05; hh = H*hoch*r.uniform(.28, 1.0)*(1-.5*(abs(x0/W-.5)*2)**1.6)*(.62+.38*(1-t) if q != 2 else 1); nei = r.normal(0, .34)+(x0/W-.5)*.9; br = r.uniform(3.0, 6.4); f = (trocken[r.integers(3)] if r.random() < anteil else gruen[r.integers(5)])*r.uniform(.76, 1.20)*(.62+.38*t)
        s = np.linspace(0, 1, 13); kn = r.uniform(1.4, 2.6); px = x0+nei*hh*s**kn; py = fuss-hh*s*(1-.30*abs(nei)*s); b = br*(1-s**2.2)*.5*(.55+.45*np.minimum(1, s*5))+.3; dx, dy = np.gradient(px), np.gradient(py); l = np.hypot(dx, dy)+1e-6; ox, oy = -dy/l*b, dx/l*b; dreh = r.uniform(-1, 1)
        for i in range(12):
            for halb in (0, 1):
                A = np.float32([[px[i]-ox[i]*(halb == 0), py[i]-oy[i]*(halb == 0)], [px[i]+ox[i]*(halb == 1), py[i]+oy[i]*(halb == 1)], [px[i+1]+ox[i+1]*(halb == 1), py[i+1]+oy[i+1]*(halb == 1)], [px[i+1]-ox[i+1]*(halb == 0), py[i+1]-oy[i+1]*(halb == 0)]])*F
                g = f*(.76+.28*s[i]**.7)*(1+(.13 if halb else -.13)*np.sign(dreh)); g = g+np.float32([.05, .035, .01])*max(0, s[i]-.7)*1.5; cv2.fillConvexPoly(c, np.int32(np.round(A*16)), g.tolist(), shift=4); cv2.fillConvexPoly(a, np.int32(np.round(A*16)), 1.0, shift=4)
        if q == 3 and r.random() < .18:  # Rispe
            for j in range(16): i = int(r.uniform(.80, 1.0)*12); p = np.array([px[i], py[i]])+r.normal(0, 4, 2); w = r.uniform(50, 130); cv2.ellipse(c, tuple(np.int32(p*F)), (int(4*F), int(1.7*F)), w, 0, 360, (trocken[r.integers(3)]*r.uniform(.8, 1.15)).tolist(), -1, cv2.LINE_AA); cv2.ellipse(a, tuple(np.int32(p*F)), (int(4*F), int(1.7*F)), w, 0, 360, 1., -1, cv2.LINE_AA)
    a = cv2.resize(a, (W, H), interpolation=cv2.INTER_AREA); c = cv2.resize(c, (W, H), interpolation=cv2.INTER_AREA)/np.maximum(a, 1e-3)[..., None]; voll = c*(a > .02)[..., None]; m = (a > .02).astype('f4')
    for g in (2, 6, 18, 60, 150): bl = cv2.GaussianBlur(voll, (0, 0), g); bm = cv2.GaussianBlur(m, (0, 0), g); fehl = m < .01; voll[fehl] = (bl/np.maximum(bm, 1e-4)[..., None])[fehl]; m = np.maximum(m, (bm > .02)*1.)
    y, x = q//2*H, q % 2*W; bogen[y:y+H, x:x+W, :3] = np.round(np.clip(voll, 0, 1)*255)[..., ::-1]; bogen[y:y+H, x:x+W, 3] = np.round(a*255)
cv2.imwrite('tex/gras.png', bogen, [cv2.IMWRITE_PNG_COMPRESSION, 9]); b = bogen.astype('f4'); al = b[..., 3:]/255; cv2.imwrite('/tmp/bild_b/gras.jpg', cv2.resize((b[..., :3]*al+np.float32([60, 85, 100])*(1-al)).astype('u1'), None, fx=.6, fy=.6, interpolation=cv2.INTER_AREA))
