import sys;sys.argv=['x']
from PIL import Image,ImageDraw
exec(open('etiketten.py').read().split('# Saft vorn')[0])
# Preisschild
im=Image.new('RGB',(1500,900),'#F6B73C');d=ImageDraw.Draw(im);d.rounded_rectangle((330,60,1440,840),70,fill='#FFFDF7')
d.text((885,265),'– 25 %',font=B(300),fill='#C73E37',anchor='mm');d.text((600,620),'80 €',font=B(170),fill='#6B7685',anchor='mm');d.line((440,680,760,560),fill='#C73E37',width=20);d.text((1130,620),'60 €',font=B(230),fill='#14263F',anchor='mm')
im.save('schild.png')
# Messstab 0–60 cm, 100 px je 5 cm
im=Image.new('RGB',(300,1300),'#F6D79A');d=ImageDraw.Draw(im)
for i in range(13):
    y=1250-i*100;d.line((0,y,150 if i%2==0 else 80,y),fill='#3A2A10',width=10)
    if i%2==0 and i:d.text((225,y),str(i*5),font=I(92),fill='#3A2A10',anchor='mm')
im.save('stab.png')
