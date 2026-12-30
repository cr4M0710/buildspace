from wink_teile import *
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
if was=='laptop':laptop();G=13.4;Z=2.9;wk=14;rz=.62
elif was=='faecher':faecher();G=14.2;Z=.2;wk=62;gruppe(v0,(0,-3.6,0))
elif was=='rampe':rampe();G=13.4;Z=2.0;wk=16;rz=.36
elif was=='billard':billard();G=16.4;Z=.4;wk=56;rz=.12
elif was=='kompass':
    e=kompass();e.rotation_euler=(0,0,0);G=11.4;Z=.5;wk=56;rz=.0
elif was=='pizza':pizza();G=13.6;Z=.2;wk=54;rz=.1
elif was=='scheibe':scheibe();G=11.4;Z=.1;wk=60;rz=.0
elif was=='szene1':
    papier();g(scheibe,(-7.2,-.6,.03),.0,1.12);g(laptop,(5.2,5.4,.03),-.28,.98);s0=set(bpy.data.objects);stift(9,mat('lf','#F08A2C',.3));e=gruppe(s0,(.6,-6.6,.5));e.rotation_euler=(0,math.pi/2,.16);K=((.2,-29,22),(.2,.2,1.4),43)
elif was=='szene2':
    papier();a=set(bpy.data.objects);winkel(130,9);geodr((0,0,0),0,1.0);gruppe(a,(-5.6,-3.6,0),.04);g(rampe,(9.4,3.6,.03),-.3,.86);s0=set(bpy.data.objects);stift(9,mat('lf','#2F74C8',.3));e=gruppe(s0,(2.4,-7.4,.5));e.rotation_euler=(0,math.pi/2,.1);K=((.8,-28,24),(.8,.0,.6),45)
else:
    g(kompass,(-9.2,.8,0),.0,1.05);g(pizza,(1.6,3.2,0),.1,.95);from_uhr=set(bpy.data.objects);uhr();gruppe(from_uhr,(11.0,1.6,0),-.3,.92);g(lambda:prisma([(0,0)]+[(3.4*math.cos(math.radians(k*6)),3.4*math.sin(math.radians(k*6))) for k in range(11)],.32,mat('kt','#2AA198',.5),bev=.05),(-1.4,-7.2,0),.2);g(lambda:prisma([(0,0)]+[(3.0*math.cos(math.radians(k*10)),3.0*math.sin(math.radians(k*10))) for k in range(13)],.32,mat('kt2','#7C5CC4',.5),bev=.05),(7.0,-7.0,0),.1);K=((.8,-31,22),(.8,-.6,1.6),43)
if szene:
    licht((-15,-6,20),(0,0,1),5200,5,'#FFF3E2');licht((16,-10,14),(0,0,1),1500,12,'#DDEBFF');licht((0,14,16),(0,0,1),900,10);kamera(*K)
else:
    if rz:gruppe(v0,rz=rz)
    licht((-G,-G*.9,G*1.9),(0,0,Z),G*G*12,G*.5,'#FFF5E8');licht((G*1.5,-G*.6,G*.9),(0,0,Z),G*G*4,G*1.1,'#DCEBFF');licht((0,G*1.3,G*1.5),(0,0,Z),G*G*4,G)
    D=G*2.55;w=math.radians(wk);kamera((0,-D*math.cos(w),Z+D*math.sin(w)),(0,0,Z),76)
rendern(f'/home/claude/render/wink/{was}.png')
