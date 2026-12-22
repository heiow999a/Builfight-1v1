import subprocess, json, numpy as np, struct, zlib, sys, os
from PIL import Image
G='/home/claude/gfig2'; M='/home/claude/gd/teile'; S=json.load(open('skelett.json')) if os.path.getsize('skelett.json')>10 else json.load(open('/home/claude/gd/modelle/skelett.json')); B=[b[0] for b in S['bones']]
src=open('packen.py').read(); a=src.index('def weights'); e=src.index('for f, n, size in'); exec(src[a:e])
ROCK={6,7,12,13,17,19}
sm=lambda a,b,v:(lambda t:t*t*(3-2*t))(np.clip((v-a)/(b-a),0,1))
def gewicht(p,n):
    o,w=weights(p); W=np.zeros((len(p),len(B))); np.put_along_axis(W,o,w,1); x,y,z=p.T; ix=B.index
    kopf=(y>1.575)&(np.abs(x)<.23)&(z<.34); W[kopf]=0; h=sm(1.575,1.63,y); W[kopf,ix('Head')]=h[kopf]; W[kopf,ix('Neck')]=1-h[kopf]
    haar=(~kopf)&(y>1.12)&(y<=1.575)&(z>.13)&(np.abs(x)<.12)&(n in (1,7,15,19,20)); k=sm(1.40,1.575,y)*.5; W[haar]=0; W[haar,ix('Spine2')]=1-k[haar]; W[haar,ix('Head')]=k[haar]
    if n in ROCK:
        d=np.minimum(np.hypot(x-.099,z-.01),np.hypot(x+.099,z-.01)); r=np.where(y>.6,.088+.02*(y-.6)/.4,.065); g=(y<1.07)&(y>.25)&(d>r+.022)&(np.abs(x)<.45); se=sm(-.16,.16,x); un=sm(1.06,.75,y); W[g]=0; W[g,ix('Hips')]=(1-.62*un)[g]; W[g,ix('RightUpLeg')]=(.62*un*se)[g]; W[g,ix('LeftUpLeg')]=(.62*un*(1-se))[g]
    if n==19:
        c=(z>.155)&(y<1.50)&(np.abs(x)<.32); t=sm(.95,1.45,y); W[c]=0; W[c,ix('Spine2')]=t[c]; W[c,ix('Hips')]=(1-t)[c]
    if n in (10,): c=(z>.15)&(y>1.0)&(y<1.56)&(np.abs(x)<.2); W[c]=0; W[c,ix('Spine2')]=1
    if n in (6,7): c=(z>.150)&(y>.9)&(y<1.68)&(np.abs(x)<.25)&~kopf; W[c]=0; W[c,ix('Spine2')]=1
    o=np.argsort(-W,axis=1)[:,:4]; w=np.take_along_axis(W,o,1); return o,w/(w.sum(1,keepdims=True)+1e-9)
def netz(n,ziel):
    d=np.load(f'{G}/{n}.npz')['d'].reshape(-1,3,8).astype(float); a=d.reshape(-1,8).copy(); a[:,:3]=np.round(a[:,:3]*4096)/4096; a[:,3:6]=np.round(a[:,3:6]*64)/64; a[:,6:]=np.round(a[:,6:]*4096)/4096; u,inv=np.unique(a,axis=0,return_inverse=True); t=inv.reshape(-1,3); v,nn,uv=u[:,:3],u[:,3:6],u[:,6:8].copy(); nn=nn/(np.linalg.norm(nn,axis=1,keepdims=True)+1e-9)
    e=d[:,1:,6:8]-d[:,:1,6:8]; hd=e[:,0,0]*e[:,1,1]-e[:,1,0]*e[:,0,1]<0; key=t*2+hd[:,None]; uk,ti=np.unique(key,return_inverse=True); t=ti.reshape(-1,3); v,nn,uv=v[uk//2],nn[uk//2],uv[uk//2]; tg=tang(v,uv,t,nn); uv[:,1]=1-uv[:,1]
    fig=n[0]=='s' and n[1].isdigit(); r=lambda q,k:(np.round(q*k)/k).astype('<f4').tobytes(); b=struct.pack('<iii',len(v),len(t)*3,1 if fig else 0)+r(v,4096)+r(nn,64)+r(tg,64)+r(uv,4096)+t[:,[0,2,1]].astype('<i4').tobytes()
    if fig: o,w=gewicht(v,int(n[1:3])); wq=np.round(w*256); wq[:,0]+=256-wq.sum(1); b+=o.astype('<i4').tobytes()+(wq/256).astype('<f4').tobytes()
    open(f'{M}/{ziel}.dat','wb').write(struct.pack('<i',len(b))+zlib.compress(b,9)); return len(v),len(t)
def eins(n):
    f={'quad':413,'qrad':414,'kopter':415}[n] if n in ('quad','qrad','kopter') else 412 if n=='flieger' else 401 if n=='smg' else 402 if n=='sniper' else {'s':100,'h':200,'g':300}[n[0]]+int(n[1:]); gr=1024 if n in ('flieger','quad','kopter') else 256 if n=='qrad' else {'s':1024,'h':256,'g':512}[n[0]] if n not in('smg','sniper') else 512
    d=np.load(f'{G}/{n}.npz')['d']; np.savetxt(f'/tmp/{n}.txt',d.reshape(-1,24),fmt='%.5f',header=str(len(d)),comments='')
    subprocess.run(['/tmp/sdf','backen',str(f),f'/tmp/{n}.txt',str(gr),f'/tmp/{n}'],check=True); os.remove(f'/tmp/{n}.txt')
    c,no,r=[np.asarray(Image.open(f'/tmp/{n}_{k}.ppm')).astype('f4') for k in 'cnr']; em=np.asarray(Image.open(f'/tmp/{n}_e.pgm')); r/=255; c=c*(1-(1-em[...,None]/255.)*(1-(.35+.65*r[...,:1]**.8)))
    Image.fromarray(c.clip(0,255).astype('u1')).save(f'{M}/{n}_c.jpg',quality=90); ng=gr//2 if gr>256 else gr; Image.fromarray(np.dstack([no[...,0],no[...,1],r[...,1]*255]).astype('u1')).resize((ng,ng),Image.BOX).save(f'{M}/{n}_n.jpg',quality=92,subsampling=0); Image.fromarray(np.dstack([r[...,2]*255,em,em*0]).astype('u1')).resize((256,256),Image.BOX).save(f'{M}/{n}_m.png')
    z=netz(n,n); 
    if n[0]=='s' and n[1].isdigit(): z+=netz(n+'f',n+'f')
    print(n,z,flush=True)
if __name__=='__main__':
    for n in (sys.argv[1:] or [f's{i:02d}' for i in range(1,21)]+[f'h{i:02d}' for i in range(1,21)]+[f'g{i:02d}' for i in range(1,21)]+['smg','sniper']): eins(n)
