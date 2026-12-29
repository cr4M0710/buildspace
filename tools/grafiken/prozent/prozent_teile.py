from bruch_teile import *
def ei(m,loc):
    p=[(0,-1.0)]+[(.78*math.sin(t)*(1-.13*(-math.cos(t))),-math.cos(t)*1.03) for t in [math.pi*i/28 for i in range(1,28)]]+[(0,1.03)]
    o=dreh(p,m,n=64);o.location=loc;return o
def eier():
    k=mat('kart','#8FA3B8',.9,bump=.7,bscale=5);w=mat('weiss','#FBF3E6',.45,bump=.1,bscale=9);b=mat('braun','#C47B45',.45,bump=.1,bscale=9)
    quader(10.4,4.5,.5,k,bev=.18)
    for i in range(5):
        for j in range(2):
            x,y=(i-2)*2,(j-.5)*2.02
            o=dreh([(.45,.4),(.98,1.25),(.9,1.3),(.4,.45)],k,n=48);o.location=(x,y,0)
            ei(b if (i,j) in((3,0),(4,0),(4,1)) else w,(x,y,1.5))
def feld():
    p=mat('pl','#FFFFFF',.4);a=mat('fa','#A9CBF2',.35);o=mat('fo','#F08A2C',.35);quader(10.9,10.9,.35,p,bev=.12)
    for i in range(10):
        for j in range(10):quader(.92,.92,.6,o if i<5 and j<5 else a,bev=.1,loc=((i-4.5)*1.03,(j-4.5)*1.03,.35))
def rohr(r,x0,x1,m,d=0,bev=0):
    o=zyl(r,x1-x0,m,bev=bev);o.rotation_euler=(0,math.pi/2,0);o.location=(x0,0,0);return o
def akku():
    me=mat('mm','#8A95A5',.3,Metallic=1.0);g=mat('gr','#3DBB6E',.25);h=mat('hg','#E9EFF6',.3);z=2.35
    for o in[rohr(2.1,-5.6,-5.1,me,bev=.12),rohr(2.1,4.9,5.4,me,bev=.12),rohr(.85,5.4,6.1,me,bev=.12)]:o.location.z=z
    for i in range(4):
        x=-5+i*2.48;o=rohr(1.88,x+.08,x+2.4,g if i<3 else h,bev=.16);o.location.z=z
    o=dreh([(2.02,0),(2.12,0),(2.12,10),(2.02,10),(2.02,0)],GL());o.rotation_euler=(0,math.pi/2,0);o.location=(-5.1,0,z)
    s=mat('st','#46566B',.5)
    for x in(-3.6,3.5):quader(.9,3,.55,s,bev=.1,loc=(x,0,0))
def kaese():
    br=mat('kb','#C08A57',.6,bump=.3,bscale=2);k=mat('ka','#FFEBA6',.5,bump=.25,bscale=3);r=mat('kr','#F0B43C',.6,bump=.4,bscale=3)
    zyl(5.6,.35,br,bev=.12)
    a0,a1=-math.pi*.72,-math.pi*.22;prisma(sektor(0,4.55,a0,a1),2.5,k,bev=.04,loc=(0,0,.36));prisma(sektor(4.5,4.72,a0,a1),2.52,r,bev=.05,loc=(0,0,.35));prisma(sektor(0,4.7,a0,a1),.1,r,bev=.03,loc=(0,0,2.85))
    ln=mat('ln','#8A5A30',.8)
    bogen(4.7,a1,a0+2*math.pi,.36,.045,ln,n=90)
    for a in(a1+math.pi/2,a1+math.pi):
        o=quader(4.7,.09,.03,ln);o.rotation_euler=(0,0,a);o.location=(2.35*math.cos(a),2.35*math.sin(a),.35)
def murmeln():
    h=mat('ho','#C99762',.55,bump=.35,bscale=2);b=mat('bl','#1F66B5',.05,Coat_Weight=1.0);o_=mat('or','#F6B04C',.05,Coat_Weight=1.0)
    A,B_=10.6,8.6;quader(A,B_,.35,h,bev=.08)
    for x,y,a,b2 in((0,B_/2,A+.4,.4),(0,-B_/2,A+.4,.4),(A/2,0,.4,B_),(-A/2,0,.4,B_)):quader(a,b2,1.0,h,bev=.1,loc=(x,y,0))
    for i in range(5):
        for j in range(4):kugel(.88,b if i<2 else o_,((i-2)*2,(j-1.5)*2,1.24),seg=72)
def schild():
    m=bildmat('sch','schild.png',.45);w=mat('ra','#F6B73C',.45);L,H=9,5.4
    pts=[(-L/2+1.1,-H/2),(L/2,-H/2),(L/2,H/2),(-L/2+1.1,H/2),(-L/2,H/2-1.3),(-L/2,-H/2+1.3)];prisma(pts,.22,w,bev=.05)
    me=bpy.data.meshes.new('t');me.from_pydata([(x,y,.226) for x,y in pts],[],[tuple(range(6))]);u=me.uv_layers.new()
    for i,(x,y) in enumerate(pts):u.data[i].uv=((x+L/2)/L,(y+H/2)/H)
    o=bpy.data.objects.new('t',me);bpy.context.collection.objects.link(o);me.materials.append(m)
    r=mat('ri','#8A95A5',.25,Metallic=1.0);bpy.ops.mesh.primitive_torus_add(major_radius=.42,minor_radius=.1,location=(-L/2+.95,0,.25),major_segments=64);bpy.context.object.data.materials.append(r)
    for p in bpy.context.object.data.polygons:p.use_smooth=True
    l=mat('lo','#22395A',.8);o=zyl(.33,.03,l);o.location=(-L/2+.95,0,.228)
    bogen(2.1,math.pi*.05,math.pi*1.25,.3,.07,mat('fa','#C73E37',.7),loc=(-L/2-1.05,.35,0),n=60)
def blatt(m,x,z,rz,l):
    n=14;v=[];f=[]
    for i in range(n+1):
        t=i/n;w=.42*l*math.sin(math.pi*t**.8)*(.55);y=l*t;h=.55*l*t-.62*l*t*t
        v+=[(-w,y,h+.1*w),(0,y,h-.03),(w,y,h+.1*w)]
    for i in range(n):
        for j in range(2):f.append((3*i+j,3*i+j+1,3*i+j+4,3*i+j+3))
    o=obj('bl',v,f,m,smooth=True);o.modifiers.clear();s=o.modifiers.new('s','SOLIDIFY');s.thickness=.05;o.location=(x,0,z);o.rotation_euler=(0,0,rz);return o
def pflanze(h,farbe):
    # Gesamthöhe h (Topf 2,2)
    t=mat('topf'+farbe,farbe,.5);e=mat('erde','#4A3325',.95,bump=1,bscale=5);g=mat('gn','#3F9A4C',.45);s=mat('stl','#5FA64F',.5)
    dreh([(0,0),(1.05,0),(1.45,1.85),(1.6,1.85),(1.6,2.25),(1.35,2.25),(1.3,1.95),(0,1.95)],t);o=zyl(1.31,.1,e);o.location=(0,0,1.92)
    o=zyl(.1,h-2.6,s,n=24);o.location=(0,0,2)
    k=max(3,round((h-2.6)/.62))
    for i in range(k):
        z=2.55+(h-3.35)*i/(k-1);l=1.75*(1-.45*i/(k-1));blatt(g,0,z,2.4*i,l);blatt(g,0,z,2.4*i+math.pi,l)
    for i in range(3):
        o=blatt(g,0,h-.72,2.1*i+.4,.8);o.rotation_euler=(.75,0,2.1*i+.4)
def stab():
    m=bildmat('stb','stab.png',.5);h=mat('stn','#F2CC82',.5);q=1.5;H=13.0*.8;z=-.4;quader(q,.18,H,h,bev=.03,loc=(0,0,z));tafel((-q/2,-.1,z),(q/2,-.1,z),(q/2,-.1,H+z),(-q/2,-.1,H+z),m)
