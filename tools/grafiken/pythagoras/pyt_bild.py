from pyt_teile import *
was=sys.argv[1];q=float(sys.argv[2]);szene=was.startswith('szene')
if szene:
    s=neu(int(1600*q),int(1000*q),spp=int(30+34*q),welt='#EAF2FC',ws=.55);boden(mat('t','#D5E3F4',.75),g=90)
else:
    s=neu(int(900*q),int(900*q),spp=int(48+48*q),transparent=True,welt='#F2F7FF',ws=.75);boden(None,fang=True)
G,Z,wk,rz=13,.8,38,0;v0=set(bpy.data.objects)
def g(f,loc,rz=0,s=1):
    a=set(bpy.data.objects);f();return gruppe(a,loc,rz,s)
def papier():tafel((-20,-14,.02),(20,-14,.02),(20,14,.02),(-20,14,.02),bildmat('karo','karo.png',.8))
if was=='boot':boot();G=13;Z=5.0;wk=12;rz=.28
elif was=='quadrate':g(flaeche345,(-1.2,-1.6,0));G=14.6;Z=.3;wk=60
elif was=='rampe':rampe();G=12.2;Z=2.2;wk=20;rz=.42
elif was=='drachen':drachenschnur();G=13.6;Z=4.9;wk=10
elif was=='schnur':schnur();G=12.4;Z=.4;wk=48;rz=.12
elif was=='tor':tor();G=11.6;Z=3.3;wk=12;rz=.3
elif was=='karton':karton();G=10.6;Z=2.3;wk=22;rz=.5
elif was=='leiter':g(leiter_,(-.6,1.2,0));G=13.6;Z=4.9;wk=14;rz=-.62
elif was=='szene1':
    papier();g(flaeche345,(-4.6,-1.7,.03),0,1.05);g(boot,(8.2,3.0,.03),.16,.82);K=((.4,-31,19),(.6,.6,2.4),43)
elif was=='szene2':
    papier();g(rampe,(-7.4,2.2,.03),.2,1.0);g(schnur,(5.4,-3.4,.03),.1,.86);g(drachenschnur,(8.6,6.4,.15),0,.72);K=((.4,-31,17),(.6,.6,2.2),43)
else:
    papier();g(leiter_,(-7.6,4.2,.03),-.5,.72);g(karton,(1.2,-4.2,.03),.45,.88);g(schirm,(9.6,3.2,.03),-.22,.78);K=((.4,-31,18),(.4,.4,2.4),43)
if szene:
    licht((-15,-6,20),(0,0,1),5200,5,'#FFF3E2');licht((16,-10,14),(0,0,1),1500,12,'#DDEBFF');licht((0,14,16),(0,0,1),900,10);kamera(*K)
else:
    if rz:gruppe(v0,rz=rz)
    licht((-G,-G*.9,G*1.9),(0,0,Z),G*G*12,G*.5,'#FFF5E8');licht((G*1.5,-G*.6,G*.9),(0,0,Z),G*G*4,G*1.1,'#DCEBFF');licht((0,G*1.3,G*1.5),(0,0,Z),G*G*4,G)
    D=G*2.55;w=math.radians(wk);kamera((0,-D*math.cos(w),Z+D*math.sin(w)),(0,0,Z),76)
rendern(f'/home/claude/render/pyt/{was}.png')
