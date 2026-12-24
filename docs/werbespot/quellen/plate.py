import bpy,math,json,sys
from mathutils import Vector
from bpy_extras.object_utils import world_to_camera_view as wc
S='ARBEITSORDNER/film/plate/'
bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene
def mat(n,c,r=.5,e=0,tex=None,metal=0,coat=0):
    m=bpy.data.materials.new(n); m.use_nodes=True; b=m.node_tree.nodes['Principled BSDF']; b.inputs['Base Color'].default_value=(*c,1); b.inputs['Roughness'].default_value=r; b.inputs['Metallic'].default_value=metal; b.inputs['Coat Weight'].default_value=coat
    if e: b.inputs['Emission Color'].default_value=(*c,1); b.inputs['Emission Strength'].default_value=e
    if tex=='wood':
        N=m.node_tree; w=N.nodes.new('ShaderNodeTexNoise'); mp=N.nodes.new('ShaderNodeMapping'); tc=N.nodes.new('ShaderNodeTexCoord'); mp.inputs['Scale'].default_value=(.7,14,14); w.inputs['Scale'].default_value=2.4; w.inputs['Detail'].default_value=9; w.inputs['Distortion'].default_value=.6; cr=N.nodes.new('ShaderNodeValToRGB'); cr.color_ramp.elements[0].position=.32; cr.color_ramp.elements[0].color=(.10,.042,.018,1); cr.color_ramp.elements[1].position=.72; cr.color_ramp.elements[1].color=(.36,.17,.07,1)
        N.links.new(tc.outputs['Object'],mp.inputs[0]); N.links.new(mp.outputs[0],w.inputs[0]); N.links.new(w.outputs[0],cr.inputs[0]); N.links.new(cr.outputs[0],b.inputs['Base Color'])
    return m
def box(p,s,m,rot=(0,0,0),bev=.02):
    bpy.ops.mesh.primitive_cube_add(size=1,location=p,rotation=rot); o=bpy.context.object; o.scale=s; bpy.ops.object.transform_apply(location=False,rotation=False); 
    if bev: b=o.modifiers.new('b','BEVEL'); b.width=bev; b.segments=4
    o.data.materials.append(m); return o
def cyl(p,r,d,m,rot=(0,0,0),v=64):
    bpy.ops.mesh.primitive_cylinder_add(radius=r,depth=d,location=p,rotation=rot,vertices=v); o=bpy.context.object; o.data.materials.append(m); bpy.ops.object.shade_smooth_by_angle(); return o
wood=mat('w',(.3,.15,.07),.38,tex='wood',coat=.25); wall=mat('wall',(.09,.12,.2),.9); frame=mat('fr',(.55,.5,.44),.5); dark=mat('d',(.012,.014,.02),.25,metal=.6,coat=.5)
box((0,.6,-.05),(9,3.6,.1),wood); box((0,2.9,1.5),(12,.1,6),wall)
# Fenster: Abenddämmerung mit Bergen
def img(w=1024,h=768):
    import numpy as np
    y=np.linspace(0,1,h)[:,None]; x=np.linspace(0,1,w)[None]; A=np.array([1.0,.42,.16]);B=np.array([.42,.2,.42]);C=np.array([.03,.07,.24])
    t=np.clip(y*1.25-.12,0,1); c=np.where((t<.35)[...,None],A+(B-A)*(t/.35)[...,None],B+(C-B)*((t-.35)/.65)[...,None])*np.ones((h,w,1))
    def ridge(b,a,s): r=np.random.RandomState(s); return b+sum(a/k*np.sin(x*6.28*k*1.3+r.rand()*6.28) for k in(1,2,3,5,9,17,31))
    for b,a,s,col in((.36,.075,4,(.16,.13,.3)),(.26,.06,9,(.07,.075,.19)),(.13,.035,2,(.018,.025,.07))): k=1/(1+np.exp(-(ridge(b,a,s)-y)*400)); c=c*(1-k[...,None])+np.array(col)*k[...,None]
    r=np.random.RandomState(5)
    for _ in range(60):
        px,py=r.randint(w),int(h*(.62+.38*r.rand())); c[py:py+2,px:px+2]+=.7*r.rand()
    for _ in range(38):
        px,py=r.randint(w),int(h*(.02+.09*r.rand())); c[py:py+3,px:px+3]=(1.6,1.0,.45)
    o=bpy.data.images.new('sky',w,h,float_buffer=True); o.pixels.foreach_set(np.concatenate([c,np.ones((h,w,1))],2).astype('f').ravel()); return o
bpy.ops.mesh.primitive_plane_add(size=1,location=(-1.15,2.83,1.75),rotation=(math.pi/2,0,0)); w=bpy.context.object; w.scale=(3.1,2.2,1)
m=bpy.data.materials.new('sky'); m.use_nodes=True; N=m.node_tree; N.nodes.clear(); t=N.nodes.new('ShaderNodeTexImage'); t.image=img(); em=N.nodes.new('ShaderNodeEmission'); em.inputs[1].default_value=1.5; ou=N.nodes.new('ShaderNodeOutputMaterial'); N.links.new(t.outputs[0],em.inputs[0]); N.links.new(em.outputs[0],ou.inputs[0]); w.data.materials.append(m)
for x in(-2.75,-1.15,.45): box((x,2.78,1.75),(.09,.1,2.3),frame)
for z in(.62,2.88): box((-1.15,2.78,z),(3.3,.12,.09),frame)
box((-1.15,2.6,.56),(3.5,.45,.06),frame)
# Lampe
lm=mat('lamp',(.75,.52,.2),.25,metal=.9); cyl((2.55,1.25,.03),.3,.05,lm); cyl((2.55,1.25,.75),.022,1.45,lm)
bpy.ops.mesh.primitive_cone_add(radius1=.48,radius2=.24,depth=.5,location=(2.55,1.25,1.6),end_fill_type='NOTHING',vertices=96); s=bpy.context.object; sh=mat('shade',(1,.72,.4),.8,1.5); s.data.materials.append(sh); bpy.ops.object.shade_smooth()
# Bücher, Becher, Stifte, Heft
for i,(c,wd) in enumerate(((.42,.04,.05),1.0),) if 0 else enumerate([((.04,.16,.34),1.15),((.55,.32,.05),1.05),((.3,.05,.16),.95)]): box((-2.55,.95,.06+i*.125),(wd,.75,.11),mat('b%d'%i,c,.55),(0,0,.12-.13*i),.015)
cyl((-2.5,.95,.52),.14,.3,mat('mug',(.10,.36,.42),.25,coat=.8)); cyl((-2.5,.95,.665),.122,.012,mat('cocoa',(.12,.05,.02),.3))
bpy.ops.mesh.primitive_torus_add(location=(-2.34,.95,.52),major_radius=.085,minor_radius=.022,rotation=(math.pi/2,0,0)); bpy.context.object.data.materials.append(bpy.data.materials['mug'])
box((.62,-.36,.012),(1.05,.72,.018),mat('paper',(.8,.77,.7),.8),(0,0,-.2),.004)
for i in range(6): box((.62+.02*i-.05,-.6+.1*i,.0225),(.86,.004,.001),mat('l%d'%i,(.35,.5,.75),.9),(0,0,-.2),0)
cyl((.95,-.42,.05),.021,.75,mat('pen',(.95,.6,.06),.35,coat=.5),(math.pi/2,0,1.15)); 
# Tablet, leicht zurückgelehnt
tw,th=2.0,1.5; tilt=math.radians(-14); piv=Vector((-.62,.55,.02))
R=__import__('mathutils').Euler((math.radians(90)+tilt,0,math.radians(9))).to_matrix()
def P(x,y,z=0): return piv+R@Vector((x,y,z))
box(P(0,th/2+.09,-.03),(tw+.17,th+.17,.055),dark,R.to_euler(),.025); box(P(0,.32,-.32),(.9,.03,.75),dark,(R@__import__('mathutils').Euler((math.radians(52),0,0)).to_matrix()).to_euler(),.01)
co=[P(-tw/2,.09),P(tw/2,.09),P(tw/2,th+.09),P(-tw/2,th+.09)]; me=bpy.data.meshes.new('s'); me.from_pydata([c+R@Vector((0,0,.002)) for c in co],[],[(0,1,2,3)]); o=bpy.data.objects.new('s',me); sc.collection.objects.link(o); me.materials.append(mat('scr',(.02,.07,.22),.15,1.3))
def L(k,loc,e,c,s,to):
    l=bpy.data.lights.new('l',k); l.energy=e; l.color=c
    if k=='AREA': l.size=s
    else: l.shadow_soft_size=s
    q=bpy.data.objects.new('l',l); q.location=loc; q.rotation_euler=(Vector(to)-Vector(loc)).to_track_quat('-Z','Y').to_euler(); sc.collection.objects.link(q)
L('POINT',(2.55,1.25,1.5),62,(1,.58,.24),.12,(0,0,0)); L('AREA',(-1.2,2.5,1.9),42,(.75,.5,.75),2,(0,-1,0)); L('AREA',(-3.5,-3,3.4),55,(.3,.45,.9),2.5,(0,.5,.3)); L('AREA',P(0,.8,.5),9,(.3,.75,1),1.2,(0,-2,.2)); L('POINT',(1.25,.2,.5),10,(1,.7,.3),.3,(0,0,0))
c=bpy.data.cameras.new('c'); c.lens=46; cam=bpy.data.objects.new('c',c); cam.location=(.12,-5.1,1.75); cam.rotation_euler=(Vector((.12,.6,.86))-cam.location).to_track_quat('-Z','Y').to_euler(); sc.collection.objects.link(cam); sc.camera=cam
c.dof.use_dof=True; c.dof.focus_distance=5.3; c.dof.aperture_fstop=1.6; c.sensor_width=36
r=sc.render; r.engine='CYCLES'; sc.cycles.samples=int(sys.argv[-1]); sc.cycles.use_denoising=True; sc.cycles.denoiser='OPENIMAGEDENOISE'; r.resolution_x=2560; r.resolution_y=1440; r.resolution_percentage=int(sys.argv[-2]); sc.view_settings.view_transform='AgX'; sc.view_settings.look='AgX - Medium High Contrast'; sc.view_settings.exposure=.35
bpy.context.view_layer.update(); pts=[[v.x,1-v.y] for v in(wc(sc,cam,p) for p in(co[3],co[2],co[1],co[0]))]; g=wc(sc,cam,Vector((1.3,.1,0))); json.dump({'screen':pts,'floor':[g.x,1-g.y]},open(S+'plate.json','w')); print('PTS',pts,g)
r.filepath=S+'desk.png'; bpy.ops.render.render(write_still=True)
