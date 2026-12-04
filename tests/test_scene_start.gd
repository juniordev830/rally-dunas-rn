extends SceneTree


func _initialize() -> void:
	call_deferred("_check_scene")


func _check_scene() -> void:
	var packed := load("res://scenes/main.tscn") as PackedScene
	if packed == null:
		_fail("Main rally scene could not be loaded.")
		return

	var rally := packed.instantiate()
	root.add_child(rally)
	await physics_frame
	await process_frame
	await process_frame

	var car := rally.get("car") as CharacterBody3D
	var camera := rally.get("camera") as Camera3D
	var hud := rally.get("hud") as Label
	if car == null or camera == null or hud == null:
		_fail("The rally did not initialize its car, camera and HUD.")
		return
	if not camera.current or not hud.text.contains("CHECKPOINT: 1 / 5"):
		_fail("The rally did not show the initial checkpoint with an active camera.")
		return
	var elapsed: Variant = rally.get("elapsed")
	if not (elapsed is float and elapsed > 0.0):
		_fail("The rally clock did not advance after startup.")
		return

	print("Rally scene: car, camera, initial HUD and running clock verified")
	quit()


func _fail(message: String) -> void:
	push_error(message)
	quit(1)
