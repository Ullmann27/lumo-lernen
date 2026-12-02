# Read-only inspection. Never saves. Run: blender -b --factory-startup -P inspect.py -- <file>
import bpy, sys, json, os
f = sys.argv[sys.argv.index('--') + 1]
if f.endswith('.blend'):
    bpy.ops.wm.open_mainfile(filepath=f, load_ui=False)
else:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=f)
dg = bpy.context.evaluated_depsgraph_get()
r = {'file': os.path.basename(f), 'meshes': [], 'armatures': [], 'actions': [], 'images': []}
tot_tris = tot_verts = 0
for o in bpy.data.objects:
    if o.type == 'MESH':
        me = o.evaluated_get(dg).to_mesh()
        me.calc_loop_triangles()
        tris = len(me.loop_triangles); verts = len(me.vertices)
        tot_tris += tris; tot_verts += verts
        sk = o.data.shape_keys
        r['meshes'].append({'name': o.name, 'verts': verts, 'tris': tris,
            'materials': [m.name for m in o.data.materials if m],
            'vertex_groups': len(o.vertex_groups),
            'shape_keys': [k.name for k in sk.key_blocks] if sk else [],
            'armature_modifier': any(m.type == 'ARMATURE' for m in o.modifiers)})
        o.evaluated_get(dg).to_mesh_clear()
    elif o.type == 'ARMATURE':
        bones = o.data.bones
        r['armatures'].append({'name': o.name, 'bones': len(bones),
            'roots': [b.name for b in bones if b.parent is None],
            'bone_names': [b.name for b in bones]})
for a in bpy.data.actions:
    fr = a.frame_range
    n = ch = None
    try:
        fcs = list(a.fcurves)
    except Exception:
        fcs = []
        try:
            for l in a.layers:
                for s in l.strips:
                    for cb in s.channelbags:
                        fcs.extend(cb.fcurves)
        except Exception:
            fcs = None
    if fcs is not None:
        n = sum(len(fc.keyframe_points) for fc in fcs); ch = len(fcs)
    r['actions'].append({'name': a.name, 'frame_start': fr[0], 'frame_end': fr[1], 'fcurves': ch, 'keys': n})
for im in bpy.data.images:
    if im.size[0]:
        r['images'].append({'name': im.name, 'size': list(im.size)})
r['total_tris'] = tot_tris; r['total_verts'] = tot_verts
r['fps'] = bpy.context.scene.render.fps
print('LUMOB_JSON ' + json.dumps(r))
