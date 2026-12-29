from dezimal_teile import *
was=sys.argv[1];q=float(sys.argv[2]);szene=was.startswith('szene')
if szene:
    s=neu(int(1600*q),int(1000*q),spp=int(30+34*q),welt='#EAF2FC',ws=.55);boden(mat('t','#D5E3F4',.75),g=90)
else:
    s=neu(int(900*q),int(900*q),spp=int(48+48*q),transparent=True,welt='#F2F7FF',ws=.75);boden(None,fang=True)
s.cycles.max_bounces=16;s.cycles.transmission_bounces=16;s.render.film_transparent and setattr(s.cycles,'film_transparent_glass',False)
G,Z,wk,rz=13,.8,38,0;v0=set(bpy.data.objects)
def g(f,loc,rz=0,s=1):
    a=set(bpy.data.objects);f();gruppe(a,loc,rz,s)
if was=='muenzen':muenzen();G=12.4;Z=.2;wk=56;[setattr(o,'location',(o.location.x-.5,o.location.y,o.location.z)) for o in bpy.data.objects if o not in v0]
elif was=='getraenke':g(dose,(-2.3,0,0));g(flasche,(2.2,.2,0));G=10.6;Z=4.4;wk=10
elif was=='waage':waage();G=10;Z=1.6;wk=30;rz=.22
elif was=='bon':bon();G=9.6;Z=.2;wk=60;rz=.08
elif was=='becher':becher6();G=11.2;Z=1.3;wk=24;rz=.18
elif was=='brett':brett();G=12.8;Z=.3;wk=46;rz=.14
elif was=='einkauf':einkauf();G=14.4;Z=.2;wk=58;[setattr(o,'location',(o.location.x-1.5,o.location.y+.3,o.location.z)) for o in bpy.data.objects if o not in v0 and o.parent is None]
elif was=='szene1':g(muenzen,(-6,-1.4,0),.06,.92);g(feld,(7.0,1.0,0),-.2,.95)
elif was=='szene2':g(dose,(-8.4,.4,0));g(flasche,(-4.6,1.0,0));g(waage,(5.0,-.4,0),-.12,1.05)
else:g(brett,(-4.3,-3.0,0),.06,.86);g(becher6,(-2.6,4.2,0),.06,.8);g(bon,(7.2,.2,0),-.12,.95)
if szene:
    licht((-15,-6,20),(0,0,1),5200,5,'#FFF3E2');licht((16,-10,14),(0,0,1),1500,12,'#DDEBFF');licht((0,14,16),(0,0,1),900,10)
    kamera({'szene1':(.8,-30,24),'szene2':(-.4,-31,15),'szene3':(.5,-26.5,20)}[was],{'szene1':(.8,-.4,.6),'szene2':(-.4,-.4,3.4),'szene3':(.4,-.2,.6)}[was],50)
else:
    if rz:gruppe(v0,rz=rz)
    licht((-G,-G*.9,G*1.9),(0,0,Z),G*G*12,G*.5,'#FFF5E8');licht((G*1.5,-G*.6,G*.9),(0,0,Z),G*G*4,G*1.1,'#DCEBFF');licht((0,G*1.3,G*1.5),(0,0,Z),G*G*4,G)
    D=G*2.55;w=math.radians(wk);kamera((0,-D*math.cos(w),Z+D*math.sin(w)),(0,0,Z),76)
rendern(f'/home/claude/render/dezimal/{was}.png')
