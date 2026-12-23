import struct,zlib,numpy as np
M='/home/claude/gd/teile/'
for n in ('s00','s21','s22','s23','s24'):
    d=open(M+n+'.dat','rb').read(); d=zlib.decompress(d[4:]); nv,ni,_=struct.unpack('<iii',d[:12]); o=12; A=[]
    for k,t in ((3,'<f4'),(3,'<f4'),(4,'<f4'),(2,'<f4')): A.append(np.frombuffer(d,t,nv*k,o).reshape(nv,k)); o+=nv*k*4
    ix=np.frombuffer(d,'<i4',ni,o).reshape(-1,3); o+=ni*4; b=np.frombuffer(d,'<i4',nv*4,o).reshape(nv,4); o+=nv*16; w=np.frombuffer(d,'<f4',nv*4,o).reshape(nv,4); v,no,tg,uv=A
    g=.034; z=np.round(v/g).astype(int); _,pc=np.unique(z,axis=0,return_inverse=True); pc=pc.reshape(-1); c=np.zeros((pc.max()+1,3)); cn=np.bincount(pc); 
    for k in range(3): c[:,k]=np.bincount(pc,v[:,k])/cn
    # je Zelle der Punkt, der dem Mittel am nächsten liegt
    dist=((v-c[pc])**2).sum(1); od=np.lexsort((dist,pc)); first=od[np.r_[True,pc[od][1:]!=pc[od][:-1]]]; nvp=v[first][pc]
    key=np.hstack([pc[:,None],np.round(uv/.02).astype(int),np.round(no).astype(int)]); _,rep,inv=np.unique(key,axis=0,return_index=True,return_inverse=True); inv=inv.reshape(-1)
    t=inv[ix]; p=pc[ix]; ok=(p[:,0]!=p[:,1])&(p[:,1]!=p[:,2])&(p[:,0]!=p[:,2]); t=t[ok]; _,q=np.unique(np.sort(pc[ix][ok],1),axis=0,return_index=True); t=t[q]; use,t2=np.unique(t,return_inverse=True); r=rep[use]; f=lambda a:a.astype('<f4').tobytes()
    o=struct.pack('<iii',len(r),t.size,1)+f(nvp[r])+f(no[r])+f(tg[r])+f(uv[r])+t2.reshape(-1).astype('<i4').tobytes()+b[r].astype('<i4').tobytes()+f(w[r]); open(M+n+'f.dat','wb').write(struct.pack('<i',len(o))+zlib.compress(o,9)); print(n,nv,ni//3,'->',len(r),len(t))
    if n=='s00': np.savez('/tmp/l.npz',v=nvp[r][t2.reshape(-1,3)[:,[0,2,1]].reshape(-1)],n=no[r][t2.reshape(-1,3)[:,[0,2,1]].reshape(-1)],u=uv[r][t2.reshape(-1,3)[:,[0,2,1]].reshape(-1)])
