import struct,zlib,numpy as np
def lies(p):
    b=open(p,'rb').read(); ver=struct.unpack('<I',b[23:27])[0]; big=ver>=7500
    def prop(o):
        t=chr(b[o]); o+=1
        s={'Y':('<h',2),'C':('<b',1),'I':('<i',4),'F':('<f',4),'D':('<d',8),'L':('<q',8)}
        if t in s: f,n=s[t]; return struct.unpack(f,b[o:o+n])[0],o+n
        if t in 'fdlib':
            n,e,c=struct.unpack('<III',b[o:o+12]); o+=12; r=b[o:o+c]; r=zlib.decompress(r) if e else r
            return np.frombuffer(r,{'f':'<f4','d':'<f8','l':'<i8','i':'<i4','b':'i1'}[t]),o+c
        n=struct.unpack('<I',b[o:o+4])[0]; return b[o+4:o+4+n],o+4+n
    def node(o):
        if big: e,n,l=struct.unpack('<QQQ',b[o:o+24]); o+=24
        else: e,n,l=struct.unpack('<III',b[o:o+12]); o+=12
        k=b[o]; nm=b[o+1:o+1+k].decode(); o+=1+k
        if e==0: return None,o
        P=[]
        for _ in range(n): v,o=prop(o); P.append(v)
        C=[]
        while o<e:
            c,o=node(o)
            if c is None: break
            C.append(c)
        return (nm,P,C),e
    o=27; R=[]
    while o<len(b):
        n,o=node(o)
        if n is None: break
        R.append(n)
    return ver,R
def kind(n,k): return next((c for c in n[2] if c[0]==k),None)
def kinder(n,k): return [c for c in n[2] if c[0]==k]
