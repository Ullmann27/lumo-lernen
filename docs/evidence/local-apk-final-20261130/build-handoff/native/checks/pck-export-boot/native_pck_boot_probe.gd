extends SceneTree
## External acceptance harness: load the pack's unchanged configured main scene.
## This script is not part of the exported game and does not replace a game route.

const BOOT_LIMIT_MS := 45000
const HUB_OBSERVATION_MS := 2000
const RELEASE_LIMIT_MS := 2000
const REQUIRED_CLIPS: Array[String] = [
	"idle", "greeting_wave", "celebrate", "point_portal", "agree_nod",
	"kart_seated", "kart_steer_left", "kart_steer_right", "kart_jump",
]

var checks: Array[Dictionary] = []
var failures := 0
var observations: Dictionary = {}
var output_path := ""


func _initialize() -> void:
	_run.call_deferred()


func _check(passed: bool, detail: String) -> void:
	checks.append({"passed": passed, "detail": detail})
	if not passed:
		failures += 1
		push_error("[NativePckBoot] " + detail)


func _run() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--proof-output="):
			output_path = argument.trim_prefix("--proof-output=")
	_check(not output_path.is_empty() and output_path.is_absolute_path(), "absolute proof output is specified")
	var main_path := str(ProjectSettings.get_setting("application/run/main_scene", ""))
	observations["configured_main_scene"] = main_path
	_check(main_path == "res://scenes/app/boot.tscn", "pack retains the configured production boot scene")
	_check(root.get_node_or_null("EventBus") != null, "production EventBus autoload exists")
	_check(root.get_node_or_null("SceneRouter") != null, "production SceneRouter autoload exists")
	if failures > 0:
		await _finish()
		return
	var started := Time.get_ticks_msec()
	var loaded := change_scene_to_file(main_path)
	_check(loaded == OK, "configured main scene opens from the actual pack")
	if loaded != OK:
		await _finish()
		return
	while not _hub_ready() and Time.get_ticks_msec() - started < BOOT_LIMIT_MS:
		await process_frame
	observations["boot_elapsed_ms"] = Time.get_ticks_msec() - started
	_check(_hub_ready(), "normal boot reaches the real games hub through SceneRouter")
	if not _hub_ready():
		await _finish()
		return
	_observe_hub()
	var settled := Time.get_ticks_msec()
	while Time.get_ticks_msec() - settled < HUB_OBSERVATION_MS:
		await process_frame
	_check(_hub_ready(), "games hub remains the active scene during observation")
	var soundscape := root.get_node_or_null("GameSoundscape")
	_check(soundscape != null and soundscape.has_method("release_audio"), "production soundscape provides its existing release_audio API")
	if soundscape != null:
		observations["soundscape_route"] = str(soundscape.get("route"))
		observations["music"] = str(soundscape.get("music_key"))
		observations["ambience"] = str(soundscape.get("ambience_key"))
		_check(observations.soundscape_route == "games" and observations.music == "hub" and observations.ambience == "playroom", "actual hub music and ambience are connected")
	await _finish()


func _hub_ready() -> bool:
	var router := root.get_node_or_null("SceneRouter")
	return router != null and str(router.get("current_scene_id")) == "games" and is_instance_valid(current_scene) and current_scene.scene_file_path == "res://scenes/games/game_hub.tscn"


func _observe_hub() -> void:
	observations["hub_scene"] = current_scene.scene_file_path
	var rig := current_scene.get_node_or_null("OriginalAnimatedLumo") as Node3D
	_check(is_instance_valid(rig) and rig.has_method("is_usable"), "hub contains its original rig adapter")
	if not is_instance_valid(rig) or not rig.has_method("is_usable"):
		return
	var usable := bool(rig.call("is_usable"))
	observations["lumo_usable"] = usable
	observations["model_load_kind"] = str(rig.get("model_load_kind"))
	_check(usable and rig.is_visible_in_tree(), "real hub Lumo is usable and present in the visible scene tree")
	_check(observations.model_load_kind == "imported_packed_scene", "Lumo uses the exported imported model")
	var skeleton := rig.get("skeleton") as Skeleton3D
	var player := rig.get("player") as AnimationPlayer
	observations["bone_count"] = skeleton.get_bone_count() if is_instance_valid(skeleton) else 0
	_check(observations.bone_count == 65, "original Lumo has all 65 bones")
	_check(is_instance_valid(player) and player.is_playing(), "Lumo animation is actually playing")
	if is_instance_valid(player):
		observations["animation"] = player.current_animation
		for clip: String in REQUIRED_CLIPS:
			_check(player.has_animation(clip), "export contains Lumo animation " + clip)
	var visible_meshes := 0
	for node: Node in rig.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.mesh != null and mesh.mesh.get_surface_count() > 0 and mesh.is_visible_in_tree():
			visible_meshes += 1
	observations["visible_meshes"] = visible_meshes
	_check(visible_meshes > 0, "real Lumo mesh surfaces exist in the exported scene")


func _audio_references() -> Dictionary:
	var playbacks: Array[WeakRef] = []
	var streams: Array[WeakRef] = []
	var names: Array[String] = []
	for kind: String in ["AudioStreamPlayer", "AudioStreamPlayer2D", "AudioStreamPlayer3D"]:
		for player: Node in root.find_children("*", kind, true, false):
			if player.has_stream_playback():
				playbacks.append(weakref(player.get_stream_playback()))
				names.append(str(player.get_path()))
			if player.stream != null:
				streams.append(weakref(player.stream))
	return {"playbacks": playbacks, "streams": streams, "players": names}


func _pending(references: Array) -> Array[String]:
	# Temporary strong references must not remain alive across a frame await.
	var pending: Array[String] = []
	for reference: WeakRef in references:
		var retained = reference.get_ref()
		if retained != null:
			pending.append(retained.get_class())
	return pending


func _shutdown() -> void:
	var references := _audio_references()
	observations["audio_players_before_release"] = references.players
	observations["tracked_playbacks"] = references.playbacks.size()
	observations["tracked_streams"] = references.streams.size()
	if _hub_ready():
		_check(references.playbacks.size() >= 2, "hub music and ambience created actual audio playbacks")
	var soundscape := root.get_node_or_null("GameSoundscape")
	if soundscape != null and soundscape.has_method("release_audio"):
		# Use the existing application API while the mixer can still process.
		# No arbitrary ResourceLoader/cache cleanup or suppressed engine errors.
		soundscape.set_process(false)
		soundscape.call("release_audio")
	var scene_reference: WeakRef
	if is_instance_valid(current_scene):
		scene_reference = weakref(current_scene)
		current_scene.queue_free()
	var started := Time.get_ticks_msec()
	var frames := 0
	while Time.get_ticks_msec() - started < RELEASE_LIMIT_MS:
		await process_frame
		frames += 1
		var scene_released := scene_reference == null or scene_reference.get_ref() == null
		if frames >= 8 and scene_released and _pending(references.playbacks).is_empty() and _pending(references.streams).is_empty():
			break
	observations["shutdown_elapsed_ms"] = Time.get_ticks_msec() - started
	observations["shutdown_frames"] = frames
	observations["retained_playbacks"] = _pending(references.playbacks)
	observations["retained_streams"] = _pending(references.streams)
	_check(scene_reference == null or scene_reference.get_ref() == null, "production scene was actually released")
	_check(observations.retained_playbacks.is_empty(), "audio mixer released the observed playbacks")
	_check(observations.retained_streams.is_empty(), "observed audio streams were actually released")


func _finish() -> void:
	await _shutdown()
	var report := {"schema": "game.native-pck-boot/v1", "status": "passed" if failures == 0 else "failed", "failure_count": failures, "checks": checks, "observations": observations}
	if not output_path.is_empty():
		var target := FileAccess.open(output_path, FileAccess.WRITE)
		if target == null:
			_check(false, "proof JSON could not be written")
		else:
			target.store_string(JSON.stringify(report, "\t") + "\n")
			target.close()
	if failures == 0:
		print("[NativePckBoot] PASS route=games lumo=usable bones=65 audio=released checks=%d" % checks.size())
	else:
		printerr("[NativePckBoot] FAIL checks=%d failures=%d" % [checks.size(), failures])
	quit(1 if failures > 0 else 0)
