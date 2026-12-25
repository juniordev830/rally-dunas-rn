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
	_key(race)
	race.call("_process", 1.0)
	if not race.get("paused") or race.get("elapsed") != initial or race.get("car").is_physics_processing() or not race.get("hud").text.contains("PAUSADO"):
		_fail("Paused game must freeze clock and vehicle.")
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
	race.free()
	print("Rally pause: camera scene clock and vehicle pause/resume verified")
	quit()

func _fail(message: String) -> void:
	push_error(message)
	quit(1)
