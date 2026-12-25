#!/usr/bin/env python3
"""Überträgt Bewegungsdaten von Mesh2Motion (CC0) auf unser Laufskelett und schreibt modelle/bewegung.json.
Aufruf: python3 tools/bewegung/uebertragen.py <ordner mesh2motion-app>/static/assets/human/animations
Je Ablauf: Drehung je Knochen in N Schritten, dazu der Hüftversatz (auf unsere Beinlänge umgerechnet).
Schrittzyklen beginnen einheitlich beim Aufsetzen des linken Fußes, damit sie sich mischen lassen."""
import json,struct,sys,os,numpy as np
HIER=os.path.dirname(os.path.abspath(__file__)); SPIEL=os.path.join(HIER,'..','..')
def lade(p):
    b=open(p,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+n]); o=20+n; m=struct.unpack('<I',b[o:o+4])[0]; return j,b[o+8:o+8+m]
def acc(j,bi,i):
    a=j['accessors'][i];v=j['bufferViews'][a['bufferView']];k={'SCALAR':1,'VEC3':3,'VEC4':4}[a['type']];t={5126:'<f4',5122:'<i2',5123:'<u2'}[a['componentType']]
    x=np.frombuffer(bi,t,a['count']*k,v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(-1,k).astype(float)
    return np.maximum(x/{'<i2':32767,'<u2':65535}[t],-1) if a.get('normalized') else x
def mul(a,b):
    x1,y1,z1,w1=a;x2,y2,z2,w2=b;return np.array([w1*x2+x1*w2+y1*z2-z1*y2,w1*y2-x1*z2+y1*w2+z1*x2,w1*z2+x1*y2-y1*x2+z1*w2,w1*w2-x1*x2-y1*y2-z1*z2])
def inv(q): return np.array([-q[0],-q[1],-q[2],q[3]])
def norm(v): return v/np.linalg.norm(v)
def dreh(q,v): return mul(mul(q,np.array([*v,0.])),inv(q))[:3]
def zwischen(a,b):
    a,b=norm(a),norm(b);d=a@b
    if d<-.9999: return np.array([0,1.,0,0])
    return norm(np.array([*np.cross(a,b),1+d]))
def slerp(a,b,t):
    d=a@b
    if d<0:b=-b;d=-d
    if d>.9995:return norm(a+(b-a)*t)
    w=np.arccos(d);return (np.sin((1-t)*w)*a+np.sin(t*w)*b)/np.sin(w)
PAARE={'Hips':'pelvis','Spine':'spine_01','Spine1':'spine_02','Spine2':'spine_03','Neck':'neck_01','Head':'head',
 'LeftShoulder':'clavicle_l','LeftArm':'upperarm_l','LeftForeArm':'lowerarm_l','LeftHand':'hand_l','RightShoulder':'clavicle_r','RightArm':'upperarm_r','RightForeArm':'lowerarm_r','RightHand':'hand_r',
 'LeftUpLeg':'thigh_l','LeftLeg':'calf_l','LeftFoot':'foot_l','LeftToeBase':'ball_l','RightUpLeg':'thigh_r','RightLeg':'calf_r','RightFoot':'foot_r','RightToeBase':'ball_r'}
KIND={'Left%s'%k:'Left%s'%v for k,v in (('UpLeg','Leg'),('Leg','Foot'),('Foot','ToeBase'),('Arm','ForeArm'),('ForeArm','Hand'))}; KIND.update({k.replace('Left','Right'):v.replace('Left','Right') for k,v in list(KIND.items())})
class Quelle:
    def __init__(s,p):
        j,b=lade(p);s.N=j['nodes'];s.pa={c:i for i,n in enumerate(s.N) for c in n.get('children',[])};s.id={n['name']:i for i,n in enumerate(s.N)};s.tr={};s.d=0
        for c in j['animations'][0]['channels']:
            sa=j['animations'][0]['samplers'][c['sampler']];t=acc(j,b,sa['input'])[:,0];s.tr[(c['target']['node'],c['target']['path'])]=(t,acc(j,b,sa['output']));s.d=max(s.d,t[-1])
        s.ord=[];q=[i for i in range(len(s.N)) if i not in s.pa]
        while q: i=q.pop(0);s.ord.append(i);q+=s.N[i].get('children',[])
    def wert(s,i,w,t,std):
        k=s.tr.get((i,w)) if t is not None else None
        if k is None: return np.array(s.N[i].get(w,std),float)
        T,V=k;n=np.clip(np.searchsorted(T,t),1,len(T)-1) if len(T)>1 else 0
        if len(T)==1:return V[0]
        f=np.clip((t-T[n-1])/(T[n]-T[n-1]),0,1);return slerp(V[n-1],V[n],f) if w=='rotation' else V[n-1]*(1-f)+V[n]*f
    def fk(s,t):
        P={};R={}
        for i in s.ord:
            q=norm(s.wert(i,'rotation',t,[0,0,0,1]));p=s.wert(i,'translation',t,[0,0,0])
            if i in s.pa:a=s.pa[i];P[i]=P[a]+dreh(R[a],p);R[i]=mul(R[a],q)
            else:P[i]=p;R[i]=q
        return P,R
sk=json.load(open(os.path.join(SPIEL,'modelle/skelett.json')));B=sk['bones'];NAM=[b[0] for b in B];ZI={n:i for i,n in enumerate(NAM)}
GR=[];GP=[]
for b in B:
    q=norm(np.array(b[3]));p=np.array(b[2])
    if b[1]<0:GR.append(q);GP.append(p)
    else:GR.append(mul(GR[b[1]],q));GP.append(GP[b[1]]+dreh(GR[b[1]],p))
def hoehe(P,i): return P[i][1]
class Uebertrager:
    def __init__(s,ord):
        s.ord=ord;s.r=Quelle(os.path.join(ord,'rest-pose.glb'));P,R=s.r.fk(None);ID=s.r.id;f=P[ID['ball_l']]-P[ID['foot_l']];z=GP[ZI['LeftToeBase']]-GP[ZI['LeftFoot']]
        s.Y=np.array([0,1.,0,0]) if z[2]*f[2]<0 else np.array([0,0,0,1.])  # Blickrichtung angleichen
        s.P0,s.R0=P,R;s.sk=(GP[ZI['LeftUpLeg']][1]-GP[ZI['LeftFoot']][1])/(P[ID['thigh_l']][1]-P[ID['foot_l']][1]);s.C={}
        for z,q in PAARE.items():
            if z in KIND: a=dreh(s.Y,P[ID[PAARE[KIND[z]]]]-P[ID[q]]);b=GP[ZI[KIND[z]]]-GP[ZI[z]];s.C[z]=zwischen(b,a)  # unsere Ruhelage auf die der Quelle drehen
            else:s.C[z]=np.array([0,0,0,1.])
        for S in('Left','Right'):s.C[S+'Foot']=np.array([0,0,0,1.]);s.C[S+'ToeBase']=np.array([0,0,0,1.])
    def bild(s,q,t):
        P,R=q.fk(t);G=[None]*len(B);L=[];Yi=inv(s.Y)
        for i,b in enumerate(B):
            if b[0] in PAARE: n=q.id[PAARE[b[0]]];D=mul(mul(s.Y,mul(R[n],inv(s.R0[s.r.id[PAARE[b[0]]]]))),Yi);G[i]=norm(mul(mul(D,s.C[b[0]]),GR[i]))
            else:G[i]=mul(G[b[1]],norm(np.array(b[3])))
            L.append(norm(G[i] if b[1]<0 else mul(inv(G[b[1]]),G[i])))
        h=dreh(s.Y,P[q.id['pelvis']]-s.P0[s.r.id['pelvis']])*s.sk;return L,h
def ziel_fk(L,h):
    P=[];R=[]
    for i,b in enumerate(B):
        if b[1]<0:R.append(L[i]);P.append(np.array(b[2])+h)
        else:R.append(mul(R[b[1]],L[i]));P.append(P[b[1]]+dreh(R[b[1]],b[2]))
    return P,R
if __name__=='__main__':
    U=Uebertrager(sys.argv[1]);print('Maßstab',round(U.sk,3),'Dreh',U.Y,'Ruhe Fuß L',GP[ZI['LeftFoot']].round(3),'Zeh',GP[ZI['LeftToeBase']].round(3))
    for c in ('rifle-walk','rifle-run','jog','sprint','strafe-left','strafe-right','walk-backwards','crouch-walk','walk','run-stealth'):
        q=Quelle(os.path.join(sys.argv[1],c+'.glb'));n=48;F=[]
        for k in range(n):
            P,R=ziel_fk(*U.bild(q,q.d*k/n));F.append([*P[ZI['LeftFoot']],*P[ZI['RightFoot']],P[ZI['LeftToeBase']][1],P[ZI['RightToeBase']][1],P[0][1]])
        F=np.array(F);v=np.diff(np.vstack([F,F[:1]]),axis=0)*n/q.d;st=F[:,6]<F[:,6].min()+.03;s2=F[:,7]<F[:,7].min()+.03
        print('%-15s d %.2f Zeh min %.3f %.3f Hüfte %.3f..%.3f  Tempo L (x %.2f z %.2f) R (x %.2f z %.2f) Anteil %.2f Aufsätze %d Schrittweite z %.2f x %.2f'%(c,q.d,F[:,6].min(),F[:,7].min(),F[:,8].min(),F[:,8].max(),np.median(v[st,0]),np.median(v[st,2]),np.median(v[s2,3]),np.median(v[s2,5]),st.mean(),(np.diff(np.append(st,st[0]).astype(int))==1).sum(),np.ptp(F[:,2]),np.ptp(F[:,0])))
    # --- Schreiben ---
    def aufnehmen(c,n,a=0.,b=1.,zyklus=True):
        q=Quelle(os.path.join(sys.argv[1],c+'.glb'));ver=0.
        if zyklus: # Anfang: linker Fuß setzt auf
            m=96;y=[]
            for k in range(m):
                P,_=ziel_fk(*U.bild(q,q.d*k/m));y.append((P[ZI['LeftToeBase']][1],P[ZI['LeftFoot']][2]))
            y=np.array(y);lo=y[:,0]<y[:,0].min()+.035;k0=[k for k in range(m) if lo[k] and not lo[k-1]];k0=min(k0,key=lambda k:y[k,1]);ver=k0/m  # am weitesten vorn (-z)
        T={x:[] for x in PAARE};H=[]
        for k in range(n):
            f=(a+(b-a)*k/(n-1)) if n>1 else a
            t=((f+ver)%1.0)*q.d if zyklus else f*q.d
            L,h=U.bild(q,t);H+=[round(float(x),4) for x in h]
            for x in PAARE:
                r=L[ZI[x]]
                if T[x] and np.dot(T[x][-4:],r)<0:r=-r
                T[x]+=[round(float(v),4) for v in r]
        return dict(d=round(float(q.d*(b-a)),3) or 1.0,t=T,h=H)
    cl=sk['clips'];cl['Walk']=aufnehmen('rifle-walk',25)|{'l':1.31};cl['Run']=aufnehmen('rifle-run',25)|{'l':2.12};cl['Sprint']=aufnehmen('sprint',25)|{'l':5.25}
    cl['Satz']=aufnehmen('jump-running',9,0,.5,False);cl['Hopp']=aufnehmen('jump-start',13,.10,.80,False);cl['Rutsch']=aufnehmen('slide',1,0,1,False)
    json.dump(sk,open(os.path.join(SPIEL,'modelle/skelett.json'),'w'),separators=(',',':'));print('geschrieben',{k:len(v['h'])//3 if 'h' in v else 0 for k,v in cl.items()})
