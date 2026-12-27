extends SceneTree
const Rally = preload("res://scenes/main.tscn")

func _initialize() -> void:
	call_deferred("_check")

func _check() -> void:
	var race := Rally.instantiate()
	race.set("record_path", "user://rally-hud-layout-fixture-%s.txt" % OS.get_process_id())
	race.process_mode = Node.PROCESS_MODE_DISABLED
	root.add_child(race)
	var hud := race.get("hud") as Label
	var panel := hud.get_parent() as Panel
	if panel == null:
		_fail("The HUD needs a readable panel independent of the terrain colour.")
		return
	var style := panel.get_theme_stylebox("panel") as StyleBoxFlat
	if style == null or style.bg_color.a != 1.0:
		_fail("The HUD needs an opaque background.")
		return
	var dark := style.bg_color.srgb_to_linear().get_luminance()
	var light := hud.get_theme_color("font_color").srgb_to_linear().get_luminance()
	if (light + 0.05) / (dark + 0.05) < 7.0:
		_fail("The HUD needs a high-contrast opaque background and light text.")
		return
	if hud.autowrap_mode != TextServer.AUTOWRAP_WORD_SMART:
		_fail("Long race messages must wrap rather than overflow the HUD.")
		return
	for state in ["active", "paused", "finished", "record", "save_failed"]:
		race.set("paused", state == "paused")
		race.set("finished", state in ["finished", "record", "save_failed"])
		race.set("new_record", state == "record")
		race.set("record_save_failed", state == "save_failed")
		race.call("_refresh_hud")
		await process_frame
		await process_frame
		var bounds := panel.get_rect()
		var text_bounds := hud.get_rect()
		# Query total first: Godot 4.3 shapes dirty lines in get_line_count().
		var total_lines := hud.get_line_count()
		var visible_lines := hud.get_visible_line_count()
		var font_size := hud.get_theme_font_size("font_size")
		if font_size < 18 or font_size > 24:
			_fail("HUD legibility size is outside the 18–24 range.")
			return
		if bounds.position.x < 0.0 or bounds.position.y < 0.0 or bounds.end.x > 1280.0 or bounds.end.y > 720.0 or text_bounds.position.x < 0.0 or text_bounds.position.y < 0.0 or text_bounds.end.x > bounds.size.x or text_bounds.end.y > bounds.size.y or total_lines < hud.text.count("\n") + 1 or visible_lines != total_lines:
			_fail("HUD content is clipped in state %s: panel=%s, text=%s, lines=%d/%d." % [state, bounds, text_bounds, visible_lines, total_lines])
			return
		print("HUD %s: %d px; %d/%d lines; panel %s" % [state, font_size, visible_lines, total_lines, bounds.size])
	race.free()
	print("Rally HUD layout: contrast and complete text bounds verified in five race states.")
	quit()

func _fail(message: String) -> void:
	push_error(message)
	quit(1)
