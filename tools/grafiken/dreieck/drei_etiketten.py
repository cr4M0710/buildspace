import sys,math;sys.argv=['x']
from PIL import Image,ImageDraw
exec(open('etiketten.py').read().split('# Saft vorn')[0])
T='#1B2F4A';P=1200;im=Image.new('RGB',(P,P),'#FFFFFF');d=ImageDraw.Draw(im);c=P/2
for i in range(60):
    a=math.radians(i*6);r0=.445 if i%5 else .41;d.line((c+math.sin(a)*P*r0,c-math.cos(a)*P*r0,c+math.sin(a)*P*.47,c-math.cos(a)*P*.47),fill=T,width=16 if i%5==0 else 7)
for h in range(1,13):
    a=math.radians(h*30);d.text((c+math.sin(a)*P*.335,c-math.cos(a)*P*.335),str(h),font=B(118),fill=T,anchor='mm')
im.save('drei_uhr.png')
