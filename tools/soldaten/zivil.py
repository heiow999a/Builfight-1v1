"""Skins aus fertigen Menschenmodellen (Microsoft Rocketbox, MIT) ohne Tarnmuster. Aufruf wie wandle.py; braucht fbx.py, rast.so, wandle.py daneben."""
import sys; from wandle import *; import wandle
Z=2048/1600 # Maße unten beziehen sich auf eine 1600er Ansicht
def feld(a,x0,y0,x1,y1): return a[int(y0*Z):int(y1*Z),int(x0*Z):int(x1*Z)]
def kopie(a,x0,y0,x1,y1,dy): # Stoff von weiter unten übernehmen, weich eingeblendet
    X0,Y0,X1,Y1,D=[int(round(q*Z)) for q in (x0,y0,x1,y1,dy)]; h,w=Y1-Y0,X1-X0; m=np.zeros((h+24,w),np.float32); m[12:-12]=1; m=cv2.GaussianBlur(m,(1,25),6)[...,None]; z=a[Y0-12:Y1+12,X0:X1].astype(np.float32); q=a[Y0-12+D:Y1+12+D,X0:X1].astype(np.float32); a[Y0-12:Y1+12,X0:X1]=(z*(1-m)+q*m).astype(np.uint8)
def weg(alle,ref,x0,y0,x1,y1,hell=True,pad=3): # Schrift entfernen, in Farbe, Relief und Glanz
    M=np.zeros(ref.shape[:2],np.uint8); r=feld(ref,x0,y0,x1,y1).astype(np.float32).mean(2); med=np.median(r); feld(M,x0,y0,x1,y1)[...]=(np.abs(r-med)>16) if hell else 1; M=cv2.dilate(M,np.ones((pad*2+1,)*2,np.uint8))
    for a in alle: a[...]=cv2.inpaint(a,M,5,cv2.INPAINT_TELEA)
def faerbe(t,maske,farbe,stark=1.0): # helle Stellen einfärben, Falten bleiben
    f=t.astype(np.float32); l=f.mean(2,keepdims=True)/212; m=np.clip((l-.30)/.16,0,1)*maske[...,None]*stark; t[...]=np.clip(f*(1-m)+np.float32(farbe[::-1])*l**1.1*m,0,255).astype(np.uint8)
def fussballer(t,no,sp):
    al=(t,no,sp)
    for a in al: kopie(a,577,944,1022,1094,150); kopie(a,716,884,776,950,210); kopie(a,826,884,884,950,210)
    ref=t.copy(); weg(al,ref,695,584,905,655); weg(al,ref,1298,290,1360,309); weg(al,ref,449,683,468,744,False,1)
    for q in ((466,1514,494,1534),(1103,1514,1133,1534),(390,1368,414,1388),(1186,1368,1212,1388)): weg(al,ref,*q,False,1)
    h,w=t.shape[:2]; f=t.astype(np.float32); rot=(f[...,2]>f[...,1]*2.6)&(f[...,2]>90); M=lambda *b:sum((lambda m:(feld(m,*q).__setitem__(Ellipsis,1),m)[1])(np.zeros((h,w),np.float32)) for q in b).clip(0,1)
    shirt=M((520,100,1078,1345)); shirt*=1-M((700,330,905,585)); shirt*=~rot
    l=f.mean(2)/212; kante=(M((0,300,458,345),(1140,300,1600,345),(370,480,1235,1000))*rot)[...,None]; t[...]=np.clip(f*(1-kante)+np.dstack([l*70,l*62,l*330])*kante,0,255)
    faerbe(t,shirt,(196,18,30)); st=M((0,495,418,910),(1187,495,1600,910))*~rot; haut=(f[...,2]-f[...,0]>26); st*=~haut
    weiss=st*np.clip((.34-l)/.10,0,1)*M((0,618,418,726),(1187,618,1600,726)); g=cv2.GaussianBlur(f.mean(2),(0,0),1); faerbe(t,st*(1-weiss),(196,18,30)); t[...]=np.clip(t*(1-weiss[...,None])+(205+np.clip(g-28,-20,40))[...,None]*weiss[...,None],0,255)
    faerbe(t,M((335,1380,625,1600),(975,1380,1265,1600),(362,1335,445,1440),(1160,1335,1240,1440))*~haut,(238,205,28))
WERK={'s04':('Sports_Male_02',fussballer)}
if __name__=='__main__':
    for ident in sys.argv[1:]:
        name,tu=WERK[ident]; F=figur(name); AW,AH=3072,2048; C=np.full((AH,AW,3),40,np.uint8); NO=np.full((AH,AW,3),(220,128,128),np.uint8); u=F['uv'].copy(); mt=F['mt']; LG={'body':(0,0,2048,2048),'head':(2048,0,1024,1024)}
        for i,m in enumerate(F['mats']):
            k=m.split('_',1)[1]; s=mt==i; print(m,s.sum()//3)
            if not s.any(): continue
            x,y,w,h=LG[k]; t,no,sp=[tex(name,m,q).copy() for q in ('color','normal','specular')]
            if k=='body': tu(t,no,sp); cv2.imwrite('/tmp/pvb/neu.jpg',cv2.resize(t,(1400,1400),interpolation=cv2.INTER_AREA))
            q=lambda a:cv2.resize(a,(w,h),interpolation=cv2.INTER_AREA) if a.shape[:2]!=(h,w) else a
            C[y:y+h,x:x+w]=q(t); no=q(no); ra=np.clip((.93 if k=='body' else .72)-q(sp).astype(np.float32).mean(2)/255*.55,.3,1); NO[y:y+h,x:x+w]=np.dstack([ra*255,no[...,1],no[...,2]]).astype(np.uint8)
            a=u[s]; a=np.where((a<-.001)|(a>1.001),a-np.floor(a),a); u[s]=np.stack([(x+.5+np.clip(a[:,0],0,1)*(w-1))/AW,(y+.5+(1-np.clip(a[:,1],0,1))*(h-1))/AH],1)
        RP=schreibe(F,C,NO,u,ident); json.dump([[round(float(x),5) for x in p] for p in RP],open(GD+f'teile/{ident}.json','w'))
