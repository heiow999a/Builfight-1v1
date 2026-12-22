import subprocess, numpy as np
from skimage import measure
for f, n, s in ((0, 'soldat', .0075), (1, 'gewehr', .0022), (2, 'flinte', .0026), (3, 'hacke', .004), (4, 'sack', .012), (5, 'rad', .012)):
    r = subprocess.run(['/tmp/sdf', 'gitter', str(f), str(s), '/tmp/g.raw'], capture_output=True, text=True).stdout.split(); d = list(map(int, r[:3])); o = np.array(list(map(float, r[3:6])))
    g = np.fromfile('/tmp/g.raw', 'f4').reshape(d); v, t, _, _ = measure.marching_cubes(np.clip(g, -1, 1), 0, spacing=(s,)*3); v = v + o
    np.savez_compressed(f'{n}.npz', v=v.astype('f2') if f != 0 else v.astype('f4').round(4), t=t[:, ::-1].astype('i4')); print(n, len(v), len(t))
