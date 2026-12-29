from PIL import Image,ImageDraw
import sys;sys.argv=['x']
exec(open('etiketten.py').read().split('# Saft vorn')[0])
# Messbecher-Skala (durchsichtig): Umfangsstück, Höhe 1 Liter = 1000 px + Rand
def skala(name,marken,W=900,H=1200,farbe=(200,40,40,255)):
    im=Image.new('RGBA',(W,H),(0,0,0,0));d=ImageDraw.Draw(im)
    for v,t in marken:
        y=H-60-v*(H-160);d.line((60,y,60+(330 if t else 190),y),fill=farbe,width=16 if t else 9)
        if t:
            if '/' in t:
                a,b=t.split('/');d.text((480,y-62),a,font=B(104),fill=farbe,anchor='mm');d.line((436,y,524,y),fill=farbe,width=12);d.text((480,y+64),b,font=B(104),fill=farbe,anchor='mm')
            else:d.text((480,y),t,font=B(130),fill=farbe,anchor='mm')
    im.save(name)
skala('skala.png',[(1,'1 l'),(.75,'3/4'),(.5,'1/2'),(.25,'1/4'),(.125,''),(.375,''),(.625,''),(.875,'')])
s=220;W,H=11*s,2.2*s;im=Image.new('RGB',(W,int(H)),'#F6D79A');d=ImageDraw.Draw(im)
for i in range(11):
    x=.5*s+i*s;d.line((x,0,x,.95*s),fill='#3A2A10',width=11);d.text((x,1.42*s),str(i),font=I(118),fill='#3A2A10',anchor='mm')
im.save('lineal10.png')
