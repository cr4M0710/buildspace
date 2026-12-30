from zahl_teile import *
was=sys.argv[1];q=float(sys.argv[2]);szene=was.startswith('szene')
if szene:
    s=neu(int(1600*q),int(1000*q),spp=int(30+34*q),welt='#EAF2FC',ws=.55);boden(mat('t','#D5E3F4',.75),g=90)
else:
    s=neu(int(900*q),int(900*q),spp=int(48+48*q),transparent=True,welt='#F2F7FF',ws=.75);boden(None,fang=True)
G,Z,wk,rz=13,.8,38,0;v0=set(bpy.data.objects)
def g(f,loc,rz=0,s=1):
    a=set(bpy.data.objects);f();return gruppe(a,loc,rz,s)
def papier():tafel((-20,-14,.02),(20,-14,.02),(20,14,.02),(-20,14,.02),bildmat('karo','karo.png',.8))
if was=='zaehler':zaehler();G=15.2;Z=2.3;wk=14;rz=.28
elif was=='abakus':abakus();G=13.4;Z=3.7;wk=14;rz=.28
elif was=='podest':podest();G=13.6;Z=3.0;wk=13;rz=.22
elif was=='preis':preis();G=14.6;Z=3.0;wk=10;rz=.16
elif was=='murmeln':murmeln();G=12.4;Z=3.0;wk=18
elif was=='pakete':pakete();G=11.8;Z=3.4;wk=15;rz=.36
elif was=='schwein':schwein();G=14;Z=3.6;wk=15;rz=.42
elif was=='karten':karten();G=13.6;Z=1.8;wk=18;rz=.12
elif was=='szene1':
    papier();g(zaehler,(-4.7,.6,.03),.16,.72);g(abakus,(6.3,1.6,.03),-.2,.8);K=((.4,-28.5,13),(.5,.6,1.5),50)
elif was=='szene2':
    papier();g(murmeln,(-7.0,.6,.03),0,.92);g(podest,(5.4,1.6,.03),-.14,.9);K=((.4,-28.5,13),(-.4,.6,1.7),48)
else:
    papier();g(pakete,(-7.0,1.2,.03),.22,.9);g(karten,(4.6,-.2,.03),-.12,1.0);K=((.4,-28.5,13),(-.1,.6,1.5),48)
if szene:
    licht((-15,-6,20),(0,0,1),5200,5,'#FFF3E2');licht((16,-10,14),(0,0,1),1500,12,'#DDEBFF');licht((0,14,16),(0,0,1),900,10);kamera(*K)
else:
    if rz:gruppe(v0,rz=rz)
    licht((-G,-G*.9,G*1.9),(0,0,Z),G*G*12,G*.5,'#FFF5E8');licht((G*1.5,-G*.6,G*.9),(0,0,Z),G*G*4,G*1.1,'#DCEBFF');licht((0,G*1.3,G*1.5),(0,0,Z),G*G*4,G)
    D=G*2.55;w=math.radians(wk);kamera((0,-D*math.cos(w),Z+D*math.sin(w)),(0,0,Z),76)
rendern(f'/home/claude/render/zahl/{was}.png')

