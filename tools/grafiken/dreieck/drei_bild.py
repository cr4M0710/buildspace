from drei_teile import *
was=sys.argv[1];q=float(sys.argv[2]);szene=was.startswith('szene')
if szene:
    s=neu(int(1600*q),int(1000*q),spp=int(30+34*q),welt='#EAF2FC',ws=.55);boden(mat('t','#D5E3F4',.75),g=90)
else:
    s=neu(int(900*q),int(900*q),spp=int(48+48*q),transparent=True,welt='#F2F7FF',ws=.75);boden(None,fang=True)
G,Z,wk,rz=13,.8,38,0;v0=set(bpy.data.objects)
def g(f,loc,rz=0,s=1):
    a=set(bpy.data.objects);f();return gruppe(a,loc,rz,s)
K=((.4,-34,24),(.4,.2,.4),52)
def papier(gd=True):
    b=mat('lb','#1F66B5',.6);n=mat('ln','#1B2F4A',.6);tafel((-20,-14,.02),(20,-14,.02),(20,14,.02),(-20,14,.02),bildmat('karo','karo.png',.8))
def geodr(loc,rz,s=1):
    a=set(bpy.data.objects);tafel((-8,0,.1),(8,0,.1),(8,8,.1),(-8,8,.1),alphabild('gd','geo_dreieck.png'));return gruppe(a,loc,rz,s)
def winkel(w,l,loc=(0,0)):
    n=mat('wn','#1B2F4A',.6);o=mat('wo2','#E07B1E',.6)
    for v in(0,w):stab3((loc[0],loc[1],.06),(loc[0]+l*math.cos(math.radians(v)),loc[1]+l*math.sin(math.radians(v)),.06),.09,n)
    kugel(.17,o,(loc[0],loc[1],.08),seg=24)
if was=='uhr':uhr();G=12.6;Z=4.4;wk=9;rz=.38
elif was=='geodreieck':
    quader(17.5,12,.12,mat('bl','#FFFFFF',.8),bev=.03,loc=(0,2.6,0));a=set(bpy.data.objects);winkel(50,8.2);geodr((0,0,.12),0,.92);gruppe(a,(0,-1.2,.1));G=14.6;Z=.2;wk=58;rz=.12;s0=set(bpy.data.objects);stift(6.5,mat('lf','#F08A2C',.3));e=gruppe(s0,(1.0,-2.6,.55));e.rotation_euler=(0,math.pi/2,.08)
elif was=='schere':schere();G=13.0;Z=.3;wk=60;rz=-.5
elif was=='regal':regal();G=13.2;Z=3.6;wk=12;rz=.3
elif was=='ecken':ecken();G=11.4;Z=.9;wk=62;rz=.08
elif was=='warndreieck':warn();G=12.4;Z=3.0;wk=16;rz=.36
elif was=='zirkel':zirkel();G=12.6;Z=4.2;wk=24;rz=.2
elif was=='zelt':zelt();G=15.6;Z=1.9;wk=18;rz=.42
elif was=='tisch':tisch();G=13.4;Z=2.6;wk=34;rz=.25
elif was=='viertel':viertel();G=12.8;Z=.1;wk=60;rz=.2
elif was=='flocke':flocke();G=13.2;Z=.2;wk=60;rz=.12
elif was=='szene1':
    papier();a=set(bpy.data.objects);winkel(50,11);geodr((0,0,0),0,1.05);gruppe(a,(-6.5,-3.2,0),.05);g(schere,(10.2,1.4,.02),-.55,1.0);s0=set(bpy.data.objects);stift(9,mat('lf','#F08A2C',.3));e=gruppe(s0,(-3.4,-7.2,.5));e.rotation_euler=(0,math.pi/2,.14);K=((1.0,-27,30),(1.0,.2,0),46)
elif was=='szene2':
    g(warn,(-9.4,3.6,0),.28,1.12);g(zelt,(3.4,4.8,.3),.42,.9);g(zirkel,(11.0,-1.6,0),.5,.84)
    for P,f,x,y,r in(([(-3,0),(3,0),(0,4.6)],'#2F74C8',-6.6,-7.8,.1),([(0,0),(5,0),(0,3.4)],'#2AA198',-1.2,-7.4,-.12),([(-3.4,0),(2,0),(3.6,2.6)],'#FFD067',7.0,-7.6,.05)):prisma(P,.32,mat('d'+f,f,.55),bev=.04,loc=(x,y,0),rot=r)
    K=((.8,-32,20),(.8,-.2,2.0),41)
else:
    g(tisch,(-8.0,3.4,0),.3,1.0);g(viertel,(4.4,4.2,0),.2,.95);g(flocke,(11.2,-2.6,0),.1,.66)
    for P,f,x,y,r in(([(-3,-1.6),(1.6,-1.6),(3,1.6),(-1.6,1.6)],'#7C5CC4',-9.6,-6.6,.06),([(0,-2.3),(2.9,0),(0,2.3),(-2.9,0)],'#F08A2C',-2.2,-6.4,.1),([(-2.6,-1.6),(2.6,-1.6),(2.6,1.6),(-2.6,1.6)],'#2F74C8',5.0,-6.7,-.12)):prisma(P,.32,mat('d'+f,f,.55),bev=.04,loc=(x,y,0),rot=r)
    K=((.4,-29,25),(.6,-.6,.4),42)
if szene:
    licht((-15,-6,20),(0,0,1),5200,5,'#FFF3E2');licht((16,-10,14),(0,0,1),1500,12,'#DDEBFF');licht((0,14,16),(0,0,1),900,10);kamera(*K)
else:
    if rz:gruppe(v0,rz=rz)
    licht((-G,-G*.9,G*1.9),(0,0,Z),G*G*12,G*.5,'#FFF5E8');licht((G*1.5,-G*.6,G*.9),(0,0,Z),G*G*4,G*1.1,'#DCEBFF');licht((0,G*1.3,G*1.5),(0,0,Z),G*G*4,G)
    D=G*2.55;w=math.radians(wk);kamera((0,-D*math.cos(w),Z+D*math.sin(w)),(0,0,Z),76)
rendern(f'/home/claude/render/drei/{was}.png')
