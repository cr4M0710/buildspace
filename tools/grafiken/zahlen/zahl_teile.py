from par_teile import *
import random
def dreh_(P,m,loc):
    v=set(bpy.data.objects);dreh(P,m);gruppe(v,loc)
ST=['#17804A','#1F66B5','#B23A72','#D9771C','#7446BE']
def schild(n,a,b,x,y,z,r=.4):tafel((x-a/2,y,z-b/2),(x+a/2,y,z-b/2),(x+a/2,y,z+b/2),(x-a/2,y,z+b/2),bildmat('m'+n,f'zahl_{n}.png',r))
def zaehler(z='048207'):
    g=mat('zg','#F3F7FC',.35,Coat_Weight=.5);d=mat('zd','#1B2B42',.4);b=len(z)*1.5+3.0
    quader(b,2.6,4.3,g,bev=.35,seg=6);quader(b-.9,.1,2.7,d,bev=.04,loc=(0,-1.31,.8));x0=-b/2+1.25
    for i,c in enumerate(z):
        x=x0+i*1.5;quader(1.32,.12,2.1,mat('zr','#22395A',.35),bev=.05,loc=(x,-1.38,1.1));schild('z'+c,1.16,1.62,x,-1.52,2.15)
    schild('km',1.5,.8,x0+len(z)*1.5+.25,-1.42,2.15);quader(b+.8,3.4,.35,mat('zf',BL,.45),bev=.12)
def abakus(z=(0,3,4,0,5)):
    h=mat('ah','#D9A566',.55,bump=.12,bscale=5);s=mat('as','#6B7687',.3)
    n=len(z);b=n*1.9+.8;quader(b+.6,3.2,.7,h,bev=.14)
    for i,k in enumerate(z):
        x=-b/2+.4+.95+i*1.9;zyl(.1,7.4,s,bev=.03,loc=(x,0,.6));c=mat('ap%d'%i,ST[n-1-i],.35,Coat_Weight=.5)
        for j in range(k):dreh_([(.12,0),(.62,.02),(.8,.2),(.8,.5),(.62,.68),(.12,.7)],c,(x,0,.72+j*.73))
def podest():
    w=mat('pw','#EEF3F9',.45,Coat_Weight=.3);b=mat('pb',BL,.45)
    for x,h,n,s in((0,3.6,'1','s1'),(-3.5,2.5,'2','s2'),(3.5,1.6,'3','s3')):
        quader(3.36,3.2,h,b,bev=.1,loc=(x,0,0));schild('p'+n,1.3,1.3,x,-1.62,h-.82);quader(2.5,.3,1.3,w,bev=.08,loc=(x,0,h));schild(s,2.2,1.05,x,-.17,h+.66)
    # Pokal
    g=mat('pg','#E9B23C',.22,Metallic=1);dreh_([(.001,0),(.8,0),(.8,.22),(.2,.4),(.18,1.0),(.75,1.4),(1.0,2.3),(.92,2.3),(.65,1.5),(.001,1.35)],g,(0,.75,3.6))
def preis():
    k=mat('kk','#FFF6E6',.6);a=set(bpy.data.objects)
    hoch_([(-4.6,0),(3.0,0),(4.8,1.9),(4.8,3.1),(3.0,5.0),(-4.6,5.0)],.35,k,bev=.08);schild('preis',6.4,3.7,-1.0,-.4,2.5,.6)
    r=mat('ko2',OR,.45);n=32;c=(3.6,-.2,2.5);P=[(c[0]+.5*math.cos(2*math.pi*i/n),-.42,c[2]+.5*math.sin(2*math.pi*i/n)) for i in range(n+1)]
    for i in range(n):stab3(P[i],P[i+1],.13,r,10)
    zyl_=mat('kl2','#22395A',.9);hoch_([(3.6+.36*math.cos(2*math.pi*i/24),2.5+.36*math.sin(2*math.pi*i/24)) for i in range(24)],.1,zyl_,loc=(0,-.36,0),bev=0)
    f=lambda t:(3.6+3.2*t,-.5-.6*math.sin(3*t),2.5+3.4*t-2.2*t*t);Q=[f(i/20) for i in range(21)]
    for i in range(20):stab3(Q[i],Q[i+1],.09,mat('kf',BL,.7),10)
    e=gruppe(a,(0,0,.1));e.rotation_mode='XYZ';e.rotation_euler=(math.radians(-14),0,0)
def murmeln():
    gl=GL();R=3.1;h=6.2;dreh([(.001,.05),(R-.3,.05),(R,.4),(R,h-.8),(R-.55,h-.1),(R-.55,h+.5),(R-.68,h+.5),(R-.68,h-.15),(R-.13,h-.85),(R-.13,.45),(R-.4,.2),(.001,.2)],gl)
    rd=random.Random(3);r=.52;F=['#1F66B5',OR,'#2AA198','#B23A72','#F0B93A','#7446BE'];z=.75;k=0
    while z<4.7:
        for q,m in((R-.75,15),(R-1.75,9),(R-2.7,2)):
            v=rd.random()*6
            for i in range(m):
                a=v+2*math.pi*i/m;c=F[rd.randrange(6)];kugel(r,mat('mu'+c,c,.18,Coat_Weight=1),(q*math.cos(a),q*math.sin(a),z+rd.uniform(-.1,.1)),seg=28)
        z+=.86
    for x,y,c in((4.6,-1.4,OR),(4.2,.9,'#1F66B5'),(-4.3,-1.6,'#2AA198')):kugel(r,mat('mu'+c,c,.18,Coat_Weight=1),(x,y,r),seg=48)
def pakete():
    k=mat('pk','#CF9F69',.75,bump=.08,bscale=14);b=mat('pt','#E9CFA6',.35)
    def p(a,t,h,n,w,hh,loc,rz):
        v=set(bpy.data.objects);quader(a,t,h,k,bev=.07);quader(.9,t+.03,.02,b,bev=0,loc=(0,0,h));quader(.9,.02,h*.3,b,bev=0,loc=(0,-t/2-.01,h*.7));schild(n,w,hh,0,-t/2-.03,h*.38,.6);gruppe(v,loc,rz)
    p(6.6,4.6,4.2,'w1',4.4,2.05,(0,0,0),0);p(4.9,3.8,2.9,'w2',3.3,1.6,(.2,0,4.22),.16)
def schwein():
    r=mat('sr','#F2A7B4',.35,Coat_Weight=.6);d=mat('sd','#D97F92',.4);s=mat('ss2','#22303F',.2,Coat_Weight=1);a=set(bpy.data.objects)
    kugel(2.7,r,(0,0,3.6));o=bpy.context.object or list(set(bpy.data.objects)-a)[0]
    o=list(set(bpy.data.objects)-a)[0];o.scale=(1.28,1,1)
    for x in(-1.7,1.7):
        for y in(-1.2,1.2):zyl(.6,1.7,r,bev=.15,loc=(x,y,0))
    e=set(bpy.data.objects);zyl(1.05,.9,d,bev=.18);g=gruppe(e,(-3.2,-.25,3.7));g.rotation_mode='XYZ';g.rotation_euler=(0,math.radians(-90),0)
    for y in(-.6,.1):kugel(.17,s,(-4.12,y,3.75),seg=24)
    kugel(.24,s,(-2.75,-1.55,4.6),seg=32);kugel(.24,s,(-2.75,1.15,4.6),seg=32)
    for y in(-1.3,1.3):
        e=set(bpy.data.objects);spitz([(.7*math.cos(2*math.pi*i/32),.3*math.sin(2*math.pi*i/32)) for i in range(32)],1.3,d);g=gruppe(e,(-1.5,y,5.6));g.rotation_mode='XYZ';g.rotation_euler=(.35 if y<0 else -.35,-.3,0)
    quader(1.7,.24,.12,s,bev=.02,loc=(.3,0,6.22))
    m=mat('sg','#E9B23C',.25,Metallic=1);e=set(bpy.data.objects);zyl(1.0,.18,m,bev=.05);g=gruppe(e,(.3,.09,7.1));g.rotation_mode='XYZ';g.rotation_euler=(math.pi/2,0,0)
    for i,(x,y,h) in enumerate(((4.7,-1.6,3),(5.3,.8,5),(3.9,-3.0,1))):
        for j in range(h):zyl(.95,.2,m,bev=.05,loc=(x+.04*(j%2),y,j*.21))
def karten(z='7409'):
    w=mat('ka','#FFFFFF',.5);c=[BL,OR,'#2AA198','#7446BE']
    for i,n in enumerate(z):
        v=set(bpy.data.objects);quader(2.5,.22,3.4,mat('kr%d'%i,c[i],.45),bev=.1);schild('k'+n,2.1,2.9,0,-.125,1.72,.55);quader(1.6,1.3,.3,mat('kr%d'%i,c[i],.45),bev=.08)
        gruppe(v,((i-1.5)*2.85,[0,-.35,.1,-.25][i],0),[.1,-.06,.05,-.1][i])
