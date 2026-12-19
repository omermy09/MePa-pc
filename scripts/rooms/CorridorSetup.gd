extends Node3D
## CorridorSetup (SultanCorridor kok)
##
## Mimari/Isik/carpisma .tscn icindedir (kalici). Bu script:
## - 36 portreyi (01.jpg..36.jpg) cercevelere yerlestirir (yoksa parsomen levha),
## - sol/sag eser modellerini kaidelere koyar (yoksa kaide + etiket),
## - Loci durum lambalarini (gri/amber/zumrut) gunceller.

const LAMP_COLORS: Array = [Color("#5A5A5A"), Color("#FFA84E"), Color("#2ECC71")]

var _lamp_materials: Dictionary = {}


func _ready() -> void:
	LociManager.loci_changed.connect(_on_loci_changed)
	for niche in get_children():
		if niche is Node3D and (niche as Node).name.begins_with("Niche"):
			_setup_niche(niche as Node3D)
	_update_all_lamps()


func _setup_niche(niche: Node3D) -> void:
	if not niche.has_meta("code"):
		return
	var code := String(niche.get_meta("code"))
	_setup_portrait(niche, code)
	_setup_exhibit(niche, code + "_left", "LeftSlot")
	_setup_exhibit(niche, code + "_right", "RightSlot")
	_register_lamp(niche, "PortraitLamp", code + "_portrait")
	_register_lamp(niche, "LeftLamp", code + "_left")
	_register_lamp(niche, "RightLamp", code + "_right")


func _setup_portrait(niche: Node3D, code: String) -> void:
	var image_quad := niche.get_node_or_null("PortraitImage") as MeshInstance3D
	var fallback := niche.get_node_or_null("PortraitFallback") as Node3D
	var path := AssetCatalog.find_portrait(code)
	if path == "" or image_quad == null:
		return
	var tex := _load_texture(path)
	if tex == null:
		return
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.roughness = 0.35
	mat.uv1_scale = Vector3(1, 1, 1)
	image_quad.material_override = mat
	# En-boy oranini koru: max 1.65 x 2.25.
	var img_size := tex.get_size()
	var aspect := float(img_size.x) / float(maxi(img_size.y, 1))
	var w := 1.65
	var h := w / aspect
	if h > 2.25:
		h = 2.25
		w = h * aspect
	var mesh := image_quad.mesh as QuadMesh
	if mesh != null:
		mesh.size = Vector2(w, h)
	# Cerceveyi gorsele gore kur (max 1.81 x 2.41 tabanli).
	var portrait := niche.get_node_or_null("Portrait") as Node3D
	if portrait != null:
		var ft := portrait.get_node_or_null("FrameTop") as Node3D
		var fb := portrait.get_node_or_null("FrameBottom") as Node3D
		var fl := portrait.get_node_or_null("FrameLeft") as Node3D
		var fr := portrait.get_node_or_null("FrameRight") as Node3D
		if ft != null:
			ft.scale.x = (w + 0.16) / 1.81
			ft.position.y = h * 0.5 + 0.04
		if fb != null:
			fb.scale.x = (w + 0.16) / 1.81
			fb.position.y = -h * 0.5 - 0.04
		if fl != null:
			fl.scale.y = (h + 0.16) / 2.41
			fl.position.x = -w * 0.5 - 0.04
		if fr != null:
			fr.scale.y = (h + 0.16) / 2.41
			fr.position.x = w * 0.5 + 0.04
	image_quad.visible = true
	if fallback != null:
		fallback.visible = false


func _setup_exhibit(niche: Node3D, loci_id: String, slot_node_name: String) -> void:
	var marker := niche.get_node_or_null(slot_node_name) as Marker3D
	if marker == null or not marker.has_meta("slot"):
		return
	var slot := String(marker.get_meta("slot"))
	var target_size := Vector3.ZERO
	if marker.has_meta("target_size"):
		var target_size_value: Variant = marker.get_meta("target_size")
		if target_size_value is Vector3:
			target_size = Vector3(target_size_value)
	var target_height := 0.0
	if marker.has_meta("target_height"):
		target_height = float(marker.get_meta("target_height"))
	var path := AssetCatalog.find_model(slot)
	if path == "":
		return
	var yaw := AssetCatalog.get_front_yaw(slot)
	var model := ModelLoader.load_model(path, target_size, target_height, yaw, slot)
	if model == null:
		return
	marker.add_child(model)
	var pedestal := marker.get_node_or_null("Pedestal")
	if pedestal != null:
		(pedestal as Node3D).visible = false
	var label := marker.get_node_or_null("PendingLabel")
	if label != null:
		(label as Node3D).visible = false


func _register_lamp(niche: Node3D, lamp_name: String, loci_id: String) -> void:
	var lamp := niche.get_node_or_null(lamp_name) as MeshInstance3D
	if lamp == null:
		return
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#5A5A5A")
	mat.emission_enabled = true
	mat.emission = Color("#5A5A5A")
	mat.emission_energy_multiplier = 1.2
	lamp.material_override = mat
	_lamp_materials[loci_id] = mat


func _on_loci_changed(point_id: String) -> void:
	_update_lamp(point_id)


func _update_all_lamps() -> void:
	for id in _lamp_materials.keys():
		_update_lamp(String(id))


func _update_lamp(point_id: String) -> void:
	if not _lamp_materials.has(point_id):
		return
	var p := LociManager.get_point(point_id)
	if p.is_empty():
		return
	var status: int = clampi(int(p.get("status", 0)), 0, 2)
	var mat: StandardMaterial3D = _lamp_materials[point_id] as StandardMaterial3D
	var lamp_color: Color = Color(LAMP_COLORS[status])
	mat.albedo_color = lamp_color
	mat.emission = lamp_color


func _load_texture(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		var res: Resource = ResourceLoader.load(path)
		if res is Texture2D:
			return res as Texture2D
	var global := ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(global):
		var img := Image.load_from_file(global)
		if img != null:
			return ImageTexture.create_from_image(img)
	return null
