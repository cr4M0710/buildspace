from stellenwert_teile import *
was=sys.argv[1];q=float(sys.argv[2]);szene=was.startswith('szene')
if szene:
    s=neu(int(1600*q),int(1000*q),spp=int(30+34*q),welt='#EAF2FC',ws=.55);boden(mat('t','#D5E3F4',.75),g=90)
else:
    s=neu(int(900*q),int(900*q),spp=int(48+48*q),transparent=True,welt='#F2F7FF',ws=.75);boden(None,fang=True)
s.cycles.max_bounces=16;s.cycles.transmission_bounces=16;s.render.film_transparent and setattr(s.cycles,'film_transparent_glass',False)
G,Z,wk,rz=13,.8,38,0;v0=set(bpy.data.objects)
def g(f,loc,rz=0,s=1):
    a=set(bpy.data.objects);f();gruppe(a,loc,rz,s)
if was=='zehner':zehner();G=14.6;Z=.3;wk=46;rz=.12
elif was=='stifte':stifte13();G=11.6;Z=.8;wk=40;rz=.14
elif was=='stapel':stapel();G=8.6;Z=1.6;wk=26
elif was=='szene1':g(zehner,(0,0,0),.05,1.15)
elif was=='szene2':g(stifte13,(-4.6,-.8,0),.1);g(stapel,(7.6,.4,0),0,1.1)
else:g(lambda:messbecher(),(-6.0,1.6,0),.12);g(feld,(5.6,-.4,0),-.2,.9)
if szene:
    licht((-15,-6,20),(0,0,1),5200,5,'#FFF3E2');licht((16,-10,14),(0,0,1),1500,12,'#DDEBFF');licht((0,14,16),(0,0,1),900,10)
    kamera({'szene1':(.2,-25,19),'szene2':(1.0,-31,19),'szene3':(.4,-31,19)}[was],{'szene1':(.0,.3,.4),'szene2':(1.0,-.2,1.2),'szene3':(.4,-.4,2.2)}[was],50)
else:
    if rz:gruppe(v0,rz=rz)
    licht((-G,-G*.9,G*1.9),(0,0,Z),G*G*12,G*.5,'#FFF5E8');licht((G*1.5,-G*.6,G*.9),(0,0,Z),G*G*4,G*1.1,'#DCEBFF');licht((0,G*1.3,G*1.5),(0,0,Z),G*G*4,G)
    D=G*2.55;w=math.radians(wk);kamera((0,-D*math.cos(w),Z+D*math.sin(w)),(0,0,Z),76)
rendern(f'/home/claude/render/stellenwert/{was}.png')
