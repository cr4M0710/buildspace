from pyt_teile import *
def bogen_(f,x0,x1,r,m,n=36,y=0,z=0):
    P=[(x0+(x1-x0)*i/n,y,z+f(x0+(x1-x0)*i/n)) for i in range(n+1)]
    for i in range(n):stab3(P[i],P[i+1],r,m,16)
    for p in P:kugel(r,m,p,seg=16)
def punkte_(f,x0,x1,n,r,m,y=0):
    for i in range(n+1):
        x=x0+(x1-x0)*i/n;kugel(r,m,(x,y,f(x)),seg=24)
def schuessel():
    w=mat('sw2','#F3F7FC',.35,Coat_Weight=.5);g=mat('sg2','#55647A',.4);R=4.6;k=.115
    a=set(bpy.data.objects);n=26;P=[(R*i/n,k*(R*i/n)**2) for i in range(n+1)];dreh([(max(r,.001),z) for r,z in P]+[(max(r,.001),z+.16) for r,z in reversed(P)],w)
    F=1/(4*k)
    for i in range(3):
        t=math.pi/2+2*math.pi*i/3;stab3((R*.9*math.cos(t),R*.9*math.sin(t),k*(R*.9)**2),(0,0,F+.5),.07,g,12)
    zyl(.42,1.0,mat('sf',OR,.4,Coat_Weight=.5),bev=.1,loc=(0,0,F+.1));zyl(.7,.5,g,bev=.08,loc=(0,0,-.45))
    e=gruppe(a,(0,0,4.6));e.rotation_mode='XYZ';e.rotation_euler=(math.radians(52),0,math.radians(26))
    zyl(.34,4.3,g,bev=.05,loc=(.1,.5,.2));zyl(2.0,.4,g,bev=.1,loc=(.1,.5,0))
def ball_(r,loc):
    m=mat('bb',OR,.55,bump=.08,bscale=40);d=mat('bd','#3A2A22',.6);kugel(r,m,loc,seg=64)
    a=set(bpy.data.objects)
    for rot in((0,0,0),(math.pi/2,0,0),(math.pi/2,0,math.pi/2)):
        b=set(bpy.data.objects);n=64;P=[(r*1.004*math.cos(2*math.pi*i/n),r*1.004*math.sin(2*math.pi*i/n),0) for i in range(n+1)]
        for i in range(n):stab3(P[i],P[i+1],r*.022,d,8)
        e=gruppe(b,(0,0,0));e.rotation_mode='XYZ';e.rotation_euler=rot
    e=gruppe(a,loc);e.rotation_mode='XYZ';e.rotation_euler=(.4,.3,.2)
def korb():
    f=lambda x:9.0-.17*(x+.6)**2;p=mat('kp',BL,.5)
    punkte_(f,-5.6,3.5,13,.13,p);ball_(.8,(-.6,0,9.0))
    g=mat('kg2','#55647A',.4);w=mat('kw','#F7FAFD',.4);o=mat('ko',OR,.4)
    zyl(.2,8.2,g,bev=.05,loc=(6.2,0,0));zyl(1.2,.3,g,bev=.08,loc=(6.2,0,0));stab3((6.2,0,7.9),(5.2,0,7.9),.12,g)
    quader(.18,3.6,2.6,w,bev=.05,loc=(5.1,0,6.4));quader(.06,1.2,.9,mat('kr',BL,.5),bev=.02,loc=(4.98,0,6.7));quader(.05,.98,.68,w,bev=.01,loc=(4.95,0,6.81))
    n=48;c=(4.0,0,6.4);R=.92;P=[(c[0]+R*math.cos(2*math.pi*i/n),R*math.sin(2*math.pi*i/n),c[2]) for i in range(n+1)]
    for i in range(n):stab3(P[i],P[i+1],.07,o,12)
    q=mat('kn','#FFFFFF',.8)
    for i in range(12):
        for s in(1,-1):
            a=2*math.pi*i/12;b=a+s*.5;stab3((c[0]+R*math.cos(a),R*math.sin(a),6.38),(c[0]+.55*math.cos(b),.55*math.sin(b),5.1),.025,q,8)
def tunnel():
    s=mat('ts2','#C9CFD8',.85,bump=.15,bscale=9);g=mat('tg','#7CBF7A',.95,bump=.4,bscale=5);d=mat('tr2','#4B5563',.85,bump=.1,bscale=20)
    f=lambda x:5.2-5.2*(x/3.3)**2;n=30;A=[(-3.3+6.6*i/n,max(.0,f(-3.3+6.6*i/n))) for i in range(n+1)]
    # Portal mit Parabelöffnung
    hoch_([(-6.4,0)]+A+[(6.4,0),(6.4,5.2),(4.6,7.4),(-4.6,7.4),(-6.4,5.2)],1.0,s,loc=(0,-1.0,0),bev=.06)
    hoch_([(-3.3,0.02)]+A[1:-1]+[(3.3,.02)],.2,mat('tb','#141B27',1),loc=(0,.2,0),bev=0)
    hoch_([(-8.2,0),(8.2,0),(7.2,3.6),(5.2,7.4),(2.2,8.9),(-1.4,8.9),(-4.8,7.6),(-7.0,4.4)],4.2,g,loc=(0,2.2,0),bev=.5)
    quader(5.2,7.6,.12,d,bev=.02,loc=(0,-3.4,0));w=mat('tw2','#FFFFFF',.6)
    for i in range(4):quader(.16,1.0,.03,w,bev=0,loc=(0,-6.4+i*1.7,.12))
    bogen_(f,-3.3,3.3,.17,mat('to',OR,.45),y=-1.6)
def fliesen():
    A=mat('f1','#EFD9B8',.55,bump=.05,bscale=12);B=mat('f2','#E2BF8F',.55,bump=.05,bscale=12);u=1.3
    quader(7*u+.5,7*u+.5,.3,mat('ff','#8B95A5',.8),bev=.08)
    for i in range(7):
        for j in range(7):quader(u*.94,u*.94,.24,A if (i+j)%2 else B,bev=.06,loc=((i-3)*u,(j-3)*u,.26))
    zyl(.75,1.3,mat('ft',OR,.6),bev=.12,loc=(3*u,3*u,.5));b=mat('fb2','#4E9A57',.8,bump=.6,bscale=4)
    for x,y,z,r in((0,0,2.5,.95),(-.5,.3,2.2,.65),(.5,-.2,2.2,.65),(.1,.5,2.9,.6)):kugel(r,b,(3*u+x,3*u+y,z),seg=40)
def beet():
    h=mat('bh2','#D9A566',.55,bump=.12,bscale=5);e=mat('be','#5B4030',1,bump=.9,bscale=9);gn=mat('bg3','#4E9A57',.8,bump=.4,bscale=6);L,B=10.4,6.5
    for y in(-B/2,B/2):quader(L+.35,.35,1.3,h,bev=.06,loc=(0,y,0))
    for x in(-L/2,L/2):quader(.35,B,1.3,h,bev=.06,loc=(x,0,0))
    quader(L-.2,B-.2,.95,e,bev=.05)
    import random;R=random.Random(4)
    for i in range(6):
        for j in range(4):
            x=-L/2+1.1+i*1.64;y=-B/2+.95+j*1.53;z=.95
            if j%2==0:
                for k in range(7):
                    t=2*math.pi*k/7;stab3((x,y,z),(x+.5*math.cos(t),y+.5*math.sin(t),z+.75),.07,gn,10)
                kugel(.28,mat('bo2',OR,.5),(x,y,z+.12),seg=24)
            else:
                for k in range(8):
                    t=2*math.pi*k/8;kugel(.3,gn,(x+.32*math.cos(t),y+.32*math.sin(t),z+.24),seg=20)
                kugel(.38,mat('bs3','#8CCB76',.7,bump=.4,bscale=6),(x,y,z+.38),seg=24)
def brunnen():
    s=mat('br1','#D8DEE7',.7,bump=.1,bscale=9);w=mat('br2','#7FB6EC',.08,Coat_Weight=1);j=mat('br3','#BFE0FB',.05,Coat_Weight=1,Transmission_Weight=.35)
    dreh([(.001,0),(5.6,0),(5.8,.2),(5.8,1.5),(5.6,1.65),(5.0,1.65),(4.9,1.5),(4.9,.4),(.001,.4)],s);zyl(4.92,.75,w,bev=.01,loc=(0,0,.4))
    dreh([(.001,.4),(.8,.4),(.6,1.0),(.45,2.2),(.7,2.6),(.001,2.6)],s)
    for i in range(6):
        a=2*math.pi*i/6+.26;f=lambda r:2.6+3.3*r-r*r*1.02;n=30;P=[]
        for k in range(n+1):
            r=3.66*k/n;P.append((r*math.cos(a),r*math.sin(a),f(r)))
        for k in range(n):stab3(P[k],P[k+1],.12-.03*k/n,j,14)
        for p in P:kugel(.12,j,p,seg=14)
        for t in range(5):kugel(.13,j,(P[-1][0]+.35*math.cos(t*1.3),P[-1][1]+.35*math.sin(t*1.3),1.2+.12*t),seg=14)
def hang():
    g=mat('hg','#7CBF7A',.95,bump=.35,bscale=6);e=mat('he','#A9764A',.95,bump=.3,bscale=6)
    a=.42;hoch_([(-6.4,0),(6.4,0),(6.4,12.8*a)],5.4,e,bev=.06);hoch_([(-6.4,.02),(6.4,12.8*a+.02),(6.4,12.8*a+.42),(-6.75,.12)],5.5,g,bev=.08)
    h=lambda x:(x+6.4)*a+.62;f=lambda x:h(-5.6)+2.2*(x+5.6)-.19*(x+5.6)**2
    x1=-5.6+(2.2-a)/.19;punkte_(f,-5.6,x1,12,.14,mat('hp',BL,.5),y=-1.2);x=-5.6+.36*(x1+5.6);kugel(.62,mat('hb','#F7FAFD',.45,Coat_Weight=.4),(x,-1.2,f(x)),seg=48)
    zyl(.1,3.0,mat('hs','#55647A',.4),bev=.02,loc=(x1,-1.2,h(x1)-.4));hoch_([(0,0),(1.7,.55),(0,1.1)],.06,mat('hf',OR,.6),loc=(x1+.08,-1.2,h(x1)+1.4),bev=.01)
def bruecke():
    s=mat('bk',BL,.4,Coat_Weight=.4);d=mat('bd2','#6B7687',.7);p=mat('bp','#C9CFD8',.8,bump=.1,bscale=9);w=mat('bw3','#9CC7F0',.12,Coat_Weight=1)
    f=lambda x:2.5+4.6-4.6*(x/6)**2
    quader(17,7.4,.12,w,bev=.03)
    for x in(-7.4,7.4):quader(2.4,4.6,2.2,p,bev=.12,loc=(x,0,0))
    quader(16.6,3.6,.42,d,bev=.05,loc=(0,0,2.2));m=mat('bm2','#FFFFFF',.6)
    for i in range(9):quader(.9,.12,.03,m,bev=0,loc=(-7.2+i*1.8,0,2.62))
    for y in(-1.7,1.7):
        bogen_(f,-6,6,.2,s,y=y)
        for i in range(1,10):
            x=-6+12*i/10;stab3((x,y,2.6),(x,y,f(x)),.05,mat('bs4','#44546A',.4),10)
        stab3((-8.2,y,3.2),(8.2,y,3.2),.05,d,10)
