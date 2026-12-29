from dezimal_teile import *
def lineal(l=12,f='#2F74C8'):
    # Lineal mit 0 bis 15 cm, darüber ein Stift von 0 bis l
    x0=-7.5;m=mat('lk','#EFC96A',.4);quader(16,2.4,.26,m,bev=.05,loc=(0,-1.3,0));tafel((-7.97,-2.47,.266),(7.97,-2.47,.266),(7.97,-.13,.266),(-7.97,-.13,.266),bildmat('lb','strahl_lineal.png',.4))
    a=set(bpy.data.objects);stift(l,mat('lf',f,.3));e=gruppe(a,(x0,.33,.40));e.rotation_euler=(0,math.pi/2,0)
def radierer(loc,rz):
    a=set(bpy.data.objects);quader(3.0,1.5,.85,mat('r1','#FFFFFF',.7),bev=.16);quader(1.75,1.54,.89,mat('r2','#1F5FA8',.55),bev=.05,loc=(-.55,0,-.0));gruppe(a,loc,rz)
def thermo(t=-5):
    w=mat('tr','#FFFFFF',.35);o=quader(5.0,12.8,.5,w,bev=.22,seg=6);o.rotation_euler=(math.pi/2,0,0);o.location=(0,.5,6.6)
    y=-.012;tafel((-2.3,y,.4),(2.3,y,.4),(2.3,y,12.8),(-2.3,y,12.8),bildmat('tb','strahl_thermo.png',.5))
    z=.4+2.2+(t+10)/40*9.2;r=mat('fl','#D42A22',.2,Coat_Weight=.6)
    q=zyl(.17,z-1.5,r,n=32);q.location=(0,-.2,1.5);kugel(.5,r,(0,-.3,1.6),seg=48)
    g=GL();q=zyl(.3,10.9,g,n=48);q.location=(0,-.2,1.6);kugel(.3,g,(0,-.2,12.3),seg=32)
    quader(5.6,2.6,.45,mat('fu','#1F5FA8',.4),bev=.12,loc=(0,.3,0))
def eis(x,y,s,rz,k=0):
    m=mat('ei%s'%x,'#DDF0FF',.12,Transmission_Weight=.82,IOR=1.22,bump=.35,bscale=1.4);o=quader(s,s,s,m,bev=s*.16,seg=6);o.location=(x,y,.02);o.rotation_euler=(k,0,rz)
    n=m.node_tree;p=n.nodes['Principled BSDF'];u=[q for q in n.nodes if q.type=='OUTPUT_MATERIAL'][0];t=n.nodes.new('ShaderNodeBsdfTransparent');l=n.nodes.new('ShaderNodeLightPath');v=n.nodes.new('ShaderNodeMixShader')
    n.links.new(l.outputs['Is Shadow Ray'],v.inputs[0]);n.links.new(p.outputs[0],v.inputs[1]);n.links.new(t.outputs[0],v.inputs[2]);n.links.new(v.outputs[0],u.inputs['Surface'])
def digital():
    # Kühlschrank-Thermometer
    a=set(bpy.data.objects);quader(8.6,5.6,1.0,mat('dg','#FFFFFF',.35),bev=.4,seg=8);quader(7.2,3.6,.05,mat('dr','#2B3A4E',.4),bev=.02,loc=(0,.45,1.0));tafel((-3.4,-1.17,1.06),(3.4,-1.17,1.06),(3.4,2.07,1.06),(-3.4,2.07,1.06),bildmat('da','strahl_anzeige.png',.25))
    for x,f in((-2.4,'#1F5FA8'),(0,'#B9C4D2'),(2.4,'#F08A2C')):zyl(.42,.16,mat('kn'+f,f,.4),bev=.05,loc=(x,-2.05,1.0))
    e=gruppe(a,(0,.6,2.35));e.rotation_euler=(math.radians(58),0,0)
def eisfach():
    digital();eis(-5.2,-2.2,1.9,.3);eis(-3.0,-3.3,1.7,-.25);eis(4.9,-2.0,2.0,-.4)
def leiste():
    # Holzleiste aus vier Vierteln, drei davon orange
    for i in range(4):quader(2.9,2.6,1.0,mat('q%d'%i,'#F08A2C' if i<3 else '#A9CBF2',.4),bev=.12,loc=((i-1.5)*3.0,0,0))
