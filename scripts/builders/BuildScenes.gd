extends SceneTree
## BuildScenes (builder)
##
## Calistirma: godot --headless --script res://scripts/builders/BuildScenes.gd
## GrandStudyRoom.tscn ve SultanCorridor.tscn dosyalarini diske yazar.
## (Dagitilan .tscn dosyalari bu builder ile ayni koordinatlarda uretilmistir;
##  builder tekrar calistirilirsa esdeger sahneler yeniden yazilir.)
## Autoload'lara bagimli degildir.

const STUDY_PATH := "res://scenes/GrandStudyRoom.tscn"
const CORRIDOR_PATH := "res://scenes/SultanCorridor.tscn"
const SULTANS_PATH := "res://data/sultans.json"

var _sultans: Array = []


func _init() -> void:
	_load_sultans()
	_build_study_room()
	_build_corridor()
	print("[BuildScenes] Tamamlandi.")
	quit()


func _load_sultans() -> void:
	if FileAccess.file_exists(SULTANS_PATH):
		var f := FileAccess.open(SULTANS_PATH, FileAccess.READ)
		if f != null:
			var parsed: Variant = JSON.parse_string(f.get_as_text())
			f.close()
			if parsed is Dictionary:
				_sultans = (parsed as Dictionary).get("sultans", []) as Array


# ---------------------------------------------------------------------------
# Yardimcilar
# ---------------------------------------------------------------------------

func _mat(color: Color, rough: float, metallic: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metallic
	return m


func _solid(parent: Node, name: String, size: Vector3, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var body := StaticBody3D.new()
	body.name = name
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = pos
	body.rotation = rot
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	box.material = mat
	mi.mesh = box
	mi.set_meta("pbr_slot", _slot_of(mat))
	body.add_child(mi)
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	body.add_child(cs)
	parent.add_child(body)
	return mi


func _slot_of(material: Material) -> String:
	if not material is StandardMaterial3D:
		return ""
	var albedo: Color = (material as StandardMaterial3D).albedo_color
	if albedo == Color("#6B4A2F"):
		return "wall_wooden_planks"
	if albedo == Color("#3E2A1A"):
		return "walnut_panel_dark"
	if albedo == Color("#5A3D22"):
		return "walnut_tabletop"
	if albedo == Color("#7A5A38"):
		return "wood_floor_parquet"
	if albedo == Color("#C9B99A"):
		return "plaster_vault_warm"
	if albedo == Color("#4A4440"):
		return "slate_stone_fireplace"
	if albedo == Color("#8B5A2B"):
		return "leather_cognac"
	if albedo == Color("#4A2E1B"):
		return "leather_espresso"
	if albedo == Color("#7A2E2E"):
		return "rug_persian"
	if albedo == Color("#8B2323"):
		return "corridor_carpet_runner"
	if albedo == Color("#5B4F43"):
		return "curtain_taupe"
	if albedo == Color("#9A3B3B"):
		return "pillow_damask"
	if albedo == Color("#8A6D3B"):
		return "brass_antique"
	if albedo == Color("#2A2A2E"):
		return "iron_blackened"
	if albedo == Color("#B8963E"):
		return "gilt_frame"
	if albedo == Color("#B8A078"):
		return "sandstone_kurulus"
	if albedo == Color("#2E6B7A"):
		return "iznik_tile"
	if albedo == Color("#E8E0D0"):
		return "marble_cream_baroque"
	if albedo == Color("#3A3630"):
		return "marble_dark_bronze"
	if albedo == Color("#203B34"):
		return "emerald_plaster_late"
	if albedo == Color("#D8D2C4"):
		return "pedestal_marble"
	if albedo == Color("#4A4038"):
		return "pedestal_bronze"
	if albedo == Color("#D8C9A8"):
		return "parchment"
	if albedo == Color("#FFB562"):
		return "lamp_shade"
	if albedo == Color("#FFC978"):
		return "candle_bulb"
	return ""

func _mesh(parent: Node, name: String, size: Vector3, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = name
	var box := BoxMesh.new()
	box.size = size
	box.material = mat
	mi.mesh = box
	var material_slot: String = _slot_of(mat)
	if not material_slot.is_empty():
		mi.set_meta("pbr_slot", material_slot)
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi


func _omni(parent: Node, name: String, pos: Vector3, color: Color, energy: float, rng: float, shadow: bool, attenuation: float = 1.8) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.name = name
	l.position = pos
	l.light_color = color
	l.light_energy = energy
	l.omni_range = rng
	l.omni_attenuation = attenuation
	l.shadow_enabled = shadow
	parent.add_child(l)
	return l


func _environment() -> Environment:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#0A0E18")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#181C28")
	env.ambient_light_energy = 0.32
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.12
	env.tonemap_white = 5.5
	env.ssao_enabled = true
	env.ssao_radius = 0.85
	env.ssao_intensity = 1.85
	env.ssao_power = 1.5
	env.ssil_enabled = true
	env.sdfgi_enabled = true
	env.glow_enabled = true
	env.glow_intensity = 0.30
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.35
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.07
	env.adjustment_saturation = 1.08
	env.adjustment_brightness = 1.0
	return env


func _slot(parent: Node, name: String, pos: Vector3, rot_y: float, slot: String, size: Vector3, height: float, anchor: String, label: String, itype: String) -> Marker3D:
	var marker := Marker3D.new()
	marker.name = name
	marker.position = pos
	marker.rotation.y = rot_y
	marker.set_meta("slot", slot)
	marker.set_meta("target_size", size)
	marker.set_meta("target_height", height)
	parent.add_child(marker)
	var ped_h := 0.5
	var ped_material: StandardMaterial3D = ModelLoader.placeholder_material(slot)
	_mesh(marker, "Pedestal", Vector3(size.x, ped_h, size.z), Vector3(0, ped_h * 0.5, 0), ped_material)
	var ped_body := StaticBody3D.new()
	ped_body.name = "PedestalBody"
	ped_body.collision_layer = 1
	ped_body.collision_mask = 0
	ped_body.position = Vector3(0, ped_h * 0.5, 0)
	var ped_cs := CollisionShape3D.new()
	var ped_shape := BoxShape3D.new()
	ped_shape.size = Vector3(size.x, ped_h, size.z)
	ped_cs.shape = ped_shape
	ped_body.add_child(ped_cs)
	marker.add_child(ped_body)
	if ModelLoader.SHOW_PLACEHOLDER_LABELS:
		var lbl: Label3D = ModelLoader.create_placeholder_label(slot)
		if lbl != null:
			lbl.position = Vector3(0.0, 1.0, 0.0)
			lbl.modulate = Color("#E8DCC8")
			lbl.outline_size = 4
			lbl.outline_modulate = Color("#000000")
			marker.add_child(lbl)
	if anchor != "":
		var area := Area3D.new()
		area.name = "Interactable"
		area.collision_layer = 2
		area.collision_mask = 0
		area.monitoring = false
		area.monitorable = true
		area.position = Vector3(0, 0.6, 0)
		area.set_script(load("res://scripts/interactables/Interactable.gd"))
		area.set("anchor_id", anchor)
		area.set("label", label)
		area.set("interact_type", itype)
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(maxf(size.x, 0.8), 1.4, maxf(size.z, 0.8))
		cs.shape = shape
		area.add_child(cs)
		marker.add_child(area)
	return marker


func _set_scene_owner(node: Node, root: Node) -> void:
	for child: Node in node.get_children():
		child.owner = root
		_set_scene_owner(child, root)


func _save(root: Node, path: String) -> void:
	_set_scene_owner(root, root)
	var packed := PackedScene.new()
	var err: Error = packed.pack(root)
	if err != OK:
		print("[BuildScenes] Pack hatasi: ", path)
		return
	err = ResourceSaver.save(packed, path)
	if err != OK:
		print("[BuildScenes] Kayit hatasi: ", path)
	else:
		print("[BuildScenes] Yazildi: ", path)


# ---------------------------------------------------------------------------
# GrandStudyRoom
# ---------------------------------------------------------------------------

func _build_study_room() -> void:
	var root := Node3D.new()
	root.name = "GrandStudyRoom"
	root.set_script(load("res://scripts/rooms/StudyRoomSetup.gd"))
	var we := WorldEnvironment.new()
	we.environment = _environment()
	root.add_child(we)
	var probe := ReflectionProbe.new()
	probe.interior = true
	probe.update_mode = ReflectionProbe.UPDATE_ONCE
	probe.box_projection = true
	probe.size = Vector3(10, 5, 13)
	probe.position = Vector3(0, 2.0, 0)
	root.add_child(probe)
	var arch := StaticBody3D.new()
	arch.name = "Architecture"
	arch.collision_layer = 1
	arch.collision_mask = 0
	root.add_child(arch)
	var wood := _mat(Color("#6B4A2F"), 0.65)
	var walnut := _mat(Color("#3E2A1A"), 0.47)
	var floor_m := _mat(Color("#7A5A38"), 0.41)
	var plaster := _mat(Color("#C9B99A"), 0.91)
	var slate := _mat(Color("#4A4440"), 0.87)
	# Zemin (ust yuzey Y=0).
	_solid(arch, "Floor", Vector3(12.0, 0.5, 15.0), Vector3(0, -0.25, 0), floor_m)
	# Kuzey duvar (pencere aciklikli).
	_solid(arch, "NorthCenter", Vector3(2.6, 3.4, 0.35), Vector3(0, 1.7, -6.675), wood)
	_solid(arch, "NorthLeftPier", Vector3(1.5, 3.4, 0.35), Vector3(-4.25, 1.7, -6.675), wood)
	_solid(arch, "NorthRightPier", Vector3(1.5, 3.4, 0.35), Vector3(4.25, 1.7, -6.675), wood)
	_solid(arch, "NorthMidLeft", Vector3(0.9, 3.4, 0.35), Vector3(-1.75, 1.7, -6.675), wood)
	_solid(arch, "NorthMidRight", Vector3(0.9, 3.4, 0.35), Vector3(1.75, 1.7, -6.675), wood)
	_solid(arch, "NorthAboveLeft", Vector3(1.3, 1.2, 0.35), Vector3(-2.85, 2.8, -6.675), wood)
	_solid(arch, "NorthAboveRight", Vector3(1.3, 1.2, 0.35), Vector3(2.85, 2.8, -6.675), wood)
	# Guney duvar (kapi aciklikli).
	_solid(arch, "SouthLeft", Vector3(3.9, 3.4, 0.35), Vector3(-3.05, 1.7, 6.675), wood)
	_solid(arch, "SouthRight", Vector3(3.9, 3.4, 0.35), Vector3(3.05, 1.7, 6.675), wood)
	_solid(arch, "SouthAboveDoor", Vector3(2.2, 0.2, 0.35), Vector3(0, 3.3, 6.675), wood)
	# Yan duvarlar.
	_solid(arch, "WestWall", Vector3(0.35, 3.4, 13.7), Vector3(-5.175, 1.7, 0), wood)
	_solid(arch, "EastWall", Vector3(0.35, 3.4, 13.7), Vector3(5.175, 1.7, 0), wood)
	# Tavan (tonozlu): iki egimli panel + kirisler.
	var slope := deg_to_rad(25.64)
	_solid(arch, "CeilingLeft", Vector3(6.15, 0.15, 13.7), Vector3(-2.5, 4.6, 0), plaster, Vector3(0, 0, slope))
	_solid(arch, "CeilingRight", Vector3(6.15, 0.15, 13.7), Vector3(2.5, 4.6, 0), plaster, Vector3(0, 0, -slope))
	for z in [-6.0, -4.0, -2.0, 0.0, 2.0, 4.0, 6.0]:
		_solid(arch, "Beam_%d" % int(z), Vector3(10.0, 0.25, 0.3), Vector3(0, 3.275, z), walnut)
	# Lambri + supurgelik.
	_solid(arch, "WainscotNorth", Vector3(10.0, 1.1, 0.06), Vector3(0, 0.55, -6.47), walnut)
	_solid(arch, "WainscotSouthL", Vector3(3.9, 1.1, 0.06), Vector3(-3.05, 0.55, 6.47), walnut)
	_solid(arch, "WainscotSouthR", Vector3(3.9, 1.1, 0.06), Vector3(3.05, 0.55, 6.47), walnut)
	_solid(arch, "WainscotWest", Vector3(0.06, 1.1, 13.0), Vector3(-4.97, 0.55, 0), walnut)
	_solid(arch, "WainscotEast", Vector3(0.06, 1.1, 13.0), Vector3(4.97, 0.55, 0), walnut)
	# Somine govdesi.
	_solid(arch, "FireLeft", Vector3(0.6, 3.65, 0.95), Vector3(-1.0, 1.825, -6.05), slate)
	_solid(arch, "FireRight", Vector3(0.6, 3.65, 0.95), Vector3(1.0, 1.825, -6.05), slate)
	_solid(arch, "FireLintel", Vector3(2.6, 2.55, 0.95), Vector3(0, 2.375, -6.05), slate)
	_solid(arch, "FireBack", Vector3(1.4, 1.1, 0.1), Vector3(0, 0.55, -6.35), slate)
	_solid(arch, "Hearth", Vector3(2.0, 0.12, 0.6), Vector3(0, 0.06, -5.55), slate)
	_solid(arch, "Mantle", Vector3(2.8, 0.1, 0.35), Vector3(0, 1.35, -5.9), walnut)
	# Kapi kanatlari.
	_solid(arch, "DoorL", Vector3(1.08, 3.2, 0.12), Vector3(-0.55, 1.6, 6.42), walnut)
	_solid(arch, "DoorR", Vector3(1.08, 3.2, 0.12), Vector3(0.55, 1.6, 6.42), walnut)
	# Somine ustu tablo (cerceve somine yuzeyinde).
	_mesh(arch, "PaintingFrame", Vector3(1.18, 0.94, 0.08), Vector3(0, 2.48, -5.52), _mat(Color("#B8963E"), 0.30, 0.90))
	var canvas := MeshInstance3D.new()
	canvas.name = "PaintingCanvas"
	var cq := QuadMesh.new()
	cq.size = Vector2(1.02, 0.78)
	var canvas_material: StandardMaterial3D = _mat(Color(0.18, 0.14, 0.11), 0.88, 0.0)
	canvas_material.emission_enabled = false
	cq.material = canvas_material
	canvas.mesh = cq
	canvas.position = Vector3(0, 2.48, -5.47)
	arch.add_child(canvas)
	# Hali.
	var decor := Node3D.new()
	decor.name = "Decor"
	root.add_child(decor)
	var rug := MeshInstance3D.new()
	rug.name = "Rug"
	var rug_mesh := PlaneMesh.new()
	rug_mesh.size = Vector2(8.6, 11.8)
	rug_mesh.material = _mat(Color("#7A2E2E"), 0.92)
	rug.mesh = rug_mesh
	rug.position = Vector3(0, 0.01, 0)
	decor.add_child(rug)
	# Pencereler + perdeler + arka plan + ay isigi.
	for side in [-1.0, 1.0]:
		_build_window(decor, root, side)
	# Somine atesi + etkilesim.
	var fire := Node3D.new()
	fire.name = "FireplaceFire"
	fire.position = Vector3(0, 0.15, -6.05)
	fire.set_script(load("res://scripts/vfx/FireplaceFire.gd"))
	root.add_child(fire)
	var fire_area := Area3D.new()
	fire_area.name = "FireplaceInteractable"
	fire_area.collision_layer = 2
	fire_area.collision_mask = 0
	fire_area.monitoring = false
	fire_area.monitorable = true
	fire_area.position = Vector3(0, 1.0, -6.05)
	fire_area.set_script(load("res://scripts/interactables/Interactable.gd"))
	fire_area.set("anchor_id", "fireplace")
	fire_area.set("label", "Şömineyi Aç/Kapat")
	fire_area.set("interact_type", "fireplace")
	var fcs := CollisionShape3D.new()
	var fshape := BoxShape3D.new()
	fshape.size = Vector3(2.6, 2.0, 1.0)
	fcs.shape = fshape
	fire_area.add_child(fcs)
	root.add_child(fire_area)
	# Avizeler + aplikler + masa lambasi.
	_build_chandelier(root, "ChandFront", Vector3(0, 3.85, -0.55), 3.0, 10.0, true)
	_build_chandelier(root, "ChandBack", Vector3(0, 3.85, -4.30), 2.6, 9.0, false)
	for sx in [-4.45, 4.45]:
		for z in [-3.15, -0.55, 2.05]:
			_omni(root, "Sconce", Vector3(sx, 1.95, z), Color("#FFA84E"), 1.6, 10.0, false, 1.3)
	_omni(root, "ConsoleLamp", Vector3(3.95, 1.35, -5.85), Color("#FFB562"), 2.4, 5.5, true)
	# Mobilya slotlari.
	var slots := Node3D.new()
	slots.name = "FurnitureSlots"
	root.add_child(slots)
	_slot(slots, "executive_desk", Vector3(-2.05, 0, 0.45), 0.0, "desk", Vector3(2.35, 0.78, 1.12), 0.0, "executive_desk", "Çalışma Merkezi", "desk")
	_slot(slots, "desk_chair", Vector3(-2.05, 0, -0.58), deg_to_rad(162.0), "office_chair", Vector3(0.76, 1.16, 0.74), 0.0, "", "", "")
	_slot(slots, "left_back_credenza", Vector3(-3.05, 0, -3.45), 0.0, "credenza", Vector3(1.65, 0.76, 0.65), 0.0, "", "", "")
	_slot(slots, "hearth_coffee_table", Vector3(0, 0, -4.35), 0.0, "coffee_table", Vector3(1.55, 0.45, 0.85), 0.0, "", "", "")
	_slot(slots, "armchair_left", Vector3(-1.75, 0, -4.75), deg_to_rad(38.0), "armchair", Vector3(0.95, 0.88, 0.92), 0.0, "", "", "")
	_slot(slots, "armchair_right", Vector3(1.65, 0, -3.85), deg_to_rad(-125.0), "armchair", Vector3(1.05, 0.88, 0.96), 0.0, "", "", "")
	_slot(slots, "chesterfield_sofa", Vector3(-3.45, 0, 1.20), deg_to_rad(90.0), "sofa", Vector3(2.40, 0.80, 0.98), 0.0, "", "", "")
	_slot(slots, "leather_ottoman", Vector3(2.45, 0, 3.05), 0.0, "ottoman", Vector3(0.95, 0.43, 0.95), 0.0, "", "", "")
	_slot(slots, "round_coffee_table", Vector3(1.35, 0, 1.55), 0.0, "round_table", Vector3(1.16, 0.46, 1.16), 0.0, "", "", "")
	_slot(slots, "round_end_table", Vector3(2.95, 0, -1.35), 0.0, "end_table", Vector3(0.70, 0.64, 0.70), 0.0, "", "", "")
	_slot(slots, "vintage_globe", Vector3(3.85, 0, -0.55), 0.0, "globe", Vector3.ZERO, 0.86, "vintage_globe", "Sultan İndeksi", "globe")
	for z in [-4.45, -1.85, 0.75, 3.35]:
		var slot_name := "bookshelf_w_%d" % int(z)
		var anchor := ""
		var itype := ""
		var label := ""
		if z == 0.75:
			slot_name = "display_niche_L2"
			anchor = "study_niche_L2"
			itype = "loci"
			label = "Loci Noktası"
		_slot(slots, slot_name, Vector3(-4.55, 0, z), deg_to_rad(90.0), "bookshelf", Vector3(0.6, 2.2, 2.0), 0.0, anchor, label, itype)
		_slot(slots, "bookshelf_e_%d" % int(z), Vector3(4.55, 0, z), deg_to_rad(-90.0), "bookshelf", Vector3(0.6, 2.2, 2.0), 0.0, "", "", "")
	_slot(slots, "bookshelf_s_l", Vector3(-3.05, 0, 6.05), 0.0, "bookshelf", Vector3(2.0, 2.2, 0.6), 0.0, "", "", "")
	_slot(slots, "bookshelf_s_r", Vector3(3.05, 0, 6.05), 0.0, "bookshelf", Vector3(2.0, 2.2, 0.6), 0.0, "", "", "")
	_slot(slots, "right_console", Vector3(3.95, 0, -5.85), 0.0, "console", Vector3(0.88, 0.84, 0.44), 0.0, "", "", "")
	# Spawn + kapi.
	var spawn := Marker3D.new()
	spawn.name = "SpawnPoint"
	spawn.position = Vector3(0.35, 0.0, 4.15)
	root.add_child(spawn)
	var door := Area3D.new()
	door.name = "SouthDoorArea"
	door.collision_layer = 2
	door.collision_mask = 4
	door.position = Vector3(0, 1.6, 6.42)
	door.set_script(load("res://scripts/interactables/Interactable.gd"))
	door.set("anchor_id", "south_door")
	door.set("label", "Sultan Koridoru")
	door.set("interact_type", "door")
	var dcs := CollisionShape3D.new()
	var dshape := BoxShape3D.new()
	dshape.size = Vector3(2.2, 3.2, 1.0)
	dcs.shape = dshape
	door.add_child(dcs)
	root.add_child(door)
	_save(root, STUDY_PATH)
	root.free()


func _build_window(decor: Node, root: Node, side: float) -> void:
	var x := 2.85 * side
	var frame := _mat(Color("#3E2A1A"), 0.47)
	var win := Node3D.new()
	win.name = "Window_%d" % int(side)
	win.position = Vector3(x, 0, -6.45)
	decor.add_child(win)
	_mesh(win, "JambL", Vector3(0.12, 3.0, 0.25), Vector3(-0.59, 2.2, 0), frame)
	_mesh(win, "JambR", Vector3(0.12, 3.0, 0.25), Vector3(0.59, 2.2, 0), frame)
	_mesh(win, "Sill", Vector3(1.3, 0.12, 0.3), Vector3(0, 0.76, 0), frame)
	_mesh(win, "Head", Vector3(1.3, 0.12, 0.25), Vector3(0, 3.64, 0), frame)
	_mesh(win, "MullionV", Vector3(0.06, 2.88, 0.08), Vector3(0, 2.2, 0), frame)
	_mesh(win, "MullionH", Vector3(1.18, 0.06, 0.08), Vector3(0, 2.2, 0), frame)
	var glass := MeshInstance3D.new()
	glass.name = "Glass"
	var gq := QuadMesh.new()
	gq.size = Vector2(1.18, 2.88)
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.08, 0.12, 0.18, 0.28)
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.roughness = 0.05
	gm.metallic = 0.10
	gq.material = gm
	glass.mesh = gq
	glass.position = Vector3(0, 2.2, -0.05)
	win.add_child(glass)
	var backdrop := MeshInstance3D.new()
	backdrop.name = "Backdrop"
	var bq := QuadMesh.new()
	bq.size = Vector2(3.0, 3.4)
	var bm := StandardMaterial3D.new()
	bm.albedo_color = Color("#16294A")
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bq.material = bm
	backdrop.mesh = bq
	backdrop.position = Vector3(0, 2.0, -1.1)
	win.add_child(backdrop)
	var trees := MeshInstance3D.new()
	trees.name = "TreeBand"
	var tq := QuadMesh.new()
	tq.size = Vector2(3.0, 1.0)
	var tm := StandardMaterial3D.new()
	tm.albedo_color = Color("#0A1018")
	tm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tq.material = tm
	trees.mesh = tq
	trees.position = Vector3(0, 0.9, -1.05)
	win.add_child(trees)
	var curtain := _mat(Color("#5B4F43"), 0.90)
	_mesh(decor, "Curtain_%d" % int(side), Vector3(0.25, 3.2, 0.15), Vector3(3.72 * side, 1.9, -6.35), curtain)
	var spot := SpotLight3D.new()
	spot.name = "Moonlight_%d" % int(side)
	spot.position = Vector3(x, 1.8, -6.3)
	spot.light_color = Color("#4B74B8")
	spot.light_energy = 0.90
	spot.spot_range = 12.0
	spot.spot_angle = 40.0
	spot.spot_attenuation = 1.2
	spot.shadow_enabled = true
	spot.add_to_group("daynight_window")
	root.add_child(spot)
	spot.look_at(Vector3(x * 0.5, 0.0, -2.0), Vector3.UP)


func _build_chandelier(root: Node, name: String, pos: Vector3, energy: float, rng: float, shadow: bool) -> void:
	var ch := Node3D.new()
	ch.name = name
	ch.position = pos
	root.add_child(ch)
	var brass := _mat(Color("#8A6D3B"), 0.35, 0.92)
	var chain := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.02
	cyl.bottom_radius = 0.02
	cyl.height = 1.6
	cyl.material = brass
	chain.mesh = cyl
	chain.position = Vector3(0, 0.9, 0)
	ch.add_child(chain)
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.45
	torus.outer_radius = 0.55
	torus.material = brass
	ring.mesh = torus
	ch.add_child(ring)
	for i in range(6):
		var a := TAU * float(i) / 6.0
		var bulb := MeshInstance3D.new()
		var sph := SphereMesh.new()
		sph.radius = 0.05
		sph.height = 0.1
		var bm := StandardMaterial3D.new()
		bm.albedo_color = Color("#FFC978")
		bm.emission_enabled = true
		bm.emission = Color("#FFC978")
		bm.emission_energy_multiplier = 2.0
		sph.material = bm
		bulb.mesh = sph
		bulb.position = Vector3(cos(a) * 0.5, 0.08, sin(a) * 0.5)
		ch.add_child(bulb)
	_omni(ch, "Light", Vector3.ZERO, Color("#FFA84E"), energy, rng, shadow)


# ---------------------------------------------------------------------------
# SultanCorridor
# ---------------------------------------------------------------------------

func _build_corridor() -> void:
	var root := Node3D.new()
	root.name = "SultanCorridor"
	root.set_script(load("res://scripts/rooms/CorridorSetup.gd"))
	var we := WorldEnvironment.new()
	var corridor_environment: Environment = _environment()
	corridor_environment.ambient_light_color = Color(0.55, 0.48, 0.40)
	corridor_environment.ambient_light_energy = 0.48
	we.environment = corridor_environment
	root.add_child(we)
	for pz in [-60.0, -150.0]:
		var probe := ReflectionProbe.new()
		probe.interior = true
		probe.update_mode = ReflectionProbe.UPDATE_ONCE
		probe.box_projection = true
		probe.size = Vector3(6, 5, 80)
		probe.position = Vector3(0, 2.5, pz)
		root.add_child(probe)
	var arch := StaticBody3D.new()
	arch.name = "SafetyFloor"
	arch.collision_layer = 1
	arch.collision_mask = 0
	root.add_child(arch)
	var floor_m := _mat(Color("#7A5A38"), 0.41)
	var wood := _mat(Color("#6B4A2F"), 0.65)
	var walnut := _mat(Color("#3E2A1A"), 0.47)
	var plaster := _mat(Color("#C9B99A"), 0.91)
	_solid(arch, "Floor", Vector3(18.4, 0.5, 250.0), Vector3(0, -0.25, -120.0), floor_m)
	# Koridor yan duvarlari (odacik aciklikli).
	_build_corridor_wall(arch, -1.0, wood)
	_build_corridor_wall(arch, 1.0, wood)
	# Hol duvarlari.
	_solid(arch, "HallSouthL", Vector3(2.1, 5.6, 0.35), Vector3(-2.15, 2.8, 5.175), wood)
	_solid(arch, "HallSouthR", Vector3(2.1, 5.6, 0.35), Vector3(2.15, 2.8, 5.175), wood)
	_solid(arch, "HallSouthTop", Vector3(2.2, 2.4, 0.35), Vector3(0, 4.4, 5.175), wood)
	_solid(arch, "HallWest", Vector3(0.35, 5.6, 5.0), Vector3(-3.375, 2.8, 2.5), wood)
	_solid(arch, "HallEast", Vector3(0.35, 5.6, 5.0), Vector3(3.375, 2.8, 2.5), wood)
	_solid(arch, "HallNorthL", Vector3(1.5, 5.6, 0.35), Vector3(-2.45, 2.8, -0.175), wood)
	_solid(arch, "HallNorthR", Vector3(1.5, 5.6, 0.35), Vector3(2.45, 2.8, -0.175), wood)
	_solid(arch, "HallNorthTop", Vector3(3.4, 1.8, 0.35), Vector3(0, 4.7, -0.175), wood)
	# Tavanlar.
	_solid(arch, "CorridorCeiling", Vector3(6.4, 0.15, 244.8), Vector3(0, 5.675, -122.4), plaster)
	_solid(arch, "HallCeiling", Vector3(6.4, 0.15, 5.0), Vector3(0, 5.675, 2.5), plaster)
	# Yolluk.
	var decor := Node3D.new()
	decor.name = "Decor"
	root.add_child(decor)
	var carpet := MeshInstance3D.new()
	carpet.name = "CarpetRunner"
	var cm := PlaneMesh.new()
	cm.size = Vector2(3.0, 244.8)
	cm.material = _mat(Color("#8B2323"), 0.92)
	carpet.mesh = cm
	carpet.position = Vector3(0, 0.01, -122.4)
	decor.add_child(carpet)
	var hall_carpet := MeshInstance3D.new()
	hall_carpet.name = "HallCarpet"
	var hm := PlaneMesh.new()
	hm.size = Vector2(3.0, 5.0)
	hm.material = _mat(Color("#8B2323"), 0.92)
	hall_carpet.mesh = hm
	hall_carpet.position = Vector3(0, 0.01, 2.5)
	decor.add_child(hall_carpet)
	# Odaciklar.
	for s in _sultans:
		var d: Dictionary = s as Dictionary
		_build_niche(root, arch, d)
	# Koridor isiklari.
	var lights := Node3D.new()
	lights.name = "CorridorLights"
	root.add_child(lights)
	var li := 0
	for z in range(0, 245, 20):
		_omni(lights, "CorridorLight_%d" % li, Vector3(0, 4.6, -float(z) - 10.0), Color(1.0, 0.78, 0.52), 3.0, 13.5, li % 3 == 0, 1.25)
		li += 1
	# Spawn + donus kapisi.
	var spawn := Marker3D.new()
	spawn.name = "SpawnPoint"
	spawn.position = Vector3(0, 0.0, 2.5)
	root.add_child(spawn)
	var door := Area3D.new()
	door.name = "NorthDoorArea"
	door.collision_layer = 2
	door.collision_mask = 4
	door.position = Vector3(0, 1.6, 4.8)
	door.set_script(load("res://scripts/interactables/Interactable.gd"))
	door.set("anchor_id", "north_door")
	door.set("label", "Çalışma Odası")
	door.set("interact_type", "door")
	var dcs := CollisionShape3D.new()
	var dshape := BoxShape3D.new()
	dshape.size = Vector3(2.2, 3.2, 1.0)
	dcs.shape = dshape
	door.add_child(dcs)
	root.add_child(door)
	_save(root, CORRIDOR_PATH)
	root.free()


func _build_corridor_wall(arch: Node, side: float, mat: Material) -> void:
	# Acliklar: tek id sol (-X), cift id sag (+X). Aclik 3.4 genislik, 3.8 yukseklik.
	var openings: Array = []
	for s in _sultans:
		var d: Dictionary = s as Dictionary
		var id: int = int(d.get("id", 0))
		var is_left := id % 2 == 1
		if (side < 0.0 and is_left) or (side > 0.0 and not is_left):
			var zc := -float(id - 1) * 6.8 - 3.4
			openings.append(zc)
	openings.sort()
	var x := 3.375 * side
	var prev_end := 0.0
	for zc in openings:
		var zf := float(zc)
		var pier_start := prev_end
		var pier_end := zf - 1.7
		if pier_end > pier_start:
			var len := pier_end - pier_start
			_solid(arch, "WallPier", Vector3(0.35, 5.6, len), Vector3(x, 2.8, -(pier_start + len * 0.5)), mat)
		_solid(arch, "WallLintel", Vector3(0.35, 1.8, 3.4), Vector3(x, 4.7, zf), mat)
		prev_end = zf + 1.7
	var tail_len := prev_end - (-244.8)
	if tail_len > 0.0:
		_solid(arch, "WallTail", Vector3(0.35, 5.6, tail_len), Vector3(x, 2.8, -(prev_end + tail_len * 0.5)), mat)


func _period_material(period: String) -> Material:
	match period:
		"kurulus":
			return _mat(Color("#B8A078"), 0.86)
		"yukselme":
			return _mat(Color("#2E6B7A"), 0.28)
		"duraklama":
			return _mat(Color("#3A3630"), 0.30)
		"gerileme":
			return _mat(Color("#E8E0D0"), 0.33)
		"dagilma":
			return _mat(Color("#203B34"), 0.88)
	return _mat(Color("#6B4A2F"), 0.65)


func _build_niche(root: Node, arch: Node, sultan: Dictionary) -> void:
	var id: int = int(sultan.get("id", 0))
	var code: String = String(sultan.get("code", "%02d" % id))
	var side: String = String(sultan.get("corridor_side", "left"))
	var period: String = String(sultan.get("period", "kurulus"))
	var sgn := -1.0 if side == "left" else 1.0
	var zc := -float(id - 1) * 6.8 - 3.4
	var niche := Node3D.new()
	niche.name = "Niche" + code
	niche.set_meta("code", code)
	niche.set_meta("side", side)
	niche.set_meta("period", period)
	root.add_child(niche)
	var mat := _period_material(period)
	# Arka duvar + tavan + bolme duvarlari.
	_solid(arch, "NicheBack_" + code, Vector3(0.35, 5.0, 6.0), Vector3(9.375 * sgn, 2.5, zc), mat)
	_solid(arch, "NicheCeil_" + code, Vector3(6.0, 0.15, 6.0), Vector3(6.2 * sgn, 5.075, zc), mat)
	# Portre (arka duvar, Y=2.35).
	var px := 9.2 * sgn
	var face_yaw := -PI / 2.0 if sgn < 0.0 else PI / 2.0
	var portrait := Node3D.new()
	portrait.name = "Portrait"
	portrait.position = Vector3(px, 2.35, zc)
	portrait.rotation.y = face_yaw
	niche.add_child(portrait)
	var img := MeshInstance3D.new()
	img.name = "PortraitImage"
	var iq := QuadMesh.new()
	iq.size = Vector2(1.4, 2.0)
	iq.material = _mat(Color("#D8C9A8"), 0.85)
	img.mesh = iq
	img.visible = false
	portrait.add_child(img)
	var fallback := Label3D.new()
	fallback.name = "PortraitFallback"
	fallback.text = code + "\n" + String(sultan.get("name", "")) + "\n" + String(sultan.get("reign", ""))
	fallback.font_size = 64
	fallback.pixel_size = 0.004
	fallback.modulate = Color("#3A2C1C")
	fallback.outline_size = 4
	fallback.outline_modulate = Color("#D8C9A8")
	portrait.add_child(fallback)
	var frame_mat := _mat(Color("#B8963E"), 0.30, 0.90)
	_mesh(portrait, "FrameTop", Vector3(1.56, 0.08, 0.05), Vector3(0, 1.04, -0.02), frame_mat)
	_mesh(portrait, "FrameBottom", Vector3(1.56, 0.08, 0.05), Vector3(0, -1.04, -0.02), frame_mat)
	_mesh(portrait, "FrameLeft", Vector3(0.08, 2.16, 0.05), Vector3(-0.74, 0, -0.02), frame_mat)
	_mesh(portrait, "FrameRight", Vector3(0.08, 2.16, 0.05), Vector3(0.74, 0, -0.02), frame_mat)
	var plaque := Label3D.new()
	plaque.name = "Plaque"
	plaque.text = code + " - " + String(sultan.get("name", "")) + "\n" + String(sultan.get("reign", "")) + " • " + String(sultan.get("period", ""))
	plaque.position = Vector3(0, -1.35, 0.05)
	plaque.font_size = 48
	plaque.pixel_size = 0.0035
	plaque.modulate = Color("#B8963E")
	plaque.outline_size = 6
	plaque.outline_modulate = Color("#000000")
	portrait.add_child(plaque)
	var p_area := Area3D.new()
	p_area.name = "PortraitInteractable"
	p_area.collision_layer = 2
	p_area.collision_mask = 0
	p_area.monitoring = false
	p_area.monitorable = true
	p_area.position = Vector3(0, 0, 0.3)
	p_area.set_script(load("res://scripts/interactables/Interactable.gd"))
	p_area.set("anchor_id", code + "_portrait")
	p_area.set("label", "Portre - Loci")
	p_area.set("interact_type", "loci")
	var p_cs := CollisionShape3D.new()
	var p_shape := BoxShape3D.new()
	p_shape.size = Vector3(1.8, 2.4, 0.6)
	p_cs.shape = p_shape
	p_area.add_child(p_cs)
	portrait.add_child(p_area)
	# Eser kaideleri (2.4m yuruyus boslugu birakilir).
	var left_x := 4.2 * sgn
	var right_x := 8.2 * sgn
	_slot(niche, "LeftSlot", Vector3(left_x, 0, zc), face_yaw, String(sultan.get("left_slot", "")), Vector3(0.7, 1.0, 0.7), 0.0, code + "_left", String(sultan.get("left_props", "")), "loci")
	_slot(niche, "RightSlot", Vector3(right_x, 0, zc), face_yaw, String(sultan.get("right_slot", "")), Vector3(0.7, 1.0, 0.7), 0.0, code + "_right", String(sultan.get("right_props", "")), "loci")
	# Loci lambalari.
	_lamp(niche, "PortraitLamp", Vector3(px - 0.3 * sgn, 1.1, zc))
	_lamp(niche, "LeftLamp", Vector3(left_x, 1.15, zc + 0.5))
	_lamp(niche, "RightLamp", Vector3(right_x, 1.15, zc + 0.5))
	# Odacik isigi (gölgesiz yardimci).
	_omni(niche, "NicheLight", Vector3(8.2 * sgn, 2.0, zc), Color(1.0, 0.80, 0.56), 2.1, 7.2, false, 1.25)


func _lamp(parent: Node, name: String, pos: Vector3) -> void:
	var mi := MeshInstance3D.new()
	mi.name = name
	var sph := SphereMesh.new()
	sph.radius = 0.06
	sph.height = 0.12
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("#5A5A5A")
	m.emission_enabled = true
	m.emission = Color("#5A5A5A")
	m.emission_energy_multiplier = 1.2
	sph.material = m
	mi.mesh = sph
	mi.position = pos
	parent.add_child(mi)
