extends SceneTree
const Rally = preload("res://scenes/main.tscn")

func _initialize() -> void:
	call_deferred("_check")

func _key(race: Node, echo: bool = false) -> void:
	var event := InputEventKey.new()
	event.keycode = KEY_P
	event.pressed = true
	event.echo = echo
	race.call("_unhandled_key_input", event)

func _check() -> void:
	var race := Rally.instantiate()
	race.set("record_path", "user://rally-pause-fixture-%s.txt" % OS.get_process_id())
	root.add_child(race)
	var initial: float = race.get("elapsed")
	if not race.get("hud").text.contains("P: PAUSA") or not race.get("hud").text.contains("C: RECUPERAR"):
		_fail("Active race must show the available actions.")
		return
	_key(race)
	race.call("_process", 1.0)
	if not race.get("paused") or race.get("elapsed") != initial or race.get("car").is_physics_processing() or not race.get("hud").text.contains("PAUSADO"):
		_fail("Paused game must freeze clock and vehicle.")
		return
	if race.get("hud").text.contains("P: PAUSA") or race.get("hud").text.contains("C: RECUPERAR") or race.get("hud").text.contains("WASD") or not race.get("hud").text.contains("P: CONTINUAR"):
		_fail("Paused HUD must display only available actions.")
		return
	_key(race, true)
	if not race.get("paused"):
		_fail("Key echo must not resume the race.")
		return
	_key(race)
	race.call("_process", 0.5)
	if race.get("paused") or not race.get("car").is_physics_processing() or not is_equal_approx(race.get("elapsed"), initial + 0.5):
		_fail("Resuming must restore the clock and vehicle.")
		return
	if not race.get("hud").text.contains("P: PAUSA") or not race.get("hud").text.contains("C: RECUPERAR"):
		_fail("Resumed race must show its active controls.")
		return
	# Focus can leave the game even when no keyboard event is delivered.
	var before_focus: float = race.get("elapsed")
	race.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	race.call("_process", 2.0)
	if not race.get("paused") or race.get("elapsed") != before_focus or race.get("car").is_physics_processing():
		_fail("Losing application focus must pause the race and stop vehicle physics.")
		return
	race.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	race.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	if not race.get("paused"):
		_fail("Repeated focus loss and returning to the game must not resume it.")
		return
	_key(race)
	if race.get("paused") or not race.get("car").is_physics_processing():
		_fail("P must resume after returning to the game.")
		return
	# A completed race must not be changed by focus notifications.
	race.set("finished", true)
	race.get("car").set_physics_process(false)
	race.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	race.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	if race.get("paused") or race.get("car").is_physics_processing():
		_fail("Focus notifications must not change a completed race.")
		return
	race.call("_refresh_hud")
	if race.get("hud").text.contains("P: PAUSA") or race.get("hud").text.contains("P: CONTINUAR") or race.get("hud").text.contains("C: RECUPERAR") or race.get("hud").text.contains("WASD") or not race.get("hud").text.contains("R: REINICIAR"):
		_fail("Completed race must display restart, without unavailable actions.")
		return
	race.free()
	print("Rally pause: camera scene clock and vehicle pause/resume verified")
	quit()

func _fail(message: String) -> void:
	push_error(message)
	quit(1)
