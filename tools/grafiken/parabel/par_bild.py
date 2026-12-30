from par_teile import *
was=sys.argv[1];q=float(sys.argv[2]);szene=was.startswith('szene')
if szene:
    s=neu(int(1600*q),int(1000*q),spp=int(30+34*q),welt='#EAF2FC',ws=.55);boden(mat('t','#D5E3F4',.75),g=90)
else:
    s=neu(int(900*q),int(900*q),spp=int(48+48*q),transparent=True,welt='#F2F7FF',ws=.75);boden(None,fang=True)
G,Z,wk,rz=13,.8,38,0;v0=set(bpy.data.objects)
def g(f,loc,rz=0,s=1):
    a=set(bpy.data.objects);f();return gruppe(a,loc,rz,s)
def papier():tafel((-20,-14,.02),(20,-14,.02),(20,14,.02),(-20,14,.02),bildmat('karo','karo.png',.8))
if was=='schuessel':schuessel();G=13.4;Z=4.9;wk=10;rz=.1
elif was=='korb':korb();G=13.6;Z=5.0;wk=9;rz=.22
elif was=='tunnel':tunnel();G=15.6;Z=3.6;wk=18;rz=.42
elif was=='fliesen':fliesen();G=13.2;Z=.8;wk=42;rz=.5
elif was=='beet':beet();G=13;Z=.6;wk=36;rz=.42
elif was=='brunnen':brunnen();G=13.4;Z=2.4;wk=20
elif was=='hang':hang();G=14;Z=4.0;wk=10;rz=.3
elif was=='bruecke':bruecke();G=17;Z=2.9;wk=16;rz=.45
elif was=='szene1':
    papier();g(brunnen,(-5.6,.4,.03),0,.92);g(schuessel,(7.4,2.6,.03),.1,.86);K=((.4,-28.5,14.5),(.5,.6,2.5),43)
elif was=='szene2':
    papier();g(fliesen,(-6.2,1.4,.03),.35,.9);g(beet,(6.8,.6,.03),-.3,.9);K=((.4,-27,18),(.4,.2,.9),43)
else:
    papier();g(bruecke,(-5.4,1.4,.03),.28,.82);g(korb,(8.4,1.0,.03),-.1,.72);K=((.4,-28.5,14.5),(.5,.6,2.5),43)
if szene:
    licht((-15,-6,20),(0,0,1),5200,5,'#FFF3E2');licht((16,-10,14),(0,0,1),1500,12,'#DDEBFF');licht((0,14,16),(0,0,1),900,10);kamera(*K)
else:
    if rz:gruppe(v0,rz=rz)
    licht((-G,-G*.9,G*1.9),(0,0,Z),G*G*12,G*.5,'#FFF5E8');licht((G*1.5,-G*.6,G*.9),(0,0,Z),G*G*4,G*1.1,'#DCEBFF');licht((0,G*1.3,G*1.5),(0,0,Z),G*G*4,G)
    D=G*2.55;w=math.radians(wk);kamera((0,-D*math.cos(w),Z+D*math.sin(w)),(0,0,Z),76)
rendern(f'/home/claude/render/par/{was}.png')
