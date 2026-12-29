# python3 webp2.py <quellordner> <zielordner> quelle=ziel …
from PIL import Image
import numpy as np,os,sys
q,z=sys.argv[1:3];os.makedirs(z,exist_ok=True)
for p in sys.argv[3:]:
    a,b=p.split('=');im=Image.open(f'{q}/{a}.png')
    if im.mode=='RGBA':
        A=np.asarray(im).astype(float).copy();h,w=A.shape[:2];y,x=np.mgrid[0:h,0:w];r=np.clip(np.minimum(np.minimum(x,w-1-x)/(w*.16),np.minimum(h-1-y,y)/(h*.12)),0,1);r=r*r*(3-2*r);al=A[...,3]/255;k=np.clip((al-.9)/.08,0,1);A[...,3]*=k+(1-k)*r;im=Image.fromarray(A.astype('uint8'),'RGBA')
    im.save(f'{z}/{b}.webp',quality=84,method=6,alpha_quality=85);print(b,im.size,os.path.getsize(f'{z}/{b}.webp')//1024,'KB')
