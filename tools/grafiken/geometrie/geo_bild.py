from geo_teile import *
was=sys.argv[1];q=float(sys.argv[2]);szene=was.startswith('szene')
if szene:
    s=neu(int(1600*q),int(1000*q),spp=int(30+34*q),welt='#EAF2FC',ws=.55);boden(mat('t','#D5E3F4',.75),g=90)
else:
    s=neu(int(900*q),int(900*q),spp=int(48+48*q),transparent=True,welt='#F2F7FF',ws=.75);boden(None,fang=True)
G,Z,wk,rz=13,.8,38,0;v0=set(bpy.data.objects)
def g(f,loc,rz=0,s=1):
    a=set(bpy.data.objects);f();return gruppe(a,loc,rz,s)
K=((.4,-34,24),(.4,.2,.4),52)
if was=='laser':laser();G=13.5;Z=.9;wk=34;rz=.42
elif was=='gleise':gleise();G=13.6;Z=.4;wk=33;rz=-.5
elif was=='brett':brett_ks();G=12.4;Z=.5;wk=52;rz=.12
elif was=='beet':beet();G=12.6;Z=.9;wk=38;rz=.32
elif was=='strasse':strasse();G=17.2;Z=.9;wk=40;rz=.42
elif was=='falter':falter();G=11.6;Z=.8;wk=58;rz=.14
elif was=='drachen':
    e=drachen();e.rotation_euler=(0,0,-.32);e.location=(-1.2,2.2,.06);G=14.6;Z=.2;wk=66
elif was=='fliesen':bordüre();G=14.0;Z=.3;wk=52;rz=.34
elif was=='szene1':
    P=bildmat('karo','karo.png',.8);tafel((-20,-14,.02),(20,-14,.02),(20,14,.02),(-20,14,.02),P)
    b=mat('lb','#1F66B5',.6);o=mat('lo','#E07B1E',.6);n=mat('ln','#1B2F4A',.6)
    for y in(4,7):quader(40,.13,.03,b,loc=(0,y,.02))
    quader(.13,28,.03,o,loc=(-3,0,.02))
    quader(9,.14,.03,n,loc=(7.5,-6,.02))
    for x in(3,12):
        for r in(.785,-.785):quader(.8,.11,.035,n,loc=(x,-6,.02),rot=r)
    a=set(bpy.data.objects);tafel((-8,0,.1),(8,0,.1),(8,8,.1),(-8,8,.1),alphabild('gd','geo_dreieck.png'));gruppe(a,(-3,4,0),math.pi)
    e0=set(bpy.data.objects);stift(10,mat('lf','#F08A2C',.3));e=gruppe(e0,(3.2,-2.6,.5));e.rotation_euler=(0,math.pi/2,.22)
    e=gruppe(set(),(0,0,0));radierer((-10.5,-6.6,0),.35);K=((1.0,-27,30),(.4,-.2,0),50)
elif was=='szene2':
    e=g(lambda:brett_ks(((1,4,'#1F66B5'),(3,1,'#F08A2C'),(6,1,'#F08A2C'),(6,5,'#F08A2C'),(3,5,'#F08A2C'),(8,3,'#2AA198'))),(-.6,.2,0),.1,1.75)
    for i,(x,y,f) in enumerate(((11.6,-5.6,'#1F66B5'),(13.0,-4.4,'#F08A2C'),(12.6,-6.6,'#2AA198'))):
        a=set(bpy.data.objects);nadel(0,0,f,1.9);e=gruppe(a,(x,y,.6),0,1.5);e.rotation_euler=(0,math.pi/2,1.0+i*1.3)
    K=((.6,-26,27),(.4,-.3,0),44)
else:
    g(falter,(-7.4,1.6,0),.2,1.3);e=g(lambda:drachen(False),(5.0,3.4,.1),-.5,1.15);g(lambda:bordüre(4),(4.6,-7.0,0),-.04,.98)
    m=[mat('v%d'%i,f,.5) for i,f in enumerate(('#7C5CC4','#8DB9EA'))]
    prisma([(-12.6,-9.0),(-7.6,-9.0),(-5.8,-6.0),(-10.8,-6.0)],.35,m[0],bev=.05);prisma([(9.6,-2.6),(14.8,-2.6),(13.2,.9),(10.8,.9)],.35,m[1],bev=.05)
    K=((.4,-27,29),(.6,-1.0,0),41)
if szene:
    licht((-15,-6,20),(0,0,1),5200,5,'#FFF3E2');licht((16,-10,14),(0,0,1),1500,12,'#DDEBFF');licht((0,14,16),(0,0,1),900,10);kamera(*K)
else:
    if rz:gruppe(v0,rz=rz)
    licht((-G,-G*.9,G*1.9),(0,0,Z),G*G*12,G*.5,'#FFF5E8');licht((G*1.5,-G*.6,G*.9),(0,0,Z),G*G*4,G*1.1,'#DCEBFF');licht((0,G*1.3,G*1.5),(0,0,Z),G*G*4,G)
    D=G*2.55;w=math.radians(wk);kamera((0,-D*math.cos(w),Z+D*math.sin(w)),(0,0,Z),76)
rendern(f'/home/claude/render/geo/{was}.png')
