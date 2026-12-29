from PIL import Image
import os
Z='/home/claude/buildspace/assets/flaechen-koerper/'
for n in ['wuerfel','saft','sandwich','dose','kerze','waffel','orange','flaechen','koerper']:
    p=f'/home/claude/render/{n if n in("flaechen","koerper") else "o_"+n}.png'
    im=Image.open(p)
    if im.mode=='RGBA':
        import numpy as np;a=np.asarray(im).astype(float).copy();h,b=a.shape[:2];y,x=np.mgrid[0:h,0:b];r=np.clip(np.minimum(np.minimum(x,b-1-x)/(b*.16),(h-1-y)/(h*.12)),0,1);r=r*r*(3-2*r);al=a[...,3]/255;k=np.clip((al-.9)/.08,0,1);a[...,3]*=k+(1-k)*r;im=Image.fromarray(a.astype('uint8'),'RGBA')
    im.save(Z+n+'.webp',quality=84 if im.mode=='RGB' else 82,method=6,alpha_quality=85);print(n,im.size,os.path.getsize(Z+n+'.webp')//1024,'KB')
