extends SceneTree

const SCENE := "res://scenes/main.tscn"


func _initialize() -> void:
	call_deferred("_check_restart")


func _send_key(code: Key, pressed: bool, echo: bool = false) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = pressed
	event.echo = echo
	Input.parse_input_event(event)


func _check_restart() -> void:
	Input.use_accumulated_input = false
	if change_scene_to_file(SCENE) != OK:
		_fail("Could not open the rally scene.")
		return
	# Godot 4.3 has no SceneTree.scene_changed signal. Scene creation is deferred.
	for _frame in range(16):
		if current_scene != null:
			break
		await process_frame
	if current_scene == null:
		_fail("The rally scene was not ready after 16 frames.")
		return
	await process_frame
	var initial := current_scene.get_instance_id()
	# Reset a stuck vehicle without losing completed checkpoints or elapsed time.
	var race := current_scene
	var car: CharacterBody3D = race.get("car")
	race.set("next_checkpoint", 2)
	race.set("elapsed", 17.0)
	race.set("last_split", 3.5)
	race.set("last_checkpoint_time", 14.0)
	race.set("best_time", 29.0)
	car.global_position = Vector3(80, -50, 80)
	car.set("speed", 7.0)
	car.velocity = Vector3(3, -5, 1)
	var recovery := InputEventKey.new()
	recovery.keycode = KEY_C
	recovery.pressed = true
	race.call("_unhandled_key_input", recovery)
	var checkpoint: Vector2 = race.get("checkpoints")[1]
	if not Vector2(car.global_position.x, car.global_position.z).is_equal_approx(checkpoint):
		_fail("C must recover to the last completed checkpoint.")
		return
	if race.get("next_checkpoint") != 2 or race.get("elapsed") != 17.0 or race.get("last_split") != 3.5 or race.get("last_checkpoint_time") != 14.0 or race.get("best_time") != 29.0 or car.get("speed") != 0.0 or car.velocity != Vector3.ZERO:
		_fail("Recovery must preserve progress/time and stop the vehicle.")
		return
	var target: Vector2 = race.get("checkpoints")[2]
	var facing := -car.global_transform.basis.z
	if Vector2(facing.x, facing.z).dot((target - checkpoint).normalized()) < 0.999:
		_fail("Recovered car must face the next portal.")
		return
	var camera: Camera3D = race.get("camera")
	if not camera.global_position.is_equal_approx(car.global_position + car.global_transform.basis.z * 12.0 + Vector3(0, 6.0, 0)):
		_fail("Recovery must reposition the chase camera immediately.")
		return
	if not race.get("hud").text.contains("C: RECUPERAR"):
		_fail("HUD must explain the recovery key.")
		return
	# Held keys and paused or finished games must not cause teleportation.
	car.global_position = Vector3(77, -50, 77)
	var stuck_position := car.global_position
	recovery.echo = true
	race.call("_unhandled_key_input", recovery)
	recovery.echo = false
	race.set("paused", true)
	race.call("_unhandled_key_input", recovery)
	race.set("paused", false)
	race.set("finished", true)
	race.call("_unhandled_key_input", recovery)
	if car.global_position != stuck_position:
		_fail("Recovery must ignore echoes, paused and completed races.")
		return
	race.set("finished", false)
	race.set("next_checkpoint", 0)
	race.call("_unhandled_key_input", recovery)
	if not Vector2(car.global_position.x, car.global_position.z).is_zero_approx():
		_fail("Recovery before the first checkpoint must return to the start.")
		return
	_send_key(KEY_R, true)
	for _frame in range(4):
		await process_frame
	if current_scene == null or current_scene.get_instance_id() == initial:
		_fail("A new R press must reload the scene.")
		return
	var restarted := current_scene.get_instance_id()

	_send_key(KEY_R, true, true)
	_send_key(KEY_R, true, true)
	for _frame in range(4):
		await process_frame
	if current_scene == null or current_scene.get_instance_id() != restarted:
		_fail("Holding R must not restart the race again.")
		return

	_send_key(KEY_R, false)
	for _frame in range(2):
		await process_frame
	if current_scene == null or current_scene.get_instance_id() != restarted:
		_fail("Releasing R must not restart the race.")
		return

	_send_key(KEY_R, true)
	for _frame in range(4):
		await process_frame
	if current_scene == null or current_scene.get_instance_id() == restarted:
		_fail("The next separate R press must restart the race.")
		return
	_send_key(KEY_R, false)
	print("Rally restart and recovery: start/checkpoint, clock, split, record, facing, camera, paused/finished/echo, and fresh restart verified.")
	quit()


func _fail(message: String) -> void:
	push_error(message)
	quit(1)
