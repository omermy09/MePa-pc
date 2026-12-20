extends Node
class_name ModelLoader
## ModelLoader
##
## Guvenli .glb/.gltf yukleme: once ResourceLoader, yoksa GLTFDocument runtime.
## Birlesik AABB -> uniform scale -> min_y=0, XZ merkez 0. front_yaw destegi.
## Her modele Layer 1 StaticBody3D + CollisionShape3D ekler.
## Model yoksa/bozuksa null doner (cagiran kaide/marker kullanir).

const SHOW_PLACEHOLDER_LABELS: bool = false


static func create_placeholder_label(slot: String) -> Label3D:
	if not SHOW_PLACEHOLDER_LABELS:
		return null
	var label: Label3D = Label3D.new()
	label.name = "PendingLabel"
	label.text = "Model Bekleniyor: " + slot
	label.scale = Vector3.ONE
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.pixel_size = 0.002
	label.font_size = 24
	label.fixed_size = false
	label.no_depth_test = false
	label.double_sided = false
	return label


static func placeholder_material(slot: String) -> StandardMaterial3D:
	var lower_slot: String = slot.to_lower()
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.roughness = 0.72
	material.metallic = 0.0
	if lower_slot.contains("sofa") or lower_slot.contains("armchair") or lower_slot.contains("office_chair"):
		material.albedo_color = Color(0.36, 0.23, 0.16)
		material.roughness = 0.75
	elif lower_slot.contains("pedestal") or lower_slot.contains("nisan_kutusu") or lower_slot.contains("nişan_kutusu"):
		material.albedo_color = Color(0.32, 0.28, 0.24)
		material.roughness = 0.58
		material.metallic = 0.15
	elif lower_slot.contains("globe") or lower_slot.contains("lamp") or lower_slot.contains("vase") or lower_slot.contains("clock"):
		material.albedo_color = Color(0.55, 0.43, 0.22)
		material.roughness = 0.45
		material.metallic = 0.4
	elif lower_slot.contains("desk") or lower_slot.contains("bookshelf") or lower_slot.contains("round_table") or lower_slot.contains("coffee_table") or lower_slot.contains("end_table") or lower_slot.contains("credenza") or lower_slot.contains("table") or lower_slot.contains("chair"):
		material.albedo_color = Color(0.32, 0.22, 0.15)
		material.roughness = 0.72
	else:
		material.albedo_color = Color(0.35, 0.32, 0.29)
	return material


static func load_model(path: String, target_size: Vector3, target_height: float, front_yaw_deg: float, slot: String = "") -> Node3D:
	if path == "":
		return null
	var model := _load_scene(path)
	if model == null:
		return null
	var result: Array = [AABB(), false]
	_collect_aabb(model, Transform3D.IDENTITY, result)
	if not bool(result[1]):
		model.free()
		return null
	var aabb: AABB = result[0]
	var size := aabb.size
	var s := 1.0
	if target_height > 0.0 and size.y > 0.001:
		s = target_height / size.y
	elif target_size != Vector3.ZERO:
		var sx := target_size.x / size.x if size.x > 0.001 else 1.0
		var sy := target_size.y / size.y if size.y > 0.001 else 1.0
		var sz := target_size.z / size.z if size.z > 0.001 else 1.0
		s = minf(sx, minf(sy, sz))
	if s <= 0.0 or not is_finite(s):
		s = 1.0
	model.scale = Vector3.ONE * s
	var center := aabb.get_center()
	model.position = Vector3(-center.x * s, -aabb.position.y * s, -center.z * s)
	model.rotation.y = deg_to_rad(front_yaw_deg)
	_ensure_materials(model, slot)
	var wrapper := Node3D.new()
	wrapper.name = "LoadedModel"
	wrapper.add_child(model)
	var body := StaticBody3D.new()
	body.name = "ModelCollision"
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	var yaw_rad := deg_to_rad(front_yaw_deg)
	var swapped := absf(sin(yaw_rad)) > 0.5
	var sx := size.x * s
	var sz := size.z * s
	if swapped:
		var tmp := sx
		sx = sz
		sz = tmp
	box.size = Vector3(maxf(sx, 0.05), maxf(size.y * s, 0.05), maxf(sz, 0.05))
	shape.shape = box
	shape.position = Vector3(0, size.y * s * 0.5, 0)
	body.add_child(shape)
	wrapper.add_child(body)
	return wrapper


static func _load_scene(path: String) -> Node3D:
	if path.is_empty():
		return null
	if ResourceLoader.exists(path):
		var res: Resource = ResourceLoader.load(path)
		if res is PackedScene:
			var inst: Node = (res as PackedScene).instantiate()
			if inst is Node3D:
				return inst as Node3D
			inst.queue_free()
			return null
	# Runtime GLTF parser returns Node; verify before using it as Node3D.
	var doc: GLTFDocument = GLTFDocument.new()
	var state: GLTFState = GLTFState.new()
	var err: Error = doc.append_from_file(path, state)
	if err != OK:
		print("[ModelLoader] GLB yuklenemedi: ", path, " err=", err)
		return null
	var scene: Node = doc.generate_scene(state)
	if scene is Node3D:
		return scene as Node3D
	if scene != null:
		scene.queue_free()
	return null


static func _collect_aabb(node: Node3D, parent_xform: Transform3D, result: Array) -> void:
	var local_xform := parent_xform * node.transform
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			var a: AABB = local_xform * mi.mesh.get_aabb()
			if not bool(result[1]):
				result[0] = a
				result[1] = true
			else:
				var merged_aabb: AABB = result[0]
				result[0] = merged_aabb.merge(a)
	for c in node.get_children():
		if c is Node3D:
			_collect_aabb(c as Node3D, local_xform, result)


static func _ensure_materials(node: Node, slot: String) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		var has_mat := false
		if mi.mesh != null and mi.mesh.get_surface_count() > 0:
			if mi.mesh.surface_get_material(0) != null:
				has_mat = true
		if mi.get_surface_override_material(0) != null:
			has_mat = true
		if not has_mat:
			mi.material_override = placeholder_material(slot)
	for c in node.get_children():
		_ensure_materials(c, slot)


## Coklu kit .glb icindeki alt mesh dugumlerini listeler (SM_Wall vb.).
static func list_submeshes(path: String) -> Array:
	var names: Array = []
	var root := _load_scene(path)
	if root == null:
		return names
	_collect_names(root, names)
	root.free()
	return names


static func _collect_names(node: Node, out: Array) -> void:
	if node is MeshInstance3D:
		out.append(node.name)
	for c in node.get_children():
		_collect_names(c, out)
