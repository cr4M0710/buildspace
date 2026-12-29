from basis import *
q=float(sys.argv[1]) if len(sys.argv)>1 else 1
s=neu(int(1600*q),int(1000*q),spp=int(30+34*q),welt='#DCE9F8',ws=.55)
boden(mat('b','#EAF1FB',.7),g=80);obj('w',[(-80,9,0),(80,9,0),(80,9,60),(-80,9,60)],[(0,1,2,3)],mat('b2','#EAF1FB',.8))
blau=mat('bl','#3F86D6',.42,bump=.05);hell=mat('he',HELL,.4,bump=.05);navy=mat('na','#2A5592',.4,bump=.05);ora=mat('or','#FF9A3D',.42,bump=.05);cre=mat('cr','#FFE9BF',.45,bump=.05)
quader(3,3,3,blau,bev=.09,loc=(-4.3,.9,0),rot=.45)
quader(2.6,2.2,1.5,ora,bev=.07,loc=(-4.35,.85,3),rot=.15)
zyl(1.25,4.4,cre,bev=.08,loc=(-.7,2.6,0))
spitz(kreis(1.7),3.9,navy,bev=.05,loc=(2.35,2.1,0))
kugel(1.35,ora,loc=(4.9,.5,1.35))
a=1.55;spitz([(-a,-a),(a,-a),(a,a),(-a,a)],2.5,hell,bev=.05,loc=(-1.35,-1.35,0),rot=.35)
prisma([(0,0),(2.6,0),(0,2.2)],1.9,blau,bev=.06,loc=(4.6,-3.0,0),rot=2.1)
# Glasquader mit Wasser
gl=mat('gl','#FFFFFF',.02,Transmission_Weight=1,IOR=1.45);wa=mat('wa','#6FB4F2',.02,Transmission_Weight=1,IOR=1.33)
A,B,H,d=2.6,2.0,3.0,.055;L=(1.55,-1.2,0.005);R=-.3
def ring():
    o=[(-A/2,-B/2),(A/2,-B/2),(A/2,B/2),(-A/2,B/2)];i=[(x*(1-2*d/A),y*(1-2*d/B)) for x,y in o]
    v=[(x,y,0) for x,y in o]+[(x,y,H) for x,y in o]+[(x,y,H) for x,y in i]+[(x,y,d) for x,y in i]
    f=[(3,2,1,0)]+[(j,(j+1)%4,4+(j+1)%4,4+j) for j in range(4)]+[(4+j,4+(j+1)%4,8+(j+1)%4,8+j) for j in range(4)]+[(8+j,8+(j+1)%4,12+(j+1)%4,12+j) for j in range(4)]+[(12,13,14,15)]
    return obj('glas',v,f,gl,bev=.02,seg=2,loc=L,rot=R)
ring();quader(A-2*d-.004,B-2*d-.004,1.75,wa,loc=(L[0],L[1],d+.007),rot=R)
licht((-9,-9,14),(0,0,1),2600,4,'#FFF4E4');licht((10,-6,9),(0,0,1),750,8,'#DCEBFF');licht((0,6,13),(0,0,1),500,8)
kamera((.4,-19,7.6),(.25,.2,1.95),50)
rendern('/home/claude/render/koerper.png')
