# Gebrauchsspuren in die gebackenen Texturen: Schmutz in Vertiefungen, helle Abriebkanten, Flecken, feines Gewebe im Relief, gedämpfte Farben
import cv2,numpy as np,glob,os,re,sys
Q='/home/claude/teile_orig/'; Z='/home/claude/gd/teile/'
rng=np.random.default_rng(5)
def rausch(n,zellen,ok=4):
    a=np.zeros((n,n),'f4'); g=1.; s=0
    for o in range(ok):
        z=max(2,min(n,zellen*2**o)); r=rng.random((z,z)).astype('f4'); r=np.pad(r,((0,1),(0,1)),'wrap'); a+=g*cv2.resize(r,(n,n),interpolation=cv2.INTER_CUBIC); s+=g; g*=.55
    return a/s
for f in sorted(glob.glob(Q+'*_c.jpg')):
    k=os.path.basename(f)[:-6]
    if k=='flieger' : staerke=.8
    c=cv2.imread(f).astype('f4')/255; n=cv2.imread(Q+k+'_n.jpg').astype('f4')/255; H=c.shape[0]; h=n.shape[0]
    nx=n[...,2]*2-1; ny=n[...,1]*2-1; rau=n[...,0]
    kr=cv2.Sobel(cv2.GaussianBlur(nx,(0,0),1.6),-1,1,0)-cv2.Sobel(cv2.GaussianBlur(ny,(0,0),1.6),-1,0,1); kr=cv2.resize(cv2.GaussianBlur(kr,(0,0),.8),(H,H)); kr/=np.percentile(abs(kr),97)+1e-4; tief=np.clip(-kr,0,1); kante=np.clip(kr-.25,0,1)
    r1=rausch(H,6); r2=rausch(H,28); fein=rausch(H,140,2); dreck=np.clip((r1*.6+r2*.4-.48)*3.2,0,1)
    m=cv2.imread(Z+k+'_m.png'); gl=cv2.resize(m[...,1],(H,H)).astype('f4')/255 if m is not None else np.zeros((H,H),'f4'); me=cv2.resize(m[...,2],(H,H)).astype('f4')/255 if m is not None else 0*gl
    matt=(1-gl)[...,None]; grau=c.mean(2,keepdims=True); d=grau+(c-grau)*(1-.20*matt); braun=np.array([.20,.27,.33],'f4')
    d*=1-.42*tief[...,None]*matt; d=d*(1-.30*dreck[...,None]*matt)+braun*.16*dreck[...,None]*matt; d+=(.13+.25*me[...,None])*kante[...,None]*matt*(.4+grau)*(r2[...,None]>.45); d*=1+(fein[...,None]-.5)*.22*matt
    cv2.imwrite(Z+k+'_c.jpg',(np.clip(d,0,1)*255).astype('u1'),[1,91])
    # Gewebe oder Kratzer im Relief
    y,x=np.mgrid[0:h,0:h].astype('f4'); stoff=re.match(r's\d\d',k) is not None; mm=cv2.resize(me,(h,h)); p=2.6
    wx=np.sin(x*2*np.pi/p)*np.where((y//p)%2==0,1,-1); wy=np.sin(y*2*np.pi/p)*np.where((x//p)%2==0,1,-1); fr=rausch(h,90,2)-.5; gx=cv2.Sobel(fr,-1,1,0); gy=cv2.Sobel(fr,-1,0,1); a=.07 if stoff else .02
    ma=1-np.clip(mm*1.5,0,1); n[...,2]+=(wx*a*.5*ma+gx*.16); n[...,1]+=(wy*a*.5*ma-gy*.16); dr=cv2.resize(dreck,(h,h)); n[...,0]=np.clip(rau+(.22*dr)*(1-cv2.resize(gl,(h,h)))+(fr*.18),.12,1)
    cv2.imwrite(Z+k+'_n.jpg',(np.clip(n,0,1)*255).astype('u1'),[1,91])
