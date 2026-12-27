extends Node3D

const Rules = preload("res://scripts/driving_rules.gd")
const Car = preload("res://scripts/car.gd")
const TERRAIN_HALF := 88.0
const TERRAIN_STEPS := 44
const RECORD_PATH := "user://rally_best_time.txt"
const MAX_RECORD_BYTES := 128
const ACTIVE_CHECKPOINT_COLOR := Color("#4af5df")
const INACTIVE_CHECKPOINT_COLOR := Color("#fae68c")
const HUD_WIDTH := 620.0
const HUD_PADDING := Vector2(18, 12)
const HUD_HEIGHT_TARGET := 520.0
const HUD_FONT_SIZE := 24
const HUD_MIN_FONT_SIZE := 18

var car: Car
var camera: Camera3D
var hud: Label
var hud_panel: Panel
var elapsed := 0.0
var last_checkpoint_time := 0.0
var last_split := 0.0
var medal := ""
var record_path := RECORD_PATH
var best_time := -1.0
var new_record := false
var record_save_failed := false
var checkpoint_materials: Array[StandardMaterial3D] = []
var next_checkpoint := 0
var finished := false
var paused := false
var checkpoints := [
	Vector2(23, -22),
	Vector2(47, 8),
	Vector2(8, 40),
	Vector2(-36, 12),
	Vector2(0, -13)
]


func _ready() -> void:
	_load_best_time()
	_create_environment()
	_create_terrain()
	_create_landmarks()
	_create_checkpoints()
	car = Car.new()
	car.position = Vector3(0, _height(0, 0) + 3.0, 0)
	add_child(car)
	camera = Camera3D.new()
	camera.fov = 72.0
	camera.current = true
	add_child(camera)
	camera.position = Vector3(0, 10, 17)
	camera.look_at(car.global_position)
	var layer := CanvasLayer.new()
	add_child(layer)
	_create_hud(layer)
	_refresh_hud()


func _create_hud(layer: CanvasLayer) -> void:
	# Keep the HUD readable independently of the procedurally lit scenery.
	# A fixed-width Panel avoids autowrap/container minimum-size feedback
	# during the first layout pass in older Godot 4 versions.
	hud_panel = Panel.new()
	hud_panel.position = Vector2(24, 20)
	hud_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#22242b")
	style.set_corner_radius_all(12)
	hud_panel.add_theme_stylebox_override("panel", style)
	layer.add_child(hud_panel)
	hud_panel.size.x = HUD_WIDTH
	hud = Label.new()
	hud.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_theme_font_size_override("font_size", HUD_FONT_SIZE)
	hud.add_theme_constant_override("line_spacing", 3)
	hud.add_theme_color_override("font_color", Color("#fff4dd"))
	hud_panel.add_child(hud)
	hud.position = HUD_PADDING
	hud.size.x = HUD_WIDTH - 2.0 * HUD_PADDING.x


func _height(x: float, z: float) -> float:
	return 2.8 * sin(x * 0.088) * cos(z * 0.072) + 1.2 * sin((x + z) * 0.045)


func _create_environment() -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#e4b98c")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#ffd9ad")
	env.fog_enabled = true
	env.fog_light_color = Color("#cfa475")
	env.fog_density = 0.007
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, 35, 0)
	sun.light_color = Color("#ffe0a1")
	sun.light_energy = 1.35
	add_child(sun)


func _create_terrain() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var step := TERRAIN_HALF * 2.0 / float(TERRAIN_STEPS)
	for iz in range(TERRAIN_STEPS):
		for ix in range(TERRAIN_STEPS):
			var x0 := -TERRAIN_HALF + float(ix) * step
			var z0 := -TERRAIN_HALF + float(iz) * step
			var x1 := x0 + step
			var z1 := z0 + step
			var a := Vector3(x0, _height(x0, z0), z0)
			var b := Vector3(x1, _height(x1, z0), z0)
			var c := Vector3(x0, _height(x0, z1), z1)
			var d := Vector3(x1, _height(x1, z1), z1)
			tool.add_vertex(a)
			tool.add_vertex(c)
			tool.add_vertex(b)
			tool.add_vertex(b)
			tool.add_vertex(c)
			tool.add_vertex(d)
	tool.generate_normals()
	var mesh := tool.commit()
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("#d4ae70")
	material.roughness = 1.0
	var terrain_body := StaticBody3D.new()
	terrain_body.name = "ProceduralSandDunes"
	add_child(terrain_body)
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	visual.material_override = material
	terrain_body.add_child(visual)
	var collider := CollisionShape3D.new()
	collider.shape = mesh.create_trimesh_shape()
	terrain_body.add_child(collider)


func _add_prop(mesh: Mesh, position: Vector3, material: StandardMaterial3D) -> MeshInstance3D:
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	visual.position = position
	visual.material_override = material
	add_child(visual)
	return visual


func _create_landmarks() -> void:
	var stone_material := StandardMaterial3D.new()
	stone_material.albedo_color = Color("#a9815f")
	stone_material.roughness = 1.0
	for i in range(30):
		var angle := float(i) * TAU / 30.0
		var distance := 19.0 + float((i * 13) % 48)
		var x := sin(angle) * distance
		var z := cos(angle) * distance
		var stone := SphereMesh.new()
		stone.radius = 0.6 + float(i % 4) * 0.35
		stone.height = stone.radius * 1.4
		_add_prop(stone, Vector3(x, _height(x, z) + 0.25, z), stone_material)


func _create_checkpoints() -> void:
	for index in range(checkpoints.size()):
		var spot: Vector2 = checkpoints[index]
		var material := StandardMaterial3D.new()
		material.albedo_color = ACTIVE_CHECKPOINT_COLOR if index == 0 else INACTIVE_CHECKPOINT_COLOR
		material.roughness = 1.0
		checkpoint_materials.append(material)
		var beacon := CylinderMesh.new()
		beacon.top_radius = 0.35
		beacon.bottom_radius = 0.35
		beacon.height = 5.0
		var beacon_visual := _add_prop(beacon, Vector3(spot.x, _height(spot.x, spot.y) + 2.5, spot.y), material)
		beacon_visual.name = "Checkpoint%dBeacon" % (index + 1)
		var topper := SphereMesh.new()
		topper.radius = 1.1
		topper.height = 2.2
		var topper_visual := _add_prop(topper, Vector3(spot.x, _height(spot.x, spot.y) + 5.4, spot.y), material)
		topper_visual.name = "Checkpoint%dTopper" % (index + 1)


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.keycode == KEY_R:
		get_viewport().set_input_as_handled()
		get_tree().reload_current_scene()
	elif key.keycode == KEY_C and not paused and not finished:
		get_viewport().set_input_as_handled()
		_recover_car()
	elif key.keycode == KEY_P and not finished:
		get_viewport().set_input_as_handled()
		_set_paused(not paused)


## Return the arcade car to the most recent completed checkpoint (or start).
## Time, completed checkpoints, splits and personal records are not reset.
func _recover_car() -> void:
	var anchor := Vector2.ZERO
	if next_checkpoint > 0:
		anchor = checkpoints[next_checkpoint - 1]
	car.global_position = Vector3(anchor.x, _height(anchor.x, anchor.y) + 3.0, anchor.y)
	var target: Vector2 = checkpoints[next_checkpoint]
	car.look_at(Vector3(target.x, car.global_position.y, target.y))
	car.speed = 0.0
	car.velocity = Vector3.ZERO
	camera.global_position = car.global_position + car.global_transform.basis.z * 12.0 + Vector3(0, 6.0, 0)
	camera.look_at(car.global_position + Vector3.UP * 1.6)
	_refresh_hud()


func _notification(what: int) -> void:
	# Switching away must not consume race time or carry the car forward.
	# Returning to the game requires an explicit P press to resume.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_instance_valid(car):
		_set_paused(true)


func _set_paused(value: bool) -> void:
	if finished or paused == value:
		return
	paused = value
	car.set_physics_process(not paused)
	_refresh_hud()


func _process(delta: float) -> void:
	if not finished and not paused:
		elapsed += delta
		var spot: Vector2 = checkpoints[next_checkpoint]
		var distance := Vector2(car.global_position.x, car.global_position.z).distance_to(spot)
		if Rules.reached_checkpoint(distance):
			last_split = Rules.split_seconds(last_checkpoint_time, elapsed)
			last_checkpoint_time = elapsed
			checkpoint_materials[next_checkpoint].albedo_color = INACTIVE_CHECKPOINT_COLOR
			next_checkpoint += 1
			if next_checkpoint < checkpoints.size():
				checkpoint_materials[next_checkpoint].albedo_color = ACTIVE_CHECKPOINT_COLOR
			else:
				finished = true
				medal = Rules.medal_for_time(elapsed)
				car.speed = 0.0
				car.velocity = Vector3.ZERO
				car.set_physics_process(false)
				# Refresh an already completed record from another instance.
				# This is not a transaction between simultaneous writers.
				if not _load_best_time():
					record_save_failed = true
				else:
					var candidate := snappedf(elapsed, 0.001)
					if Rules.beats_record(candidate, best_time):
						if _save_best_time(candidate):
							best_time = candidate
							new_record = true
						else:
							record_save_failed = true
	_refresh_hud()
	if is_instance_valid(camera) and is_instance_valid(car):
		var offset := car.global_transform.basis.z * 12.0 + Vector3(0, 6.0, 0)
		camera.global_position = camera.global_position.lerp(car.global_position + offset, clampf(delta * 2.1, 0.0, 1.0))
		camera.look_at(car.global_position + Vector3.UP * 1.6)


func _refresh_hud() -> void:
	if not is_instance_valid(hud):
		return
	var checkpoint_text := "CONCLUIDO" if finished else "%d / %d" % [next_checkpoint + 1, checkpoints.size()]
	var message := "RALLY FINALIZADO! R: REINICIAR" if finished else ("PAUSADO - P: CONTINUAR" if paused else "SIGA OS MARCADORES")
	if finished and new_record:
		message = "NOVO RECORDE PESSOAL! R: REINICIAR"
	elif finished and record_save_failed:
		message = "RALLY FINALIZADO! RECORDE NAO SALVO. R: REINICIAR"
	var split_text := "MEDALHA: %s" % medal if finished else "ULTIMO TRECHO: %.1f s" % last_split
	var record_text := "%.1f s" % best_time if Rules.valid_record_time(best_time) else "SEM REGISTRO"
	var guide := "TODOS OS CHECKPOINTS CONCLUIDOS"
	if not finished:
		var spot: Vector2 = checkpoints[next_checkpoint]
		var current := Vector2(car.global_position.x, car.global_position.z)
		var to_target: Vector2 = spot - current
		var facing := -car.global_transform.basis.z
		var forward := Vector2(facing.x, facing.z)
		guide = "PROXIMO PORTAL: %.0f m / %s" % [to_target.length(), Rules.checkpoint_direction(forward, to_target)]
	var controls := "WASD / SETAS: DIRIGIR       P: PAUSA       R: REINICIAR\nC: RECUPERAR NO ULTIMO CHECKPOINT"
	if finished:
		controls = "R: REINICIAR"
	elif paused:
		controls = "P: CONTINUAR       R: REINICIAR"
	var text := "RALLY DUNAS RN  •  PROTOTIPO\nVELOCIDADE: %d km/h    CHECKPOINT: %s\nTEMPO: %.1f s\n%s\n%s\n%s\nRECORDE PESSOAL: %s\n%s" % [
		Rules.speed_kmh(car.speed), checkpoint_text, elapsed, message, split_text, guide, record_text, controls
	]
	if text == hud.text:
		return
	hud.text = text
	# Text metrics vary by engine version and backend. Measure at the
	# configured width, and reduce the font only if the panel needs more
	# than its intended height. Never clip the text or make it tiny.
	var font_size := hud.get_theme_font_size("font_size")
	var content_height := ceilf(hud.get_minimum_size().y) + 2.0
	while content_height + 2.0 * HUD_PADDING.y > HUD_HEIGHT_TARGET and font_size > HUD_MIN_FONT_SIZE:
		font_size -= 2
		hud.add_theme_font_size_override("font_size", font_size)
		content_height = ceilf(hud.get_minimum_size().y) + 2.0
	hud.size.y = content_height
	hud_panel.size.y = hud.size.y + 2.0 * HUD_PADDING.y

## Return false for an unreadable or malformed existing record without replacing it.
func _load_best_time() -> bool:
	if not FileAccess.file_exists(record_path):
		return true
	var file := FileAccess.open(record_path, FileAccess.READ)
	if file == null:
		return false
	var raw := file.get_buffer(MAX_RECORD_BYTES + 1)
	file.close()
	if raw.size() > MAX_RECORD_BYTES:
		return false
	var value := raw.get_string_from_utf8().strip_edges()
	if not value.is_valid_float():
		return false
	var loaded := value.to_float()
	if not Rules.valid_record_time(loaded):
		return false
	if not Rules.valid_record_time(best_time) or loaded < best_time:
		best_time = loaded
	return true


func _save_best_time(candidate: float) -> bool:
	var staging := "%s.%s.%s.tmp" % [record_path, OS.get_process_id(), Time.get_ticks_usec()]
	if FileAccess.file_exists(staging):
		return false
	var file := FileAccess.open(staging, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string("%.3f" % candidate)
	file.flush()
	var written := file.get_error() == OK
	file.close()
	if written and DirAccess.rename_absolute(staging, record_path) == OK:
		return true
	# The previous record is never removed as a fallback.
	DirAccess.remove_absolute(staging)
	return false
