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

	var checkpoints: Array = rally.get("checkpoints")
	var active := Color("#4af5df")
	var inactive := Color("#fae68c")
	for stage in range(checkpoints.size() + 1):
		for index in range(checkpoints.size()):
			var expected := active if index == stage else inactive
			for part in ["Beacon", "Topper"]:
				var mesh := rally.get_node_or_null("Checkpoint%d%s" % [index + 1, part]) as MeshInstance3D
				var material := mesh.material_override as StandardMaterial3D if mesh != null else null
				if material == null or not material.albedo_color.is_equal_approx(expected):
					_fail("Checkpoint %d %s has incorrect highlight at stage %d." % [index + 1, part, stage])
					return
		if stage < checkpoints.size():
			var target: Vector2 = checkpoints[stage]
			car.global_position = Vector3(target.x, 4.0, target.y)
			await process_frame
			await process_frame
			if rally.get("next_checkpoint") != stage + 1:
				_fail("Crossing the current checkpoint did not advance the rally.")
				return

	print("Rally scene: startup, sequential checkpoint highlights and finish verified")
	quit()


func _fail(message: String) -> void:
	push_error(message)
	quit(1)
