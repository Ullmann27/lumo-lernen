extends SceneTree
func _initialize():
    call_deferred("_check")

func _check():
    var scene = load("res://Baby-LUMO-Lerncoach.glb").instantiate()
    root.add_child(scene)
    var sk = scene.find_children("*","Skeleton3D",true,false)[0]
    var anim = scene.find_children("*","AnimationPlayer",true,false)[0]
    var mesh = scene.find_children("*","MeshInstance3D",true,false)[0]
    var shapes = []
    for i in mesh.get_blend_shape_count():
        shapes.append(str(mesh.mesh.get_blend_shape_name(i)))
    var report = {"engine":Engine.get_version_info()["string"], "bones":sk.get_bone_count(),"morphs":shapes,"clips":{}}
    var failed = false
    for name in anim.get_animation_list():
        if not str(name).begins_with("tutor_"): continue
        anim.play(name)
        var first = {}
        var moved = {}
        var drift = 0.0
        for frac in [0.0,.2,.4,.6,.8,1.0]:
            anim.seek(frac * anim.get_animation(name).length,true)
            sk.force_update_all_bone_transforms()
            for i in sk.get_bone_count():
                var bone = sk.get_bone_name(i)
                var pose = sk.get_bone_global_pose(i)
                if frac == 0: first[bone] = pose
                elif pose.basis.get_rotation_quaternion().angle_to(first[bone].basis.get_rotation_quaternion()) > .015:
                    moved[bone] = true
                if str(bone).begins_with("Fuss") and name == "tutor_bend_pickup":
                    drift = max(drift,pose.origin.distance_to(first[bone].origin))
        report.clips[name] = {"moving":moved.keys(),"seconds":anim.get_animation(name).length}
        if name == "tutor_bend_pickup":
            report["crouch_ankle_drift_m"] = drift
            if drift >= .015: failed = true
        if moved.is_empty(): failed = true
    if sk.get_bone_count() != 27 or report.clips.size() != 13: failed = true
    for shape in ["blink","A","E","F","O","M"]:
        if not shapes.has(shape): failed = true
    print(JSON.stringify(report))
    quit(1 if failed else 0)
