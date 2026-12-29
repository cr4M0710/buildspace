import sys;sys.argv=['x']
from PIL import Image,ImageDraw
exec(open('etiketten.py').read().split('# Saft vorn')[0])
def kreis(n,t1,t2,bg,fg):
    im=Image.new('RGB',(700,700),bg);d=ImageDraw.Draw(im);d.ellipse((40,40,660,660),outline=fg,width=10);d.text((350,310),t1,font=B(330),fill=fg,anchor='mm');d.text((350,530),t2,font=B(110),fill=fg,anchor='mm');im.save(n)
kreis('m1.png','1','EURO','#E6D08A','#5A4A20');kreis('m10.png','10','CENT','#E3B64A','#5C430F');kreis('m01.png','1','CENT','#D08A5C','#55280F')
def etikett(n,t,o,bg,fg,W=1800,H=900):
    im=Image.new('RGB',(W,H),bg);d=ImageDraw.Draw(im);d.rectangle((0,0,W,60),fill=fg);d.rectangle((0,H-60,W,H),fill=fg);d.text((W/2,H*.36),o,font=I(120),fill=fg,anchor='mm');d.text((W/2,H*.64),t,font=B(270),fill=fg,anchor='mm');im.save(n)
etikett('dose.png','0,33 l','Limo','#F08A2C','#FFFFFF');etikett('flasche.png','0,5 l','Wasser','#EAF3FD','#1F5FA8')
im=Image.new('RGB',(1000,340),'#0F2A1C');d=ImageDraw.Draw(im);d.text((500,175),'1,847 kg',font=I(215),fill='#8DF5B5',anchor='mm');im.save('anzeige.png')
im=Image.new('RGB',(1000,1300),'#FFFFFF');d=ImageDraw.Draw(im);g='#1E2A3A'
d.text((500,150),'DORFLADEN',font=B(104),fill=g,anchor='mm')
for y in(260,900):
    for x in range(80,920,44):d.line((x,y,x+24,y),fill=g,width=6)
for y,a,b,f in((420,'Brot','2,85',I(110)),(620,'Milch','1,19',I(110)),(800,'','',I(20)),(1050,'Summe','4,04 €',B(100))):
    d.text((80,y),a,font=f,fill=g,anchor='lm');d.text((920,y),b,font=f,fill=g,anchor='rm')
im.save('bon.png')
def preis(n,t,bg='#FFF6DD'):
    im=Image.new('RGB',(700,360),bg);d=ImageDraw.Draw(im);d.rectangle((10,10,690,350),outline='#C73E37',width=12);d.text((350,185),t,font=B(190),fill='#C73E37',anchor='mm');im.save(n)
preis('p150.png','1,50 €');preis('p080.png','0,80 €')
