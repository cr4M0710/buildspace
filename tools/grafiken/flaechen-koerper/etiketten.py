from PIL import Image,ImageDraw,ImageFont,ImageFilter
import glob,math
from fontTools.ttLib import TTFont
def font(slug,w,gr):
    p=f'/home/claude/render/{slug}{w}.ttf'
    import os
    if not os.path.exists(p):
        t=TTFont(f'/home/claude/buildspace/assets/fonts/{slug}-latin-{w}-normal.woff2');t.flavor=None;t.save(p)
    return ImageFont.truetype(p,gr)
B=lambda g:font('bricolage-grotesque',700,g);I=lambda g:font('inter',600,g)
# Saft vorn 5x10
W,H=1000,2000;im=Image.new('RGB',(W,H),'#FFF6E6');d=ImageDraw.Draw(im)
d.rectangle((0,1250,W,H),fill='#F28A1E');d.ellipse((-250,1050,W+250,1500),fill='#F28A1E')
cx,cy,r=500,1230,330;d.ellipse((cx-r,cy-r,cx+r,cy+r),fill='#FF9D2E');d.ellipse((cx-r+34,cy-r+34,cx+r-34,cy+r-34),fill='#FFF0CF')
for i in range(9):
    a=i*40;d.pieslice((cx-r+60,cy-r+60,cx+r-60,cy+r-60),a+3,a+37,fill='#FFA940')
d.polygon([(cx+120,cy-r+20),(cx+330,cy-r-150),(cx+360,cy-r+30)],fill='#4B9B52')
d.text((500,330),'Orange',font=B(250),fill='#16365F',anchor='mm');d.text((500,520),'Fruchtsaft',font=I(110),fill='#C8650C',anchor='mm')
d.text((500,1840),'0,2 Liter',font=B(150),fill='#FFFFFF',anchor='mm');im.save('saft_v.png')
im=Image.new('RGB',(800,2000),'#F28A1E');d=ImageDraw.Draw(im);d.rectangle((90,240,710,1100),fill='#FFF6E6')
d.text((400,380),'Inhalt',font=B(130),fill='#16365F',anchor='mm')
for i,t in enumerate(['5 cm lang','4 cm breit','10 cm hoch']):d.text((400,590+i*160),t,font=I(100),fill='#16365F',anchor='mm')
d.text((400,1500),'Saft',font=B(260),fill='#FFFFFF',anchor='mm');im.save('saft_s.png')
# Dose: Umfang 25.1 x 9
W,H=3200,1160;im=Image.new('RGB',(W,H),'#D9402E');d=ImageDraw.Draw(im);d.rectangle((0,0,W,90),fill='#FFF1D6');d.rectangle((0,H-90,W,H),fill='#FFF1D6')
for k in range(2):
    x=800+k*1600
    d.text((x,330),'Tomaten',font=B(260),fill='#FFFFFF',anchor='mm');d.text((x,510),'geschält, in Saft',font=I(92),fill='#FFE3C4',anchor='mm')
    for dx,rr in((-230,150),(0,180),(240,145)):
        d.ellipse((x+dx-rr,790-rr,x+dx+rr,790+rr),fill='#F2614C');d.ellipse((x+dx-rr*.6,790-rr*.65,x+dx-rr*.1,790-rr*.25),fill='#F98F7C')
        for a in range(5):
            t=math.radians(a*72-90);d.polygon([(x+dx+math.cos(t)*rr*.75,790-rr*.72+math.sin(t)*rr*.35),(x+dx+math.cos(t+1.2)*rr*.18,790-rr*.72+math.sin(t+1.2)*rr*.12),(x+dx+math.cos(t-1.2)*rr*.18,790-rr*.72+math.sin(t-1.2)*rr*.12)],fill='#3F8F4A')
im.save('dose.png')
# Karopapier 40x28 cm
s=150;W,H=40*s,28*s;im=Image.new('RGB',(W,H),'#FDFEFF');d=ImageDraw.Draw(im)
for i in range(81):d.line((i*s/2,0,i*s/2,H),fill='#D3E1F2' if i%2 else '#B4CBE8',width=4)
for i in range(57):d.line((0,i*s/2,W,i*s/2),fill='#D3E1F2' if i%2 else '#B4CBE8',width=4)
im.save('karo.png')
# Lineal 17x3 cm
s=160;W,H=17*s,3*s;im=Image.new('RGB',(W,H),'#F6D79A');d=ImageDraw.Draw(im)
for i in range(161):
    x=.5*s+i*s/10;l=.95 if i%10==0 else .7 if i%5==0 else .45;d.line((x,0,x,l*s),fill='#3A2A10',width=7 if i%10==0 else 5)
    if i%10==0:d.text((x,1.35*s),str(i//10),font=I(78),fill='#3A2A10',anchor='mm')
im.save('lineal.png')
