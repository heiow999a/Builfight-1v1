#include <math.h>
#include <stdlib.h>
void rast(int nt,const float*p,const float*uv,const float*n,const unsigned char*tx,int tw,int th,int W,int H,unsigned char*o){float*z=malloc(4*W*H);for(int i=0;i<W*H;i++)z[i]=1e9;
for(int t=0;t<nt;t++){const float*a=p+t*9,*b=a+3,*c=a+6;float ar=(b[0]-a[0])*(c[1]-a[1])-(c[0]-a[0])*(b[1]-a[1]);if(fabsf(ar)<1e-9)continue;
int x0=fmaxf(0,floorf(fminf(a[0],fminf(b[0],c[0])))),x1=fminf(W-1,ceilf(fmaxf(a[0],fmaxf(b[0],c[0])))),y0=fmaxf(0,floorf(fminf(a[1],fminf(b[1],c[1])))),y1=fminf(H-1,ceilf(fmaxf(a[1],fmaxf(b[1],c[1]))));
for(int y=y0;y<=y1;y++)for(int x=x0;x<=x1;x++){float px=x+.5f,py=y+.5f;float w1=((px-a[0])*(c[1]-a[1])-(c[0]-a[0])*(py-a[1]))/ar,w2=((b[0]-a[0])*(py-a[1])-(px-a[0])*(b[1]-a[1]))/ar,w0=1-w1-w2;if(w0<0||w1<0||w2<0)continue;
float d=w0*a[2]+w1*b[2]+w2*c[2];if(d>=z[y*W+x])continue;z[y*W+x]=d;const float*u=uv+t*6,*m=n+t*9;float U=w0*u[0]+w1*u[2]+w2*u[4],V=w0*u[1]+w1*u[3]+w2*u[5];float nx=w0*m[0]+w1*m[3]+w2*m[6],ny=w0*m[1]+w1*m[4]+w2*m[7],nz=w0*m[2]+w1*m[5]+w2*m[8];
float l=fmaxf(0,-.4f*nx+.6f*ny-.6f*nz)*.8f+.35f+.1f*ny;int tx_=((int)(U*tw)%tw+tw)%tw,ty=((int)(V*th)%th+th)%th;const unsigned char*q=tx+(ty*tw+tx_)*3;for(int k=0;k<3;k++)o[(y*W+x)*3+k]=fminf(255,q[k]*l*1.3f);}}free(z);}
