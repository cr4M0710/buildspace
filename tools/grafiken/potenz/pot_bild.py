from pot_teile import *
was=sys.argv[1];q=float(sys.argv[2]);szene=was.startswith('szene')
if szene:
    s=neu(int(1600*q),int(1000*q),spp=int(30+34*q),welt='#EAF2FC',ws=.55);boden(mat('t','#D5E3F4',.75),g=90)
else:
    s=neu(int(900*q),int(900*q),spp=int(48+48*q),transparent=True,welt='#F2F7FF',ws=.75);boden(None,fang=True)
G,Z,wk,rz=13,.8,38,0;v0=set(bpy.data.objects)
def g(f,loc,rz=0,s=1):
    a=set(bpy.data.objects);f();return gruppe(a,loc,rz,s)
def papier():tafel((-20,-14,.02),(20,-14,.02),(20,14,.02),(-20,14,.02),bildmat('karo','karo.png',.8))
if was=='tuerme':tuerme();G=13.4;Z=4.4;wk=18;rz=.42
elif was=='teilen':teilen();G=13.2;Z=.2;wk=54;rz=.12
elif was=='erde':
    g(erde,(-1.8,0,0));g(mond,(4.4,-1.6,0));G=12.4;Z=2.8;wk=16
elif was=='stick':g(stick,(-.4,1.6,0),.32);g(karte,(2.0,-2.9,0),-.35,.9);G=12.6;Z=.5;wk=46
elif was=='wuerfel':g(wuerfel27,(-4.4,-1.6,0));g(wuerfel216,(2.2,1.2,0));G=14.6;Z=2.5;wk=26;rz=.42
elif was=='tank':tank();G=11.6;Z=3.1;wk=22;rz=.5
elif was=='din':din();G=14.4;Z=.2;wk=60;rz=.1
elif was=='windrad':rad();G=19.4;Z=8.3;wk=6;rz=-.35
elif was=='sym':g(falter,(-.2,3.3,.1),0,.8);g(propeller,(0,-3.9,.1),.35,1.0);G=14.4;Z=.2;wk=62
elif was=='szene1':
    papier();g(tuerme,(-9.0,1.4,.03),.28,.92);g(lambda:(g(erde,(0,0,0)),g(mond,(5.6,-1.4,0))),(8.4,3.4,.03),0,.94);g(teilen,(1.2,-4.0,.03),.14,.68);K=((.4,-31,17),(.4,.4,2.4),43)
elif was=='szene2':
    papier();g(wuerfel27,(-3.4,-4.6,.03),.3,.95);g(wuerfel216,(-9.0,2.0,.03),.3,.95);g(tank,(2.4,2.6,.03),.4,.86);g(din,(10.2,-1.6,.03),-.24,.66);K=((.4,-31,19),(.4,.0,1.9),43)
else:
    papier();g(kurven,(-3.6,-1.4,0),0,1.0);g(rad,(9.6,4.6,.03),-.3,.44);g(falter,(8.6,-5.6,.1),-.2,.62);K=((.6,-26,25),(.6,.2,1.6),46)
if szene:
    licht((-15,-6,20),(0,0,1),5200,5,'#FFF3E2');licht((16,-10,14),(0,0,1),1500,12,'#DDEBFF');licht((0,14,16),(0,0,1),900,10);kamera(*K)
else:
    if rz:gruppe(v0,rz=rz)
    licht((-G,-G*.9,G*1.9),(0,0,Z),G*G*12,G*.5,'#FFF5E8');licht((G*1.5,-G*.6,G*.9),(0,0,Z),G*G*4,G*1.1,'#DCEBFF');licht((0,G*1.3,G*1.5),(0,0,Z),G*G*4,G)
    D=G*2.55;w=math.radians(wk);kamera((0,-D*math.cos(w),Z+D*math.sin(w)),(0,0,Z),76)
rendern(f'/home/claude/render/pot/{was}.png')
