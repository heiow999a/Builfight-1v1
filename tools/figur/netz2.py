import subprocess, numpy as np, sys
from skimage import measure
L=[(100+i,f's{i:02d}',.0092) for i in range(1,21)]+[(200+i,f'h{i:02d}',.0046) for i in range(1,21)]+[(300+i,f'g{i:02d}',.021) for i in range(1,21)]+[(401,'smg',.0022),(402,'sniper',.0026),(412,'flieger',.0125),(413,'quad',.0036),(414,'qrad',.0017),(415,'kopter',.0038)]
nur=sys.argv[1:] 
for f,n,s in L:
    if nur and n not in nur: continue
    r=subprocess.run(['/tmp/sdf','gitter',str(f),str(s),'/tmp/g.raw'],capture_output=True,text=True).stdout.split(); d=list(map(int,r[:3])); o=np.array(list(map(float,r[3:6])))
    g=np.fromfile('/tmp/g.raw','f4').reshape(d); v,t,_,_=measure.marching_cubes(np.clip(g,-1,1),0,spacing=(s,)*3); v+=o
    np.savez_compressed(f'/home/claude/gd/tools/figur/neu/{n}.npz',v=np.round(v*6500).astype('i2'),t=np.diff(t[:,::-1].astype('i4'),axis=0,prepend=0).astype('i4')); print(n,len(v),len(t),flush=True)
