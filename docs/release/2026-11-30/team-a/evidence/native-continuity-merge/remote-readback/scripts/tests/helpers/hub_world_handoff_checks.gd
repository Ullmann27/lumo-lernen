extends RefCounted
## Exercises the actual Hub click and HostBridge API. The host is an observable
## JNI boundary adapter; this does not certify an Android Activity or a PCK.
# gdlint: disable=function-name


class WorldHost:
	extends Node
	var sessions: Array[String] = []
	var ack: Variant = true
	var accept_rewards := false
	var rewards := 0

	func requestWorldFromHub(session: String) -> Variant:
		sessions.append(session)
		return ack

	func reward(_payload: String) -> bool:
		rewards += 1
		return accept_rewards


static func _check(condition: bool, message: String, failures: Array[String]) -> void:
	if not condition:
		failures.append(message)
		push_error("[HubWorldHandoff] " + message)


static func _configure(bridge: Node, host: Node, scene: String = "games") -> void:
	bridge._host = host
	bridge._options = bridge.validated_options(
		{
			"game": scene,
			"sessionId": "11111111-1111-4111-8111-111111111111",
			"grade": 2,
			"subject": "Mathematik",
			"childKey": "existing-owned-save-key",
		}
	)
	bridge._return_pending = false
	bridge._world_handoff_pending = false
	bridge._pending_rewards.clear()
	bridge._result_ids.clear()
	bridge._persisted_reward_ids.clear()


static func run(tree: SceneTree) -> bool:
	var bridge := tree.root.get_node("HostBridge")
	if not bridge.has_method("request_world_from_hub"):
		push_error("[HubWorldHandoff] Embedded hub lacks the caller-owned World handoff")
		return false
	var router := tree.root.get_node("SceneRouter")
	var original_options: Dictionary = router.launch_options.duplicate(true)
	var saved := {}
	for key in [
		"_host", "_options", "_return_pending", "_world_handoff_pending",
		"_pending_rewards", "_result_ids", "_persisted_reward_ids"
	]:
		var value: Variant = bridge.get(key)
		saved[key] = value.duplicate(true) if value is Dictionary else value
	var failures: Array[String] = []
	var host := WorldHost.new()
	var legacy_host := Node.new()
	tree.root.add_child(host)
	tree.root.add_child(legacy_host)
	var hub = load("res://scripts/games/game_hub.gd").new()
	hub._subtitle = Label.new()
	hub.add_child(hub._subtitle)
	var button := Button.new()
	hub.add_child(button)
	hub._choice_buttons.append(button)
	# Keep normal launch inputs present so the unchanged original click path
	# is executable too; the World handoff must not consume these overrides.
	hub._grade = OptionButton.new()
	hub._grade.add_item("4. Klasse")
	hub.add_child(hub._grade)
	hub._subject = OptionButton.new()
	hub._subject.add_item("Deutsch")
	hub.add_child(hub._subject)
	_configure(bridge, host)
	router.launch_options = bridge.launch_options()
	var source_options: Dictionary = router.launch_options.duplicate(true)
	hub._open_game("world")
	_check(
		host.sessions == [source_options.sessionId],
		"Hub click must request its original host session", failures
	)
	_check(
		router.launch_options == source_options,
		"Embedded hub must not mutate into a World session", failures
	)
	_check(button.disabled, "Confirmed handoff must disable repeated game choices", failures)
	_check(bridge.request_world_from_hub(), "Same accepted handoff remains idempotent", failures)
	_check(host.sessions.size() == 1, "Repeated handoff must not call the host twice", failures)

	_configure(bridge, host)
	host.sessions.clear()
	bridge._return_pending = true
	_check(
		not bridge.request_world_from_hub(),
		"An ordinary pending return cannot become World", failures
	)
	_check(host.sessions.is_empty(), "Ordinary pending return must not call World", failures)

	for scene in ["kart", "run", "world", "learning", "cards"]:
		_configure(bridge, host, scene)
		host.sessions.clear()
		_check(not bridge.request_world_from_hub(), "Non-hub source rejected: " + scene, failures)
		_check(host.sessions.is_empty(), "Non-hub source must not call the host", failures)

	for ack in [false, 0, 2, "1", null, true, 1]:
		_configure(bridge, host)
		host.sessions.clear()
		host.ack = ack
		button.disabled = false
		hub._open_game("world")
		var accepted: bool = (
			(typeof(ack) == TYPE_BOOL and ack == true) or (typeof(ack) == TYPE_INT and ack == 1)
		)
		_check(
			button.disabled == accepted,
			"Only durable BOOL/INT acknowledgement closes the hub", failures
		)
		_check(bridge._return_pending == accepted, "Rejected handoff remains retryable", failures)
		_check(host.sessions.size() == 1, "Each fresh request reaches the host once", failures)
		_check(
			router.launch_options == source_options,
			"Failed handoff must not silently enter World", failures
		)

	_configure(bridge, legacy_host)
	button.disabled = false
	hub._open_game("world")
	_check(
		not button.disabled and not bridge._return_pending,
		"Older host keeps the hub usable", failures
	)
	_check(
		router.launch_options == source_options,
		"Older host must not use the broken local World route", failures
	)
	bridge._host = null
	_check(not bridge.request_world_from_hub(), "Standalone bridge has no native handoff", failures)

	_configure(bridge, host)
	host.sessions.clear()
	host.ack = 1
	host.accept_rewards = false
	bridge._pending_rewards["hub-world-pending-reward"] = {
		"resultId": "hub-world-pending-reward", "status": "completed", "game": "kart",
		"stars": 1, "solved": 0,
	}
	_check(not bridge.request_world_from_hub(), "Pending reward failure keeps the hub open", failures)
	_check(
		host.sessions.is_empty() and not bridge._return_pending,
		"Do not leave before the reward is durable", failures
	)
	_check(
		bridge.reward_is_recoverable("hub-world-pending-reward"),
		"Failed reward remains recoverable", failures
	)
	host.accept_rewards = true
	_check(bridge.request_world_from_hub(), "Reward recovery permits the same request", failures)
	_check(
		host.sessions.size() == 1 and bridge._pending_rewards.is_empty(),
		"Recovered reward precedes one handoff", failures
	)

	for key in saved:
		bridge.set(key, saved[key])
	router.launch_options = original_options
	hub.free()
	host.free()
	legacy_host.free()
	if failures.is_empty():
		print(
			"[HubWorldHandoff] PASS: actual Hub click, owner session, capability, "
			+ "retry, durable ACK and reward ordering"
		)
	return failures.is_empty()
