import cv2,numpy as np,sys
from zeig import z
def bogen(L,spalten,**k):
    B=[z(f,**k) for f in L]
    while len(B)%spalten: B.append(B[0]*0)
    return np.vstack([np.hstack(B[i:i+spalten]) for i in range(0,len(B),spalten)])
if sys.argv[1]=='h': cv2.imwrite('/tmp/h.jpg',bogen(range(201,221),10,yaw=70,w=180,h=420,c=(0,.10,0),s=1.12))
if sys.argv[1]=='g': cv2.imwrite('/tmp/g.jpg',bogen(range(301,321),5,yaw=205,w=360,h=260,c=(0,3.2,0),s=3.1,pi=.1))
if sys.argv[1]=='w': cv2.imwrite('/tmp/w.jpg',bogen([401,402,1,2],2,yaw=75,w=700,h=330,c=(0,.03,-.15),s=.62,pi=.15))
