from strahl_teile import *
def ell(m,loc,sk,rot=(0,0,0)):
    o=kugel(1,m,(0,0,0),seg=96);o.scale=sk;o.location=loc;o.rotation_euler=rot;return o
def schwein():
    m=mat('schw','#F4A3B4',.28,Coat_Weight=.5);k=mat('schn','#E9879C',.35);s=mat('sch','#2B2F3A',.25)
    ell(m,(0,0,3.3),(3.5,2.65,2.6))
    for x in(-1.7,1.7):
        for y in(-1.25,1.25):o=zyl(.62,1.5,m,bev=.12,n=48);o.location=(x,y,0)
    o=zyl(.95,.9,k,bev=.16,n=64);o.rotation_euler=(0,math.pi/2,0);o.location=(3.05,0,3.2)
    for y in(-.33,.33):ell(s,(3.96,y,3.25),(.08,.15,.22))
    for y in(-1,1):
        ell(s,(2.72,y*1.18,4.25),(.2,.2,.24));o=spitz([(-.6,-.18),(.6,-.18),(.6,.18),(-.6,.18)],1.25,k,bev=.1);o.location=(1.75,y*1.35,5.2);o.rotation_euler=(-y*.35,.25,0)
    q=quader(1.7,.24,.12,s,bev=.04);q.location=(-.35,0,5.84)
    c=bpy.data.curves.new('sw','CURVE');c.dimensions='3D';c.bevel_depth=.13;p=c.splines.new('NURBS');P=[(-3.4,0,3.7),(-3.9,.1,4.0),(-4.1,.45,3.6),(-4.0,.1,3.3),(-4.3,-.25,3.7),(-4.6,0,4.1)];p.points.add(len(P)-1)
    for a,b in zip(p.points,P):a.co=(*b,1)
    p.use_endpoint_u=True;o=bpy.data.objects.new('sw',c);bpy.context.collection.objects.link(o);c.materials.append(k)
def spar():
    schwein();o0=set(bpy.data.objects);scheibe(.95,.2,'m1.png','#B9BDC4',(0,0,0),0);e=gruppe(o0,(-.35,0,6.55));e.rotation_euler=(math.pi/2,0,0)
def turm(n,x,y,r=1.35):
    random.seed(n)
    for i in range(n):scheibe(r,.3,'m1.png','#B9BDC4',(x+random.uniform(-.05,.05),y+random.uniform(-.05,.05),i*.305),random.uniform(-.5,.5))
def kalender():
    b=mat('kb','#22395A',.5);a=set(bpy.data.objects);quader(8.2,6.6,.22,b,bev=.06);quader(7.7,6.05,.12,mat('kp2','#FFFFFF',.7),loc=(0,0,.22));tafel((-3.8,-2.98,.35),(3.8,-2.98,.35),(3.8,2.98,.35),(-3.8,2.98,.35),bildmat('kk2','zins_kalender.png',.6))
    for i in range(9):
        bpy.ops.mesh.primitive_torus_add(major_radius=.3,minor_radius=.055,location=((i-4)*.82,3.25,.2),rotation=(0,math.pi/2,0));bpy.context.object.data.materials.append(mat('ri%d'%i,'#C9D0D9',.25,Metallic=1.0))
    e=gruppe(a,(0,0,3.25));e.rotation_euler=(math.radians(66),0,0);a=set(bpy.data.objects);quader(8.2,6.4,.2,b,bev=.06);e=gruppe(a,(0,2.55,3.05));e.rotation_euler=(math.radians(-66),0,0)
def kino():
    r=mat('kr','#D9483B',.6);b=mat('kf','#8DB9EA',.6);g=mat('kg','#22395A',.6)
    for j in range(4):
        quader(13.4,2.7,.9*(j)+.35,mat('st%d'%j,'#EFE3CF',.8),bev=.05,loc=(0,(j-1.5)*2.7,0));z=.9*j+.35
        for i in range(5):
            m=r if j*5+i<14 else b;x=(i-2)*2.5;y=(j-1.5)*2.7-.1
            quader(1.75,1.35,.55,m,bev=.16,loc=(x,y-.15,z+.35));quader(1.75,.45,1.95,m,bev=.18,loc=(x,y+.72,z+.35))
            for s in(-1,1):quader(.26,1.35,.95,g,bev=.08,loc=(x+s*1.02,y-.05,z))
