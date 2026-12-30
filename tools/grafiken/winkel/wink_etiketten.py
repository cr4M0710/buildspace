import math,sys;sys.argv=['x']
from PIL import Image,ImageDraw
exec(open('etiketten.py').read().split('# Saft vorn')[0])
T='#1B2F4A';P=1400;c=P/2
def pt(w,r):a=math.radians(w);return (c+math.sin(a)*P*r,c-math.cos(a)*P*r)
# Kompass
im=Image.new('RGB',(P,P),'#FFFFFF');d=ImageDraw.Draw(im)
for w in range(0,360,5):d.line((*pt(w,.42 if w%30==0 else .445),*pt(w,.47)),fill=T,width=14 if w%30==0 else 6)
for w,l,f in((0,'N','#D9362B'),(90,'O',T),(180,'S',T),(270,'W',T)):d.text(pt(w,.335),l,font=B(170),fill=f,anchor='mm')
for w,l in((45,'NO'),(135,'SO'),(225,'SW'),(315,'NW')):d.text(pt(w,.34),l,font=B(84),fill='#6E7A8C',anchor='mm')
im.save('wink_kompass.png')
# Winkelscheibe
im=Image.new('RGB',(P,P),'#FFFFFF');d=ImageDraw.Draw(im)
for w in range(0,360):d.line((*pt(w,.455 if w%10==0 else .47 if w%5==0 else .48),*pt(w,.5)),fill=T,width=8 if w%10==0 else 4)
for w in range(0,360,30):d.text(pt(w,.4),str(w),font=B(78),fill=T,anchor='mm')
im.save('wink_scheibe.png')
# Bildschirm
im=Image.new('RGB',(1600,1000),'#EAF2FC');d=ImageDraw.Draw(im);d.rectangle((0,0,1600,90),fill='#1F5FA8')
for i,x in enumerate((36,80,124)):d.ellipse((x,30,x+30,60),fill=('#FF8A81','#FFD067','#7FCFA2')[i])
S=(420,800);d.line((*S,1350,800),fill=T,width=22);d.line((*S,1000,200),fill=T,width=22);d.pieslice((S[0]-240,S[1]-240,S[0]+240,S[1]+240),-46,0,fill='#F9BC78',outline='#D9771C',width=14);d.ellipse((S[0]-24,S[1]-24,S[0]+24,S[1]+24),fill=T);d.text((720,690),'46°',font=B(110),fill='#A85200',anchor='mm')
im.save('wink_schirm.png')
