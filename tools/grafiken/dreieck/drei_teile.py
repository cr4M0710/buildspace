from geo_teile import *
def uhr():
    a=set(bpy.data.objects);b=mat('ur','#1F5FA8',.3,Coat_Weight=.5);zyl(4.6,.8,b,bev=.22,seg=6);zyl(4.2,.05,mat('uw','#FFFFFF',.5),loc=(0,0,.8))
    s=4.12;pts=kreis(s,96);me=bpy.data.meshes.new('uz');me.from_pydata([(x,y,.862) for x,y in pts],[],[tuple(range(96))]);u=me.uv_layers.new()
    for l in me.loops:
        x,y=pts[l.vertex_index];u.data[l.index].uv=(.5+x/s/2,.5+y/s/2)
    o=bpy.data.objects.new('uz',me);bpy.context.collection.objects.link(o);me.materials.append(bildmat('ub','drei_uhr.png',.5))
    n=mat('un','#1B2F4A',.35);r=mat('uo','#F08A2C',.35)
    def zeiger(w,l,br,m,z):
        w=math.radians(w);prisma([(-br,-.5),(br,-.5),(br*.5,l),(-br*.5,l)],.09,m,bev=.03,loc=(0,0,z),rot=-w)
    zeiger(60,2.1,.17,r,.92);zeiger(0,3.3,.12,n,1.04);zyl(.27,.3,n,bev=.05,loc=(0,0,.9))
    e=gruppe(a,(0,0,4.55));e.rotation_euler=(math.radians(72),0,0)
def ring(R,r,m,loc,sk=(1,1,1),rot=0):
    bpy.ops.mesh.primitive_torus_add(major_radius=R,minor_radius=r,major_segments=96,minor_segments=24,location=loc,rotation=(0,0,rot));o=bpy.context.object;o.scale=sk;o.data.materials.append(m)
    for p in o.data.polygons:p.use_smooth=True
    return o
def schere(w=25):
    s=mat('ss','#C4CCD6',.2,Metallic=1.0);g=mat('sg','#F08A2C',.35,Coat_Weight=.4)
    for v in(1,-1):
        a=set(bpy.data.objects);prisma([(x*v,y) for x,y in((-.42,-1.6),(.42,-1.2),(.36,3.2),(-.05,5.6),(-.36,3.0))][::v],.16,s,bev=.03,seg=2)
        prisma([(x*v,y) for x,y in((-.42,-1.0),(.42,-1.0),(.95,-2.9),(.35,-3.0))][::v],.42,g,bev=.12,loc=(0,0,-.12));ring(1.05,.27,g,(1.15*v,-3.9,.1),(1,1.3,1),-.18*v)
        gruppe(a,(0,0,.32+(.17 if v>0 else 0)),math.radians(w)*v)
    zyl(.3,.2,mat('sn','#5B6675',.3,Metallic=1.0),bev=.05,loc=(0,0,.62))
def regal():
    h=mat('rh','#D9A566',.55,bump=.12,bscale=5);b=mat('rb','#2F74C8',.4);a=set(bpy.data.objects)
    for z in(1.2,5.0):quader(11.5,2.6,.42,h,bev=.07,loc=(0,0,z))
    for x in(-4.9,4.9):quader(.42,2.4,7.2,h,bev=.07,loc=(x,0,0))
    stab3((-2.3,-1.42,.2),(2.6,-1.42,6.6),.2,b,n=32)
    for x,y,f in((3.4,1.62,'#E9607A'),(-3.4,5.42,'#2AA198')):zyl(.75,1.5,mat('rt'+f,f,.4),bev=.08,loc=(x,.1,y))
def ecken():
    """Dreieck aus Papier mit abgerissenen Ecken, darunter liegen die Ecken zusammen"""
    A,B,C=(-4.6,0),(4.2,0),(-1.4,4.9);m=mat('ep','#8FB6E6',.8);F=['#2F74C8','#F08A2C','#2AA198'];random.seed(4)
    def w(p,q):return math.atan2(q[1]-p[1],q[0]-p[0])
    P=[A,B,C];S=[];r=2.15
    for i in range(3):
        p,q,s=P[i],P[(i+1)%3],P[(i+2)%3];a0=w(p,q);a1=w(p,s)
        if a1<a0:a1+=2*math.pi
        S.append((a0,a1))
    rand=[[r*(1+random.uniform(-.09,.09)) for _ in range(9)] for _ in range(3)]
    koerp=[]
    for i,(a0,a1) in enumerate(S):
        p=P[i];ps=[(p[0]+rand[i][k]*math.cos(a0+(a1-a0)*k/8),p[1]+rand[i][k]*math.sin(a0+(a1-a0)*k/8)) for k in range(9)];koerp+=ps[::-1]
    # Rest des Dreiecks: Reihenfolge A-Ecke, B-Ecke, C-Ecke gegen den Uhrzeigersinn
    prisma(koerp,.12,m,bev=.02,seg=2,loc=(0,1.0,0));z=0
    quader(9.4,.07,.03,mat('el','#1B2F4A',.6),loc=(-.2,-3.0,0));lauf=0
    for i,(a0,a1) in enumerate(S):
        sp=a1-a0;ps=[(0,0)]+[(rand[i][k]*1.02*math.cos(lauf+sp*k/8),rand[i][k]*1.02*math.sin(lauf+sp*k/8)) for k in range(9)];mi=lauf+sp/2;prisma(ps,.14,mat('ee%d'%i,F[i],.7),bev=.02,seg=2,loc=(-.2+.07*math.cos(mi),-2.93+.07*math.sin(mi),.03));lauf+=sp
        p=P[i];ps=[(0,0)]
def warn():
    a=set(bpy.data.objects);r=mat('wr','#D9362B',.25,Coat_Weight=.7);o=mat('wo','#F08A2C',.4)
    def drei(R):return [(R*math.cos(math.radians(90+120*i)),R*math.sin(math.radians(90+120*i))) for i in range(3)]
    def rahmen(R,Q,h,m,z):
        A,B=drei(R),drei(Q)
        for i in range(3):j=(i+1)%3;prisma([A[i],A[j],B[j],B[i]],h,m,bev=.0,loc=(0,0,z))
    rahmen(5.3,3.6,.4,r,0);rahmen(3.6,2.5,.3,o,.02)
    e=gruppe(a,(0,.2,2.75));e.rotation_euler=(math.radians(80),0,0);k=mat('wk','#39434F',.5)
    for s in(-1,1):stab3((s*3.2,.15,.18),(s*2.0,2.6,.18),.16,k);stab3((s*3.2,.15,.18),(s*3.6,-2.3,.18),.16,k)
def zirkel():
    s=mat('zs','#C4CCD6',.2,Metallic=1.0);b=mat('zb','#1F5FA8',.3,Coat_Weight=.5);K=(0,0,8.2);A=(-2.0,0,.05);B=(2.2,0,.5)
    stab3(K,(-1.85,0,.8),.2,s,32);stab3((-1.85,0,.8),A,.06,s,16);stab3(K,(2.0,0,1.5),.2,s,32);stab3((1.62,0,2.6),(2.2,0,.42),.27,mat('zm','#F08A2C',.4),32);stab3((2.18,0,.5),(2.26,0,.06),.1,mat('zc','#2B2F38',.5),16)
    kugel(.52,b,K,seg=48);zyl(.24,1.3,b,bev=.06,loc=(0,0,8.4));o=zyl(.5,.9,b,bev=.08);o.rotation_euler=(math.pi/2,0,0);o.location=(0,.45,8.2)
    c=bpy.data.curves.new('zk','CURVE');c.dimensions='3D';c.bevel_depth=.05;p=c.splines.new('POLY');n=70;p.points.add(n)
    for i in range(n+1):
        w=math.radians(-120+i*2.0+0);p.points[i].co=(-2.0+4.26*math.cos(w),4.26*math.sin(w),.04,1)
    o=bpy.data.objects.new('zk',c);bpy.context.collection.objects.link(o);c.materials.append(mat('zl','#1F66B5',.5))
def zelt():
    f=mat('zf','#F08A2C',.6);g=mat('zg','#FFB765',.6);h=mat('zh','#D9A566',.5);i=mat('zi','#22395A',.8);A,B,C=(-4,0),(4,0),(0,5.2);t=6.5
    quader(13,12,.3,mat('zr','#7DBB62',.9,bump=.3,bscale=16),bev=.12,loc=(0,-.4,-.28))
    for s,m in((-1,f),(1,g)):
        v=[(s*4,-t/2,0),(s*4,t/2,0),(0,t/2,5.2),(0,-t/2,5.2)];o=obj('zw%d'%s,v,[(0,1,2,3)],m);q=o.modifiers.new('d','SOLIDIFY');q.thickness=.1
    o=obj('zb',[(-4,t/2-.05,0),(4,t/2-.05,0),(0,t/2-.05,5.2)],[(0,1,2)],i);stab3((0,-t/2-.02,0),(0,-t/2-.02,5.7),.13,h);stab3((0,t/2,0),(0,t/2,5.7),.13,h)
    for s in(-1,1):stab3((0,-t/2,5.5),(s*1.2,-t/2-3.0,.05),.035,mat('zs%d'%s,'#FFFFFF',.6),12)
def tisch(farbe='#D9A566'):
    m=mat('tt'+farbe,farbe,.45,bump=.08,bscale=5);s=mat('ts','#8FA0B3',.3,Metallic=.8);P=[(-5.2,-2.4),(5.2,-2.4),(2.6,2.4),(-2.6,2.4)];prisma(P,.38,m,bev=.09,loc=(0,0,4.0));k=mat('tk','#22395A',.5)
    for x,y in((-4.0,-1.8),(4.0,-1.8),(2.2,1.8),(-2.2,1.8)):zyl(.17,4.0,s,n=32,loc=(x,y,0));zyl(.24,.2,k,n=32,loc=(x,y,0))
def viertel():
    """viermal dasselbe Viereck um einen Punkt: 360 Grad"""
    Q=[(0,0),(4.6,.0),(3.0,2.5),(-.9,3.3)];F=['#2F74C8','#F08A2C','#2AA198','#FFD067'];lauf=0
    def ww(i):
        p,q,r=Q[i],Q[(i+1)%4],Q[(i-1)%4];a=math.atan2(q[1]-p[1],q[0]-p[0]);b=math.atan2(r[1]-p[1],r[0]-p[0]);return a,(b-a)%(2*math.pi)
    for i in range(4):
        a,s=ww(i);c,n=math.cos(lauf-a),math.sin(lauf-a);p=Q[i];mi=lauf+s/2
        prisma([((x-p[0])*c-(y-p[1])*n,(x-p[0])*n+(y-p[1])*c) for x,y in Q],.34,mat('v4%d'%i,F[i],.55),bev=.05,loc=(.06*math.cos(mi),.06*math.sin(mi),0));lauf+=s
def flocke(f='#8DB9EA',s=1):
    m=mat('fl',f,.2,Coat_Weight=.6);lage=[0]
    for i in range(6):
        w=math.radians(60*i);u=lambda x,y:((x*math.cos(w)-y*math.sin(w))*s,(x*math.sin(w)+y*math.cos(w))*s)
        def b(a,c,d):
            a,c=Vector(u(*a)),Vector(u(*c));q=c-a;lage[0]+=1;o=quader(q.length+d*s,d*s,(.42-.004*lage[0])*s,m,bev=.07*s,rot=math.atan2(q.y,q.x));o.location=((a.x+c.x)/2,(a.y+c.y)/2,0)
        b((0,0),(5,0),.55)
        for x,l in((2.1,1.0),(3.5,1.25)):
            for v in(1,-1):b((x,0),(x+l*.8,v*l),.42)
    zyl(1.0*s,.5*s,m,n=6,bev=.08*s)
