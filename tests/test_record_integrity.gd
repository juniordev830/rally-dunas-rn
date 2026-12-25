extends SceneTree
const Rally = preload("res://scenes/main.tscn")

func _initialize() -> void:
	call_deferred("_check")

func _make(path: String) -> Node:
	var race := Rally.instantiate()
	race.set("record_path", path)
	race.process_mode = Node.PROCESS_MODE_DISABLED
	root.add_child(race)
	return race

func _write(path: String, content: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(content)
	file.close()

func _finish(race: Node, seconds: float) -> void:
	var car := race.get("car") as CharacterBody3D
	var points: Array = race.get("checkpoints")
	race.set("elapsed", seconds)
	for point in points:
		car.global_position = Vector3(point.x, 4.0, point.y)
		race.call("_process", 0.1)

func _check() -> void:
	var path := "user://rally-integrity-%s-%s.txt" % [OS.get_process_id(), Time.get_ticks_usec()]
	for invalid in ["12junk", "1".repeat(200), "nan", "-1", ""]:
		_write(path, invalid)
		var race := _make(path)
		if race.get("best_time") != -1.0:
			_fail("Malformed record accepted.")
			return
		_finish(race, 40)
		if FileAccess.get_file_as_string(path) != invalid or race.get("new_record"):
			_fail("Invalid record file was overwritten.")
			return
		race.free()
	_write(path, "60.000")
	var stale := _make(path)
	_write(path, "30.000")
	_finish(stale, 40)
	if FileAccess.get_file_as_string(path) != "30.000" or stale.get("best_time") != 30.0 or stale.get("new_record"):
		_fail("A slower race overwrote a newer completed record.")
		return
	if stale.get("car").is_physics_processing() or stale.get("car").speed != 0.0:
		_fail("Finished race still allows movement.")
		return
	stale.free()
	DirAccess.remove_absolute(path)
	print("Rally record integrity: malformed and stale records preserved")
	quit()

func _fail(message: String) -> void:
	push_error(message)
	quit(1)
