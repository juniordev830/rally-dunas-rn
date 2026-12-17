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
	print("Rally restart: fresh press, held-key echo, release and second press verified.")
	quit()


func _fail(message: String) -> void:
	push_error(message)
	quit(1)
