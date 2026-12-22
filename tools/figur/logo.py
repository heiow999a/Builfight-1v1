import cv2,numpy as np,subprocess
from PIL import Image,ImageDraw,ImageFont
F='../../bilder/titel.ttf'; rng=np.random.default_rng(3)
def rausch(h,w,s):
    n=rng.random((h//s+3,w//s+3)).astype('f4'); return cv2.resize(n,(w,h),interpolation=cv2.INTER_CUBIC)
def schrift(t,gr,art,tief=34):
    f=ImageFont.truetype(F,gr); b=f.getbbox(t); W,H=b[2]-b[0]+120,b[3]-b[1]+120+tief; im=Image.new('L',(W,H)); ImageDraw.Draw(im).text((60-b[0],60-b[1]),t,font=f,fill=255); m=np.asarray(im); d=cv2.distanceTransform((m>127).astype('u1'),cv2.DIST_L2,5)
    bev=gr*.055; hh=np.sqrt(np.clip(1-(1-np.clip(d/bev,0,1))**2,0,1))*bev; hh=cv2.GaussianBlur(hh,(0,0),1.2); y,x=np.mgrid[0:H,0:W].astype('f4')
    if art=='stein': # Mauersteine mit Fugen
        ho,br=gr*.155,gr*.36; r=np.floor(y/ho); xo=x+(r%2)*br/2; fu=np.minimum(np.abs((y%ho)-ho/2)*-1+ho/2,np.abs((xo%br)-br/2)*-1+br/2); fuge=np.clip(fu/(gr*.012),0,1); ton=np.sin(r*12.9+np.floor(xo/br)*78.2)*43758; ton=ton-np.floor(ton); hh=hh+3.5*np.clip(fu/(gr*.02),0,1)+1.2*rausch(H,W,5)
        c=np.stack([.80+.16*ton,.26+.10*ton,.15+.05*ton],-1); c=c*(fuge[...,None])+np.array([.62,.58,.52])*(1-fuge[...,None]); c*=(.82+.3*rausch(H,W,9))[...,None]; metall=0; seite=np.array([.30,.09,.05])
    else:
        c=np.stack([np.full((H,W),1.0),.72+.12*(1-y/H),.20+.10*(1-y/H)],-1).astype('f4'); hh=hh+.10*rausch(H,W,7); metall=1; seite=np.array([.42,.22,.04])
    gx=cv2.Sobel(hh,cv2.CV_32F,1,0,ksize=3)/8; gy=cv2.Sobel(hh,cv2.CV_32F,0,1,ksize=3)/8; n=np.stack([-gx,-gy,np.ones_like(gx)],-1); n/=np.linalg.norm(n,axis=-1,keepdims=True); L=np.array([-.45,-.70,.62]); L/=np.linalg.norm(L); df=np.clip(n@L,0,1); hv=L+np.array([0,0,1]); hv/=np.linalg.norm(hv); sp=np.clip(n@hv,0,1)
    if metall: ref=n[...,1]*-1; band=.5+.5*np.tanh((ref+.02+.12*np.sin(x/gr*2.2))*5); col=c*(.30+.55*df[...,None]+.55*band[...,None]*(ref[...,None]*.6+.55))+np.array([1,.95,.75])*(sp[...,None]**38)*.8; lauf=np.exp(-((x+y*.6-W*.42)/(gr*.22))**2)*.20; col+=lauf[...,None]
    else: col=c*(.34+.85*df[...,None])+(sp[...,None]**16)*.12
    out=np.zeros((H,W,4),'f4'); a=m/255.
    for k in range(tief,0,-1): # Seitenflächen nach unten rechts
        s=np.roll(np.roll(a,k,0),int(k*.28),1); f_=.45+.75*(1-k/tief); out[...,:3]=out[...,:3]*(1-s[...,None])+(seite*f_)*s[...,None]; out[...,3]=np.maximum(out[...,3],s)
    out[...,:3]=out[...,:3]*(1-a[...,None])+np.clip(col,0,1)*a[...,None]; out[...,3]=np.maximum(out[...,3],a); return out
def lege(z,o,x,y,k=1.0):
    if k!=1: o=cv2.resize(o,None,fx=k,fy=k,interpolation=cv2.INTER_AREA)
    h,w=o.shape[:2]; r=z[y:y+h,x:x+w]; o=o[:r.shape[0],:r.shape[1]]; a=o[...,3:]; r[...,:3]=r[...,:3]*(1-a)+o[...,:3]*a; r[...,3:]=np.maximum(r[...,3:],a)
def sdf(f,yaw,w,h,c,s,pi):
    subprocess.run(['/tmp/sdf','ansicht',str(f),'/tmp/l.ppm',str(yaw),str(w*2),str(h*2),*map(str,c),str(s),str(pi)],check=True); a=np.asarray(Image.open('/tmp/l.ppm')).astype('f4')/255; m=np.asarray(Image.open('/tmp/l.ppm.a')).astype('f4')/255; return cv2.resize(np.dstack([a,m]),(w,h),interpolation=cv2.INTER_AREA)
B=schrift('BUILD',330,'stein'); R=schrift('ROYALE',300,'gold'); W=max(B.shape[1],R.shape[1])+120; Z=np.zeros((1010,W,4),'f4')
mu=sdf(411,190,330,330,(0,0,0),1.13,6); 
lege(Z,mu,(W-330)//2,0); lege(Z,B,(W-B.shape[1])//2,250); lege(Z,R,(W-R.shape[1])//2,585)
sch=cv2.GaussianBlur(Z[...,3],(0,0),16); sch=np.roll(sch,14,0)*.75; o=np.zeros_like(Z); al=Z[...,3]+sch*(1-Z[...,3]); o[...,:3]=Z[...,:3]*(Z[...,3]/np.maximum(al,1e-4))[...,None]; o[...,3]=al
L=Image.fromarray((o.clip(0,1)*255).astype('u1')); L=L.resize((900,int(900*L.height/L.width)),Image.LANCZOS); L.save('../../bilder/logo.png'); print(L.size)
# App-Symbol
N=1024; y,x=np.mgrid[0:N,0:N].astype('f4')/N; bg=np.stack([.10+.75*y**1.6,.13+.36*y**1.5,.26-.06*y],-1); st=np.arctan2(x-.5,y-.62); ray=np.clip(np.cos(st*14),0,1)**2*np.clip(1-np.hypot(x-.5,y-.62)*1.3,0,1); bg+=ray[...,None]*np.array([.30,.17,.05]); I=np.dstack([bg,np.ones((N,N))]).astype('f4')
hx=sdf(411,180,1000,1000,(0,0,0),1.10,0); g=hx.copy(); 
# nur der Rand der Münze als Rahmen
yy,xx=np.mgrid[0:1000,0:1000]; an=np.abs(((np.arctan2(xx-500,-(yy-500))+np.pi/6+4*np.pi)%(np.pi/3))-np.pi/6); hr=np.hypot(xx-500,yy-500)*np.cos(an); inn=hr<385; tv=np.array([.09,.16,.24]); g[inn,:3]=(tv+(np.clip(1-np.hypot(xx-500,yy-430)/420,0,1)[...,None]*np.array([.30,.42,.50])))[inn]
lege(I,g,12,12)
fi=sdf(0,203,1000,1000,(0,1.640,0),.53,2); fi[...,:3]=np.clip(fi[...,:3]*1.18,0,1); m2=fi[...,3].copy(); m2[(yy>300)&~(hr<384)]=0; fi[...,3]=cv2.GaussianBlur(m2,(0,0),.8); sc=cv2.GaussianBlur(fi[...,3],(0,0),26)*.55; I[12:1012,12:1012,:3]*=1-(sc*(hr<384))[...,None]; lege(I,fi,12,12)
im=Image.fromarray((I[...,:3].clip(0,1)*255).astype('u1')); im.save('../../bilder/icon_gross.png'); im.resize((192,192),Image.LANCZOS).save('../../icon.png')
v=Image.new('RGB',(1500,620),(24,28,34)); v.paste(L.resize((880,int(880*L.height/L.width))),(0,0),L.resize((880,int(880*L.height/L.width)))); v.paste(im.resize((560,560)),(910,30)); v.save('/tmp/x.jpg')
