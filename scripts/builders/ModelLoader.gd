extends Node
class_name ModelLoader
## ModelLoader
##
## Guvenli .glb/.gltf yukleme: once ResourceLoader, yoksa GLTFDocument runtime.
## Birlesik AABB -> uniform scale -> min_y=0, XZ merkez 0. front_yaw destegi.
## Her modele Layer 1 StaticBody3D + CollisionShape3D ekler.
## Model yoksa/bozuksa null doner (cagiran kaide/marker kullanir).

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
			var fallback_slot := slot if slot != "" else "pedestal_bronze"
			mi.material_override = MaterialLibrary.get_material(fallback_slot)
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
