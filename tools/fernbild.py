#!/usr/bin/env python3
"""Setzt die Aufnahmen aus --test=fernbild (fb_0.png …) zu tex/fern.png zusammen, je Baum 192x614 oben, Kraut und Farn unten bleiben. Aufruf: fernbild.py <Ordner>"""
import cv2, json, numpy as np, sys, os
O = sys.argv[1]; B = cv2.imread('tex/fern.png', -1); J = json.load(open('tex/laub.json')); H, W = B.shape[:2]; n = 10; b, h = 200, 700
B[:h] = 0; B[h:, 1700:] = 0
for i in range(n):
    I = cv2.imread(f'{O}/fb_{i}.png', -1).astype('f4'); a = I[..., 3:]/255; c = np.where(a > 0, I[..., :3]/255, 0); pre = c*a; g = (b-6, h-6); al = cv2.resize(a, g, interpolation=cv2.INTER_AREA); co = cv2.resize(pre, g, interpolation=cv2.INTER_AREA)/np.maximum(al, 1e-3)[..., None]; m = (al > .02).astype('f4'); x = co*m[..., None]; ge = m.copy()
    for s in (2, 5, 15, 50): bl = cv2.GaussianBlur(x, (0, 0), s); bm = cv2.GaussianBlur(ge, (0, 0), s); q = ge < .01; x[q] = (bl/np.maximum(bm, 1e-4)[..., None])[q]; ge = np.maximum(ge, (bm > .02)*1.)
    al = np.clip(al*1.25, 0, 1); B[3:h-3, i*b+3:(i+1)*b-3] = np.round(np.clip(np.dstack([x, al]), 0, 1)*255); J[f'b{i}'] = [(i*b+3)/W, 3/H, (b-6)/W, (h-6)/H]
cv2.imwrite('tex/fern.png', B); json.dump(J, open('tex/laub.json', 'w')); a = B[..., 3:]/255.; cv2.imwrite('/tmp/bild_b/fern.jpg', cv2.resize((B[..., :3]*a+np.array([215, 200, 185])*(1-a)).astype('u1'), None, fx=.7, fy=.7, interpolation=cv2.INTER_AREA))
