import numpy as np, cv2, json, os, random
A = '/home/claude/gass'; O = '/home/claude/gd/tex'; rnd = random.Random(5)
T = dict(putz=('rough_plaster_brick_04', 1024), ziegel=('red_brick_03', 1024), rostblech=('rusty_corrugated_iron', 512), wellblech=('worn_corrugated_iron', 1024), lack=('rusty_metal_04', 512), beton=('concrete_wall_008', 512), asphalt=('cracked_concrete', 1024), dachziegel=('clay_roof_tiles_03', 1024), dachgrau=('roof_09', 512), holz=('old_planks_02', 512), dielen=('weathered_brown_planks', 1024), altholz=('brown_planks_03', 1024), gras=('leafy_grass', 1024), erde=('forest_ground_04', 1024), wald=('stony_dirt_path', 512), schutt=('concrete_debris', 512), fels=('rock_face_03', 512), rinde=('pine_bark', 512))
for n, (a, s) in T.items():
    c, no, r = [cv2.imread(f'{A}/tex/{a}_{k}.jpg') for k in 'cnr']; c, no, r = [cv2.resize(i, (s, s), interpolation=cv2.INTER_AREA) for i in (c, no, r)]
    ao = r[..., 2:3].astype('f4')/255; c = np.clip(c*(.45+.55*ao), 0, 255).astype('u1'); cv2.imwrite(f'{O}/{n}_c.jpg', c, [1, 90]); no[..., 0] = r[..., 1]; cv2.imwrite(f'{O}/{n}_n.jpg', no, [1, 92, 7, 0x111111])
# Rauschen, kachelbar: r grob, g mittel, b fein
def per(n, o, seed):
    g = np.random.RandomState(seed); z = np.zeros((n, n), 'f4'); a = 1
    for k in range(o[1]):
        f = o[0]*2**k; q = g.rand(f, f).astype('f4'); q = np.pad(q, 2, mode='wrap'); s = n//f; b = cv2.resize(q, ((f+4)*s,)*2, interpolation=cv2.INTER_CUBIC)[2*s:-2*s, 2*s:-2*s]; z += b*a; a *= .55
    z = (z-z.mean())/z.std(); return np.clip(.5+z*.2, 0, 1)
cv2.imwrite(f'{O}/rausch.png', (np.dstack([per(512, (16, 4), 3), per(512, (8, 5), 2), per(512, (4, 6), 1)])*255).astype('u1'))
def rd(n):
    i = cv2.imread(f'{A}/plants/{n}.png', -1).astype('f4')/255; a = i[..., 3:]; i[..., :3] = np.where(a > .01, i[..., :3], 0); ys, xs = np.where(a[..., 0] > .1); return i[ys.min():ys.max()+1, xs.min():xs.max()+1]
def fit(i, w, h, unten=True):
    k = min(w/i.shape[1], h/i.shape[0]); q = i.copy(); q[..., :3] *= q[..., 3:]; q = cv2.resize(q, (max(1, int(i.shape[1]*k)), max(1, int(i.shape[0]*k))), interpolation=cv2.INTER_AREA); o = np.zeros((h, w, 4), 'f4'); x = (w-q.shape[1])//2; y = h-q.shape[0] if unten else (h-q.shape[0])//2; o[y:y+q.shape[0], x:x+q.shape[1]] = q; return o
def ueber(b, f): b[:] = f+b*(1-f[..., 3:])
def drehen(i, w, k, x, y, W, H): M = cv2.getRotationMatrix2D((i.shape[1]/2, i.shape[0]/2), w, k); M[:, 2] += (x-i.shape[1]/2, y-i.shape[0]/2); return cv2.warpAffine(i, M, (W, H), flags=cv2.INTER_AREA)
def pm(i): i = i.copy(); i[..., :3] *= i[..., 3:]; return i
def rand(i):  # Farbe über die Kante hinausziehen
    c = i[..., :3]; a = i[..., 3:]; u = np.where(a > .02, c/np.maximum(a, .02), 0); f = c.copy(); w = a.copy(); out = u*(a > .3); m = (a > .3).astype('f4')
    for k in (3, 7, 15, 31, 63, 127): b = cv2.GaussianBlur(c, (0, 0), k); d = cv2.GaussianBlur(a, (0, 0), k)[..., None]; q = b/np.maximum(d, 1e-5); out = np.where(m > 0, out, np.where(d > .004, q, out)); m = np.maximum(m, (d > .004)*1.)
    return np.dstack([out, a])
def satz(i, h, s, v): b = i[..., :3]; q = cv2.cvtColor(np.clip(b, 0, 1), cv2.COLOR_BGR2HSV); q[..., 0] = (q[..., 0]+h) % 360; q[..., 1] = np.clip(q[..., 1]*s, 0, 1); q[..., 2] = np.clip(q[..., 2]*v, 0, 1); return np.dstack([cv2.cvtColor(q, cv2.COLOR_HSV2BGR), i[..., 3]])
W = 2048; at = np.zeros((W, W, 4), 'f4'); uv = {}
def put(n, i, x, y): h, w = i.shape[:2]; at[y:y+h, x:x+w] = i; uv[n] = [(x+1)/W, (y+1)/W, (w-2)/W, (h-2)/W]
def hell(i, z):  # mittlere Helligkeit angleichen
    m = (i[..., :3].mean(2)*i[..., 3]).sum()/i[..., 3].sum(); j = i.copy(); j[..., :3] = np.clip(j[..., :3]*z/m, 0, 1); return j
for k in range(3): put(f'fichte{k}', fit(hell(satz(rd(f'fir_sapling_{k}_0'), -6, .85, 1), .25), 340, 510), k*342, 0); put(f'kiefer{k}', fit(hell(satz(rd(f'pine_sapling_small_{k}_0'), -4, .9, 1), .27), 340, 510), 1026+k*340, 0)
# Laubbüschel aus gescannten Zweigen
tw = [rd('tree_small_02_3_0'), rd('tree_small_02_4_0'), rd('tree_small_02_3_1'), rd('tree_small_02_4_1')]
for k in range(4):
    birke = k >= 2; c = np.zeros((512, 512, 4), 'f4'); N = 46 if birke else 60
    for j in range(N):
        t = tw[rnd.randrange(4)]; r = 200*np.sqrt(rnd.random())*(1-.0*j/N); an = rnd.random()*6.283; x, y = 256+r*np.cos(an), 256+r*.92*np.sin(an); z = hell(satz(t, (-34 if birke else -26)+rnd.uniform(-6, 6), .72 if birke else .8, 1), (.20+.20*j/N)*(1.2 if birke else 1.)); s = (.13 if birke else .19)*rnd.uniform(.8, 1.25); w = rnd.uniform(-130, -50) if birke and rnd.random() < .6 else rnd.uniform(0, 360); q = drehen(pm(z), w, s*768/t.shape[1]*1., x, y, 512, 512); ueber(c, q)
    put(f'laub{k}', c, k*512, 512)
for k in range(4): put(f'busch{k}', fit(hell(satz(rd(f'searsia_lucida_{k}_0'), 6, .9, 1), .30), 510, 510), k*512, 1024)
# Gräser: dichte Büschel aus gescannten Horsten und Halmen
g2 = [rd(f'grass_medium_02_{k}_0') for k in (1, 3, 5)]; g1 = [rd(f'grass_medium_01_{k}_0') for k in (1, 3, 5)]
for k in range(4):
    c = np.zeros((512, 512, 4), 'f4')
    for j in range(16 if k < 3 else 9):
        halm = k == 2 and j % 2 or k == 3; i = rnd.choice(g1 if halm else g2); sc = (440 if halm else 330)/i.shape[0]*rnd.uniform(.62, 1.05); q = hell(satz(i, rnd.uniform(-8, 4), rnd.uniform(.8, 1.0), 1), rnd.uniform(.30, .42) if not halm else rnd.uniform(.28, .38)); q = pm(q); q = cv2.resize(q, None, fx=sc*rnd.choice((1, 1.1)), fy=sc, interpolation=cv2.INTER_AREA)
        if rnd.random() < .5: q = q[:, ::-1]
        x = int(256+rnd.gauss(0, 85 if k < 3 else 90)-q.shape[1]/2); y = 512-q.shape[0]; x0 = max(0, x); x1 = min(512, x+q.shape[1])
        if x1 > x0: s_ = c[y:, x0:x1]; f = q[:, x0-x:x1-x]; s_[:] = f+s_*(1-f[..., 3:])
    put(f'gras{k}', c, k*512, 1536)
B = rand(at); cv2.imwrite(f'{O}/laub.png', (np.clip(B, 0, 1)*255).astype('u1'))
# Fernbäume und Kraut
W = 2048; at = np.zeros((1024, W, 4), 'f4'); fern = {}
def put2(n, i, x, y): h, w = i.shape[:2]; at[y:y+h, x:x+w] = i; uv[n] = [(x+1)/W, (y+1)/1024, (w-2)/W, (h-2)/1024]
for k, n in enumerate(('fir_tree_01_0_0', 'fir_tree_01_1_1', 'fir_tree_01_3_0', 'fir_tree_01_4_1')): put2(f'ffichte{k}', fit(hell(satz(rd(n), -4, .85, 1), .22), 254, 700), k*256, 0)
for k, n in enumerate(('pine_sapling_medium_0_0', 'pine_sapling_medium_2_1')): put2(f'fkiefer{k}', fit(hell(satz(rd(n), 0, .95, 1), .24), 320, 700), 1024+k*322, 0)
def laubfern(n, birke, w, h):
    i = rd(n); hs = cv2.cvtColor(i[..., :3], cv2.COLOR_BGR2HSV); gr = ((hs[..., 0] > 65)&(hs[..., 1] > .18))[..., None]; l = hell(satz(i, -30 if birke else -24, .75, 1), .30); s = hell(satz(i, 0, .2 if birke else .6, 1), .62 if birke else .25); return fit(np.where(gr, l, s), w, h)
put2('flaub0', laubfern('tree_small_02_0_1', 0, 376, 460), 1670, 0); put2('flaub1', laubfern('tree_small_02_1_0', 1, 376, 460), 1670, 462)
for k, n in enumerate(('nettle_plant_0_0', 'nettle_plant_2_0', 'shrub_03_0_0', 'shrub_04_1_0')): put2(f'kraut{k}', fit(hell(satz(rd(n), 0, .85, 1), .34), 200, 320), k*202, 702)
put2('farn0', fit(hell(rd('fern_02_0_0'), .3), 420, 220), 812, 760); put2('farn1', fit(hell(rd('fern_02_3_0'), .3), 420, 220), 1236, 760)
cv2.imwrite(f'{O}/fern.png', (np.clip(rand(at), 0, 1)*255).astype('u1'))
# Maschendraht, Birkenrinde
z = np.zeros((256, 256), 'f4')
for i in range(-256, 512, 32): cv2.line(z, (i, 0), (i+256, 256), 1, 3, cv2.LINE_AA); cv2.line(z, (i+256, 0), (i, 256), 1, 3, cv2.LINE_AA)
n = cv2.resize(cv2.imread(f'{O}/lack_c.jpg'), (256, 256)); cv2.imwrite(f'{O}/zaun.png', np.dstack([(n*.5+75).clip(0, 255).astype('u1'), (z*255).astype('u1')]))
r = cv2.imread(f'{O}/rausch.png').astype('f4')/255; b = np.ones((512, 256, 3), 'f4')*np.array([.62, .68, .70]); q = cv2.resize(r[..., 1], (256, 512)); b *= (.72+.5*q)[..., None]; g = random.Random(2)
for j in range(150): x, y, l = g.randrange(256), g.randrange(512), g.choice((8, 14, 26, 50)); [cv2.ellipse(b, (x+o, y), (l//2, g.choice((1, 2, 2, 4))), 0, 0, 360, (.10, .11, .12), -1, cv2.LINE_AA) for o in (-256, 0, 256)]
cv2.imwrite(f'{O}/birke_c.jpg', (cv2.GaussianBlur(b, (0, 0), .8)*255).clip(0, 255).astype('u1'), [1, 92]); nn = np.zeros((512, 256, 3), 'u1'); nn[..., 2] = 128; nn[..., 1] = 128; nn[..., 0] = 215; cv2.imwrite(f'{O}/birke_n.jpg', nn)
json.dump(uv, open(f'{O}/laub.json', 'w'))
