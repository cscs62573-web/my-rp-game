@tool
extends CharacterBody3D

@export var max_speed: float = 24.0
@export var use_custom_model: bool = false
@export var accel: float = 16.0
@export var turn_speed: float = 2.4
@export var driver_seat_offset: Vector3 = Vector3(0.45, 1.15, 0.15)

var driver_peer_id: int = 0
var _speed: float = 0.0
var _visuals: Node3D
var _front_wheels: Array[Node3D] = []
var _steering_wheel: Node3D
var _door_fl: Node3D
var _door_fr: Node3D
var _door_open_timer: float = 0.0
var _mat_taillight: StandardMaterial3D
var _car_hud: Control
var _speed_label: Label
var _pedal_gas: float = 0.0
var _pedal_brake: float = 0.0
var _blinker_mode: int = 0 # 0 = выкл, 1 = левый, 2 = правый, 3 = аварийка
var _blink_timer: float = 0.0
var _mat_blink_l: StandardMaterial3D
var _mat_blink_r: StandardMaterial3D
var _net_pos: Vector3 = Vector3.ZERO
var _net_rot: Vector3 = Vector3.ZERO

func _ready() -> void:
	add_to_group("cars")
	_setup_nodes()
	_build_visuals()
	floor_max_angle = deg_to_rad(45.0)
	floor_snap_length = 0.6
	floor_stop_on_slope = false

func _setup_nodes() -> void:
 # 1. Коллизия кузова
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.85
	cap.height = 4.2
	col.shape = cap
	col.rotation_degrees = Vector3(90, 0, 0)
	col.position = Vector3(0, 0.85, 0)
	add_child(col)

 # 2. Контейнер модели
	_visuals = Node3D.new()
	_visuals.name = "Visuals"
	add_child(_visuals)

 # 3. Зона посадки (Area3D)
	var area := Area3D.new()
	area.name = "InteractArea"
	var area_col := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 3.5
	area_col.shape = sph
	area.add_child(area_col)
	add_child(area)
	area.body_entered.connect(_on_body_entered)
	area.body_exited.connect(_on_body_exited)

 # 4. Сетевая синхронизация позиции и поворота
	var sync := MultiplayerSynchronizer.new()
	var cfg := SceneReplicationConfig.new()
	cfg.add_property(NodePath(".:_net_pos"))
	cfg.add_property(NodePath(".:_net_rot"))
	cfg.add_property(NodePath(".:_blinker_mode"))
	cfg.add_property(NodePath(".:driver_peer_id"))
	sync.replication_config = cfg
	add_child(sync)

func _build_visuals() -> void:
	if use_custom_model:
		return
	for c in _visuals.get_children():
		c.queue_free()
	_front_wheels.clear()

	var mat_body := StandardMaterial3D.new()
	mat_body.albedo_color = Color(0.08, 0.30, 0.78)
	mat_body.metallic = 0.55
	mat_body.roughness = 0.18

	var mat_glass := StandardMaterial3D.new()
	mat_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_glass.albedo_color = Color(0.06, 0.11, 0.18, 0.34)
	mat_glass.metallic = 0.5
	mat_glass.roughness = 0.06

	var mat_trim := StandardMaterial3D.new()
	mat_trim.albedo_color = Color(0.10, 0.10, 0.12)
	mat_trim.roughness = 0.45

	var mat_chrome := StandardMaterial3D.new()
	mat_chrome.albedo_color = Color(0.86, 0.88, 0.92)
	mat_chrome.metallic = 0.85
	mat_chrome.roughness = 0.16

	var mat_tire := StandardMaterial3D.new()
	mat_tire.albedo_color = Color(0.06, 0.06, 0.07)
	mat_tire.roughness = 0.85

	var mat_leather := StandardMaterial3D.new()
	mat_leather.albedo_color = Color(0.16, 0.12, 0.11)
	mat_leather.roughness = 0.65

	var mat_headlight := StandardMaterial3D.new()
	mat_headlight.albedo_color = Color(0.92, 0.97, 1.0)
	mat_headlight.emission_enabled = true
	mat_headlight.emission = Color(0.92, 0.97, 1.0)
	mat_headlight.emission_energy_multiplier = 1.6

	_mat_taillight = StandardMaterial3D.new()
	_mat_taillight.albedo_color = Color(0.88, 0.08, 0.08)
	_mat_taillight.emission_enabled = true
	_mat_taillight.emission = Color(0.88, 0.08, 0.08)
	_mat_taillight.emission_energy_multiplier = 0.8
	_mat_blink_l = StandardMaterial3D.new()
	_mat_blink_l.albedo_color = Color(1.0, 0.55, 0.0)
	_mat_blink_l.emission_enabled = true
	_mat_blink_l.emission = Color(1.0, 0.55, 0.0)
	_mat_blink_l.emission_energy_multiplier = 0.0

	_mat_blink_r = StandardMaterial3D.new()
	_mat_blink_r.albedo_color = Color(1.0, 0.55, 0.0)
	_mat_blink_r.emission_enabled = true
	_mat_blink_r.emission = Color(1.0, 0.55, 0.0)
	_mat_blink_r.emission_energy_multiplier = 0.0

	_add_part(Vector3(0.14, 0.14, 0.09), Vector3(-0.92, 0.67, 2.18), _mat_blink_l)
	_add_part(Vector3(0.14, 0.14, 0.09), Vector3(-0.92, 0.67, -2.18), _mat_blink_l)
	_add_part(Vector3(0.14, 0.14, 0.09), Vector3(0.92, 0.67, 2.18), _mat_blink_r)
	_add_part(Vector3(0.14, 0.14, 0.09), Vector3(0.92, 0.67, -2.18), _mat_blink_r)

	var mat_dash := StandardMaterial3D.new()
	mat_dash.albedo_color = Color(0.15, 0.78, 1.0)
	mat_dash.emission_enabled = true
	mat_dash.emission = Color(0.15, 0.78, 1.0)
	mat_dash.emission_energy_multiplier = 1.4

 # 1. Основание кузова, днище салона, пороги, капот и багажник
	_add_part(Vector3(1.88, 0.14, 4.30), Vector3(0, 0.38, 0), mat_trim)
	_add_part(Vector3(1.96, 0.46, 1.42), Vector3(0, 0.62, 1.44), mat_body)
	_add_part(Vector3(1.96, 0.46, 1.16), Vector3(0, 0.62, -1.58), mat_body)
	_add_part(Vector3(1.08, 0.05, 1.12), Vector3(0, 0.87, 1.40), mat_body)
	_add_part(Vector3(2.02, 0.10, 2.75), Vector3(0, 0.34, 0), mat_trim)

 # 2. Крыша, передние/задние/центральные стойки и стёкла
	_add_part(Vector3(1.66, 0.07, 1.62), Vector3(0, 1.32, -0.15), mat_body)
	_add_part(Vector3(1.58, 0.05, 0.80), Vector3(0, 1.08, 0.90), mat_glass, Vector3(36, 0, 0))
	_add_part(Vector3(1.56, 0.05, 0.76), Vector3(0, 1.08, -1.18), mat_glass, Vector3(-36, 0, 0))
	for sx in [-0.79, 0.79]:
		_add_part(Vector3(0.07, 0.56, 0.08), Vector3(sx, 1.08, 0.66), mat_body, Vector3(-34, 0, 0))
		_add_part(Vector3(0.07, 0.48, 0.10), Vector3(sx, 1.07, -0.22), mat_trim)
		_add_part(Vector3(0.07, 0.56, 0.10), Vector3(sx, 1.08, -0.96), mat_body, Vector3(34, 0, 0))
  # Задние боковые двери и тонированные стёкла
		_add_part(Vector3(0.08, 0.44, 0.76), Vector3(sx * 1.18, 0.62, -0.60), mat_body)
		_add_part(Vector3(0.04, 0.38, 0.68), Vector3(sx * 1.02, 1.06, -0.58), mat_glass)
		_add_part(Vector3(0.05, 0.05, 0.16), Vector3(sx * 1.24, 0.74, -0.82), mat_chrome)

 # 3. Открывающиеся передние двери (со стёклами, зеркалами и ручками)
	_door_fl = _build_front_door(true, mat_body, mat_glass, mat_chrome)
	_door_fr = _build_front_door(false, mat_body, mat_glass, mat_chrome)

 # 4. Спойлер, выхлоп, бамперы, фары и аккуратные гос-номера
	_add_part(Vector3(1.76, 0.05, 0.22), Vector3(0, 0.96, -2.02), mat_trim)
	_add_part(Vector3(0.08, 0.12, 0.12), Vector3(-0.68, 0.89, -2.02), mat_trim)
	_add_part(Vector3(0.08, 0.12, 0.12), Vector3(0.68, 0.89, -2.02), mat_trim)
	_add_part(Vector3(0.13, 0.13, 0.22), Vector3(-0.62, 0.32, -2.22), mat_chrome, Vector3(90, 0, 0))
	_add_part(Vector3(0.13, 0.13, 0.22), Vector3(0.62, 0.32, -2.22), mat_chrome, Vector3(90, 0, 0))

	_add_part(Vector3(2.00, 0.26, 0.24), Vector3(0, 0.42, 2.16), mat_trim)
	_add_part(Vector3(2.00, 0.26, 0.24), Vector3(0, 0.42, -2.16), mat_trim)
	_add_part(Vector3(0.90, 0.22, 0.08), Vector3(0, 0.65, 2.18), mat_chrome)
	_add_part(Vector3(0.82, 0.17, 0.09), Vector3(0, 0.65, 2.19), mat_trim)
	_add_part(Vector3(0.46, 0.14, 0.08), Vector3(-0.68, 0.67, 2.18), mat_headlight)
	_add_part(Vector3(0.46, 0.14, 0.08), Vector3(0.68, 0.67, 2.18), mat_headlight)
	_add_part(Vector3(0.48, 0.15, 0.08), Vector3(-0.66, 0.67, -2.18), _mat_taillight)
	_add_part(Vector3(0.48, 0.15, 0.08), Vector3(0.66, 0.67, -2.18), _mat_taillight)

	_add_plate(Vector3(0, 0.43, 2.29), 0.0)
	_add_plate(Vector3(0, 0.44, -2.29), 180.0)

 # 5. Детальный салон (торпедо, экраны, кожаные кресла с подголовниками и руль)
	_add_part(Vector3(1.56, 0.26, 0.44), Vector3(0, 0.80, 0.56), mat_trim)
	_add_part(Vector3(0.36, 0.10, 0.03), Vector3(-0.38, 0.90, 0.35), mat_dash, Vector3(-18, 0, 0))
	_add_part(Vector3(0.24, 0.13, 0.03), Vector3(0.0, 0.92, 0.36), mat_dash, Vector3(-12, 0, 0))
	_add_part(Vector3(0.24, 0.18, 1.38), Vector3(0, 0.54, -0.05), mat_trim)
	_add_part(Vector3(0.04, 0.15, 0.04), Vector3(0, 0.70, 0.12), mat_chrome, Vector3(-12, 0, 0))

	for sx in [-0.42, 0.42]:
		_add_part(Vector3(0.48, 0.12, 0.50), Vector3(sx, 0.52, -0.02), mat_leather)
		_add_part(Vector3(0.48, 0.54, 0.11), Vector3(sx, 0.82, -0.24), mat_leather, Vector3(-10, 0, 0))
		_add_part(Vector3(0.24, 0.15, 0.09), Vector3(sx, 1.14, -0.29), mat_leather)
	_add_part(Vector3(1.44, 0.14, 0.50), Vector3(0, 0.52, -0.68), mat_leather)
	_add_part(Vector3(1.44, 0.50, 0.12), Vector3(0, 0.82, -0.90), mat_leather, Vector3(-8, 0, 0))
	for hx in [-0.44, 0.44]:
		_add_part(Vector3(0.24, 0.14, 0.09), Vector3(hx, 1.12, -0.94), mat_leather)

	_steering_wheel = Node3D.new()
	_steering_wheel.position = Vector3(-0.38, 0.90, 0.28)
	_steering_wheel.rotation_degrees = Vector3(-24, 0, 0)
	_visuals.add_child(_steering_wheel)

	var sw_rim := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.13
	torus.outer_radius = 0.17
	torus.rings = 16
	torus.ring_segments = 10
	torus.material = mat_leather
	sw_rim.mesh = torus
	sw_rim.rotation_degrees = Vector3(90, 0, 0)
	_steering_wheel.rotation_degrees = Vector3(24, 0, 0)
	_steering_wheel.add_child(sw_rim)

	var sw_hub := MeshInstance3D.new()
	var hub_box := BoxMesh.new()
	hub_box.size = Vector3(0.24, 0.05, 0.04)
	hub_box.material = mat_trim
	sw_hub.mesh = hub_box
	_steering_wheel.add_child(sw_hub)

 # 6. Круглые колёса с литыми дисками
	for wx in [-0.94, 0.94]:
		for wz in [-1.35, 1.35]:
			var w_pivot := _add_wheel(Vector3(wx, 0.36, wz), mat_tire, mat_chrome)
			if wz > 0:
				_front_wheels.append(w_pivot)

func _build_front_door(is_left: bool, mat_body: Material, mat_glass: Material, mat_chrome: Material) -> Node3D:
	var side := -1.0 if is_left else 1.0
	var pivot := Node3D.new()
	pivot.position = Vector3(side * 0.94, 0.62, 0.72)
	_visuals.add_child(pivot)

	var panel := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(0.08, 0.44, 0.94)
	b.material = mat_body
	panel.mesh = b
	panel.position = Vector3(0, 0, -0.47)
	pivot.add_child(panel)

	var win := MeshInstance3D.new()
	var wb := BoxMesh.new()
	wb.size = Vector3(0.03, 0.38, 0.78)
	wb.material = mat_glass
	win.mesh = wb
	win.position = Vector3(-side * 0.11, 0.43, -0.50)
	win.rotation_degrees = Vector3(0, 0, side * 16.0)
	pivot.add_child(win)

	var mirror := MeshInstance3D.new()
	var mb := BoxMesh.new()
	mb.size = Vector3(0.22, 0.12, 0.15)
	mb.material = mat_body
	mirror.mesh = mb
	mirror.position = Vector3(side * 0.12, 0.28, -0.10)
	pivot.add_child(mirror)

	var handle := MeshInstance3D.new()
	var hb := BoxMesh.new()
	hb.size = Vector3(0.05, 0.05, 0.16)
	hb.material = mat_chrome
	handle.mesh = hb
	handle.position = Vector3(side * 0.05, 0.12, -0.78)
	pivot.add_child(handle)
	return pivot

func _add_plate(pos: Vector3, rot_y: float) -> void:
	var frame := MeshInstance3D.new()
	var fb := BoxMesh.new()
	fb.size = Vector3(0.56, 0.14, 0.02)
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color(0.05, 0.05, 0.06)
	fb.material = fmat
	frame.mesh = fb
	frame.position = pos
	frame.rotation_degrees.y = rot_y
	_visuals.add_child(frame)
	var plate := MeshInstance3D.new()
	var pb := BoxMesh.new()
	pb.size = Vector3(0.52, 0.11, 0.024)
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color(0.95, 0.95, 0.96)
	pb.material = pmat
	plate.mesh = pb
	plate.position = pos
	plate.rotation_degrees.y = rot_y
	_visuals.add_child(plate)

	var lbl := Label3D.new()
	lbl.text = "А777АА|77"
	lbl.font_size = 24
	lbl.pixel_size = 0.0038
	lbl.modulate = Color(0.06, 0.06, 0.08)
	lbl.outline_size = 0
	var dir := 1.0 if rot_y == 0.0 else -1.0
	lbl.position = pos + Vector3(0, 0, dir * 0.015)
	lbl.rotation_degrees.y = rot_y
	_visuals.add_child(lbl)

func _add_part(sz: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> void:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = sz
	b.material = mat
	m.mesh = b
	m.position = pos
	m.rotation_degrees = rot_deg
	_visuals.add_child(m)

func _add_wheel(pos: Vector3, mat_tire: Material, mat_rim: Material) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = pos
	_visuals.add_child(pivot)

	var tire := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.36
	cyl.bottom_radius = 0.36
	cyl.height = 0.26
	cyl.radial_segments = 16
	cyl.material = mat_tire
	tire.mesh = cyl
	tire.rotation_degrees = Vector3(0, 0, 90)
	pivot.add_child(tire)

	var rim := MeshInstance3D.new()
	var rcyl := CylinderMesh.new()
	rcyl.top_radius = 0.22
	rcyl.bottom_radius = 0.22
	rcyl.height = 0.28
	rcyl.radial_segments = 12
	rcyl.material = mat_rim
	rim.mesh = rcyl
	rim.rotation_degrees = Vector3(0, 0, 90)
	pivot.add_child(rim)
	return pivot

func _physics_process(delta: float) -> void:
	if _door_open_timer > 0.0:
		_door_open_timer -= delta
	var target_door := 52.0 if _door_open_timer > 0.0 else 0.0
	if _door_fl:
		_door_fl.rotation_degrees.y = lerp(_door_fl.rotation_degrees.y, target_door, 10.0 * delta)
		_blink_timer += delta
	var blink_on := fmod(_blink_timer, 0.8) < 0.4
	if _mat_blink_l:
		_mat_blink_l.emission_energy_multiplier = 2.8 if (blink_on and (_blinker_mode == 1 or _blinker_mode == 3)) else 0.0
	if _mat_blink_r:
		_mat_blink_r.emission_energy_multiplier = 2.8 if (blink_on and (_blinker_mode == 2 or _blinker_mode == 3)) else 0.0
	var p_node := get_tree().current_scene.get_node_or_null(str(driver_peer_id)) if driver_peer_id != 0 else null
	if p_node and p_node.has_node("Visuals"):
		p_node.get_node("Visuals").visible = false

	if not is_multiplayer_authority():
		if _net_pos != Vector3.ZERO:
			position = position.lerp(_net_pos, 18.0 * delta)
			rotation.y = lerp_angle(rotation.y, _net_rot.y, 18.0 * delta)
		return
	if not is_on_floor():
		velocity.y -= 18.0 * delta
	else:
		velocity.y = 0.0

	if driver_peer_id != 0 and driver_peer_id == multiplayer.get_unique_id():
		var input_vec := _read_drive_input()
		var throttle := -input_vec.y
		var steer := -input_vec.x

		if abs(throttle) > 0.05:
			_speed = move_toward(_speed, throttle * max_speed, accel * delta)
		else:
			_speed = move_toward(_speed, 0.0, accel * 0.8 * delta)

		if abs(_speed) > 0.4:
			var dir_sign := 1.0 if _speed >= 0.0 else -1.0
			rotation.y += steer * turn_speed * dir_sign * delta
			for fw in _front_wheels:
				fw.rotation_degrees.y = clamp(steer * 28.0, -28.0, 28.0)
		if _steering_wheel:
			_steering_wheel.rotation_degrees.z = clamp(-steer * 140.0, -140.0, 140.0)
		if _mat_taillight:
			_mat_taillight.emission_energy_multiplier = 2.6 if throttle <= 0.05 else 0.7

		var forward := transform.basis.z
		velocity.x = forward.x * _speed
		velocity.z = forward.z * _speed
	else:
		_speed = move_toward(_speed, 0.0, accel * delta)
		velocity.x = move_toward(velocity.x, 0.0, accel * delta)
		velocity.z = move_toward(velocity.z, 0.0, accel * delta)
	if _speed_label and _car_hud and _car_hud.visible:
		_speed_label.text = "%d КМ/Ч" % int(abs(_speed) * 4.5)
	move_and_slide()
	_net_pos = position
	_net_rot = rotation
	p_node = get_tree().current_scene.get_node_or_null(str(driver_peer_id)) if driver_peer_id != 0 else null
	if p_node and p_node.has_node("Visuals"):
		p_node.get_node("Visuals").visible = false

func _read_drive_input() -> Vector2:
	var steer_in := Input.get_axis("ui_left", "ui_right")
	var gas_in := _pedal_gas - _pedal_brake
	if Input.is_action_pressed("ui_up"):
		gas_in = 1.0
	elif Input.is_action_pressed("ui_down"):
		gas_in = -1.0
	var joy := get_tree().root.find_child("VirtualJoystick", true, false)
	if joy and "output" in joy and abs(joy.output.x) > 0.05:
		steer_in = joy.output.x
	return Vector2(steer_in, -gas_in)

func _on_body_entered(body: Node) -> void:
	if body.is_in_group("players") and body.name == str(multiplayer.get_unique_id()):
		body.set("nearby_car", self)

func _on_body_exited(body: Node) -> void:
	if body.is_in_group("players") and body.name == str(multiplayer.get_unique_id()):
		if body.get("nearby_car") == self:
			body.set("nearby_car", null)
@rpc("any_peer", "call_local", "reliable")
func rpc_toggle_seat(pid: int) -> void:
	var is_me := (pid == multiplayer.get_unique_id())
	var p := get_parent().get_node_or_null(str(pid))
	if driver_peer_id == 0:
		driver_peer_id = pid
		set_multiplayer_authority(pid)
		if p and p.has_node("Visuals"):
			p.get_node("Visuals").visible = false
		if is_me:
			_set_car_hud_visible(true)
	elif driver_peer_id == pid:
		driver_peer_id = 0
		set_multiplayer_authority(1)
		if p and p.has_node("Visuals"):
			p.get_node("Visuals").visible = true
		if is_me:
			_set_car_hud_visible(false)
	_door_open_timer = 1.1

func _set_car_hud_visible(show_hud: bool) -> void:
	if _car_hud == null and show_hud:
		_build_car_hud()
	if _car_hud:
		_car_hud.visible = show_hud
	if not show_hud:
		_pedal_gas = 0.0
		_pedal_brake = 0.0
	for btn_name in ["BtnAction","JumpButton", "BtnJump", "Jump"]:
		var jb := get_tree().current_scene.find_child(btn_name, true, false)
		if jb:
			jb.visible = not show_hud

func _build_car_hud() -> void:
	var canvas := get_tree().current_scene.get_node_or_null("CanvasLayer")
	if not canvas:
		return
	_car_hud = Control.new()
	_car_hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_car_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(_car_hud)

	var panel := HBoxContainer.new()
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_left = -210
	panel.offset_right = 165
	panel.offset_top = -78
	panel.offset_bottom = -20
	panel.add_theme_constant_override("separation", 10)
	_car_hud.add_child(panel)

	var btn_l := _make_hud_btn("◀", Vector2(54, 52), Color(0.15, 0.15, 0.18, 0.85))
	btn_l.pressed.connect(func(): _blinker_mode = 0 if _blinker_mode == 2 else 2)
	panel.add_child(btn_l)

	var btn_haz := _make_hud_btn("▲", Vector2(54, 52), Color(0.55, 0.12, 0.12, 0.9))
	btn_haz.pressed.connect(func(): _blinker_mode = 0 if _blinker_mode == 3 else 3)
	panel.add_child(btn_haz)

	_speed_label = Label.new()
	_speed_label.text = "0 КМ/Ч"
	_speed_label.custom_minimum_size = Vector2(115, 52)
	_speed_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_speed_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_speed_label.add_theme_font_size_override("font_size", 18)
	panel.add_child(_speed_label)

	var btn_r := _make_hud_btn("▶", Vector2(54, 52), Color(0.15, 0.15, 0.18, 0.85))
	btn_r.pressed.connect(func(): _blinker_mode = 0 if _blinker_mode == 1 else 1)
	panel.add_child(btn_r)
	var btn_exit := _make_hud_btn("ВЫЙТИ", Vector2(76, 52), Color(0.22, 0.25, 0.35, 0.9))
	btn_exit.pressed.connect(func():
		var local_p := get_tree().current_scene.get_node_or_null(str(multiplayer.get_unique_id()))
		if local_p and local_p.has_method("toggle_car_seat"):
			local_p.toggle_car_seat()
	)
	panel.add_child(btn_exit)

	var btn_brake := _make_hud_btn("ТОРМОЗ", Vector2(88, 95), Color(0.75, 0.15, 0.15, 0.85))
	btn_brake.anchor_left = 1.0
	btn_brake.anchor_right = 1.0
	btn_brake.anchor_top = 1.0
	btn_brake.anchor_bottom = 1.0
	btn_brake.offset_left = -215
	btn_brake.offset_right = -125
	btn_brake.offset_top = -120
	btn_brake.offset_bottom = -25
	btn_brake.button_down.connect(func(): _pedal_brake = 1.0)
	btn_brake.button_up.connect(func(): _pedal_brake = 0.0)
	_car_hud.add_child(btn_brake)

	var btn_gas := _make_hud_btn("ГАЗ", Vector2(95, 115), Color(0.14, 0.65, 0.24, 0.85))
	btn_gas.anchor_left = 1.0
	btn_gas.anchor_right = 1.0
	btn_gas.anchor_top = 1.0
	btn_gas.anchor_bottom = 1.0
	btn_gas.offset_left = -115
	btn_gas.offset_right = -20
	btn_gas.offset_top = -140
	btn_gas.offset_bottom = -25
	btn_gas.button_down.connect(func(): _pedal_gas = 1.0)
	btn_gas.button_up.connect(func(): _pedal_gas = 0.0)
	_car_hud.add_child(btn_gas)

func _make_hud_btn(txt: String, min_sz: Vector2, bg_col: Color) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = min_sz
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_col
	sb.set_corner_radius_all(10)
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_stylebox_override("pressed", sb)
	return b
