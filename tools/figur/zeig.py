import subprocess,sys,cv2,numpy as np
from concurrent.futures import ThreadPoolExecutor
def z(f,yaw,w=260,h=520,c=(0,.96,0),s=2.0,pi=.08):
    o=f'/tmp/z{f}_{yaw}.ppm'; subprocess.run(['/tmp/sdf','ansicht',str(f),o,str(yaw),str(w),str(h),*map(str,c),str(s),str(pi*57)],check=True); return cv2.imread(o)
if __name__=='__main__':
    L=[int(x) for x in sys.argv[1].split(',')]; yaws=[int(x) for x in sys.argv[2].split(',')]; R=[]
    for f in L: R.append(np.vstack([z(f,y) for y in yaws]))
    cv2.imwrite('/tmp/skins.jpg',np.hstack(R),[1,90])
