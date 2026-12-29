from basis import *
q=float(sys.argv[1]) if len(sys.argv)>1 else 1
s=neu(int(1600*q),int(1000*q),spp=int(30+30*q),welt='#EAF2FC',ws=.5)
boden(mat('t','#BCD3EC',.8),g=60)
P=bildmat('karo','/home/claude/render/karo.png',.8)
def blatt(cx,cy,w,h,rot,z,m):
    c,n=math.cos(rot),math.sin(rot);p=[(cx+x*c-y*n,cy+x*n+y*c,z) for x,y in((-w/2,-h/2),(w/2,-h/2),(w/2,h/2),(-w/2,h/2))];tafel(*p,m)
blatt(0,0,40,28,0,.02,P)
kart=lambda n,f:mat(n,f,.72,bump=.12,bscale=60)
bl,he,na,orr,cr,te=kart('bl','#3F86D6'),kart('he','#9CC4F0'),kart('na','#2A5592'),kart('or','#FF9A3D'),kart('cr','#FFD98E'),kart('te','#43B3A6')
T=.28
def form(pts,m,z=.03):prisma(pts,T,m,bev=.035,seg=3,loc=(0,0,z))
form([(-12,-5),(-5,-5),(-5,1),(-12,1)],bl)
form([(-3,-1),(5,-1),(1,6)],orr)
form([(-11,3),(-5,3),(-3,7),(-9,7)],te)
form([(6,2),(14,2),(12,7),(8,7)],he)
form([(x+10,y-3.5) for x,y in kreis(3.6)],na)
form([(0,-7.5),(4,-7.5),(4,-3.5),(0,-3.5)],cr)
L=bildmat('lin','/home/claude/render/lineal.png',.35)
def dreht(x,y,cx,cy,r):return(cx+x*math.cos(r)-y*math.sin(r),cy+x*math.sin(r)+y*math.cos(r))
cx,cy,r=-6.5,-8.7,.05;quader(17,3,.32,mat('lk','#F2CC82',.4),bev=.05,loc=(cx,cy,.03),rot=r)
e=[(*dreht(x,y,cx,cy,r),.355) for x,y in((-8.42,-1.42),(8.42,-1.42),(8.42,1.42),(-8.42,1.42))];tafel(*e,L)
def stift(p,rot,l=11):
    R=.46;ps=[(R*math.cos(math.pi/3*i),R*math.sin(math.pi/3*i)) for i in range(6)]
    g=[prisma(ps,l,mat('st','#2E6FB8',.3),bev=.05)]
    g.append(dreh([(R*.9,0),(.13,1.9)],mat('hz','#E9C391',.7)));g[-1].location=(0,0,l)
    g.append(dreh([(.13,0),(.02,.42)],mat('mi','#2B2F38',.4)));g[-1].location=(0,0,l+1.9)
    g.append(zyl(.48,.9,mat('ml','#C9CED6',.25,Metallic=1.0),bev=.03));g[-1].location=(0,0,-.9);g.append(zyl(.44,.9,mat('ra','#E9707A',.7),bev=.15));g[-1].location=(0,0,-1.8)
    e=bpy.data.objects.new('E',None);bpy.context.collection.objects.link(e)
    for x in g:x.parent=e
    e.rotation_euler=(math.pi/2,math.pi/6,rot);e.location=p
stift((5.2,-9.9,.45),math.pi/2+.2)
licht((-16,10,22),(0,0,0),5600,5,'#FFF3E2');licht((18,-10,16),(0,0,0),1200,14,'#DDEBFF')
kamera((1.2,-22,27),(.9,-1.0,0),41)
rendern('/home/claude/render/flaechen.png')
