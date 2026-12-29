import bpy, math, sys, random
from mathutils import Vector
def hexc(h,a=1):
    h=h.lstrip('#');c=[int(h[i:i+2],16)/255 for i in (0,2,4)]
    return tuple((x/12.92 if x<=.04045 else ((x+.055)/1.055)**2.4) for x in c)+(a,)
BLAU,HELL,NAVY,ORA,CREME,TEAL='#2E6FB8','#8DB9EA','#16365F','#F08A2C','#FFF3DC','#2AA198'
EXPO=-.05
def neu(w,h,spp=96,transparent=False,welt='#FFFFFF',ws=.55):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s=bpy.context.scene;s.render.engine='CYCLES';c=s.cycles;c.samples=spp;c.use_denoising=True;c.use_adaptive_sampling=True;c.adaptive_threshold=.02
    c.max_bounces=10;c.transmission_bounces=10;c.transparent_max_bounces=12;c.caustics_reflective=False;c.caustics_refractive=False;c.sample_clamp_indirect=4
    s.render.resolution_x=w;s.render.resolution_y=h;s.render.film_transparent=transparent
    s.view_settings.view_transform='Standard';s.view_settings.exposure=EXPO
    W=bpy.data.worlds.new('W');s.world=W;W.use_nodes=True;b=W.node_tree.nodes.get('Background') or W.node_tree.nodes.new('ShaderNodeBackground')
    b.inputs[0].default_value=hexc(welt);b.inputs[1].default_value=ws
    return s
def mat(name,farbe,rough=.45,**k):
    m=bpy.data.materials.new(name);m.use_nodes=True;n=m.node_tree;p=n.nodes['Principled BSDF']
    p.inputs['Base Color'].default_value=hexc(farbe);p.inputs['Roughness'].default_value=rough
    for a,v in k.items():
        if a in('bump','bscale','var'):continue
        p.inputs[a.replace('_',' ')].default_value=v
    if k.get('bump'):
        t=n.nodes.new('ShaderNodeTexNoise');t.inputs['Scale'].default_value=k.get('bscale',40);t.inputs['Detail'].default_value=6
        co=n.nodes.new('ShaderNodeTexCoord');n.links.new(co.outputs['Object'],t.inputs['Vector'])
        b=n.nodes.new('ShaderNodeBump');b.inputs['Strength'].default_value=k['bump'];b.inputs['Distance'].default_value=.02
        n.links.new(t.outputs[0],b.inputs['Height']);n.links.new(b.outputs[0],p.inputs['Normal'])
    return m
def obj(name,v,f,m,bev=.0,seg=4,smooth=False,loc=(0,0,0),rot=0):
    me=bpy.data.meshes.new(name);me.from_pydata(v,[],f);me.validate();me.update();o=bpy.data.objects.new(name,me);bpy.context.collection.objects.link(o)
    o.location=loc;o.rotation_euler=(0,0,rot) if not isinstance(rot,tuple) else rot
    if m:me.materials.append(m)
    import bmesh;bm=bmesh.new();bm.from_mesh(me);bmesh.ops.recalc_face_normals(bm,faces=bm.faces);bm.to_mesh(me);bm.free()
    if bev:
        b=o.modifiers.new('b','BEVEL');b.width=bev;b.segments=seg;b.limit_method='ANGLE';b.angle_limit=math.radians(25)
    if smooth or bev:
        for p in me.polygons:p.use_smooth=True
        e=o.modifiers.new('n','WEIGHTED_NORMAL');e.keep_sharp=True
    return o
def prisma(pts,h,m,**k):
    n=len(pts);v=[(x,y,0) for x,y in pts]+[(x,y,h) for x,y in pts];f=[tuple(range(n))[::-1],tuple(range(n,2*n))]+[(i,(i+1)%n,n+(i+1)%n,n+i) for i in range(n)]
    return obj('p',v,f,m,**k)
def kreis(r,n=128):return [(r*math.cos(2*math.pi*i/n),r*math.sin(2*math.pi*i/n)) for i in range(n)]
def quader(a,b,h,m,**k):return prisma([(-a/2,-b/2),(a/2,-b/2),(a/2,b/2),(-a/2,b/2)],h,m,**k)
def zyl(r,h,m,n=128,**k):return prisma(kreis(r,n),h,m,**k)
def spitz(pts,h,m,**k):
    n=len(pts);v=[(x,y,0) for x,y in pts]+[(0,0,h)];return obj('s',v,[tuple(range(n))[::-1]]+[(i,(i+1)%n,n) for i in range(n)],m,**k)
def kugel(r,m,loc=(0,0,0),seg=128):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=seg,ring_count=seg//2,radius=r,location=loc);o=bpy.context.object;o.data.materials.append(m)
    for p in o.data.polygons:p.use_smooth=True
    return o
def dreh(profil,m,n=128,loc=(0,0,0),**k):
    v=[];f=[];q=len(profil)
    for i in range(n):
        a=2*math.pi*i/n;v+=[(r*math.cos(a),r*math.sin(a),z) for r,z in profil]
    for i in range(n):
        for j in range(q-1):f.append((i*q+j,((i+1)%n)*q+j,((i+1)%n)*q+j+1,i*q+j+1))
    o=obj('d',v,f,m,loc=loc,smooth=True,**k);o.modifiers.clear();return o
def licht(loc,ziel,staerke,groesse,farbe='#FFFFFF'):
    L=bpy.data.lights.new('L','AREA');L.energy=staerke;L.size=groesse;L.color=hexc(farbe)[:3];o=bpy.data.objects.new('L',L);bpy.context.collection.objects.link(o);o.location=loc
    o.rotation_euler=(Vector(ziel)-Vector(loc)).to_track_quat('-Z','Y').to_euler();return o
def kamera(loc,ziel,brenn=60,fstop=None,fokus=None):
    C=bpy.data.cameras.new('C');C.lens=brenn;o=bpy.data.objects.new('C',C);bpy.context.collection.objects.link(o);o.location=loc
    o.rotation_euler=(Vector(ziel)-Vector(loc)).to_track_quat('-Z','Y').to_euler();bpy.context.scene.camera=o
    if fstop:C.dof.use_dof=True;C.dof.aperture_fstop=fstop;C.dof.focus_distance=(Vector(fokus or ziel)-Vector(loc)).length
    return o
def boden(m=None,fang=False,g=60):
    o=obj('boden',[(-g,-g,0),(g,-g,0),(g,g,0),(-g,g,0)],[(0,1,2,3)],m)
    if fang:o.is_shadow_catcher=True
    return o
def rendern(pfad):
    s=bpy.context.scene;s.render.image_settings.file_format='PNG';s.render.image_settings.color_mode='RGBA' if s.render.film_transparent else 'RGB';s.render.filepath=pfad;bpy.ops.render.render(write_still=True)

def bildmat(name,pfad,rough=.5,**k):
    m=mat(name,'#FFFFFF',rough,**k);n=m.node_tree;t=n.nodes.new('ShaderNodeTexImage');t.image=bpy.data.images.load(pfad);t.interpolation='Cubic'
    n.links.new(t.outputs['Color'],n.nodes['Principled BSDF'].inputs['Base Color']);return m
def tafel(p0,p1,p2,p3,m):
    """Viereck mit Bild (p0 links unten, gegen den Uhrzeigersinn)"""
    me=bpy.data.meshes.new('t');me.from_pydata([p0,p1,p2,p3],[],[(0,1,2,3)]);u=me.uv_layers.new();
    for i,c in enumerate([(0,0),(1,0),(1,1),(0,1)]):u.data[i].uv=c
    o=bpy.data.objects.new('t',me);bpy.context.collection.objects.link(o);me.materials.append(m);return o
