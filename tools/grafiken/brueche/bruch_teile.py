from basis import *
def sektor(r0,r1,a0,a1,n=40):
    k=[(r1*math.cos(a0+(a1-a0)*i/n),r1*math.sin(a0+(a1-a0)*i/n)) for i in range(n+1)]
    return k+([(0,0)] if r0<=0 else [(r0*math.cos(a1-(a1-a0)*i/n),r0*math.sin(a1-(a1-a0)*i/n)) for i in range(n+1)])
def bogen(r,a0,a1,z,d,m,loc=(0,0,0),n=24):
    c=bpy.data.curves.new('b','CURVE');c.dimensions='3D';c.bevel_depth=d;c.bevel_resolution=8;c.use_fill_caps=True;s=c.splines.new('POLY');s.points.add(n)
    for i,p in enumerate(s.points):
        a=a0+(a1-a0)*i/n;p.co=(r*math.cos(a),r*math.sin(a),z,1)
    s.use_smooth=True;o=bpy.data.objects.new('b',c);bpy.context.collection.objects.link(o);c.materials.append(m);o.location=loc;return o
def gruppe(vor,loc=(0,0,0),rz=0,s=1):
    e=bpy.data.objects.new('G',None);bpy.context.collection.objects.link(e)
    for o in list(bpy.data.objects):
        if o not in vor and o is not e and o.parent is None:o.parent=e
    e.location=loc;e.rotation_euler=(0,0,rz);e.scale=(s,s,s);return e
def pizza(fehlt=(6,7),weg=None):
    v0=set(bpy.data.objects)
    random.seed(7);te=mat('teig','#E2A95C',.75,bump=.5,bscale=3);ra=mat('rand','#D08C40',.7,bump=.8,bscale=2.2);kaese=mat('kae','#FFD05E',.42,bump=1.0,bscale=1.6);so=mat('so','#C93A22',.5);sal=mat('sal','#C1392B',.45,bump=.4,bscale=8);ba=mat('ba','#3E8E41',.5);br=mat('brett','#C08A57',.6,bump=.3,bscale=2)
    zyl(5.9,.35,br,bev=.12)
    for i in range(8):
        if i in fehlt:continue
        vv=set(bpy.data.objects)
        a0,a1=i*math.pi/4+.022,(i+1)*math.pi/4-.022
        prisma(sektor(0,5,a0,a1),.32,te,bev=.05,loc=(0,0,.36));prisma(sektor(0,4.55,a0+.004,a1-.004),.07,so,loc=(0,0,.68));prisma(sektor(0,4.4,a0+.01,a1-.01),.13,kaese,bev=.05,loc=(0,0,.72))
        bogen(4.75,a0+.035,a1-.035,.72,.33,ra)
        m=(a0+a1)/2
        for r,da in((3.55,.17),(3.45,-.2),(2.2,.03)):
            o=zyl(.56,.1,sal,n=40,bev=.04);o.location=(r*math.cos(m+da),r*math.sin(m+da),.83)
        for _ in range(2):
            r=random.uniform(1.4,4);a=random.uniform(a0+.12,a1-.12);o=kugel(.3,ba,seg=24);o.scale=(1,.5,.14);o.location=(r*math.cos(a),r*math.sin(a),.93);o.rotation_euler=(0,0,random.random()*3)
        if i==weg:
            for o in set(bpy.data.objects)-vv:o.location=(o.location.x+1.5*math.cos(m),o.location.y+1.5*math.sin(m),o.location.z)
def schoko(ab=2,sp=6,ze=4,lueck=1.0):
    m=mat('sch','#5A2E17',.28,bump=.06,bscale=6);w,h=1.55,1.25
    for i in range(sp):
        x0=i*w+(lueck if i>=sp-ab else 0)
        quader(w+.002,ze*h,.28,m,loc=(x0,0,0),bev=0)
        for j in range(ze):
            a,b=w/2-.07,h/2-.07;c=.15;y=(j-(ze-1)/2)*h;v=[(-a,-b,.26),(a,-b,.26),(a,b,.26),(-a,b,.26),(-a+c,-b+c,.56),(a-c,-b+c,.56),(a-c,b-c,.56),(-a+c,b-c,.56)]
            obj('st',v,[(3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)],m,bev=.045,seg=3,loc=(x0,y,0))
def glasbecher(r0,r1,h,d,m,n=128):
    p=[(0,0),(r0,0),(r1,h),(r1-d,h),(r0-d+(r1-r0)*d/h,d*1.6),(0,d*1.6)];return dreh(p,m,n=n)
def fuellung(r0,r1,h,d,t,m):
    z0,z1=d*1.6+.004,d*1.6+(h-d*1.6)*t;f=lambda z:r0-d+(r1-r0)*z/h-.006
    return dreh([(0,z0),(f(z0),z0),(f(z1),z1),(0,z1)],m)
def dreh(profil,m,n=128,**k):
    import bmesh
    me=bpy.data.meshes.new('d');bm=bmesh.new();q=len(profil);vs=[[bm.verts.new((r*math.cos(2*math.pi*i/n),r*math.sin(2*math.pi*i/n),z)) for r,z in profil] for i in range(n)]
    for i in range(n):
        for j in range(q-1):bm.faces.new((vs[i][j],vs[(i+1)%n][j],vs[(i+1)%n][j+1],vs[i][j+1]))
    bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=1e-5);bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
    for f in bm.faces:f.smooth=True
    for e in bm.edges:
        if len(e.link_faces)==2 and e.calc_face_angle(0)>.5:e.smooth=False
    bm.to_mesh(me);bm.free();o=bpy.data.objects.new('d',me);bpy.context.collection.objects.link(o);me.materials.append(m);return o
def GL():
    # Glas lässt Licht für den Schatten durch, sonst wird der Inhalt schwarz
    m=mat('glas','#FFFFFF',.02,Transmission_Weight=1.0,IOR=1.25);n=m.node_tree;p=n.nodes['Principled BSDF'];o=[x for x in n.nodes if x.type=='OUTPUT_MATERIAL'][0]
    t=n.nodes.new('ShaderNodeBsdfTransparent');l=n.nodes.new('ShaderNodeLightPath');x=n.nodes.new('ShaderNodeMixShader');a=n.nodes.new('ShaderNodeMath');a.operation='MAXIMUM'
    n.links.new(l.outputs['Is Shadow Ray'],a.inputs[0]);n.links.new(l.outputs['Is Diffuse Ray'],a.inputs[1]);n.links.new(a.outputs[0],x.inputs[0]);n.links.new(p.outputs[0],x.inputs[1]);n.links.new(t.outputs[0],x.inputs[2]);n.links.new(x.outputs[0],o.inputs['Surface']);return m
def decal(pfad,r0,r1,h,a0,a1,z0,z1,n=48):
    m=bildmat('dc',pfad,.4);nt=m.node_tree;t=[x for x in nt.nodes if x.type=='TEX_IMAGE'][0];nt.links.new(t.outputs['Alpha'],nt.nodes['Principled BSDF'].inputs['Alpha'])
    R=lambda z:r0+(r1-r0)*z/h+.02;v=[];f=[]
    for i in range(n+1):
        a=a0+(a1-a0)*i/n;v+=[(R(z0)*math.cos(a),R(z0)*math.sin(a),z0),(R(z1)*math.cos(a),R(z1)*math.sin(a),z1)]
    me=bpy.data.meshes.new('dc');me.from_pydata(v,[],[(2*i,2*i+2,2*i+3,2*i+1) for i in range(n)]);u=me.uv_layers.new();k=0
    for i in range(n):
        for x,y in((i,0),(i+1,0),(i+1,1),(i,1)):u.data[k].uv=(x/n,y);k+=1
    o=bpy.data.objects.new('dc',me);bpy.context.collection.objects.link(o);me.materials.append(m);return o
def henkel(r,z0,z1,d,m,aus=1.9):
    c=bpy.data.curves.new('h','CURVE');c.dimensions='3D';c.bevel_depth=d;c.bevel_resolution=8;s=c.splines.new('BEZIER');s.bezier_points.add(3)
    for b,p in zip(s.bezier_points,[(r-.05,0,z1),(r+aus*.8,0,z1+.1),(r+aus*.85,0,z0+.4),(r-.05,0,z0)]):b.co=p;b.handle_left_type=b.handle_right_type='AUTO'
    o=bpy.data.objects.new('h',c);bpy.context.collection.objects.link(o);c.materials.append(m);return o
def messbecher(t=.75,fl='#FFFFFF',links=False):
    H=8;glasbecher(2.9,3.4,H,.13,GL());h=henkel(3.2,1.8,6.2,.3,GL())
    if links:h.rotation_euler=(0,0,math.pi)
    # Skala: 1 l liegt bei 6,8
    m=mat('milch',fl,.35,Subsurface_Weight=.15,Subsurface_Scale=.3);z=.25+6.55*t;f=lambda y:2.9-.13+.5*y/H-.01;dreh([(0,.22),(f(.22),.22),(f(z),z),(0,z)],m)
    decal('skala.png',2.9,3.4,H,-2.25,-1.2,-.13+.25-(6.55/1040)*60+.12,.25+6.55*(1140-0)/1040+.0)
def trinkglas(t,fl,h=5):
    glasbecher(1.45,1.8,h,.1,GL());fuellung(1.45,1.8,h,.1,t,mat('s'+fl,fl,.15))
def torte(stuecke):
    random.seed(3);bi=mat('bi','#F2CF8D',.85,bump=.6,bscale=5);cr=mat('cr','#FFF6E8',.5);
    SO={'s':(mat('ga','#5A2E17',.3),mat('sb','#7A4526',.85,bump=.6,bscale=5),mat('tu','#FFF1DC',.45)),'e':(mat('er','#F58CA0',.35),bi,mat('tu2','#FFFFFF',.45))};be=mat('be','#D22A35',.25);gr=mat('gr','#4C9A48',.5)
    dreh([(0,0),(5.9,0),(6.3,.25),(6.3,.38),(5.8,.22),(0,.22)],mat('te','#FFFFFF',.18))
    for i,k in enumerate(stuecke):
        if not k:continue
        a0,a1=math.pi/3*i+.018,math.pi/3*(i+1)-.018;top,bd,tu=SO[k];z=.24
        for h,mm in((.95,bd),(.25,cr),(.95,bd),(.25,cr),(.8,bd)):prisma(sektor(0,4.6,a0,a1),h-.004,mm,loc=(0,0,z));z+=h
        prisma(sektor(4.58,4.82,a0,a1),z-.24+.02,top,bev=.03,loc=(0,0,.24));prisma(sektor(0,4.82,a0,a1),.24,top,bev=.07,loc=(0,0,z))
        m=(a0+a1)/2
        for da in(-.26,.26):
            for q_ in range(4 if k=='s' else 2):
                o=kugel(.5-.1*q_,tu,seg=32);o.scale=(1,1,.62);o.location=(3.95*math.cos(m+da),3.95*math.sin(m+da),z+.42+.26*q_)
            if k=='e':
                o=kugel(.52,be,seg=40);o.location=(3.95*math.cos(m+da),3.95*math.sin(m+da),z+1.12)
def blech():
    random.seed(5);me=mat('me','#8A95A5',.35,Metallic=1.0);te=mat('te','#F0C878',.8,bump=.6,bscale=4);gu=mat('gu','#5A2E17',.3)
    bu=[mat('b%d'%i,f,.4) for i,f in enumerate(['#FF9A3D','#3F86D6','#F2C230','#E9566B','#43B3A6'])]
    A,B=13,8.6;quader(A,B,.12,me,bev=.04)
    for x,y,a,b in((0,B/2,A,.18),(0,-B/2,A,.18),(A/2,0,.18,B),(-A/2,0,.18,B)):quader(a+.18,b+.18 if b<1 else b,1.05,me,bev=.05,loc=(x,y,0))
    w,h=2.95,2.62
    for i in range(4):
        for j in range(3):
            x,y=(i-1.5)*(w+.1),(j-1)*(h+.1);quader(w,h,.95,te,bev=.1,loc=(x,y,.13))
            if i<3:quader(w-.06,h-.06,.2,gu,bev=.09,loc=(x,y,1.05))
            if i<3 and j>0:
                for _ in range(34):
                    o=zyl(.055,.34,random.choice(bu),n=10);o.rotation_euler=(math.pi/2,0,random.random()*6.28);o.location=(x+random.uniform(-w/2+.25,w/2-.25),y+random.uniform(-h/2+.25,h/2-.25),1.3)
def stift(l,m):
    R=.42;ps=[(R*math.cos(math.pi/3*i),R*math.sin(math.pi/3*i)) for i in range(6)];s=1.5
    prisma(ps,l-s-.35,m,bev=.05);o=dreh([(R*.9,0),(.12,s)],mat('hz','#E9C391',.7));o.location=(0,0,l-s-.35);o=dreh([(.12,0),(.01,.35)],m);o.location=(0,0,l-.35)
