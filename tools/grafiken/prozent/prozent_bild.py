from prozent_teile import *
was=sys.argv[1];q=float(sys.argv[2]);szene=was.startswith('szene')
if szene:
    s=neu(int(1600*q),int(1000*q),spp=int(30+34*q),welt='#EAF2FC',ws=.55);boden(mat('t','#D5E3F4',.75),g=90)
else:
    s=neu(int(900*q),int(900*q),spp=int(48+48*q),transparent=True,welt='#F2F7FF',ws=.75);boden(None,fang=True)
s.cycles.max_bounces=16;s.cycles.transmission_bounces=16;s.render.film_transparent and setattr(s.cycles,'film_transparent_glass',False)
G,Z,wk,rz=13,.8,38,0;v0=set(bpy.data.objects)
def g(f,loc,rz=0,s=1):
    a=set(bpy.data.objects);f();gruppe(a,loc,rz,s)
if was=='eier':eier();G=11.6;Z=1;rz=.3
elif was=='feld':feld();G=12.8;Z=.3;wk=50;rz=.25
elif was=='akku':akku();G=11.8;Z=2;wk=17;rz=.22
elif was=='kaese':kaese();G=10.4;Z=1.2;wk=34
elif was=='murmeln':murmeln();G=11.4;Z=.6;wk=46;rz=.2
elif was=='schild':schild();G=12.6;Z=.2;wk=56;rz=.12;[setattr(o,'location',(o.location.x+.9,o.location.y,o.location.z)) for o in bpy.data.objects if o not in v0]
elif was=='pflanzen':
    g(lambda:pflanze(6.72,'#E07A3F'),(-3.3,0,0));g(lambda:pflanze(8.36,'#2E6FB8'),(3.3,0,0));g(stab,(0,.5,0));G=11.4;Z=4.6;wk=9
elif was=='szene1':g(eier,(-5.6,-1.6,0),.2);g(feld,(6.4,1.0,0),-.2,.95)
elif was=='szene2':g(akku,(-5.4,2.6,0),.14);g(kaese,(6.8,1.2,0),0,.95);g(murmeln,(-1.2,-5.4,0),.12,.62)
else:g(lambda:pflanze(6.4,'#E07A3F'),(-7.6,1.6,0));g(lambda:pflanze(8.0,'#2E6FB8'),(-2.8,1.9,0));g(schild,(5.4,-1.0,0),.12,1.12)
if szene:
    licht((-15,-6,20),(0,0,1),5200,5,'#FFF3E2');licht((16,-10,14),(0,0,1),1500,12,'#DDEBFF');licht((0,14,16),(0,0,1),900,10)
    kamera({'szene1':(.6,-30,23),'szene2':(.4,-33,22),'szene3':(.4,-29,16)}[was],{'szene1':(.6,-.4,.8),'szene2':(.4,-.8,1.2),'szene3':(.4,-.4,2.9)}[was],50)
else:
    if rz:gruppe(v0,rz=rz)
    licht((-G,-G*.9,G*1.9),(0,0,Z),G*G*12,G*.5,'#FFF5E8');licht((G*1.5,-G*.6,G*.9),(0,0,Z),G*G*4,G*1.1,'#DCEBFF');licht((0,G*1.3,G*1.5),(0,0,Z),G*G*4,G)
    D=G*2.55;w=math.radians(wk);kamera((0,-D*math.cos(w),Z+D*math.sin(w)),(0,0,Z),76)
rendern(f'/home/claude/render/prozent/{was}.png')
