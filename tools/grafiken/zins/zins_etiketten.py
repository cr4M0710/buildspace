import sys;sys.argv=['x']
from PIL import Image,ImageDraw
exec(open('etiketten.py').read().split('# Saft vorn')[0])
W,H=1400,1100;im=Image.new('RGB',(W,H),'#FFFFFF');d=ImageDraw.Draw(im);d.rectangle((0,0,W,230),fill='#C2401F');d.text((W/2,118),'1 Jahr',font=B(150),fill='#FFFFFF',anchor='mm')
for i,n in enumerate('Jan Feb Mär Apr Mai Jun Jul Aug Sep Okt Nov Dez'.split()):
    x=60+(i%4)*325;y=275+(i//4)*268;an=i<6;d.rounded_rectangle((x,y,x+300,y+238),28,fill='#F9BC78' if an else '#E9EFF6');d.text((x+150,y+122),n,font=B(104),fill='#5A2F00' if an else '#6B7A8D',anchor='mm')
im.save('zins_kalender.png')
