# Blender: LUMO-Folgen mit Transparenz.  -- name frames
import bpy,sys,math,json,numpy as np
sys.path.insert(0,'ARBEITSORDNER/film'); from lumo import Lumo,fo
from mathutils import Vector
S='ARBEITSORDNER/film/'; name=sys.argv[sys.argv.index('--')+1]; J=json.load(open(S+'seq_%s.json'%name))
bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene; L=Lumo()
me=bpy.data.meshes.new('l'); me.from_pydata([(a,-c,b) for a,b,c in L.rest],[],[tuple(t[:3]) for t in L.tri]); uv=me.uv_layers.new(); q=L.uv[[l.vertex_index for l in me.loops]].copy(); q[:,1]=1-q[:,1]; uv.data.foreach_set('uv',q.ravel()); me.polygons.foreach_set('use_smooth',[True]*len(me.polygons))
m=bpy.data.materials.new('f'); m.use_nodes=True; n=m.node_tree; b=n.nodes['Principled BSDF']; t=n.nodes.new('ShaderNodeTexImage'); t.image=bpy.data.images.load('ARBEITSORDNER/app/assets/baby_tutor/albedo.webp'); n.links.new(t.outputs[0],b.inputs['Base Color']); b.inputs['Roughness'].default_value=.7; b.inputs['Sheen Weight'].default_value=.25
me.materials.append(m); o=bpy.data.objects.new('l',me); sc.collection.objects.link(o)
def area(loc,e,c,s):
    l=bpy.data.lights.new('a','AREA'); l.energy=e; l.color=c; l.size=s; q=bpy.data.objects.new('a',l); q.location=loc; sc.collection.objects.link(q); q.rotation_euler=(Vector((0,0,1.1))-Vector(loc)).to_track_quat('-Z','Y').to_euler()
area((-2.2,-3.2,2.6),190,(1,.82,.6),1.6); area((2.8,-2,2),95,(.4,.72,1),1.6); area((1.2,2.8,2.8),300,(1,.66,.3),1.4); area((-2,2.6,2),160,(.3,.7,1),1.2)
w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(.05,.07,.14,1)
c=bpy.data.cameras.new('c'); c.lens=70; co=bpy.data.objects.new('c',c); co.location=(-.12,-7.2,1.3); co.rotation_euler=(math.radians(88.3),0,0); sc.collection.objects.link(co); sc.camera=co
r=sc.render; r.engine='CYCLES'; sc.cycles.samples=8; sc.cycles.max_bounces=3; sc.cycles.use_denoising=True; sc.cycles.denoiser='OPENIMAGEDENOISE'; r.film_transparent=True; r.resolution_x=600; r.resolution_y=680; r.use_persistent_data=True; sc.view_settings.view_transform='AgX'; sc.view_settings.look='AgX - Medium High Contrast'; r.image_settings.file_format='PNG'; r.image_settings.color_mode='RGBA'
import os
for i,f in enumerate(J):
    p=S+'seq/%s/%04d.png'%(name,i)
    if os.path.exists(p): continue
    v=L.pose(f['l'],f['m']); o.data.vertices.foreach_set('co',np.stack([v[:,0],-v[:,2],v[:,1]],1).ravel()); o.data.update(); r.filepath=p; bpy.ops.render.render(write_still=True)
print('SEQ',name,len(J))
