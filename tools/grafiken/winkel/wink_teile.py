from drei_teile import *
def rund(R,h,bild,rand,loc=(0,0,0),rm='r'):
    zyl(R,h,mat('rr'+rand,rand,.3,Coat_Weight=.5),bev=.15,seg=5,loc=loc);s=R*.93;pts=kreis(s,128);me=bpy.data.meshes.new('ru');z=loc[2]+h+.012;me.from_pydata([(loc[0]+x,loc[1]+y,z) for x,y in pts],[],[tuple(range(128))]);u=me.uv_layers.new()
    for l in me.loops:
        x,y=pts[l.vertex_index];u.data[l.index].uv=(.5+x/s/2,.5+y/s/2)
    o=bpy.data.objects.new('ru',me);bpy.context.collection.objects.link(o);me.materials.append(bildmat('rb'+bild,bild,.5));return z
def kompass():
    z=rund(4.4,.9,'wink_kompass.png','#D9A24A')
    r=mat('kr','#D9362B',.3,Coat_Weight=.4);g=mat('kg','#5B6675',.35)
    a=set(bpy.data.objects);prisma([(-.34,0),(.34,0),(0,2.5)],.12,r,bev=.03,loc=(0,0,z+.18));prisma([(.34,0),(-.34,0),(0,-2.5)],.12,g,bev=.03,loc=(0,0,z+.18));zyl(.3,.42,mat('km','#D9A24A',.2,Metallic=.8),bev=.06,loc=(0,0,z));return gruppe(a,(0,0,0),0)
def scheibe(w=120):
    """weiße Skala, darüber farbiger Sektor"""
    z=rund(4.4,.3,'wink_scheibe.png','#2F74C8');n=60;R=2.75
    prisma([(0,0)]+[(R*math.sin(math.radians(w*k/n)),R*math.cos(math.radians(w*k/n))) for k in range(n,-1,-1)],.07,mat('sc','#F08A2C',.6),bev=0,loc=(0,0,z+.03));zyl(.16,.14,mat('sm','#1B2F4A',.4),bev=.03,loc=(0,0,z+.05))
def laptop(w=112):
    g=mat('lg','#C9D1DC',.28,Metallic=.7);t=mat('lt','#2B3647',.55);quader(9,6.2,.34,g,bev=.14,loc=(0,-3.1,0));quader(7.9,3.0,.03,t,bev=.05,loc=(0,-2.0,.335));quader(2.5,1.5,.02,mat('lp','#AEB9C8',.4),bev=.03,loc=(0,-4.9,.335))
    k=mat('lk','#46546A',.5)
    for i in range(4):
        for j in range(12):quader(.54,.56,.06,k,bev=.03,loc=(-3.6+j*.655,-3.05+i*.7,.36))
    a=set(bpy.data.objects);quader(9,.2,6.0,g,bev=.08,loc=(0,0,0));s=4.25;tafel((-s,-.115,.3),(s,-.115,.3),(s,-.115,5.6),(-s,-.115,5.6),bildmat('ls','wink_schirm.png',.35));e=gruppe(a,(0,.05,.34));e.rotation_euler=(math.radians(-(w-90)),0,0)
def faecher(w=150,n=9):
    F=['#2F74C8','#5B9BE6'];b=mat('fb','#D9A566',.5);st=w/n;R=6.4
    for i in range(n):
        a0=math.radians(90-w/2+i*st);m=math.radians(90-w/2+(i+.5)*st);a1=math.radians(90-w/2+(i+1)*st);r0=2.2
        v=[(r0*math.cos(a0),r0*math.sin(a0),.12),(R*math.cos(a0),R*math.sin(a0),.12),(R*1.0*math.cos(m),R*1.0*math.sin(m),.62),(r0*math.cos(m),r0*math.sin(m),.3),(r0*math.cos(a1),r0*math.sin(a1),.12),(R*math.cos(a1),R*math.sin(a1),.12)]
        o=obj('fa%d'%i,v,[(0,1,2,3)],mat('f0',F[0],.7));q=o.modifiers.new('d','SOLIDIFY');q.thickness=.05
        o=obj('fc%d'%i,v,[(3,2,5,4)],mat('f1',F[1],.7));q=o.modifiers.new('d','SOLIDIFY');q.thickness=.05
    for i in range(n+1):
        a0=math.radians(90-w/2+i*st);d=.42 if i in(0,n) else .16;c,s=math.cos(a0),math.sin(a0);L=R+.05 if i in(0,n) else 2.5;prisma([(s*d/2,-c*d/2),(L*c+s*d/2,L*s-c*d/2),(L*c-s*d/2,L*s+c*d/2),(-s*d/2,c*d/2)],.09,b,bev=.02,loc=(0,0,.04+i*.012))
    zyl(.3,.34,mat('fn','#1B2F4A',.3),bev=.06)
def rampe():
    h=mat('ra','#D9A566',.5,bump=.1,bscale=5);b=mat('rk','#2F74C8',.45);L,H=10,4.2;a=set(bpy.data.objects);prisma([(-5,0),(5,0),(5,H)],5,h,bev=.05);e=gruppe(a,(0,2.5,0));e.rotation_euler=(math.pi/2,0,0)
    w=math.atan2(H,L);a=set(bpy.data.objects);quader(3.4,1.1,.14,b,bev=.06,loc=(0,0,.52))
    for x in(-1.15,1.15):
        for y in(-.5,.5):o=zyl(.27,.24,mat('rw','#F08A2C',.4),bev=.05);o.rotation_euler=(math.pi/2,0,0);o.location=(x,y+.12,.27)
        quader(.3,.8,.2,mat('ra2','#8FA0B3',.3,Metallic=.9),loc=(x,0,.32))
    e=gruppe(a,(.8,0,(.8+5)*H/L+.02));e.rotation_euler=(0,-w,0)
def billard():
    f=mat('bf','#1F8A5B',.85,bump=.15,bscale=30);h=mat('bh','#8A5530',.4,Coat_Weight=.5);quader(12,8,.5,f,bev=.05);
    for x,y,bx,by in((0,4.4,13.6,.8),(0,-4.4,13.6,.8),(6.4,0,.8,8),(-6.4,0,.8,8)):quader(bx,by,1.05,h,bev=.12,loc=(x,y,0))
    kugel(.62,mat('bw','#FFFFFF',.12,Coat_Weight=1),(-3.6,-1.6,1.12),seg=48);kugel(.62,mat('bo','#F08A2C',.12,Coat_Weight=1),(3.4,-1.2,1.12),seg=48)
    w=mat('bl','#FFFFFF',.6);A,B,C=(-2.9,-.72),(0,3.95),(2.8,-.4)
    for p,q in((A,B),(B,C)):
        v=Vector((q[0]-p[0],q[1]-p[1]));n=int(v.length/.62)
        for i in range(n):
            a=(p[0]+v.x*(i+.1)/n,p[1]+v.y*(i+.1)/n);b=(p[0]+v.x*(i+.62)/n,p[1]+v.y*(i+.62)/n);stab3((*a,.53),(*b,.53),.055,w,12)
def pizza():
    k=mat('pk','#D99A4E',.8,bump=.4,bscale=6);c=mat('pc','#F6C65B',.6,bump=.35,bscale=5);t=mat('pt','#C8452F',.55);g=mat('pg','#4E9A4A',.7);random.seed(3);R=4.6;n=8
    zyl(5.6,.18,mat('pb','#E7C08C',.6),bev=.06)
    for i in range(n):
        m=math.radians(45*i+22.5);out=1.15 if i==1 else .07;dx,dy=out*math.cos(m),out*math.sin(m);a0,a1=math.radians(45*i),math.radians(45*(i+1));z=.18
        P=lambda r,q=14:[(0,0)]+[(r*math.cos(a0+(a1-a0)*j/q),r*math.sin(a0+(a1-a0)*j/q)) for j in range(q+1)]
        prisma(P(R),.26,k,bev=.05,seg=3,loc=(dx,dy,z));prisma(P(R*.88),.1,c,bev=.03,loc=(dx,dy,z+.25))
        ring=[(R*.94*math.cos(a0+.03+(a1-a0-.06)*j/9),R*.94*math.sin(a0+.03+(a1-a0-.06)*j/9)) for j in range(10)]
        for j in range(9):stab3((ring[j][0]+dx,ring[j][1]+dy,z+.3),(ring[j+1][0]+dx,ring[j+1][1]+dy,z+.3),.24,k,16)
        for r,o in((2.0,0),(3.25,-.42),(3.25,.42)):zyl(.44,.09,t,bev=.03,loc=(dx+r*math.cos(m+o*.5),dy+r*math.sin(m+o*.5),z+.33))
        for r,o in((2.7,.1),(1.35,-.1)):prisma([(-.2,-.08),(.2,-.08),(.12,.14),(-.12,.14)],.06,g,loc=(dx+r*math.cos(m+o),dy+r*math.sin(m+o),z+.36),rot=random.random()*6)
