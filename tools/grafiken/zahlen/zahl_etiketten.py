import sys;sys.argv=['x']
from PIL import Image,ImageDraw
exec(open('etiketten.py').read().split('# Saft vorn')[0])
T='#1B2F4A'
def tx(n,w,h,g,t,s,f=T):
    im=Image.new('RGB',(w,h),g);d=ImageDraw.Draw(im);d.text((w/2,h*.49),t,font=B(s),fill=f,anchor='mm');im.save(f'zahl_{n}.png')
for i in range(10):tx(f'z{i}',300,420,'#22395A',str(i),300,'#FFFFFF');tx(f'k{i}',420,560,'#FFFFFF',str(i),400)
tx('km',420,220,'#E9EFF7','km',170);tx('preis',900,520,'#FFFFFF','198 €',300,'#8A4B00')
tx('p1',420,420,'#1F66B5','1',330,'#FFFFFF');tx('p2',420,420,'#1F66B5','2',330,'#FFFFFF');tx('p3',420,420,'#1F66B5','3',330,'#FFFFFF')
for k,t in(('s1','1240'),('s2','1024'),('s3','987')):tx(k,520,260,'#FFFFFF',t,190)
tx('w1',900,420,'#FFFFFF','1275 g',250);tx('w2',760,380,'#FFFFFF','860 g',230)
P=150;im=Image.new('RGB',(16*P,int(2.4*P)),'#F6D98C')
