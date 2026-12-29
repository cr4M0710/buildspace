from prozent_teile import *
def scheibe(r,h,pfad,rand,loc=(0,0,0),rz=0):
    m=mat('rd'+pfad,rand,.32,Metallic=.75);t=bildmat('ob'+pfad,pfad,.35,Metallic=.35);o=zyl(r,h,m,bev=.06);n=96
    me=bpy.data.meshes.new('s');me.from_pydata([(r*.955*math.cos(2*math.pi*i/n),r*.955*math.sin(2*math.pi*i/n),h+.006) for i in range(n)],[],[tuple(range(n))]);u=me.uv_layers.new()
    for i in range(n):u.data[i].uv=(.5+.5*math.cos(2*math.pi*i/n),.5+.5*math.sin(2*math.pi*i/n))
    p=bpy.data.objects.new('s',me);bpy.context.collection.objects.link(p);me.materials.append(t)
    for q in(o,p):q.location=loc;q.rotation_euler=(0,0,rz)
def muenzen():
    random.seed(4)
    for i in range(3):scheibe(1.35,.3,'m1.png','#B9BDC4',(-4.2,(1-i)*2.95,0),random.uniform(-.15,.15))
    for i in range(4):scheibe(1.12,.26,'m10.png','#D6A93E',(-.9+(i%2)*2.45,1.35-(i//2)*2.5,0),random.uniform(-.15,.15))
    for i in range(7):scheibe(.88,.22,'m01.png','#C07A4C',(4.15+(i%2)*1.95,2.9-(i//2)*1.95,0),random.uniform(-.15,.15))
def mantel(r,z0,z1,pfad,a0=-math.pi*.95,a1=-math.pi*.05,n=64,f=None):
    m=bildmat('mt'+pfad,pfad,.35);v=[]
    for i in range(n+1):
        a=a0+(a1-a0)*i/n;v+=[(r*math.cos(a),r*math.sin(a),z0),(r*math.cos(a),r*math.sin(a),z1)]
    me=bpy.data.meshes.new('mt');me.from_pydata(v,[],[(2*i,2*i+2,2*i+3,2*i+1) for i in range(n)]);u=me.uv_layers.new();k=0
    for i in range(n):
        for x,y in((i,0),(i+1,0),(i+1,1),(i,1)):u.data[k].uv=(x/n,y);k+=1
    for p in me.polygons:p.use_smooth=True
    o=bpy.data.objects.new('mt',me);bpy.context.collection.objects.link(o);me.materials.append(m)
def dose(h=5.2,r=1.35):
    me=mat('alu','#D5DAE0',.25,Metallic=1.0);og=mat('og','#F08A2C',.3)
    dreh([(0,.15),(r*.75,0),(r*.82,0),(r,.35),(r,h-.6),(r*.82,h-.12),(r*.82,h),(r*.75,h),(r*.72,h-.12),(0,h-.12)],me);dreh([(r+.006,.4),(r+.006,h-.62)],og);mantel(r+.014,.9,h-1.05,'dose.png')
    o=zyl(.33,.05,me,bev=.02);o.scale=(1,1.5,1);o.location=(0,-.25,h-.1)
def flasche(h=9.4,r=1.45):
    gl=GL();w=mat('wa','#BFE0FA',.05,Transmission_Weight=.75,IOR=1.2);p=[(0,.02),(r-.15,.02),(r,.25),(r,h*.6),(r*.93,h*.68),(.52,h*.84),(.47,h*.93)]
    dreh(p+[(.40,h*.93),(.45,h*.84),(r*.93-.08,h*.68),(r-.08,h*.6),(r-.08,.3),(0,.12)],gl);dreh([(0,.13),(r-.1,.31),(r-.1,h*.6),(r*.93-.1,h*.675),(.8,h*.78),(0,h*.78)],w)
    dreh([(0,h*.92),(.58,h*.92),(.58,h),(0,h)],mat('kp','#1F5FA8',.35));mantel(r+.012,h*.2,h*.5,'flasche.png')
def apfel(x,y,z,f,s=1):
    p=[(0,.18)]+[(1.0*math.sin(t)**.8*(1+.08*math.cos(t)),1-.95*math.cos(t)) for t in [math.pi*i/20 for i in range(2,19)]]+[(.18,1.72),(0,1.6)];o=dreh(p,mat('ap'+f,f,.3,Coat_Weight=.5),n=48)
    st=zyl(.05,.5,mat('sti','#5B3A1E',.8),n=12);st.location=(0,0,1.55);st.rotation_euler=(.2,.15,0);g=set((o,st));e=bpy.data.objects.new('G',None);bpy.context.collection.objects.link(e)
    for q in g:q.parent=e
    e.location=(x,y,z);e.rotation_euler=(random.uniform(-.25,.25),random.uniform(-.25,.25),random.random()*6);e.scale=(s,s,s)
def waage():
    random.seed(2);w=mat('wg','#F4F7FB',.3);d=mat('dk','#2B3A4E',.4);quader(7.4,6.6,1.0,w,bev=.3)
    tafel((-1.75,-3.32,.2),(1.75,-3.32,.2),(1.75,-3.32,.2),(-1.75,-3.32,.2),mat('x','#000000',.5))
    # schräges Bedienfeld vorn
    obj('bf',[(-3.4,-4.9,0),(3.4,-4.9,0),(3.4,-3.2,0),(-3.4,-3.2,0),(-3.4,-4.9,.3),(3.4,-4.9,.3),(3.4,-3.2,1.0),(-3.4,-3.2,1.0)],[(0,1,2,3),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)],d,bev=.08)
    z=lambda y:.3+(y+4.9)/1.7*.7+.012;tafel((-1.95,-4.72,z(-4.72)),(1.95,-4.72,z(-4.72)),(1.95,-3.42,z(-3.42)),(-1.95,-3.42,z(-3.42)),bildmat('an','anzeige.png',.3))
    zyl(3.0,.2,mat('tel','#D5DAE0',.2,Metallic=1.0),bev=.05,loc=(0,0,1.0));dreh([(0,1.2),(2.2,1.2),(3.3,2.2),(3.2,2.25),(2.1,1.33),(0,1.33)],mat('sl','#FFFFFF',.2))
    for x,y,f in((-1.15,-.65,'#C8352E'),(1.05,-.8,'#D8A62A'),(-.1,1.0,'#C8352E')):apfel(x,y,1.35,f,1.05)
    apfel(-.05,-.05,2.75,'#7DB043',1.0)
def bon():
    m=bildmat('bo','bon.png',.7);n=40;W,H=6.6,8.6;v=[];f=[];hz=lambda t:.04+.5*max(0,t-.82)**1.5*8+.35*max(0,.12-t)**1.5*8
    for i in range(n+1):
        t=i/n;v+=[(-W/2,-H/2+H*t,hz(t)),(W/2,-H/2+H*t,hz(t))]
    me=bpy.data.meshes.new('b');me.from_pydata(v,[],[(2*i,2*i+1,2*i+3,2*i+2) for i in range(n)]);u=me.uv_layers.new();k=0
    for i in range(n):
        for x,y in((0,i),(1,i),(1,i+1),(0,i+1)):u.data[k].uv=(x,y/n);k+=1
    for p in me.polygons:p.use_smooth=True
    o=bpy.data.objects.new('b',me);bpy.context.collection.objects.link(o);me.materials.append(m);s=o.modifiers.new('s','SOLIDIFY');s.thickness=.03
def becher6():
    for i in range(3):
        for j in range(2):
            a=set(bpy.data.objects);trinkglas(.62,'#FF9A2E',3.6);gruppe(a,((i-1)*3.6,(j-.5)*3.9,0),s=.9)
def brett():
    hz=mat('bh','#D9A566',.6,bump=.5,bscale=1.6);sg=mat('bs','#F0CF98',.75,bump=.4,bscale=6)
    for i in range(4):
        x=(i-1.5)*3.35;quader(2.9,2.6,.62,hz,bev=.05,loc=(x,(-.12,.1,-.05,.12)[i],0));quader(.02,2.5,.52,sg,loc=(x+1.452,(-.12,.1,-.05,.12)[i],.05))
    # Zollstock dahinter
    zs=mat('zo','#F5D34C',.45);quader(12.9,.55,.14,zs,bev=.03,loc=(0,2.35,0));sk=mat('sk','#22395A',.6)
    for i in range(25):quader(.05,.4 if i%5==0 else .22,.012,sk,loc=(-6.3+i*12.6/24,2.6-(.2 if i%5==0 else .11),.141))
def heft(f,loc,rz):
    a=set(bpy.data.objects);pa=mat('pa','#FFFFFF',.8);m=mat('he'+f,f,.5);quader(5,6.8,.22,pa,loc=(0,0,.05));quader(5.12,6.92,.05,m,bev=.02);quader(5.12,6.92,.06,m,bev=.02,loc=(0,0,.27));quader(.3,6.92,.34,mat('ru','#22395A',.6),bev=.03,loc=(-2.42,0,0));quader(3,1.3,.012,pa,loc=(.2,1.7,.331))
    tafel((.35,-2.9,.334),(2.25,-2.9,.334),(2.25,-1.92,.334),(.35,-1.92,.334),bildmat('pr','p150.png',.6));gruppe(a,loc,rz)
def einkauf():
    heft('#3F86D6',(-2.9,.5,0),.1);heft('#2FA38A',(2.6,-.2,0),-.12)
    a=set(bpy.data.objects);stift(7.6,mat('st','#E9566B',.3));e=gruppe(a,(6.7,3.9,.42));e.rotation_euler=(math.pi/2,0,.12)
    a=set(bpy.data.objects);quader(2.2,1.13,.03,mat('kk','#FFF6DD',.7),bev=.01);tafel((-1.1,-.56,.034),(1.1,-.56,.034),(1.1,.56,.034),(-1.1,.56,.034),bildmat('p8','p080.png',.6));gruppe(a,(7.3,-4.9,0),.1)
