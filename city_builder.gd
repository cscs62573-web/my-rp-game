@tool
extends Node3D

@export var rebuild_city: bool = false:
	set(val):
		if val:
			_build()
			rebuild_city = false

var _mat_grass := StandardMaterial3D.new()
var _mat_asphalt := StandardMaterial3D.new()
var _mat_sidewalk := StandardMaterial3D.new()
var _mat_line := StandardMaterial3D.new()
var _mat_wall_panel := StandardMaterial3D.new()
var _mat_wall_brick := StandardMaterial3D.new()
var _mat_wall_wood := StandardMaterial3D.new()
var _mat_roof := StandardMaterial3D.new()
var _mat_glass := StandardMaterial3D.new()
var _mat_door := StandardMaterial3D.new()
var _mat_pillar := StandardMaterial3D.new()
var _mat_tree := StandardMaterial3D.new()
var _mat_trunk := StandardMaterial3D.new()
var _mat_azs := StandardMaterial3D.new()
var _mat_water := StandardMaterial3D.new()
var _mat_sand := StandardMaterial3D.new()

func _ready() -> void:
	if get_child_count() == 0:
		_build()

func _make_tex(seed_val: int, freq: float, c_dark: Color, c_light: Color) -> NoiseTexture2D:
	var noise := FastNoiseLite.new()
	noise.seed = seed_val
	noise.frequency = freq
	var grad := Gradient.new()
	grad.colors = PackedColorArray([c_dark, c_light])
	var tex := NoiseTexture2D.new()
	tex.width = 128
	tex.height = 128
	tex.seamless = true
	tex.noise = noise
	tex.color_ramp = grad
	return tex

func _setup_mat(mat: StandardMaterial3D, seed_val: int, freq: float, c1: Color, c2: Color, rough: float, scale: float = 0.25) -> void:
	mat.albedo_texture = _make_tex(seed_val, freq, c1, c2)
	mat.roughness = rough
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(scale, scale, scale)

func _init_materials() -> void:
	_setup_mat(_mat_grass, 11, 0.08, Color(0.16, 0.36, 0.14), Color(0.28, 0.52, 0.22), 0.95, 0.15)
	_setup_mat(_mat_asphalt, 22, 0.25, Color(0.12, 0.13, 0.15), Color(0.21, 0.22, 0.25), 0.92, 0.4)
	_setup_mat(_mat_sidewalk, 33, 0.18, Color(0.48, 0.49, 0.52), Color(0.62, 0.63, 0.66), 0.88, 0.35)
	_setup_mat(_mat_wall_panel, 44, 0.06, Color(0.68, 0.70, 0.73), Color(0.84, 0.86, 0.88), 0.85, 0.2)
	_setup_mat(_mat_wall_brick, 55, 0.14, Color(0.56, 0.28, 0.21), Color(0.75, 0.41, 0.32), 0.86, 0.3)
	_setup_mat(_mat_wall_wood, 99, 0.22, Color(0.42, 0.27, 0.14), Color(0.62, 0.42, 0.22), 0.9, 0.35)
	_setup_mat(_mat_roof, 66, 0.15, Color(0.18, 0.19, 0.21), Color(0.30, 0.31, 0.34), 0.9, 0.25)
	_setup_mat(_mat_tree, 77, 0.12, Color(0.11, 0.30, 0.10), Color(0.22, 0.48, 0.18), 0.9, 0.4)
	_setup_mat(_mat_trunk, 88, 0.2, Color(0.26, 0.16, 0.09), Color(0.42, 0.27, 0.15), 0.95, 0.5)
	_setup_mat(_mat_sand, 105, 0.16, Color(0.72, 0.64, 0.42), Color(0.86, 0.78, 0.54), 0.92, 0.25)

	_mat_line.albedo_color = Color(0.95, 0.95, 0.95)
	_mat_glass.albedo_color = Color(0.18, 0.42, 0.62)
	_mat_glass.roughness = 0.12
	_mat_glass.metallic = 0.3
	_mat_door.albedo_color = Color(0.20, 0.16, 0.14)
	_mat_pillar.albedo_color = Color(0.92, 0.92, 0.94)
	_mat_azs.albedo_color = Color(0.88, 0.52, 0.10)
	_mat_water.albedo_color = Color(0.10, 0.36, 0.68, 0.92)
	_mat_water.roughness = 0.08
	_mat_water.metallic = 0.2

func _build() -> void:
	for c in get_children():
		c.free()
	_init_materials()

	_make_box("Ground", Vector3(900, 1, 440), Vector3(270, -0.5, 0), _mat_grass, true)
	_make_box("Highway_MainX", Vector3(840, 0.1, 14), Vector3(260, 0.05, 0), _mat_asphalt, false)

	_make_box("Road_MainZ", Vector3(14, 0.1, 280), Vector3(0, 0.05, 0), _mat_asphalt, false)
	_make_box("Road_North", Vector3(280, 0.1, 12), Vector3(0, 0.05, -90), _mat_asphalt, false)
	_make_box("Road_South", Vector3(280, 0.1, 12), Vector3(0, 0.05, 90), _mat_asphalt, false)
	_make_box("Road_West", Vector3(12, 0.1, 280), Vector3(-90, 0.05, 0), _mat_asphalt, false)
	_make_box("Road_East", Vector3(12, 0.1, 280), Vector3(90, 0.05, 0), _mat_asphalt, false)

	for offset in range(-120, 661, 10):
		if abs(offset) > 10 and abs(offset - 540) > 10:
			_make_box("LineX_%d" % offset, Vector3(4.5, 0.12, 0.35), Vector3(offset, 0.06, 0), _mat_line, false)
	for offset in range(-120, 121, 10):
		if abs(offset) > 10:
			_make_box("LineZ_%d" % offset, Vector3(0.35, 0.12, 4.5), Vector3(0, 0.06, offset), _mat_line, false)
	_make_box("Sidewalk_NW", Vector3(72, 0.04, 72), Vector3(-45, 0.02, -45), _mat_sidewalk, false)
	_make_box("Sidewalk_NE", Vector3(72, 0.04, 72), Vector3(45, 0.02, -45), _mat_sidewalk, false)
	_make_box("Sidewalk_SW", Vector3(72, 0.04, 72), Vector3(-45, 0.02, 45), _mat_sidewalk, false)
	_make_box("Sidewalk_SE", Vector3(72, 0.04, 72), Vector3(45, 0.02, 45), _mat_sidewalk, false)

	_build_house("BusStation", Vector3(-35, 0.04, -25), Vector3(24, 5, 10), _mat_wall_brick, "АВТОВОКЗАЛ / СПАВН", 1, 2, false)
	_make_box("StationCanopy", Vector3(26, 0.3, 6), Vector3(-35, 4.2, -18), _mat_glass, false)
	_build_azs(Vector3(-55, 0.04, -68))

	_build_house("Panel9_A", Vector3(32, 0.04, -32), Vector3(22, 24, 14), _mat_wall_panel, "ул. Ленина, д. 1", 8, 2, false)
	_build_house("Panel9_B", Vector3(62, 0.04, -32), Vector3(22, 24, 14), _mat_wall_panel, "ул. Ленина, д. 3", 8, 2, false)
	_build_house("Panel5_A", Vector3(45, 0.04, -62), Vector3(28, 14, 14), _mat_wall_brick, "ул. Мира, д. 5", 5, 3, false)

	_build_house("CityHall", Vector3(-45, 0.04, 35), Vector3(28, 12, 18), _mat_wall_panel, "ПРАВИТЕЛЬСТВО / МЭРИЯ", 3, 1, true)
	for px in range(-54, -35, 6):
		_make_box("HallPillar_%d" % px, Vector3(0.9, 6.5, 0.9), Vector3(px, 3.3, 25.0), _mat_pillar, true)
	_build_house("CentralBank", Vector3(-45, 0.04, 65), Vector3(22, 10, 14), _mat_wall_brick, "ЦЕНТРАЛЬНЫЙ БАНК", 3, 1, true)

	_build_house("CarDealer", Vector3(35, 0.04, 30), Vector3(24, 6, 16), _mat_glass, "АВТОСАЛОН", 1, 1, true)
	for tx in range(25, 75, 15):
		for tz in range(50, 76, 12):
			_build_tree(Vector3(tx, 0.04, tz))
		# 4. РЕКА И МОСТ (X = 165..205)
	_make_box("River_BeachW", Vector3(8, 0.04, 440), Vector3(163, 0.02, 0), _mat_sand, false)
	_make_box("River_BeachE", Vector3(8, 0.04, 440), Vector3(207, 0.02, 0), _mat_sand, false)
	_make_box("River_Water", Vector3(40, 0.08, 440), Vector3(185, 0.04, 0), _mat_water, false)
	_make_box("Bridge_Deck", Vector3(40, 0.5, 16), Vector3(185, 0.30, 0), _mat_asphalt, true)
	_make_ramp("Bridge_RampW", Vector3(18, 0.4, 16), Vector3(156.5, 0.08, 0), 1.6)
	_make_ramp("Bridge_RampE", Vector3(18, 0.4, 16), Vector3(213.5, 0.08, 0), -1.6)
	_make_box("Bridge_RailN", Vector3(68, 1.1, 0.4), Vector3(185, 0.95, -7.8), _mat_pillar, true)
	_make_box("Bridge_RailS", Vector3(68, 1.1, 0.4), Vector3(185, 0.95, 7.8), _mat_pillar, true)

 # 5. ДЕРЕВНЯ «БАТЫРЕВО» (X = 245..355)
	_build_village_house("Village_1", Vector3(260, 0.0, -24), "Д. Батырево, д. 1")
	_build_village_house("Village_2", Vector3(295, 0.0, -24), "Д. Батырево, д. 2")
	_build_village_house("Village_3", Vector3(330, 0.0, -24), "Д. Батырево, д. 3")
	_build_village_house("Village_4", Vector3(265, 0.0, 24), "Д. Батырево, д. 4")
	_build_village_house("Village_5", Vector3(305, 0.0, 24), "Д. Батырево, д. 5")
	_build_house("Village_Shop", Vector3(340, 0.0, 22), Vector3(14, 4.5, 10), _mat_wall_brick, "СЕЛЬМАГ 24/7", 1, 1, true)
	for vx in range(250, 355, 25):
		_build_tree(Vector3(vx, 0.0, -42))
		_build_tree(Vector3(vx, 0.0, 42))

 # 6. ВТОРОЙ ГОРОД «АРЗАМАС» (X = 430..650, центр X = 540)
	_make_box("City2_RoadZ", Vector3(14, 0.1, 260), Vector3(540, 0.05, 0), _mat_asphalt, false)
	_make_box("City2_SidewalkNW", Vector3(76, 0.04, 76), Vector3(492, 0.02, -48), _mat_sidewalk, false)
	_make_box("City2_SidewalkNE", Vector3(76, 0.04, 76), Vector3(588, 0.02, -48), _mat_sidewalk, false)
	_make_box("City2_SidewalkSW", Vector3(76, 0.04, 76), Vector3(492, 0.02, 48), _mat_sidewalk, false)
	_make_box("City2_SidewalkSE", Vector3(76, 0.04, 76), Vector3(588, 0.02, 48), _mat_sidewalk, false)

	_build_house("City2_Hospital", Vector3(492, 0.04, -34), Vector3(28, 12, 18), _mat_pillar, "ЦЕНТРАЛЬНАЯ БОЛЬНИЦА", 3, 1, false)
	_build_house("City2_Police", Vector3(492, 0.04, 34), Vector3(26, 10, 16), _mat_wall_panel, "ОТДЕЛ ПОЛИЦИИ / ГИБДД", 3, 1, true)
	_build_house("City2_Panel1", Vector3(582, 0.04, -34), Vector3(24, 24, 14), _mat_wall_panel, "пр. Победы, д. 10", 8, 2, false)
	_build_house("City2_Panel2", Vector3(614, 0.04, -34), Vector3(24, 24, 14), _mat_wall_brick, "пр. Победы, д. 12", 8, 2, false)
	_build_house("City2_STO", Vector3(588, 0.04, 32), Vector3(24, 6, 16), _mat_azs, "АВТОСЕРВИС / СТО", 1, 1, true)
	_build_azs(Vector3(445, 0.04, -26))
func _make_box(node_name: String, sz: Vector3, pos: Vector3, mat: Material, with_col: bool) -> void:
	var m := MeshInstance3D.new()
	m.name = node_name
	var box := BoxMesh.new()
	box.size = sz
	box.material = mat
	m.mesh = box
	m.position = pos
	add_child(m)
	if Engine.is_editor_hint() and get_tree():
		m.owner = get_tree().edited_scene_root
	if with_col:
		var sb := StaticBody3D.new()
		sb.name = "Col"
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = sz
		cs.shape = shape
		sb.add_child(cs)
		m.add_child(sb)
		if Engine.is_editor_hint() and get_tree():
			sb.owner = get_tree().edited_scene_root
			cs.owner = get_tree().edited_scene_root

func _build_house(h_name: String, pos: Vector3, sz: Vector3, wall_mat: Material, title: String, floors: int, entrances: int, face_north: bool) -> void:
	_make_box(h_name, sz, pos + Vector3(0, sz.y * 0.5, 0), wall_mat, true)
	_make_box(h_name + "_Roof", Vector3(sz.x + 0.8, 0.5, sz.z + 0.8), pos + Vector3(0, sz.y + 0.25, 0), _mat_roof, false)

	var dir := -1.0 if face_north else 1.0
	var front_z := pos.z + dir * (sz.z * 0.5 + 0.08)
	var back_z := pos.z - dir * (sz.z * 0.5 + 0.08)

	var step_e := sz.x / float(entrances + 1)
	for e in range(1, entrances + 1):
		var ex := pos.x - sz.x * 0.5 + step_e * e
		_make_box("%s_Door_%d" % [h_name, e], Vector3(1.6, 2.4, 0.16), Vector3(ex, pos.y + 1.2, front_z), _mat_door, false)
		_make_box("%s_Visor_%d" % [h_name, e], Vector3(2.4, 0.22, 1.3), Vector3(ex, pos.y + 2.6, front_z + dir * 0.55), _mat_roof, false)

	var cols := int(sz.x / 3.2)
	var floor_h := sz.y / float(floors)
	for f in range(floors):
		var wy := pos.y + floor_h * (f + 0.55)
		for c in range(cols):
			var wx := pos.x - sz.x * 0.5 + 2.0 + c * 3.1
			if abs(wx - pos.x) < sz.x * 0.45:
				if f > 0:
					_make_box("%s_WinF_%d_%d" % [h_name, f, c], Vector3(1.5, 1.4, 0.14), Vector3(wx, wy, front_z), _mat_glass, false)
				_make_box("%s_WinB_%d_%d" % [h_name, f, c], Vector3(1.5, 1.4, 0.14), Vector3(wx, wy, back_z), _mat_glass, false)

	var lbl := Label3D.new()
	lbl.name = h_name + "_Sign"
	lbl.text = title
	lbl.font_size = 48
	lbl.pixel_size = 0.02
	lbl.position = pos + Vector3(0, 3.6, dir * (sz.z * 0.5 + 0.22))
	if face_north:
		lbl.rotation_degrees.y = 180.0
	add_child(lbl)
	if Engine.is_editor_hint() and get_tree():
		lbl.owner = get_tree().edited_scene_root

func _build_village_house(v_name: String, pos: Vector3, title: String) -> void:
	_make_box(v_name + "_Body", Vector3(11, 3.6, 9), pos + Vector3(0, 1.8, 0), _mat_wall_wood, true)
	_make_box(v_name + "_Roof1", Vector3(12.2, 1.2, 10.2), pos + Vector3(0, 4.2, 0), _mat_wall_brick, false)
	_make_box(v_name + "_Roof2", Vector3(11.4, 1.0, 6.2), pos + Vector3(0, 5.2, 0), _mat_wall_brick, false)
	_make_box(v_name + "_FenceF", Vector3(16, 1.2, 0.25), pos + Vector3(0, 0.6, 7.5 if pos.z < 0 else -7.5), _mat_wall_wood, true)
	var lbl := Label3D.new()
	lbl.name = v_name + "_Sign"
	lbl.text = title
	lbl.font_size = 40
	lbl.pixel_size = 0.02
	lbl.position = pos + Vector3(0, 3.0, 4.7 if pos.z < 0 else -4.7)
	if pos.z > 0:
		lbl.rotation_degrees.y = 180.0
	add_child(lbl)
	if Engine.is_editor_hint() and get_tree():
		lbl.owner = get_tree().edited_scene_root

func _build_azs(pos: Vector3) -> void:
	_make_box("AZS_Shop", Vector3(12, 4, 6), pos + Vector3(0, 2, -4), _mat_wall_panel, true)
	_make_box("AZS_Canopy", Vector3(16, 0.4, 9), pos + Vector3(0, 4.6, 3), _mat_azs, false)
	for px in [-6.0, 6.0]:
		_make_box("AZS_Pillar_%s" % str(px), Vector3(0.5, 4.6, 0.5), pos + Vector3(px, 2.3, 3), _mat_pillar, true)
	for cx in [-3.0, 3.0]:
		_make_box("AZS_Pump_%s" % str(cx), Vector3(0.9, 1.8, 0.6), pos + Vector3(cx, 0.9, 3), _mat_azs, true)

func _build_tree(pos: Vector3) -> void:
	_make_box("Trunk_%s" % str(pos), Vector3(0.6, 3.0, 0.6), pos + Vector3(0, 1.5, 0), _mat_trunk, true)
	_make_box("Crown_%s" % str(pos), Vector3(3.2, 3.2, 3.2), pos + Vector3(0, 3.8, 0), _mat_tree, false)
func _make_ramp(r_name: String, sz: Vector3, pos: Vector3, tilt_deg: float) -> void:
	_make_box(r_name, sz, pos, _mat_asphalt, true)
	var m := get_node_or_null(r_name)
	if m:
		m.rotation_degrees.z = tilt_deg
