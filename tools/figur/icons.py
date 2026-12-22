import subprocess,cv2,numpy as np
from PIL import Image
def zeig(f,yaw,w,h,c,s,pi,ziel,gr):
    o=f'/tmp/i{f}.ppm'; subprocess.run(['/tmp/sdf','ansicht',str(f),o,str(yaw),str(w*2),str(h*2),*map(str,c),str(s),str(pi)],check=True)
    a=np.asarray(Image.open(o)); m=np.asarray(Image.open(o+'.a')); im=Image.fromarray(np.dstack([a,m])); bb=im.getbbox() if ziel=='x' else None
    im=im.resize(gr,Image.LANCZOS); im.save(f'../../bilder/{ziel}.png'); return np.asarray(im)
B=[]
for f,n,z,s in ((1,'w_gewehr',-.13,.42),(2,'w_flinte',-.13,.52),(401,'w_smg',-.02,.33),(402,'w_praezision',-.24,.62)):
    a=zeig(f,82,360,150,(0,.03,z),s,6,n,(360,150)); B.append(a)
a=zeig(411,193,256,256,(0,0,0),1.13,5,'royal',(256,256)); 
for i in range(1,21): zeig(200+i,60,200,260,(0,.10,0),1.12,6,f'h{i:02d}',(200,260))
for i in range(1,21): zeig(300+i,212,320,260,(0,3.2,0),2.9,14,f'g{i:02d}',(320,260))
zeig(3,60,200,260,(0,.04,0),.95,6,'h00',(200,260))
bg=np.full((4*150+0,360,3),60,'u1')
for i,a in enumerate(B): al=a[...,3:]/255; bg[i*150:(i+1)*150]=(bg[i*150:(i+1)*150]*(1-al)+a[...,:3]*al)
a=np.asarray(Image.open('../../bilder/royal.png')); al=a[...,3:]/255.; r=(60*(1-al)+a[...,:3]*al).astype('u1'); r=np.vstack([r,np.full((344,256,3),60,'u1')])
cv2.imwrite('/tmp/x.jpg',np.hstack([bg,r])[...,::-1])
