from dezimal_teile import *
def wuerfelbau(a,b,c,m,s=.62,loc=(0,0,0)):
    # Stangen und Platten mit Kerben
    for i in range(a):
        for j in range(b):
            for k in range(c):quader(s*.97,s*.97,s*.97,m,bev=.045,seg=3,loc=(loc[0]+i*s,loc[1]+j*s,loc[2]+k*s))
def zehner():
    p=mat('pk','#C2457F',.45);b=mat('bk','#2F74C8',.45);g=mat('gk','#2E8B57',.45)
    wuerfelbau(10,10,1,p,loc=(-7.3,-2.6,0));wuerfelbau(10,10,1,p,loc=(-6.9,-2.2,.62))
    for i in range(3):wuerfelbau(1,10,1,b,loc=(1.1+i*1.15,-2.6,0))
    for i,(x,y) in enumerate(((5.2,-2.4),(6.5,-1.9),(5.4,-.9),(6.6,-.3))):wuerfelbau(1,1,1,g,loc=(x,y,0))
def liegestift(f,x,y,z,l=7.2,rz=0,rot=0):
    a=set(bpy.data.objects);stift(l,mat('sf'+f+str(random.random()),f,.3));e=gruppe(a,(x,y,z));e.rotation_mode='ZXY';e.rotation_euler=(math.pi/2,0,rz);return e
def buendel(loc=(0,0,0)):
    F=['#3F86D6','#E9566B','#F2B52E','#2FA38A','#7A4FC4'];r=.44
    pos=[(-1.5*2*r,0),(-.5*2*r,0),(.5*2*r,0),(1.5*2*r,0),(-2*r,1),(0,1),(2*r,1),(-r,2),(r,2),(0,3)]
    for i,(x,z) in enumerate(pos):liegestift(F[i%5],loc[0]+x,loc[1]+3.6,.42+z*.76)
    m=mat('gummi','#C63F38',.6)
    for y in(1.2,-1.0):
        c=bpy.data.curves.new('g','CURVE');c.dimensions='3D';c.bevel_depth=.07;s=c.splines.new('NURBS');P=[(-2.25,.0),(-1.9,.95),(-.45,3.2),(.45,3.2),(1.9,.95),(2.25,.0),(1.6,-.05),(-1.6,-.05)];s.points.add(len(P)-1)
        for q,(x,z) in zip(s.points,P):q.co=(loc[0]+x,loc[1]+y,z+.08,1)
        s.use_cyclic_u=True;s.order_u=3;o=bpy.data.objects.new('g',c);bpy.context.collection.objects.link(o);c.materials.append(m)
def stifte13():
    buendel((-3,0,0));F=['#3F86D6','#E9566B','#F2B52E']
    for i in range(3):liegestift(F[i],2.0+i*1.6,3.5+(.2,-.15,.1)[i],.42,rz=(.05,-.04,.06)[i])
def stapel():
    random.seed(6)
    for i in range(10):
        a=set(bpy.data.objects);scheibe(1.5,.36,'m10.png','#D6A93E',(0,0,0),random.uniform(-.4,.4));gruppe(a,(-2.6+random.uniform(-.05,.05),random.uniform(-.05,.05),i*.365))
    scheibe(1.85,.42,'m1.png','#B9BDC4',(2.7,-.3,0),.05)
