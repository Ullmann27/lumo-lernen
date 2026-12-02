extends SceneTree
## Original-model regression for the kart-only seated Root translation.
## This fixture does not replace the full vehicle, seat-surface or BVH gates.

const ACTOR = preload("res://scripts/characters/lumo/lumo_rigged_actor.gd")
const MODEL := "res://assets/characters/lumo_facial/Lumo-Facial-Mobile.glb"
var adapter_path := "res://scripts/characters/lumo/lumo_kart_animation_adapter.gd"
var fixture_path := "res://scripts/tests/fixtures/lumo_seated_root_reference.json"
var output_path := ""
var checks := 0
var failures: Array[String] = []
var cases: Array[Dictionary] = []
var fixture_data: Dictionary = {}

class WheelFixture:
	extends Node3D
	var steering_wheel: Node3D
	var wheel_rest_grips: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]

func _initialize() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--adapter="):
			adapter_path = argument.trim_prefix("--adapter=")
		elif argument.begins_with("--fixture="):
			fixture_path = argument.trim_prefix("--fixture=")
		elif argument.begins_with("--output="):
			output_path = argument.trim_prefix("--output=")
	call_deferred("_run")

func _check(value: bool, label: String) -> void:
	checks += 1
	if not value:
		failures.append(label)
		push_error("[KartSeatedRoot] " + label)

func _original_clip_reference() -> void:
	var actor = ACTOR.new()
	root.add_child(actor)
	_check(actor.is_usable(), "unchanged Original Lumo model is usable")
	if not actor.is_usable():
		actor.free()
		return
	var skeleton: Skeleton3D = actor.skeleton
	var bone: int = skeleton.find_bone("Root")
	_check(bone >= 0, "original Root bone exists")
	if bone < 0:
		actor.free()
		return
	actor.player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	actor.player.play("kart_seated", 0.0)
	actor.player.seek(0.3, true)
	actor.player.advance(0.0)
	var seated: Vector3 = skeleton.get_bone_pose_position(bone)
	actor.player.play("celebrate", 0.0)
	actor.player.seek(float(fixture_data.capture_seconds), true)
	actor.player.advance(0.0)
	skeleton.force_update_all_bone_transforms()
	var delta: Vector3 = skeleton.get_bone_pose_position(bone) - seated
	var expected_values: Array = fixture_data.original_root_translation_delta_model_m
	var expected := Vector3(float(expected_values[0]), float(expected_values[1]), float(expected_values[2]))
	_check(delta.distance_to(expected) < 0.000001, "actual original clip retains the decoded Root displacement")
	_check(delta.length() > 0.02, "standalone celebration remains animated and has not been replaced")
	cases.append({"case": "original_standalone_clip", "actual_root_translation_delta_model_m": [delta.x, delta.y, delta.z],
		"expected_delta_model_m": expected_values})
	actor.free()

func _make_adapter() -> Dictionary:
	var kart := WheelFixture.new()
	root.add_child(kart)
	kart.position = Vector3(2.1, 0.7, -3.0)
	kart.quaternion = Quaternion(Vector3.UP, 0.37)
	kart.steering_wheel = Node3D.new()
	kart.add_child(kart.steering_wheel)
	var script: GDScript = load(adapter_path) as GDScript
	if script == null:
		_check(false, "requested adapter script loads")
		kart.free()
		return {}
	var adapter = script.new()
	kart.add_child(adapter)
	adapter.set_process(false)
	if not adapter.bind_visual(kart):
		_check(false, "adapter binds the actual original rig")
		kart.free()
		return {}
	var skeleton: Skeleton3D = adapter.actor.skeleton
	for index: int in range(2):
		var hand: int = skeleton.find_bone("Hand.L" if index == 0 else "Hand.R")
		kart.wheel_rest_grips[index] = kart.steering_wheel.to_local(
			skeleton.to_global(skeleton.get_bone_global_pose(hand).origin))
	var root_bone: int = skeleton.find_bone("Root")
	var head: int = skeleton.find_bone("Head")
	return {"kart": kart, "adapter": adapter, "skeleton": skeleton, "root_bone": root_bone,
		"neutral_root": skeleton.to_global(skeleton.get_bone_global_pose(root_bone).origin),
		"head_bone": head, "neutral_head": skeleton.get_bone_pose_rotation(head)}

func _case(name: String, fps: int, menu: bool, reduced: bool, moving: bool, direct_visual: bool = false) -> void:
	var setup: Dictionary = _make_adapter()
	if setup.is_empty():
		return
	var kart: WheelFixture = setup.kart
	var adapter = setup.adapter
	var skeleton: Skeleton3D = setup.skeleton
	adapter.apply_vehicle_sample(18.0 if moving else 0.0, 0.0, false)
	adapter.set_reduced_motion(false)
	if menu:
		_check(adapter.play_menu_behavior("celebrate"), name + " accepts the original menu clip")
	else:
		adapter.celebrate_finished_race(1)
	if reduced:
		adapter.set_reduced_motion(true)
	var maximum_root_error := 0.0
	var maximum_head_motion := 0.0
	var maximum_supporting_hand_error := 0.0
	var initial_root: Vector3 = skeleton.to_global(skeleton.get_bone_global_pose(int(setup.root_bone)).origin)
	maximum_root_error = initial_root.distance_to(setup.neutral_root)
	var held_head_rotation: Quaternion = skeleton.get_bone_pose_rotation(int(setup.head_bone))
	var reduced_pose_unchanged := true
	for frame: int in range(ceili(2.2 * float(fps))):
		if direct_visual:
			adapter.advance_visual(1.0 / float(fps))
		else:
			adapter.advance_tick(1.0 / float(fps))
		skeleton.force_update_all_bone_transforms()
		var actual_root: Vector3 = skeleton.to_global(skeleton.get_bone_global_pose(int(setup.root_bone)).origin)
		maximum_root_error = maxf(maximum_root_error, actual_root.distance_to(setup.neutral_root))
		var head_rotation: Quaternion = skeleton.get_bone_pose_rotation(int(setup.head_bone))
		maximum_head_motion = maxf(maximum_head_motion, head_rotation.angle_to(setup.neutral_head))
		if reduced:
			reduced_pose_unchanged = reduced_pose_unchanged and head_rotation == held_head_rotation
		if moving or menu:
			var hand: int = skeleton.find_bone("Hand.L")
			var tip: Vector3 = skeleton.to_global(skeleton.get_bone_global_pose(hand).origin)
			var grip: Vector3 = kart.steering_wheel.to_global(kart.wheel_rest_grips[0])
			maximum_supporting_hand_error = maxf(maximum_supporting_hand_error, tip.distance_to(grip))
	_check(maximum_root_error < 0.000001, name + " keeps the actual seated Root position through every sampled frame")
	if reduced:
		_check(reduced_pose_unchanged, name + " respects the reduced-motion held head pose")
	else:
		_check(maximum_head_motion > 0.01, name + " retains the original upper-body celebration")
	if moving or menu:
		_check(maximum_supporting_hand_error < 0.006, name + " retains the existing supporting-hand contact")
	adapter.clear_celebration()
	adapter.advance_tick(1.0 / 120.0)
	var cleared_root: Vector3 = skeleton.to_global(skeleton.get_bone_global_pose(int(setup.root_bone)).origin)
	_check(cleared_root.distance_to(setup.neutral_root) < 0.000001, name + " clears the gesture without a root pop")
	adapter.set_suspended(true)
	var frozen: Transform3D = skeleton.get_bone_global_pose(int(setup.root_bone))
	adapter.advance_tick(0.5)
	_check(skeleton.get_bone_global_pose(int(setup.root_bone)).is_equal_approx(frozen), name + " respects pause")
	adapter.set_suspended(false)
	adapter.set_reduced_motion(false)
	_check(adapter.play_menu_behavior("celebrate"), name + " accepts gesture before reduced-motion toggle")
	adapter.set_reduced_motion(true)
	_check(not adapter.play_menu_behavior("greeting_wave"), name + " respects the reduced-motion gesture guard")
	var reduced_root: Vector3 = skeleton.to_global(skeleton.get_bone_global_pose(int(setup.root_bone)).origin)
	_check(reduced_root.distance_to(setup.neutral_root) < 0.000001, name + " constrains an immediate reduced-motion sample")
	cases.append({"case": name, "fps": fps, "menu": menu, "reduced_motion": reduced, "moving": moving,
		"direct_visual_entry": direct_visual, "maximum_root_error_m": maximum_root_error,
		"maximum_head_motion_rad": maximum_head_motion, "maximum_supporting_hand_error_m": maximum_supporting_hand_error})
	kart.free()

func _finish() -> void:
	var report := {"status": "PASS" if failures.is_empty() else "FAIL", "checks": checks, "failures": failures,
		"cases": cases, "engine": Engine.get_version_info().string, "adapter_path": adapter_path,
		"adapter_sha256": FileAccess.get_sha256(adapter_path), "fixture_sha256": FileAccess.get_sha256(fixture_path),
		"original_glb_sha256": FileAccess.get_sha256(MODEL),
		"scope": "Kart-only Root translation, original clip preservation and supporting-hand fixture. Actual seat-surface contact, original vehicle geometry, complete skin BVH, all 24 designs and provider acceptance remain separate required gates."}
	if not output_path.is_empty():
		var output := FileAccess.open(output_path, FileAccess.WRITE)
		if output == null:
			_check(false, "evidence output opens")
			report.status = "FAIL"
			report.failures = failures
		else:
			output.store_string(JSON.stringify(report, "\t") + "\n")
			output.close()
	print("[KartSeatedRoot] ", report.status, ": ", checks, " checks")
	await process_frame
	await process_frame
	quit(0 if failures.is_empty() else 1)

func _run() -> void:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(fixture_path))
	_check(parsed is Dictionary, "exact original-channel fixture loads")
	if not parsed is Dictionary:
		await _finish()
		return
	fixture_data = parsed
	_check(FileAccess.get_sha256(MODEL) == str(fixture_data.original_glb_sha256), "original GLB bytes remain unchanged")
	if not failures.is_empty():
		await _finish()
		return
	_original_clip_reference()
	_case("finish_30hz", 30, false, false, true)
	_case("finish_60hz", 60, false, false, true)
	_case("finish_120hz", 120, false, false, true)
	_case("parked_finish", 60, false, false, false)
	_case("menu_celebrate", 60, true, false, false)
	_case("reduced_motion", 60, true, true, false)
	_case("direct_visual", 30, false, false, true, true)
	await _finish()
