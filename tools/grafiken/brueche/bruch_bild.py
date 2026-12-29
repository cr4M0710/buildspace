from bruch_teile import *
was=sys.argv[1];q=float(sys.argv[2]);szene=was.startswith('szene')
if szene:
    s=neu(int(1600*q),int(1000*q),spp=int(30+34*q),welt='#EAF2FC',ws=.55);boden(mat('t','#D5E3F4',.75),g=90)
else:
    s=neu(int(900*q),int(900*q),spp=int(48+48*q),transparent=True,welt='#F2F7FF',ws=.75);boden(None,fang=True)
s.cycles.max_bounces=16;s.cycles.transmission_bounces=16;s.render.film_transparent and setattr(s.cycles,'film_transparent_glass',False)
G,Z,wk,rz=13,.8,38,0;v0=set(bpy.data.objects)
if was=='pizza':pizza();G=11
elif was=='pizza2':pizza(weg=5);G=11.6
elif was=='schoko':
    schoko();[setattr(o,'location',(o.location.x-4.4,o.location.y,o.location.z)) for o in bpy.data.objects if o not in v0];G=10.4;rz=.42;Z=.3
elif was=='messbecher':messbecher();G=10.4;Z=3.9;wk=13
elif was=='glaeser':
    a=set(bpy.data.objects);trinkglas(.5,'#FF9A2E');gruppe(a,(-2.25,0,0));a=set(bpy.data.objects);trinkglas(2/3,'#E8455A');gruppe(a,(2.25,0,0));G=8.4;Z=2.5;wk=14
elif was=='torte':torte(['s','s','e','e',None,'s']);G=12.2;Z=2;wk=30;rz=-.15
elif was=='blech':blech();G=13.4;Z=.4;wk=42;rz=.3
elif was=='krug':
    a=set(bpy.data.objects);messbecher(.75,'#FFC93A',links=True);gruppe(a,(-3.1,0,0),rz=.1)
    for x,y in((2.0,1.6),(3.9,-.6),(1.4,-2.1)):
        a=set(bpy.data.objects);glasbecher(1.2,1.45,3.6,.09,GL());gruppe(a,(x,y,0))
    G=14.5;Z=3.2;wk=17
elif was=='lineal':
    L=bildmat('l','lineal10.png',.35);quader(11,2.2,.28,mat('k','#F2CC82',.4),bev=.05,loc=(0,-1.3,0));tafel((-5.47,-2.37,.286),(5.47,-2.37,.286),(5.47,-.23,.286),(-5.47,-.23,.286),L)
    a=set(bpy.data.objects);stift(7,mat('st','#3F86D6',.3));e=gruppe(a,(-5,.4,.4));e.rotation_euler=(0,math.pi/2,0);G=10.4;Z=.2;wk=48
elif was=='szene1':
    a=set(bpy.data.objects);pizza();gruppe(a,(-5.2,-1.2,0),rz=.45)
    a=set(bpy.data.objects);messbecher();gruppe(a,(5.2,1.6,0),rz=.12)
elif was=='szene2':
    a=set(bpy.data.objects);schoko();gruppe(a,(-9.6,-2.2,0),rz=.16)
    a=set(bpy.data.objects);trinkglas(.5,'#FF9A2E',5.6);gruppe(a,(3.3,.6,0),s=1.15);a=set(bpy.data.objects);trinkglas(2/3,'#E8455A',5.6);gruppe(a,(8.0,-.6,0),s=1.15)
else:
    a=set(bpy.data.objects);blech();gruppe(a,(-5.4,-2.2,0),rz=.14)
    a=set(bpy.data.objects);torte(['s','s','e','e',None,'s']);gruppe(a,(8.4,1.4,0),rz=-.25)
if szene:
    licht((-15,-6,20),(0,0,1),5200,5,'#FFF3E2');licht((16,-10,14),(0,0,1),1500,12,'#DDEBFF');licht((0,14,16),(0,0,1),900,10)
    kamera({'szene1':(.6,-31,19),'szene2':(.1,-31,18),'szene3':(.6,-35,23)}[was],{'szene1':(.6,-.4,2.6),'szene2':(.1,-.6,1.9),'szene3':(.6,-.4,1.2)}[was],50)
else:
    if rz:gruppe(v0,rz=rz)
    licht((-G,-G*.9,G*1.9),(0,0,Z),G*G*12,G*.5,'#FFF5E8');licht((G*1.5,-G*.6,G*.9),(0,0,Z),G*G*4,G*1.1,'#DCEBFF');licht((0,G*1.3,G*1.5),(0,0,Z),G*G*4,G)
    D=G*2.55;w=math.radians(wk);kamera((0,-D*math.cos(w),Z+D*math.sin(w)),(0,0,Z),76)
rendern(f'/home/claude/render/bruch/{was}.png')
