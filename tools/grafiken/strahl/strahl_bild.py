from strahl_teile import *
was=sys.argv[1];q=float(sys.argv[2]);szene=was.startswith('szene')
if szene:
    s=neu(int(1600*q),int(1000*q),spp=int(30+34*q),welt='#EAF2FC',ws=.55);boden(mat('t','#D5E3F4',.75),g=90)
else:
    s=neu(int(900*q),int(900*q),spp=int(48+48*q),transparent=True,welt='#F2F7FF',ws=.75);boden(None,fang=True)
s.cycles.max_bounces=16;s.cycles.transmission_bounces=16;s.render.film_transparent and setattr(s.cycles,'film_transparent_glass',False)
G,Z,wk,rz=13,.8,38,0;v0=set(bpy.data.objects)
def g(f,loc,rz=0,s=1):
    a=set(bpy.data.objects);f();gruppe(a,loc,rz,s)
if was=='lineal':lineal();G=14.6;Z=.3;wk=68;rz=.1
elif was=='thermo':thermo(-5);G=12.9;Z=6.3;wk=8;rz=-.16
elif was=='digital':eisfach();G=11.6;Z=2.4;wk=20
elif was=='szene1':g(lineal,(0,-1.0,0),.06,1.12);radierer((4.9,3.6,0),-.35)
elif was=='szene2':g(lambda:thermo(-5),(-4.6,0,0),.12);g(lambda:thermo(20),(4.6,.6,0),-.12)
elif was=='szene3':g(lambda:messbecher(),(-6.9,1.4,0),.12);g(leiste,(3.7,-.9,0),-.1,.98)
else:g(eisfach,(0,0,0),.05,1.12)
if szene:
    licht((-15,-6,20),(0,0,1),5200,5,'#FFF3E2');licht((16,-10,14),(0,0,1),1500,12,'#DDEBFF');licht((0,14,16),(0,0,1),900,10)
    kamera({'szene1':(.1,-16.5,28),'szene2':(.3,-36,24),'szene3':(-.4,-31,17),'szene4':(.2,-25,13)}[was],{'szene1':(.0,.4,.2),'szene2':(0,0,5.7),'szene3':(-.4,-.2,2.6),'szene4':(.1,0,2.3)}[was],50)
else:
    if rz:gruppe(v0,rz=rz)
    licht((-G,-G*.9,G*1.9),(0,0,Z),G*G*12,G*.5,'#FFF5E8');licht((G*1.5,-G*.6,G*.9),(0,0,Z),G*G*4,G*1.1,'#DCEBFF');licht((0,G*1.3,G*1.5),(0,0,Z),G*G*4,G)
    D=G*2.55;w=math.radians(wk);kamera((0,-D*math.cos(w),Z+D*math.sin(w)),(0,0,Z),76)
rendern(f'/home/claude/render/strahl/{was}.png')
