extends SceneTree

const Rally = preload("res://scenes/main.tscn")


func _initialize() -> void:
	call_deferred("_check_record")


func _check_record() -> void:
	var folder := "user://rally-record-fixture-%s-%s" % [OS.get_process_id(), Time.get_ticks_usec()]
	var record_path := folder.path_join("best.txt")
	if DirAccess.make_dir_absolute(folder) != OK:
		_fail("Could not create the isolated record fixture.")
		return
	var old_file := FileAccess.open(record_path, FileAccess.WRITE)
	if old_file == null:
		_fail("Could not seed the fictional record.")
		return
	old_file.store_string("60.000")
	old_file.close()

	# A read-only fixture directory makes the actual staging write fail on Linux.
	if FileAccess.set_unix_permissions(folder, FileAccess.UNIX_READ_OWNER | FileAccess.UNIX_EXECUTE_OWNER) != OK:
		_fail("Could not make the fixture directory read-only.")
		return
	var failed := _finish_race(record_path)
	var failed_hud := failed.get("hud") as Label
	if not failed.get("finished") or failed.get("new_record") or failed.get("best_time") != 60.0:
		_fail("A failed save must preserve the old record and finished state.")
		return
	if FileAccess.get_file_as_string(record_path) != "60.000" or not failed_hud.text.contains("RECORDE NAO SALVO"):
		_fail("Failed save changed the original file or omitted the warning.")
		return
	failed.free()
	if FileAccess.set_unix_permissions(folder, FileAccess.UNIX_READ_OWNER | FileAccess.UNIX_WRITE_OWNER | FileAccess.UNIX_EXECUTE_OWNER) != OK:
		_fail("Could not make the fixture writable again.")
		return

	var successful := _finish_race(record_path)
	var success_hud := successful.get("hud") as Label
	if not successful.get("new_record") or not success_hud.text.contains("NOVO RECORDE"):
		_fail("A successful save did not confirm the personal record.")
		return
	var saved := FileAccess.get_file_as_string(record_path).to_float()
	if not is_equal_approx(saved, 40.5) or DirAccess.get_files_at(folder).size() != 1:
		_fail("The fictional record was not written or staging was left behind.")
		return
	successful.free()
	var reopened := _make_race(record_path)
	if not is_equal_approx(reopened.get("best_time"), saved):
		_fail("A new scene did not load the updated record.")
		return
	reopened.free()
	DirAccess.remove_absolute(record_path)
	DirAccess.remove_absolute(folder)
	print("Rally record: failed write preserves previous result; successful write survives reopening.")
	quit()


func _make_race(path: String) -> Node:
	var rally := Rally.instantiate()
	rally.set("record_path", path)
	rally.process_mode = Node.PROCESS_MODE_DISABLED
	root.add_child(rally)
	return rally


func _finish_race(path: String) -> Node:
	var rally := _make_race(path)
	var car := rally.get("car") as CharacterBody3D
	var checkpoints: Array = rally.get("checkpoints")
	rally.set("elapsed", 40.0)
	for index in range(checkpoints.size()):
		var target: Vector2 = checkpoints[index]
		car.global_position = Vector3(target.x, 4.0, target.y)
		rally.call("_process", 0.1)
	return rally


func _fail(message: String) -> void:
	push_error(message)
	quit(1)
