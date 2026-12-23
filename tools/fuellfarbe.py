"""Farbe hinter durchsichtigen Bildteilen: vom sichtbaren Rand nach außen, der Rest im Mittelton. Sonst bluten helle Säume in die Mipmaps."""
import numpy as np, cv2
def fuelle(co, al, weiten=(2, 6, 18, 60)):
    m = al > .04; x = np.where(m[..., None], co, 0).astype('f4'); g = m.astype('f4'); mittel = co[al > .5].mean(0) if (al > .5).any() else co[m].mean(0)
    for s in weiten: bl = cv2.GaussianBlur(x, (0, 0), s); bm = cv2.GaussianBlur(g, (0, 0), s); q = (g < .5) & (bm > .02); x[q] = bl[q]/bm[q][:, None]; g[q] = 1
    x[g < .5] = mittel; return x
def pruefe(I, name=''):
    """Abstand der Farbe hinter durchsichtigen Stellen zum sichtbaren Mittel (0..255)"""
    a = I[..., 3]; return float(np.abs(I[a < 10][:, :3].mean(0)-I[a > 200][:, :3].mean(0)).max()) if (a < 10).any() else 0.
