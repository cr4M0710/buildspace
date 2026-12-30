import sys,math;sys.argv=['x']
from PIL import Image,ImageDraw
exec(open('etiketten.py').read().split('# Saft vorn')[0])
T='#1B2F4A'
# Geodreieck 16 x 8, durchsichtig
P=150;W,H=16*P,8*P;im=Image.new('RGBA',(W,H),(190,222,250,0));d=ImageDraw.Draw(im)
d.polygon([(0,H),(W,H),(W/2,0)],fill=(176,214,248,92))
X=lambda x:W/2+x*P;Y=lambda y:H-y*P
for i in range(1,8):
    y=i*.5;h=7.15-y
    if h>1.2:d.line((X(-h+.55),Y(y),X(h-.55),Y(y)),fill=(31,95,168,120),width=4)
d.line((X(0),Y(.0),X(0),Y(7.3)),fill=(31,95,168,235),width=8)
for i in range(-70,71):
    x=i/10;L=.52 if i%10==0 else .4 if i%5==0 else .26
    d.line((X(x),Y(0),X(x),Y(L)),fill=T,width=7 if i%10==0 else 5)
    if i%10==0 and i:d.text((X(x),Y(.78)),str(abs(i//10)),font=B(62),fill=T,anchor='mm')
d.text((X(-.22),Y(.78)),'0',font=B(62),fill=T,anchor='mm')
for g in range(5,176):
    a=math.radians(g);r=4.6;L=.42 if g%10==0 else .3 if g%5==0 else .18;p=lambda q:(X(q*math.cos(a)),Y(q*math.sin(a)))
    if g%5==0 or 1:
        q=p(r);
        if q[1]>Y(8-abs(math.cos(a)*r)-.45):d.line((*p(r-L),*q),fill=T,width=4)
    if g%30==0 and g!=90:d.text(p(r-.78),str(g),font=B(54),fill=T,anchor='mm')
im.save('geo_dreieck.png')
# Steckbrett 11 x 8.6: Ursprung bei (1.3,1.2), x bis 9, y bis 6
P=150;W,H=11*P,int(8.6*P);im=Image.new('RGB',(W,H),'#FDFEFF');d=ImageDraw.Draw(im);X=lambda x:(1.3+x)*P;Y=lambda y:H-(1.2+y)*P
for i in range(0,10):d.line((X(i),Y(0),X(i),Y(6.35)),fill='#B9CDE6',width=6)
for j in range(0,7):d.line((X(0),Y(j),X(9.3),Y(j)),fill='#B9CDE6',width=6)
d.line((X(0),Y(0),X(9.35),Y(0)),fill=T,width=13);d.line((X(0),Y(0),X(0),Y(6.6)),fill=T,width=13)
d.polygon([(X(9.62),Y(0)),(X(9.25),Y(.17)),(X(9.25),Y(-.17))],fill=T);d.polygon([(X(0),Y(6.95)),(X(-.17),Y(6.55)),(X(.17),Y(6.55))],fill=T)
for i in range(0,10):d.text((X(i),Y(-.5)),str(i),font=B(74),fill=T,anchor='mm')
for j in range(1,7):d.text((X(-.48),Y(j)),str(j),font=B(74),fill=T,anchor='mm')
im.save('geo_ks.png')
