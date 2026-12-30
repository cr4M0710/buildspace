from wink_teile import *
BL,OR,GR,LI='#2F74C8','#F08A2C','#1F9A63','#7C5CC4'
def wuerfelbau(a,b,c,m,s=.62,loc=(0,0,0)):
    for i in range(a):
        for j in range(b):
            for k in range(c):
                if i in(0,a-1) or j in(0,b-1) or k==c-1:quader(s*.97,s*.97,s*.97,m,bev=.05,seg=3,loc=(loc[0]+i*s,loc[1]+j*s,loc[2]+k*s))
def tuerme(h=(1,2,4,8),s=1.25):
    F=[OR,'#5B9BE6',BL,'#1B4E94']
    for i,n in enumerate(h):
        m=mat('tu%d'%i,F[i%4],.4,Coat_Weight=.4)
        for k in range(n):quader(s*.96,s*.96,s*.96,m,bev=.09,loc=((i-(len(h)-1)/2)*s*1.75,0,k*s))
def teilen(S=9,d=.5):
    """Quadrat aus 1/2, 1/4, 1/8, 1/16, 1/32"""
    F=[BL,OR,GR,LI,'#E2A72E'];x0,y0,b,h=-S/2,-S/2,S,S;l=.09
    for i in range(6):
        if i==5:w,k=b,h;c=mat('tz','#E8EDF5',.6)
        elif i%2==0:w,k=b/2,h;c=mat('te%d'%i,F[i],.4,Coat_Weight=.3)
        else:w,k=b,h/2;c=mat('te%d'%i,F[i],.4,Coat_Weight=.3)
        quader(w-l*2,k-l*2,d,c,bev=.08,loc=(x0+w/2,y0+k/2,0))
        if i%2==0:x0+=w;b-=w
        else:y0+=k;h-=k
def planet(r,loc,a,b,sk=1.1,rau=.5,lo=.5,hi=.54,hy=0):
    m=bpy.data.materials.new('pl');m.use_nodes=True;n=m.node_tree.nodes;L=m.node_tree.links;p=n['Principled BSDF'];p.inputs['Roughness'].default_value=rau
    t=n.new('ShaderNodeTexNoise');t.inputs['Scale'].default_value=sk;t.inputs['Detail'].default_value=7;c=n.new('ShaderNodeTexCoord');L.new(c.outputs['Object'],t.inputs['Vector']);k=n.new('ShaderNodeValToRGB');hx=lambda s:[((int(s[i:i+2],16)/255)**2.2) for i in(1,3,5)]+[1]
    k.color_ramp.elements[0].position=lo;k.color_ramp.elements[0].color=hx(a);k.color_ramp.elements[1].position=hi;k.color_ramp.elements[1].color=hx(b);L.new(t.outputs['Fac'],k.inputs['Fac']);L.new(k.outputs['Color'],p.inputs['Base Color'])
    u=n.new('ShaderNodeBump');u.inputs['Strength'].default_value=.25;L.new(t.outputs['Fac'],u.inputs['Height']);L.new(u.outputs['Normal'],p.inputs['Normal']);kugel(r,m,(0,0,0),seg=96);o=bpy.context.object if bpy.context.object else None
    return m
def erde(R=3.1):
    a=set(bpy.data.objects);planet(R,0,'#1F6FC4','#4FA65B',.62,.45,.52,.55);e=gruppe(a,(0,0,R));return e
def mond(r=.84):
    a=set(bpy.data.objects);planet(r,0,'#8C95A3','#D9DDE4',2.4,.8,.35,.65);return gruppe(a,(0,0,r))
def stick():
    b=mat('ub',BL,.35,Coat_Weight=.6);g=mat('ug','#C9D1DC',.22,Metallic=.9);d=mat('ud','#1B2F4A',.5)
    quader(6.6,2.9,1.15,b,bev=.32,loc=(-1.6,0,0));quader(2.7,2.1,.75,g,bev=.05,loc=(3.0,0,.2))
    for y in(-.48,.48):quader(.62,.5,.03,d,bev=.01,loc=(3.4,y,.95))
    quader(3.6,1.5,.05,mat('uw','#FFFFFF',.6),bev=.02,loc=(-1.7,0,1.14));zyl(.28,1.2,mat('ul',OR,.4),bev=.04,loc=(-4.25,0,0))
def karte():
    m=mat('kk','#2B3647',.45,Coat_Weight=.3);prisma([(-1.7,-2.3),(1.7,-2.3),(1.7,2.3),(-.9,2.3),(-1.7,1.5)],.36,m,bev=.07);quader(2.7,2.2,.04,mat('kl',OR,.5),bev=.02,loc=(0,-.7,.36));quader(2.7,.6,.045,mat('kw','#FFFFFF',.5),bev=.02,loc=(0,-1.2,.37))
def wuerfel27():
    wuerfelbau(3,3,3,mat('w1',OR,.4,Coat_Weight=.4),s=.95)
def wuerfel216():
    wuerfelbau(6,6,6,mat('w2',BL,.4,Coat_Weight=.4),s=.95)
def tank(a=6,h=6,t=.72):
    g=GL();w=.16
    for x,y,bx,by in((0,-a/2,a,w),(0,a/2,a,w),(-a/2,0,w,a),(a/2,0,w,a)):quader(bx,by,h,g,bev=.03,loc=(x,y,.1))
    quader(a,a,.16,g,bev=.03);wa=bpy.data.materials.new('wa');wa.use_nodes=True;p=wa.node_tree.nodes['Principled BSDF'];p.inputs['Base Color'].default_value=(.10,.42,.85,1);p.inputs['Roughness'].default_value=.05;p.inputs['Alpha'].default_value=.62
    quader(a-w*2.4,a-w*2.4,h*t,wa,bev=.02,loc=(0,0,.2));k=mat('tk','#1B2F4A',.4)
    for x in(-a/2,a/2):
        for y in(-a/2,a/2):quader(.26,.26,h+.2,k,bev=.05,loc=(x,y,.02))
def din():
    F=['#8DB9EA','#E9F1FB',OR,BL];b,h=8.4,8.4*math.sqrt(2)
    for i in range(4):
        w,k=(b,h) if i%2==0 else (h,b)
        quader(b,h,.1,mat('di%d'%i,F[i],.75),bev=.02,loc=(-4.2+b/2,-5.94+h/2,i*.13));b,h=h/2,b
        if i%2==0:pass
def rad(h=11):
    w=mat('ra','#BCCADC',.4,Coat_Weight=.4);ro=mat('ro2',OR,.4);dreh([(0,0),(.62,0),(.62,.05),(.3,h),(0,h)],w);quader(1.0,2.6,1.0,w,bev=.3,loc=(0,.35,h-.2));kugel(.55,mat('rn',OR,.35),(0,-1.25,h+.3),seg=40)
    for i in range(3):
        a=set(bpy.data.objects);prisma([(-.12,.3),(.26,.35),(.52,1.4),(.3,3.4),(.08,6.0),(-.06,6.0),(-.18,3.2)],.12,w,bev=.03);prisma([(.2,4.45),(.13,5.3),(-.1,5.3),(-.14,4.45)],.16,ro,bev=.02,loc=(0,0,-.02));e=gruppe(a);e.rotation_mode='XYZ';e.rotation_euler=(math.pi/2,math.radians(120*i+18),0);e.location=(0,-1.2,h+.3)
def propeller(R=4.3):
    m=mat('pr',OR,.35,Coat_Weight=.5);P=[(.0,.36),(.9,.5),(2.4,.95),(3.7,.72),(4.3,.2),(4.2,-.12),(3.2,-.32),(1.6,-.3),(.6,-.36)];prisma(P+[(-x,-y) for x,y in P],.34,m,bev=.09);zyl(.62,.7,mat('pn','#1B2F4A',.35),bev=.12)
def kurven():
    n=mat('kan','#1B2F4A',.5);s=2.1
    stab3((-7,0,.1),(7,0,.1),.06,n);stab3((0,-6.6,.1),(0,7.2,.1),.06,n)
    for f,c,x0,x1 in((lambda x:x*x*.8,BL,-2.9,2.9),(lambda x:x**3*.5,OR,-2.3,2.35)):
        m=mat('ku'+c,c,.35,Coat_Weight=.5);P=[(x0+(x1-x0)*i/60) for i in range(61)];P=[(x*s,f(x),.32) for x in P]
        for a,b in zip(P,P[1:]):stab3(a,b,.2,m,16)
        for q in P:kugel(.2,m,q,seg=12)
