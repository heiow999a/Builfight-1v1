import sys,json,struct,zlib,cv2,ctypes,glob,os; sys.path.insert(0,'/tmp/fbx'); from fbx import *
RB='/tmp/rb/Assets/Avatars/Professions/'; GD='/home/claude/gd/'
SKEL=json.load(open(GD+'modelle/skelett.json')); BN=[b[0] for b in SKEL['bones']]; PA=[int(b[1]) for b in SKEL['bones']]
def qm(q):
    x,y,z,w=np.array(q)/np.linalg.norm(q); return np.array([[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],[2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],[2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]])
GQ=[]; 
for i,b in enumerate(SKEL['bones']): R=qm(b[3]); GQ.append(R if PA[i]<0 else GQ[PA[i]]@R)
nm=lambda b:b.split(b'\0')[0].decode()
def norm(v): return v/np.linalg.norm(v)
def zu(a,b): # kleinste Drehung a->b
    a,b=norm(a),norm(b); c=np.cross(a,b); d=a@b; K=np.array([[0,-c[2],c[1]],[c[2],0,-c[0]],[-c[1],c[0],0]]); return np.eye(3)+K+K@K/(1+d)
def achse(k,w): k=norm(k); K=np.array([[0,-k[2],k[1]],[k[2],0,-k[0]],[-k[1],k[0],0]]); return np.eye(3)+np.sin(w)*K+(1-np.cos(w))*K@K
def lade(name):
    v,R=lies(RB+f'{name}/Export/{name}.fbx'); r=('',[],R); O=kind(r,'Objects'); ids={o[1][0]:nm(o[1][1]) for o in O[2]}; con=[c[1] for c in kind(r,'Connections')[2]]
    g=next(o for o in O[2] if o[0]=='Geometry'); V=kind(g,'Vertices')[1][0].reshape(-1,3)/100; P=kind(g,'PolygonVertexIndex')[1][0].copy(); assert (P.reshape(-1,3)[:,2]<0).all(); P[P<0]=~P[P<0]
    welt=lambda q:np.stack([-q[:,0],q[:,2],q[:,1]],1) # FBX-Welt (x,z,-y), dann halb um die Hochachse: Blick nach -Z
    N=kind(kind(g,'LayerElementNormal'),'Normals')[1][0].reshape(-1,3); e=kind(g,'LayerElementUV'); uv=kind(e,'UV')[1][0].reshape(-1,2)[kind(e,'UVIndex')[1][0]]; mt=kind(kind(g,'LayerElementMaterial'),'Materials')[1][0]
    mats=[]; mid=[o[1][0] for o in O[2] if o[0]=='Model' and ids[o[1][0]].startswith('s')][-1]
    for c in con:
        if c[2]==mid and any(o[0]=='Material' and o[1][0]==c[1] for o in O[2]): mats.append(ids[c[1]])
    J={}; W={}
    for o in O[2]:
        if o[0]=='Deformer' and o[1][2]==b'Cluster':
            b=[ids[c[1]] for c in con if c[2]==o[1][0]][0]; T=kind(o,'TransformLink')[1][0].reshape(4,4)[3,:3]/100; J[b]=np.array([-T[0],T[1],-T[2]]); ix=kind(o,'Indexes')
            if ix: W[b]=(ix[1][0],kind(o,'Weights')[1][0])
    return welt(V),welt(N),P,uv,mt,mats,J,W
def ziel(b):
    b=b[6:]; m={'Pelvis':'Hips','Spine':'Spine','Spine1':'Spine1','Spine2':'Spine2','Neck':'Neck'}
    if b in m: return m[b]
    if b[:2] in('L ','R '):
        s='Left' if b[0]=='L' else 'Right'; k=b[2:]; m={'Clavicle':'Shoulder','UpperArm':'Arm','Forearm':'ForeArm','Thigh':'UpLeg','Calf':'Leg','Foot':'Foot','Toe0':'ToeBase'}
        return s+(m[k] if k in m else 'Hand')
    return 'Head'
def figur(name):
    V,N,P,uv,mt,mats,J,W=lade(name); nv=len(V); T={b:(np.eye(3),J[b],J[b]) for b in J} # Drehung, Drehpunkt alt, neu
    for s,sx in (('L',-1),('R',1)):
        g=lambda k:J[f'Bip01 {s} {k}']; X=np.array([sx,0,0.]); sh=g('UpperArm'); el=g('Forearm'); hd=g('Hand'); la=np.linalg.norm(el-sh); lu=np.linalg.norm(hd-el); nsh=sh+np.array([0,.01,0]); nel=nsh+X*la; nhd=nel+X*lu
        fr=norm(np.mean([g(f'Finger{i}1') for i in (1,2,3,4)],0)-hd); qu=norm(g('Finger1')-g('Finger4')); rk=np.cross(qu,fr)*(-sx); rk=norm(rk-fr*(rk@fr)); 
        A=np.stack([fr,rk,np.cross(fr,rk)],1); Z=np.stack([X,[0,1,0],np.cross(X,[0,1,0])],1); Rh=Z@A.T; Ra=zu(el-sh,X); Rf=zu(hd-el,X)
        # Unterarm halb mitdrehen
        D=Rh@Rf.T; w=np.arctan2(D[2,1]-D[1,2],D[1,1]+D[2,2]); Rf=achse([1,0,0],w*.5)@Rf; print(name,s,'Verdrehung Hand %.0f'%np.degrees(w), 'Handrücken',np.round(rk,2))
        T[f'Bip01 {s} UpperArm']=(Ra,sh,nsh); T[f'Bip01 {s} Forearm']=(Rf,el,nel); T[f'Bip01 {s} Hand']=(Rh,hd,nhd); kn=Rh@qu
        for f in range(5):
            Rv,po,pn=Rh,hd,nhd
            for k,gr in zip(('','1','2'),(([48,66,42]) if f else [18,24,30])):
                b=f'Bip01 {s} Finger{f}{k}'; 
                if b not in J: b=f'Bip01 {s} Finger{f}'+(k and '0'+k if f==0 else k)
                jo=J[b]; jn=pn+Rv@(jo-po); ax=np.array([0,0,1.])*(-sx) if f else norm(np.array([-.55*1,0,0])*sx+np.array([0,0,-.3*sx])+np.array([0,.0,0])); 
                Rv=achse(ax,np.radians(gr))@Rv; T[b]=(Rv,jo,jn); po,pn=jo,jn
    nV=np.zeros_like(V); sw=np.zeros(nv); RR=np.zeros((nv,3,3)); WT=np.zeros((nv,len(BN)))
    for b,(ix,w) in W.items():
        R,po,pn=T[b]; nV[ix]+=((V[ix]-po)@R.T+pn)*w[:,None]; RR[ix]+=R*w[:,None,None]; sw[ix]+=w; WT[ix,BN.index(ziel(b))]+=w
    print('Gewichte',sw.min(),sw.max()); nV/=sw[:,None]; WT/=sw[:,None]; hoch=nV[:,1].min(); nV[:,1]-=hoch
    n=np.einsum('nij,nj->ni',RR[P],N); n/=np.linalg.norm(n,axis=1,keepdims=True)+1e-9
    neu=lambda b:T[b][2]-np.array([0,hoch,0]); S={'Hips':neu('Bip01 Pelvis')+[0,.075,0],'Spine':neu('Bip01 Spine')+[0,.03,0],'Spine1':neu('Bip01 Spine1'),'Spine2':neu('Bip01 Spine2'),'Neck':neu('Bip01 Neck'),'Head':neu('Bip01 Head'),'HeadTop_End':neu('Bip01 Head')+[0,.25,0]}
    for s,l in (('L','Left'),('R','Right')):
        for k,z in (('Clavicle','Shoulder'),('UpperArm','Arm'),('Forearm','ForeArm'),('Hand','Hand'),('Thigh','UpLeg'),('Calf','Leg'),('Foot','Foot'),('Toe0','ToeBase')): S[l+z]=neu(f'Bip01 {s} {k}')
        S[l+'UpLeg']=S[l+'UpLeg']+[0,.03,0]; S[l+'Foot'][1]=.1525; S[l+'ToeBase'][1]=.035; S[l+'Toe_End']=S[l+'ToeBase']+[(-.012 if s=='L' else .012),0,-.08]
    S={k:np.array(v,float) for k,v in S.items()}; S['Spine'][1]=max(S['Spine'][1],S['Hips'][1]+.03)
    RP=[]
    for i,b in enumerate(BN): RP.append(S[b] if PA[i]<0 else GQ[PA[i]].T@(S[b]-S[BN[PA[i]]]))
    return dict(v=nV[P],n=n,uv=uv,mt=np.repeat(mt,3),mats=mats,w=WT[P],RP=np.array(RP),J=S)
def tex(name,m,k):
    f=glob.glob(RB+f'{name}/Textures/{m}_{k}*.tga'); from PIL import Image; return np.ascontiguousarray(np.asarray(Image.open(f[0]).convert('RGB'))[...,::-1])
def rausch(h,w,z,seed):
    r=np.random.default_rng(seed); return cv2.resize(r.random((max(2,h//z),max(2,w//z)),dtype=np.float32),(w,h),interpolation=cv2.INTER_CUBIC)
PAL={'multi':[(.105,.085,.055),(.30,.27,.165),(.47,.425,.27),(.64,.575,.41)],'wueste':[(.17,.13,.085),(.42,.335,.22),(.60,.50,.34),(.76,.66,.48)],'wald':[(.05,.055,.035),(.13,.155,.075),(.24,.255,.13),(.37,.35,.21)],'nacht':[(.02,.022,.026),(.055,.06,.07),(.10,.108,.12),(.17,.18,.195)],'schnee':[(.24,.25,.265),(.55,.575,.60),(.76,.78,.80),(.90,.91,.92)]}
FL={'multi':[(.23,.155,.09),(.225,.235,.135)],'wueste':[(.40,.27,.16),(.50,.43,.28)],'wald':[(.135,.09,.05),(.10,.125,.065)],'nacht':[(.05,.055,.07),(.035,.035,.04)],'schnee':[(.42,.45,.48),(.62,.64,.66)]}
def tarnung(i,pal,seed,aus=None): # Tarnfarbe umlegen, Falten und Nähte der Vorlage bleiben
    f=i.astype(np.float32)[...,::-1]/255; h,w=f.shape[:2]; l=f@np.float32([.3,.59,.11]); mx,mn=f.max(2),f.min(2); sat=(mx-mn)/(mx+1e-3); warm=f[...,0]-f[...,2]; mask=np.clip((.30-sat)/.06,0,1)*np.clip((.11-warm)/.04,0,1); fremd=((f[...,2]>f[...,0]*1.28)&(sat>.22))|((f[...,0]>f[...,1]*1.75)&(f[...,0]>f[...,2]*1.5)&(sat>.5)); fremd=cv2.dilate(fremd.astype(np.uint8),np.ones((5,5),np.uint8)).astype(np.float32); mask=np.maximum(mask,fremd); l=np.where(fremd>0,np.clip(cv2.GaussianBlur(l,(0,0),6)*.4+.24,.2,.6),l); mask=mask if aus is None else mask*(1-aus); mask=cv2.GaussianBlur(mask,(0,0),1.2)
    weich=cv2.GaussianBlur(l,(0,0),w/80); fein=l/(weich+1e-3); t=np.clip((l-.10)/.55,0,1)
    p=np.float32(PAL[pal]); x=t*3; k=np.clip(x.astype(int),0,2); fr=(x-k)[...,None]; c=p[k]*(1-fr)+p[k+1]*fr
    a=rausch(h,w,w//22,seed)*.6+rausch(h,w,w//46,seed+1)*.4; b=rausch(h,w,w//18,seed+2)*.6+rausch(h,w,w//40,seed+3)*.4
    for q,co in ((a,FL[pal][0]),(b,FL[pal][1])): m=np.clip((q-.60)/.03,0,1)[...,None]*.62; c=c*(1-m)+np.float32(co)*np.clip(.55+.8*t,0,1.4)[...,None]*m
    c*=np.clip(fein,.55,1.4)[...,None]**.35; o=f*(1-mask[...,None])+c*mask[...,None]; return (np.clip(o,0,1)[...,::-1]*255).astype(np.uint8)
LAGE={'body':(0,0,2048,2048),'head':(2048,0,1024,1024),'helmet':(3072,0,1024,1024),'equipment':(2048,1024,2048,1024),'rest':(0,2048,512,512)}
STIEFEL={'multi':(.40,.30,.20),'wald':(.10,.085,.07),'nacht':(.055,.055,.06),'schnee':(.33,.33,.34),'wueste':(.52,.42,.30)}
def bau(name,ident,pal,seed=1,rucksack=0):
    F=figur(name); AW,AH=4096,3072; C=np.full((AH,AW,3),(40,45,48),np.uint8); NO=np.full((AH,AW,3),(200,128,128),np.uint8); NO[...]=(220,128,128); u=F['uv'].copy(); mt=F['mt']
    for i,m in enumerate(F['mats']):
        k=m.split('_',1)[1]; x,y,w,h=LAGE.get(k,LAGE['rest']); s=mt==i
        if not s.any(): continue
        t=tex(name,m,'color'); no=tex(name,m,'normal'); sp=tex(name,m,'specular'); 
        aus=None
        if k=='body': # Stiefel und nackte Haut behalten ihre Farbe
            fuss=F['w'][:,[BN.index(q) for q in('LeftFoot','RightFoot','LeftToeBase','RightToeBase')]].sum(1).reshape(-1,3).min(1)>.6; fuss=fuss|(F['v'][:len(mt),1].reshape(-1,3).max(1)<.245); aus=np.zeros(t.shape[:2],np.uint8); uu=F['uv'].reshape(-1,3,2)[fuss&(mt.reshape(-1,3)[:,0]==i)]; uu=uu-np.floor(uu.min(1,keepdims=True)); pt=np.round(np.stack([uu[...,0]*t.shape[1],(1-uu[...,1])*t.shape[0]],2)).astype(np.int32)
            for q in pt: cv2.fillConvexPoly(aus,q,1)
            aus=cv2.dilate(aus,np.ones((5,5),np.uint8)).astype(np.float32); st=STIEFEL.get(pal); 
            if st: g=t.astype(np.float32).mean(2,keepdims=True)/150; t=np.clip(t*(1-aus[...,None])+np.float32(st[::-1])*255*g*aus[...,None],0,255).astype(np.uint8)
        t=tarnung(t,pal,seed+i*7,aus) if k in('body','helmet','equipment') else t; q=lambda a:cv2.resize(a,(w,h),interpolation=cv2.INTER_AREA) if a.shape[:2]!=(h,w) else a
        C[y:y+h,x:x+w]=q(t); sp=q(sp).astype(np.float32).mean(2)/255; no=q(no); ra=np.clip((.93 if k in('body','equipment','helmet') else .72)-sp*.55,.3,1); NO[y:y+h,x:x+w]=np.dstack([ra*255,no[...,1],no[...,2]]).astype(np.uint8)
        a=u[s]; a=np.where((a<-.001)|(a>1.001),a-np.floor(a),a); u[s]=np.stack([(x+.5+np.clip(a[:,0],0,1)*(w-1))/AW,(y+.5+(1-np.clip(a[:,1],0,1))*(h-1))/AH],1)
    if rucksack: # Rucksack der alten Figur übernehmen, neu eingefärbt
        b=open(GD+'modelle/soldat.bin','rb').read(); nv,ni,hs=struct.unpack('<iii',b[:12]); o=12; g=lambda n,k,t='<f4':np.frombuffer(b,t,n*k,o).reshape(-1,k).copy()
        v=g(nv,3); o+=nv*12; n=g(nv,3); o+=nv*28; uv=g(nv,2); o+=nv*8; ix=np.frombuffer(b,'<i4',ni,o).reshape(-1,3)[:,[0,2,1]]
        # zusammenhängende Teile suchen, die ganz hinter dem Rücken liegen
        keep=(v[:,2]>.150)&(v[:,1]>.93)&(v[:,1]<1.76)&(np.abs(v[:,0])<.30)
        t=ix[keep[ix].all(1)]; print('Rucksack',len(t),v[t].reshape(-1,3).min(0),v[t].reshape(-1,3).max(0))
        P=t.reshape(-1); p=v[P].astype(float); p[:,2]+=rucksack; W=np.zeros((len(P),len(BN))); W[:,BN.index('Spine2')]=1
        F['v']=np.vstack([F['v'],p]); F['n']=np.vstack([F['n'],n[P]]); F['w']=np.vstack([F['w'],W]); X,Y,B,H=1024,2048,2048,1024
        c=cv2.imread(GD+'modelle/soldat_c.png'); no=cv2.imread(GD+'modelle/soldat_n.png'); hsv=c.astype(np.float32).mean(2,keepdims=True); 
        l=np.clip(hsv/255/.30,0,2.2); z=np.float32(PAL[pal][2])[::-1]*255*.62; c=np.clip(c*np.float32(z/ (np.float32(PAL['multi'][2])[::-1]*255*.62)) if pal!='multi' else c*1.0,0,255).astype(np.uint8)
        C[Y:Y+H,X:X+B]=cv2.resize(c,(B,H),interpolation=cv2.INTER_AREA); NO[Y:Y+H,X:X+B]=cv2.resize(no,(B,H)); 
        uq=uv[P]; u=np.vstack([u,np.stack([(X+.5+uq[:,0]*(B-1))/AW,(Y+.5+uq[:,1]*(H-1))/AH],1)])
    return F,C,NO,u
def schreibe(F,C,NO,u,ident):
    v,n,w=F['v'],F['n'],F['w']; key=np.round(np.hstack([v*4096,n*64,u*8192])).astype(np.int64); _,ix,inv=np.unique(key,axis=0,return_index=True,return_inverse=True); inv=inv.reshape(-1); t=inv.reshape(-1,3); v,n,uu,w=v[ix],n[ix],u[ix],w[ix]
    e1=v[t[:,1]]-v[t[:,0]]; e2=v[t[:,2]]-v[t[:,0]]; d1=uu[t[:,1]]-uu[t[:,0]]; d2=uu[t[:,2]]-uu[t[:,0]]; det=d1[:,0]*d2[:,1]-d2[:,0]*d1[:,1]; det=np.where(np.abs(det)<1e-12,1e-12,det); tv=(e1*d2[:,1:2]-e2*d1[:,1:2])/det[:,None]; bv=(e2*d1[:,0:1]-e1*d2[:,0:1])/det[:,None]
    tv/=np.linalg.norm(tv,axis=1,keepdims=True)+1e-9; bv/=np.linalg.norm(bv,axis=1,keepdims=True)+1e-9; TA=np.zeros_like(v); BA=np.zeros_like(v)
    for k in range(3): np.add.at(TA,t[:,k],tv); np.add.at(BA,t[:,k],-bv)
    TA-=n*(TA*n).sum(1,keepdims=True); l=np.linalg.norm(TA,axis=1,keepdims=True); TA=np.where(l>1e-6,TA/np.maximum(l,1e-6),np.array([1.,0,0])); hd=np.where((np.cross(n,TA)*BA).sum(1)<0,-1.,1.); tg=np.hstack([TA,hd[:,None]])
    o=np.argsort(-w,axis=1)[:,:4]; ww=np.take_along_axis(w,o,1); ww/=ww.sum(1,keepdims=True); f=lambda a:a.astype('<f4').tobytes()
    b=struct.pack('<iii',len(v),len(t)*3,1)+f(v)+f(n)+f(tg)+f(uu)+t[:,[0,2,1]].astype('<i4').tobytes()+o.astype('<i4').tobytes()+f(ww)
    M=GD+'teile/'; open(M+ident+'.dat','wb').write(struct.pack('<i',len(b))+zlib.compress(b,9)); cv2.imwrite(M+ident+'_c.jpg',C,[1,93]); cv2.imwrite(M+ident+'_n.jpg',cv2.resize(NO,None,fx=.5,fy=.5,interpolation=cv2.INTER_AREA),[1,93]); cv2.imwrite(M+ident+'_m.png',np.zeros((8,8,3),np.uint8))
    print(ident,len(v),len(t)); return F['RP']
L=ctypes.CDLL('/tmp/fbx/rast.so')
def zeig(v,n,u,C,yaw,W=420,H=760,c=(0,.95,0),s=1.05):
    a=np.radians(yaw); R=np.array([[np.cos(a),0,np.sin(a)],[0,1,0],[-np.sin(a),0,np.cos(a)]]); p=(v-np.array(c))@R.T; m=n@R.T; k=H/2/s; q=np.stack([W/2-p[:,0]*k,H/2-p[:,1]*k,p[:,2]],1).astype(np.float32); o=np.full((H,W,3),70,np.uint8); C=np.ascontiguousarray(C)
    pt=lambda x:x.ctypes.data_as(ctypes.c_void_p); q=np.ascontiguousarray(q); uu=np.ascontiguousarray(u.astype(np.float32)); mm=np.ascontiguousarray(m.astype(np.float32)); L.rast(len(v)//3,pt(q),pt(uu),pt(mm),pt(C),C.shape[1],C.shape[0],W,H,pt(o)); return o
if __name__=='__main__':
    B=[]
    for nme,ident,pal,ru in (('Military_Male_04','s00','multi',-.045),('Military_Male_03','s21','wueste',0),('Military_Male_01','s22','wald',-.045),('Military_Female_01','s23','nacht',0),('Military_Female_02','s24','schnee',0)):
        F,C,NO,u=bau(nme,ident,pal,3,ru); RP=schreibe(F,C,NO,u,ident); json.dump([[round(float(x),5) for x in p] for p in RP],open(GD+f'teile/{ident}.json','w'))
        B+=[zeig(F['v'],F['n'],u,C,y,W=430,H=640,s=1.0) for y in (15,150)]
    cv2.imwrite('/tmp/f1.jpg',np.vstack([np.hstack(B[:5]),np.hstack(B[5:])]))
