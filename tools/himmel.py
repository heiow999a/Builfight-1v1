#!/usr/bin/env python3
"""Himmelsfoto (CC0, Poly Haven kloofendal_48d_partly_cloudy) auf die obere Hälfte schneiden; Wert w = c/(c+1), damit helle Wolken in 8 Bit passen."""
import sys, numpy as np, cv2
i = cv2.imread(sys.argv[1], -1); h, w = i.shape[:2]; l = i.max(2); y, x = np.unravel_index(cv2.GaussianBlur(l, (0, 0), 3).argmax(), l.shape); print('Sonne: Höhe %.1f Grad, Drehung u=%.4f' % (90 - 180 * y / h, x / w))
i = np.minimum(i, 6.0); o = i[:int(h * .53)]; o = cv2.resize(o, (3072, 814), interpolation=cv2.INTER_CUBIC); o = np.maximum(o, 0); o = o + (o - cv2.GaussianBlur(o, (0, 0), 2.2)) * .55; o = np.maximum(o, 0); v = o / (o + 1); cv2.imwrite(sys.argv[2], np.round(np.clip(v, 0, 1) ** (1 / 2.2) * 255).astype(np.uint8), [cv2.IMWRITE_PNG_COMPRESSION, 6])
