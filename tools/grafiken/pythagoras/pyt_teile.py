from pot_teile import *
def hoch_(pts,d,m,loc=(0,0,0),bev=.03):
    """Vieleck in der x-z-Ebene, Dicke d in y"""
    a=set(bpy.data.objects);prisma(pts,d,m,bev=bev);e=gruppe(a,(loc[0],loc[1]+d/2,loc[2]));e.rotation_mode='XYZ';e.rotation_euler=(math.pi/2,0,0);return e
def flaeche345(s=1.05,h=.5):
    """Quadrate 9, 16 und 25 aus Würfeln um ein Dreieck"""
    F=[mat('fa',BL,.4,Coat_Weight=.4),mat('fb',OR,.4,Coat_Weight=.4),mat('fc',LI,.4,Coat_Weight=.4)]
    def q(n,m,o,u):
        v=(-u[1],u[0])
        for i in range(n):
            for j in range(n):
                x=o[0]+(u[0]*(i+.5)+v[0]*(j+.5))*s;y=o[1]+(u[1]*(i+.5)+v[1]*(j+.5))*s
                a=set(bpy.data.objects);quader(s*.94,s*.94,h,m,bev=.07);gruppe(a,(x,y,0),math.atan2(u[1],u[0]))
    q(4,F[0],(0,-4*s),(1,0));q(3,F[1],(-3*s,0),(1,0));q(5,F[2],(4*s,0),(.6*1,.8))
    # Quadrat über c: von (4,0) nach (0,3) liegt außen
    prisma([(.06,.06),(4*s-.16,.06),(.06,3*s-.1)],h,mat('fd','#F4F7FB',.5),bev=.05)
def boot():
    r=mat('bo',BL,.35,Coat_Weight=.6);w=mat('bw2','#F7FAFD',.7);h=mat('bm','#8A5530',.45)
    n=28;L=4.6;P=[]
    for i in range(n+1):
        t=i/n;x=-L+2*L*t;b=1.35*math.sin(math.pi*min(1,.16+.84*t)**1.0)**.75 if t<1 else 0;P.append((x,max(b,.02)))
    pts=[(x,-b) for x,b in P]+[(x,b) for x,b in reversed(P)]
    prisma(pts,1.0,r,bev=.18,seg=5);prisma([(x*.93,y*.8) for x,y in pts],.08,h,bev=.03,loc=(0,0,.98))
    zyl(.12,9.4,h,bev=.03,loc=(.5,0,1.0));stab3((.5,0,2.0),(-3.9,0,2.0),.1,h)
    hoch_([(.34,2.12),(.34,9.9),(-3.8,2.12)],.07,w);hoch_([(.75,1.7),(4.2,1.7),(.75,8.4)],.07,mat('bs2',OR,.7))
def schnur():
    s=mat('sn','#E2C08A',.9,bump=.4,bscale=20);k=mat('sk',OR,.5);p=mat('sp','#8A5530',.5);u=2.1
    E=[(0,0),(4*u,0),(0,3*u)];ox,oy=-2*u,-1.5*u;z=.62
    N=[]
    for i in range(3):
        a,b=E[i],E[(i+1)%3];n=[4,5,3][i];P=[(a[0]+(b[0]-a[0])*j/n,a[1]+(b[1]-a[1])*j/n) for j in range(n+1)]
        stab3((a[0]+ox,a[1]+oy,z),(b[0]+ox,b[1]+oy,z),.1,s,16);N+=P[:-1]
    for i,(x,y) in enumerate(N):kugel(.25,k,(x+ox,y+oy,z),seg=28)
    for x,y in E:zyl(.2,1.5,p,bev=.06,loc=(x+ox,y+oy,0));
def tor():
    h=mat('th','#D9A566',.55,bump=.12,bscale=5);d=mat('td','#8A5530',.55,bump=.1,bscale=5);b,hh=8.4,6.2
    for x in(-b/2,b/2):quader(.62,.5,hh,h,bev=.07,loc=(x,0,.3))
    for z in(.9,hh-.55):quader(b,.42,.62,h,bev=.07,loc=(0,-.02,z))
    for i in range(7):quader(.72,.16,hh-.6,mat('tl','#EBC48F',.6),bev=.05,loc=(-b/2+1.05+i*1.05,.26,.6))
    a=math.atan2(hh-2.05,b-.62);L=math.hypot(hh-2.05,b-.62);x=set(bpy.data.objects);quader(L-.45,.3,.6,mat('tk2',BL,.45),bev=.06,loc=(0,0,-.3));e=gruppe(x,(0,-.3,(hh+1.0)/2));e.rotation_mode='XYZ';e.rotation_euler=(0,-a,0)
def karton(a=7,b=4.4,h=4.6):
    g=GL();k=mat('kk2','#1B2F4A',.4)
    for x,y,bx,by in((0,b/2,a,.1),(0,-b/2,a,.1),(-a/2,0,.1,b),(a/2,0,.1,b)):quader(bx,by,h,g,bev=.02,loc=(x,y,0))
    C=[(x*a/2,y*b/2,z) for x in(-1,1) for y in(-1,1) for z in(.05,h)]
    for i in range(8):
        for j in range(i):
            if sum(abs(C[i][q]-C[j][q])>.01 for q in range(3))==1:stab3(C[i],C[j],.08,k,12)
    A,B,D=(-a/2,-b/2,.1),(a/2,b/2,h),(a/2,b/2,.1);stab3(A,B,.17,mat('kd',LI,.35,Coat_Weight=.5));stab3(A,D,.12,mat('ke',BL,.4));
def leiter_():
    w=mat('lw','#EFE6D8',.85,bump=.12,bscale=14);r=mat('lr','#C8643C',.7);d=mat('ld2','#D9A566',.5);q=3.4;H=8.2
    quader(9.4,.6,9.6,w,bev=.05,loc=(1.2,.3,0));quader(10.2,1.4,.5,r,bev=.1,loc=(1.2,.1,9.6))
    quader(2.7,.2,2.9,mat('lf','#FFFFFF',.5),bev=.05,loc=(3.4,-.02,4.9));quader(2.3,.1,2.5,mat('lg2','#8DB9EA',.1,Coat_Weight=1),bev=.02,loc=(3.4,-.12,5.1));quader(.1,.12,2.5,mat('lf','#FFFFFF',.5),bev=.01,loc=(3.4,-.18,5.1));quader(3.1,.5,.2,mat('lf','#FFFFFF',.5),bev=.04,loc=(3.4,-.15,4.75))
    for x in(-2.3,-.5):stab3((x,-q,.1),(x,-.08,H),.12,d,20)
    for i in range(1,11):
        t=i/11;stab3((-2.3,-q+(q-.08)*t,.1+(H-.1)*t),(-.5,-q+(q-.08)*t,.1+(H-.1)*t),.08,d,16)
def schirm():
    g=mat('sg','#2B3647',.35);b,h=9.6,5.9
    a=set(bpy.data.objects);quader(b,.34,h,g,bev=.12,loc=(0,0,1.7));quader(b-.4,.06,h-.4,mat('ss','#BFD9F5',.25,Coat_Weight=1),bev=.02,loc=(0,-.18,1.9))
    A,B=(-b/2+.25,-.24,1.95),(b/2-.25,-.24,1.7+h-.25);stab3(A,B,.1,mat('sd',LI,.4),16)
    quader(.9,.4,1.8,g,bev=.05,loc=(0,.1,.1));quader(4.2,2.2,.2,g,bev=.08,loc=(0,.1,0))
def drachenschnur():
    a=set(bpy.data.objects);drachen(False);e=gruppe(a,(3.6,0,8.4),0,.62);e.rotation_mode='XYZ';e.rotation_euler=(math.radians(74),0,math.radians(8))
    zyl(.16,1.3,mat('dp','#8A5530',.5),bev=.05,loc=(-4.4,0,.1));stab3((-4.4,0,1.2),(3.5,.05,8.0),.045,mat('ds','#44546A',.6),12)
    prisma([(-5.6,-1.6),(5.6,-1.6),(5.6,1.6),(-5.6,1.6)],.12,mat('dg','#7CBF7A',.9,bump=.3,bscale=8),bev=.05,loc=(0,0,.0))
    m=mat('dm','#FFFFFF',.6)
    for i in range(16):
        x=-4.3+i*.52;quader(.3,.09,.02,m,bev=0,loc=(x,-.55,.115))
