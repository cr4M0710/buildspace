from basis import *
was=sys.argv[1];q=float(sys.argv[2]) if len(sys.argv)>2 else 1
s=neu(int(900*q),int(900*q),spp=int(48+48*q),transparent=True,welt='#F2F7FF',ws=.75)
fang=was!='waffel'
if fang:boden(None,fang=True)
Z={'wuerfel':2.5,'saft':5,'sandwich':3,'dose':5.5,'kerze':4.6,'waffel':8,'orange':4}[was];G={'wuerfel':9.6,'saft':10.8,'sandwich':12.5,'dose':14.2,'kerze':11.5,'waffel':17,'orange':9.4}[was]
if was=='wuerfel':
    w=quader(5,5,5,mat('w','#FBFCFF',.25),bev=.55,seg=10,rot=.0);pm=mat('p','#1F5FA8',.3)
    A=2.5;d=1.35
    F={1:[(0,0)],2:[(-d,-d),(d,d)],3:[(-d,-d),(0,0),(d,d)],4:[(-d,-d),(d,-d),(-d,d),(d,d)],5:[(-d,-d),(d,-d),(-d,d),(d,d),(0,0)],6:[(-d,-d),(d,-d),(-d,0),(d,0),(-d,d),(d,d)]}
    def pips(n,ax,sg):
        for u,v in F[n]:
            o=kugel(.46,pm,seg=48);c=[0,0,0];c[ax]=sg*(A-.0);r=[x for x in range(3) if x!=ax];c[r[0]]=u;c[r[1]]=v;o.location=(c[0],c[1],c[2]+2.5);sc=[1,1,1];sc[ax]=.07;o.scale=sc
    pips(5,2,1);pips(3,1,-1);pips(6,0,1)
    rz=.62
elif was=='saft':
    quader(5,4,10,mat('k','#FFF6E6',.35),bev=.09,loc=(0,0,0))
    e=.012;V=bildmat('v','saft_v.png',.35);S=bildmat('s','saft_s.png',.35)
    tafel((-2.42,-2-e,.08),(2.42,-2-e,.08),(2.42,-2-e,9.92),(-2.42,-2-e,9.92),V);tafel((2.5+e,-1.92,.08),(2.5+e,1.92,.08),(2.5+e,1.92,9.92),(2.5+e,-1.92,9.92),S)
    quader(4.9,.9,.1,mat('f','#F28A1E',.4),bev=.04,loc=(0,0,10));zyl(.42,.03,mat('al','#D7DCE4',.2,Metallic=1.0),loc=(1.5,-1,10.0))
    c=bpy.data.curves.new('h','CURVE');c.dimensions='3D';c.bevel_depth=.2;c.bevel_resolution=8;sp=c.splines.new('BEZIER');sp.bezier_points.add(2)
    for b,p in zip(sp.bezier_points,[(1.5,-1,9.5),(1.5,-1,12.2),(3.0,-1.6,13.3)]):b.co=p;b.handle_left_type=b.handle_right_type='AUTO'
    o=bpy.data.objects.new('h',c);bpy.context.collection.objects.link(o);c.materials.append(mat('ha','#2E6FB8',.3));rz=-.6;G=14.2;Z=6.4
elif was=='sandwich':
    random.seed(4);L=11.4
    def tri(k,off=0):return [(off,off),(off+k,off),(off,off+k)]
    def brot(z,h):
        prisma(tri(L),h,mat('kr','#B9783A',.75,bump=.5,bscale=6),bev=.35,seg=6,loc=(0,0,z));prisma([(.28,.28),(L-.62,.28),(.28,L-.62)],h-.12,mat('br','#F6E3BE',.9,bump=.9,bscale=9),loc=(0.12,0.12,z+.06))
        a=.35;pts=[(L-a,a),(a,L-a)];n=.02;m=mat('kn','#F8E8C8',.95,bump=1.0,bscale=7);tafel((L-a+n,a+n,z+.18),(a+n,L-a+n,z+.18),(a+n,L-a+n,z+h-.18),(L-a+n,a+n,z+h-.18),m)
    def welle(z,m,amp,uz,N=90):
        v=[];f=[];idx={}
        for i in range(N+1):
            for j in range(N+1-i):
                x,y=i/N*(uz)-.35,j/N*(uz)-.35;idx[i,j]=len(v);rand=min(1,(min(i,j,N-i-j))/10);v.append((x+.12*math.sin(j*.9),y+.12*math.sin(i*.9),z+amp*(1.25-rand)*(math.sin(i*.62+j*.21)+math.sin(j*.71-i*.17))))
        for i in range(N):
            for j in range(N-i):
                f.append((idx[i,j],idx[i+1,j],idx[i,j+1]))
                if j<N-i-1:f.append((idx[i+1,j],idx[i+1,j+1],idx[i,j+1]))
        o=obj('w',v,f,m,smooth=True);o.modifiers.clear();so=o.modifiers.new('s','SOLIDIFY');so.thickness=.07;return o
    brot(0,2.0);welle(2.3,mat('sa','#6DB33F',.5,bump=.2,bscale=8),.12,12.4)
    prisma(tri(11.6),.32,mat('ka','#FFC43D',.35),bev=.1,loc=(0,0,2.62))
    prisma(tri(11.5),.6,mat('to','#E5432F',.28),bev=.12,loc=(0,0,2.98));prisma(tri(11.7),.24,mat('sch','#F2A5A0',.4),bev=.08,loc=(0,0,3.62))
    brot(3.95,2.05);rz=-2.36+1.5708*0+.35;Z=2.6;G=17
elif was=='dose':
    al=mat('al','#D3D8E0',.22,Metallic=1.0);p=[(0,0),(3.8,0),(4,.12),(4,.35),(3.88,.5),(3.88,.95)]
    p+=[(3.88,10.05),(3.88,10.5),(4,10.65),(4,10.88),(3.9,11),(3.72,10.95),(3.66,10.6),(3.0,10.6),(2.9,10.68),(2.3,10.68),(2.2,10.6),(0,10.6)];dreh(p,al,n=200)
    me=bpy.data.meshes.new('e');N=160;v=[];f=[];uv=[]
    for i in range(N+1):
        a=2*math.pi*i/N;v+=[(3.93*math.cos(a),3.93*math.sin(a),1.0),(3.93*math.cos(a),3.93*math.sin(a),10.0)]
    f=[(2*i,2*i+2,2*i+3,2*i+1) for i in range(N)];me.from_pydata(v,[],f);u=me.uv_layers.new();k=0
    for i in range(N):
        for a,b in((i,0),(i+1,0),(i+1,1),(i,1)):u.data[k].uv=(a/N,b);k+=1
    for x in me.polygons:x.use_smooth=True
    o=bpy.data.objects.new('e',me);bpy.context.collection.objects.link(o);me.materials.append(bildmat('do','dose.png',.35));o.rotation_euler=(0,0,-math.pi/2-math.pi/2);rz=0
elif was=='kerze':
    a=4;m=mat('wa','#FF9A3D',.4,Subsurface_Weight=.35,Subsurface_Scale=.6);m.node_tree.nodes['Principled BSDF'].inputs['Subsurface Radius'].default_value=(1,.5,.25)
    spitz([(-a,-a),(a,-a),(a,a),(-a,a)],10,m,bev=.12,seg=5)
    zyl(.09,1.2,mat('do','#3A2E28',.9),n=16,loc=(0,0,9.6))
    em=bpy.data.materials.new('fl');em.use_nodes=True;b=em.node_tree.nodes['Principled BSDF'];b.inputs['Emission Color'].default_value=hexc('#FFB02E');b.inputs['Emission Strength'].default_value=1.05;b.inputs['Base Color'].default_value=hexc('#000000')
    pr=[(max(.001,.42*math.sin(math.pi*min(1,t*1.0))**.8*(1-t*.55)),t*2.0) for t in [i/30 for i in range(31)]];dreh(pr,em,n=48,loc=(0,0,10.35))
    rz=.5;Z=5.6;G=13.5
elif was=='waffel':
    N,M=420,260;v=[];f=[];R,H=2.5,12
    for i in range(N):
        a=2*math.pi*i/N
        for j in range(M+1):
            t=j/M;r0=R*t+.05;u=a/(2*math.pi)*14;w=(t**.75)*9
            k=max(0,1-abs(((u+w)%1)-.5)*7,1-abs(((u-w)%1)-.5)*7);k=min(1,k*1.6);r=r0+.13*k*min(1,t*4);v.append((r*math.cos(a),r*math.sin(a),H*t))
    for i in range(N):
        for j in range(M):f.append((i*(M+1)+j,((i+1)%N)*(M+1)+j,((i+1)%N)*(M+1)+j+1,i*(M+1)+j+1))
    m=mat('wf','#D9973F',.6,bump=.25,bscale=12);o=obj('w',v,f,m,smooth=True);o.modifiers.clear();o.modifiers.new('s','SOLIDIFY').thickness=.12
    def eis(z,r,farbe,seed):
        o=kugel(r,mat('e'+farbe,farbe,.5,bump=.7,bscale=5,Subsurface_Weight=.2,Subsurface_Scale=.3),(0,0,z),seg=160)
        random.seed(seed);ph=[random.random()*6 for _ in range(4)]
        for q_ in o.data.vertices:
            c=q_.co;a=math.atan2(c.y,c.x);t=c.z/r
            k=1+.02*math.sin(5*a+ph[0]+3*t)+.014*math.sin(9*a+ph[1]-5*t)
            if t<-.25:
                k*=1+.16*math.exp(-((t+.42)/.13)**2)*(1+.4*math.sin(7*a+ph[2])+.25*math.sin(12*a+ph[3]))
            q_.co=c*k
    eis(13.1,2.75,'#FFF1D0',1);eis(16.6,2.35,'#FF9FB0',5)
    rz=0;Z=9.3;G=19.6
else:
    o=kugel(4,mat('or','#FF8A1C',.42,bump=.9,bscale=9),(0,0,3.86),seg=200)
    for p in o.data.vertices:
        c=p.co;d=math.hypot(c.x,c.y);
        if c.z>0 and d<1.2:c.z-=.38*math.exp(-(d/.5)**2)
    dreh([(0,0),(.26,.02),(.3,.1),(.16,.2),(.1,.32),(0,.34)],mat('st','#5C7F3A',.7),n=24,loc=(0,0,7.5))
    v=[];f=[];N=24
    for i in range(N+1):
        t=i/N;b=.95*math.sin(math.pi*t**.8)*(1-.25*t);x=t*4.2;z=1.0*math.sin(t*2.4)-.25*t
        for w in(-1,-.5,0,.5,1):v.append((x,w*b,z+.28*abs(w)*b))
    for i in range(N):
        for j in range(4):f.append((i*5+j,(i+1)*5+j,(i+1)*5+j+1,i*5+j+1))
    l=obj('bl',v,f,mat('la','#3E9A48',.4,bump=.2,bscale=5),smooth=True,loc=(.05,0,7.66),rot=-.5);l.modifiers.clear();l.modifiers.new('s','SOLIDIFY').thickness=.05
    rz=0;Z=4.7;G=10.6
E_=bpy.data.objects.new('R',None);bpy.context.collection.objects.link(E_)
for o in list(bpy.data.objects):
    if o.parent is None and o.type in('MESH','CURVE') and not o.name.startswith('boden'):o.parent=E_
E_.rotation_euler=(0,0,rz)
if was=='sandwich':
    for o in E_.children:pass
    E_.location=(0,0,0);E_.rotation_euler=(0,0,math.radians(225+18));import mathutils;c=mathutils.Vector((4,4,0));c.rotate(E_.rotation_euler);E_.location=(-c.x,-c.y,0)
licht((-G*1.0,-G*1.1,G*1.9),(0,0,Z),G*G*13,G*.55,'#FFF5E8');licht((G*1.5,-G*.6,G*.9),(0,0,Z),G*G*4,G*1.1,'#DCEBFF');licht((0,G*1.3,G*1.5),(0,0,Z),G*G*4,G)
D=G*2.55;w=math.radians(20 if was!='waffel' else 6);kamera((0,-D*math.cos(w),Z+D*math.sin(w)),(0,0,Z),76)
rendern(f'/home/claude/render/o_{was}.png')
