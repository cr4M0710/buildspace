import sys;sys.argv=['x']
from PIL import Image,ImageDraw
exec(open('etiketten.py').read().split('# Saft vorn')[0])
T='#1B2F4A'
# Lineal 0 bis 15 cm, Rand .5 cm: 16 x 2.4
P=150;im=Image.new('RGB',(16*P,int(2.4*P)),'#F6D98C');d=ImageDraw.Draw(im)
for i in range(151):
    x=(.5+i/10)*P;L=.78 if i%10==0 else .56 if i%5==0 else .34;d.line((x,0,x,L*P),fill=T,width=6 if i%10==0 else 4)
    if i%10==0:d.text((x,1.22*P),str(i//10),font=B(82),fill=T,anchor='mm')
d.text((.55*P,1.98*P),'cm',font=I(56),fill='#5A4A20',anchor='lm');im.save('strahl_lineal.png')
# Thermometer -10 bis 30, Tafel 4.6 x 12.4, Skala z=2.2 bis 11.4
P=170;W,H=int(4.6*P),int(12.4*P);im=Image.new('RGB',(W,H),'#FBFDFF');d=ImageDraw.Draw(im)
yz=lambda t:H-(2.2+(t+10)/40*9.2)*P
d.rectangle((0,yz(0),W,H),fill='#DCEBFB')
for t in range(-10,31):
    L=.62 if t%10==0 else .46 if t%5==0 else .26;c='#1F5FA8' if t<0 else '#C2401F' if t>0 else T
    for s in(-1,1):d.line((W/2+s*.42*P,yz(t),W/2+s*(.42+L)*P,yz(t)),fill=c,width=9 if t%5==0 else 6)
    if t%5==0:d.text((W/2+1.24*P,yz(t)),str(t).replace('-','−'),font=B(96),fill=c,anchor='lm')
d.text((W/2-1.55*P,yz(30)-.02*P),'°C',font=B(96),fill=T,anchor='mm');im.save('strahl_thermo.png')
im=Image.new('RGB',(1300,620),'#CFE0D2');d=ImageDraw.Draw(im);d.text((650,320),'−2,5 °C',font=B(330),fill='#13291C',anchor='mm');im.save('strahl_anzeige.png')
