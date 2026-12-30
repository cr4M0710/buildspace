from zins_teile import *
def alphabild(n,p,r=.2):
    m=bildmat(n,p,r);t=[q for q in m.node_tree.nodes if q.type=='TEX_IMAGE'][0];m.node_tree.links.new(t.outputs['Alpha'],m.node_tree.nodes['Principled BSDF'].inputs['Alpha']);return m
def stab3(a,b,r,m,n=24):
    a,b=Vector(a),Vector(b);d=b-a;o=zyl(r,d.length,m,n=n);o.location=a;o.rotation_euler=d.to_track_quat('Z','Y').to_euler();return o
def leucht(n,f,s):
    m=mat(n,f,.4);p=m.node_tree.nodes['Principled BSDF'];p.inputs['Emission Color'].default_value=hexc(f);p.inputs['Emission Strength'].default_value=s;return m
def laser():
    k=mat('lk','#1F4F8F',.25,Metallic=.35,Coat_Weight=.5);s=mat('ls','#C9D0D9',.22,Metallic=1.0);l=leucht('ll','#FF2A20',3.2)
    def z(r,h,m,x,bev=.05):o=zyl(r,h,m,bev=bev,n=96);o.rotation_euler=(0,math.pi/2,0);o.location=(x,0,1.0);return o
    z(.72,5.4,k,-6.2);z(.76,.35,s,-6.5);z(.76,.3,s,-.95);z(.6,.7,s,-.7);o=zyl(.24,.16,mat('lt','#F08A2C',.4),bev=.05,n=48);o.location=(-2.6,0,1.68)
    z(.075,14,l,-.1,bev=0);kugel(.2,l,(.02,0,1.0),seg=32)
def gleise():
    h=mat('gh','#A8743F',.75,bump=.25,bscale=9);s=mat('gs','#B9C2CD',.25,Metallic=1.0)
    for i in range(7):quader(8.6,1.15,.55,h,bev=.09,loc=(0,(i-3)*2.05,0))
    for x in(-2.7,2.7):
        quader(1.0,14.6,.14,s,bev=.04,loc=(x,0,.55));quader(.22,14.6,.6,s,bev=.02,loc=(x,0,.66));quader(.52,14.6,.24,s,bev=.07,loc=(x,0,1.2))
def nadel(x,y,f,h=1.5):
    stab3((x,y,.3),(x,y,h),.055,mat('nd'+f,'#B9C2CD',.2,Metallic=1.0));kugel(.36,mat('nk'+f,f,.2,Coat_Weight=.7),(x,y,h+.2),seg=64)
def brett_ks(p=((2,5,'#1F66B5'),(4,2,'#F08A2C'),(7,4,'#2AA198'))):
    quader(11.5,9.1,.42,mat('bh','#E9C48C',.6),bev=.12);tafel((-5.5,-4.3,.427),(5.5,-4.3,.427),(5.5,4.3,.427),(-5.5,4.3,.427),bildmat('bk','geo_ks.png',.6))
    for x,y,f in p:nadel(-5.5+1.3+x,-4.3+1.2+y,f)
def beet():
    g=mat('bg','#7DBB62',.9,bump=.7,bscale=16);quader(11,8.4,.5,g,bev=.2);quader(6.2,3.8,.12,mat('be','#7A5234',.95,bump=.8,bscale=10),bev=.05,loc=(0,0,.46));h=mat('bp','#D9A566',.6,bump=.1,bscale=8);s=mat('bs','#F08A2C',.6)
    P=[(-3.7,-2.6),(3.7,-2.6),(3.7,2.6)]
    for x,y in P:zyl(.26,2.9,h,bev=.06,n=48,loc=(x,y,.4))
    for a,b in((0,1),(1,2)):stab3((*P[a],2.75),(*P[b],2.75),.07,s)
    kreuz=mat('bx','#D42A22',.5)
    for r in(.785,-.785):o=quader(1.1,.2,.06,kreuz,loc=(-3.7,2.6,.5),rot=r)
    o=zyl(.26,2.9,h,bev=.06,n=48);o.rotation_euler=(math.pi/2,0,.9);o.location=(-3.0,-3.0,.78);o.location=(-2.2,-3.55,.78);o.rotation_euler=(math.pi/2,0,1.45)
    for i,(x,y) in enumerate(((-2,-.9),(0,-.9),(2,-.9),(-2,.8),(0,.8),(2,.8))):
        b=mat('bl%d'%i,['#E9607A','#FFD35C','#8D6BD8'][i%3],.5)
        stab3((x,y,.5),(x,y,1.35),.05,mat('bt','#3F8C4A',.7))
        for k in range(5):ell(b,(x+.24*math.cos(k*1.257),y+.24*math.sin(k*1.257),1.42),(.2,.2,.11))
        kugel(.14,mat('bm%d'%i,'#FFF3DC',.6),(x,y,1.47),seg=24)
def figur(x,y,f,s=1):
    m=mat('fi'+f,f,.3,Coat_Weight=.4);o=dreh([(0,0),(.85,0),(.9,.12),(.8,.3),(.46,1.3),(.36,1.75),(.0,1.75)],m);o.location=(x,y,.32);o.scale=(s,)*3;k=kugel(.52*s,m,(x,y,.32+2.1*s),seg=64)
def strasse():
    quader(15,11.6,.22,mat('sa','#59636F',.9,bump=.3,bscale=30));w=mat('sw','#FFFFFF',.7);g=mat('sg','#CBD3DC',.8)
    for y in(-1,1):quader(15,2.1,.5,g,bev=.06,loc=(0,y*6.0,0))
    for i in range(6):quader(3.1,.82,.03,w,loc=(0,(i-2.5)*1.62,.22))
    for x in(-5.2,5.2):quader(3.2,.22,.03,w,loc=(x,0,.22))
    figur(0,-6.0,'#F08A2C',1.15);figur(-5.3,6.0,'#1F66B5',1.0)
def fluegel(s):
    a=set(bpy.data.objects);o=mat('fo%d'%s,'#F59A3C',.6);b=mat('fb%d'%s,'#1F5FA8',.6);c=mat('fc%d'%s,'#FFE3A6',.6)
    def glatt(P,n=10):
        r=[];k=len(P)
        for i in range(k):
            p0,p1,p2,p3=[Vector(P[(i+j-1)%k]) for j in range(4)]
            for t in range(n):
                t/=n;r.append(tuple(.5*((2*p1)+(p2-p0)*t+(2*p0-5*p1+4*p2-p3)*t*t+(3*p1-p0-3*p2+p3)*t**3)))
        return r
    ob=glatt([(.25,.2),(1.6,2.9),(4.0,4.4),(5.5,3.7),(5.1,1.6),(3.0,.3)]);un=glatt([(.25,.0),(2.7,-.1),(4.2,-1.3),(3.7,-3.3),(2.0,-3.6),(.8,-1.9)])
    for P,m,z in((ob,o,0),(un,b,.0)):prisma([(x*s,y) for x,y in P][::s],.13,m,bev=.03,seg=2,loc=(0,0,z))
    for x,y,r,m in((4.0,3.1,.72,c),(2.6,1.9,.5,b),(4.2,1.7,.36,b),(2.9,-1.9,.75,o),(2.0,-2.9,.3,c),(1.7,-1.0,.32,c)):zyl(r,.07,m,bev=.02,n=64,loc=(x*s,y,.12))
    e=gruppe(a,(0,0,.55));e.rotation_euler=(0,-s*.36,0)
def falter():
    fluegel(1);fluegel(-1);k=mat('fk','#22395A',.45);ell(k,(0,-.2,.62),(.3,2.4,.3));kugel(.42,k,(0,2.35,.66),seg=48)
    for s in(-1,1):stab3((s*.12,2.6,.8),(s*1.0,4.3,1.1),.05,k);kugel(.13,k,(s*1.0,4.3,1.1),seg=24)
def drachen(tail=True):
    a=set(bpy.data.objects);O,R,U,L=(0,4.6),(3.1,1.5),(0,-4.6),(-3.1,1.5);M=(0,1.5)
    for i,(p,q,f) in enumerate(((O,R,'#F08A2C'),(R,U,'#2F74C8'),(U,L,'#FFD067'),(L,O,'#2AA198'))):prisma([M,q,p],.12,mat('dr%d'%i,f,.5),bev=.02,seg=2)
    h=mat('dh','#C98F4E',.5);stab3((0,-4.7,.2),(0,4.7,.2),.1,h);stab3((-3.2,1.5,.2),(3.2,1.5,.2),.1,h)
    if tail:
        c=bpy.data.curves.new('dt','CURVE');c.dimensions='3D';c.bevel_depth=.06;p=c.splines.new('NURBS');P=[(0,-4.6),(.9,-5.7),(-.6,-6.8),(1.2,-7.8),(3.0,-7.4),(4.2,-8.4)];p.points.add(len(P)-1)
        for u,b in zip(p.points,P):u.co=(*b,.1,1)
        p.use_endpoint_u=True;o=bpy.data.objects.new('dt',c);bpy.context.collection.objects.link(o);c.materials.append(mat('dk','#22395A',.6))
        for i,(x,y,r) in enumerate(((.35,-5.75,.5),(.1,-6.85,2.4),(2.05,-7.6,1.4))):
            m=mat('ds%d'%i,['#E9607A','#2F74C8','#F08A2C'][i],.5)
            for s in(0,math.pi):prisma([(0,0),(.75,.34),(.75,-.34)],.12,m,bev=.02,loc=(x,y,.06),rot=r+s)
    return gruppe(a)
def fahne(m,loc,s=1):
    prisma([(-.75*s,-1.2*s),(-.45*s,-1.2*s),(-.45*s,-.1*s),(.95*s,.55*s),(-.45*s,1.2*s),(-.75*s,1.2*s)],.16,m,bev=.03,seg=2,loc=loc)
def bordüre(n=4):
    k=mat('kl','#FFFFFF',.18,Coat_Weight=.6);r=mat('kr2','#DCE7F4',.25,Coat_Weight=.5)
    for i in range(n):
        x=(i-(n-1)/2)*3.7;quader(3.55,3.55,.42,k if i%2 else r,bev=.09,loc=(x,0,0));fahne(mat('kf%d'%i,'#1F66B5',.25,Coat_Weight=.5),(x,0,.42),1.05)
