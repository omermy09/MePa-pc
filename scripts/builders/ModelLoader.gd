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
	wrapper.set_meta("applied_scale", s)
	wrapper.set_meta("model_path", path)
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


## Yuzey sayisi: PrimitiveMesh'lerde RD mesh'i heniz olusmamis olabilir
## (headless dummy renderer) -> Mesh.get_surface_count() "Parameter m is null"
## hatasi veriyordu. PrimitiveMesh tanim geregi TEK yuzeydir; gercek sayiyi
## yalniz ArrayMesh gibi veri mesh'lerinde soruyoruz.
static func _surface_count(mesh: Mesh) -> int:
	if mesh == null:
		return 0
	if mesh is PrimitiveMesh:
		return 1
	return mesh.get_surface_count()


static func _ensure_materials(node: Node, slot: String) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		var has_mat := false
		if mi.mesh is PrimitiveMesh:
			has_mat = (mi.mesh as PrimitiveMesh).material != null
		elif mi.mesh != null and mi.mesh.get_surface_count() > 0:
			has_mat = mi.mesh.surface_get_material(0) != null
		# Bir MultiMeshInstance3D de VisualInstance3D'dir ve mesh'i null
		# olabilir; boyle bir dugume surface sorgusu "Parameter m is null"
		# hatasi verirdi -> tip kontrolu ek.
		if mi is MeshInstance3D and mi.get_surface_override_material(0) != null:
			has_mat = true
		if not has_mat:
			mi.material_override = placeholder_material(slot)
	for c in node.get_children():
		_ensure_materials(c, slot)


# ---------------------------------------------------------------------------
# asset_map.json planina gore yerlesim (gercek model + parcalar + prosedurel)
# ---------------------------------------------------------------------------

## Marker icin yerlesim planini uygular. Doner: yerlestirilen Node3D veya null.
## plan anahtarlari: path, fit[3], height, yaw, rot[3], offset[3], pedestal,
## surface{match,slot}, parts[], procedural.
static func apply_plan(host: Node3D, plan: Dictionary, fallback_size: Vector3, marker_name: String = "") -> Node3D:
	if plan.is_empty():
		return null
	var root := Node3D.new()
	root.name = "PlacedModel"
	var placed := 0
	var main_path := String(plan.get("path", ""))
	if main_path != "":
		var main := _spawn_from_plan(main_path, plan, fallback_size, String(plan.get("slot", "")))
		if main != null:
			root.add_child(main)
			placed += 1
	var cradle: Variant = plan.get("cradle", null)
	if cradle is Dictionary:
		# Gemini tur 3 (madde 2): kalkan gibi duran eserlerin altina 0.06-0.10 m
		# koyu metal besik; eser "kaideye kaynamis" gibi durmaktan cikar.
		var cdim: Dictionary = cradle as Dictionary
		var cradle_mi := MeshInstance3D.new()
		cradle_mi.name = "Cradle"
		var cbox := BoxMesh.new()
		cbox.size = Vector3(float(cdim.get("w", 0.34)), maxf(float(cdim.get("h", 0.08)), 0.02),
			float(cdim.get("d", 0.16)))
		var cmat := StandardMaterial3D.new()
		cmat.albedo_color = Color(0.09, 0.085, 0.08)
		cmat.roughness = 0.55
		cmat.metallic = 0.6
		cmat.metallic_specular = 0.35
		cbox.material = cmat
		cradle_mi.mesh = cbox
		cradle_mi.position = Vector3(0, cbox.size.y * 0.5, 0)
		root.add_child(cradle_mi)
	var parts: Variant = plan.get("parts", [])
	if parts is Array:
		for part in (parts as Array):
			if not (part is Dictionary):
				continue
			var pr: Dictionary = part as Dictionary
			var ppath := String(pr.get("path", ""))
			var sub: Node3D = null
			if ppath != "":
				sub = _spawn_from_plan(ppath, pr, Vector3.ZERO, String(pr.get("slot", plan.get("slot", ""))))
			elif pr.has("procedural"):
				# Gemini tur 2 (madde 5): rahle/masa ustundeki ansiklopedi
				# sirasi "dikey tahta klik" gibi okunuyordu; duz yigin kitap
				# kullanilabilir (part da prosedurel uretebilir).
				sub = build_procedural(String(pr.get("procedural", "")), pr, Vector3.ZERO)
			if sub == null:
				continue
			var holder := Node3D.new()
			holder.name = "Part"
			holder.position = _vec3_of(pr.get("offset", Vector3.ZERO))
			var yaw := float(pr.get("yaw", 0.0))
			holder.rotation = _rot_of(pr.get("rot", Vector3.ZERO), yaw)
			holder.add_child(sub)
			root.add_child(holder)
			placed += 1
	var procedural := String(plan.get("procedural", ""))
	if procedural != "":
		var proc := build_procedural(procedural, plan, fallback_size)
		if proc != null:
			root.add_child(proc)
			placed += 1
	if placed == 0 and main_path == "" and procedural == "":
		# Yalnizkaide plani: kaideyi cagiran taraf kurar.
		root.queue_free()
		return null
	if placed == 0:
		root.queue_free()
		return null
	host.add_child(root)
	root.position = _vec3_of(plan.get("offset", Vector3.ZERO))
	return root


## Sahne agacindaki tum slot isaretlerini asset_map.json planina gore doldurur.
## Doner: {markers, models, procedural, empty} sayilari.
static func populate_markers(root: Node) -> Dictionary:
	var stats := {"markers": 0, "models": 0, "procedural": 0, "empty": 0}
	var stack: Array = [root]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		for child in node.get_children():
			stack.append(child)
			if child is Marker3D and (child as Marker3D).has_meta("slot"):
				_place_marker(child as Marker3D, stats)
	return stats


static func _place_marker(marker: Marker3D, stats: Dictionary) -> void:
	stats["markers"] = int(stats["markers"]) + 1
	var slot := String(marker.get_meta("slot"))
	var catalog := _autoload("AssetCatalog")
	var plan: Dictionary = {}
	if catalog != null and catalog.has_method("model_plan"):
		plan = catalog.call("model_plan", slot, String(marker.name)) as Dictionary
	var target := Vector3.ZERO
	if marker.has_meta("target_size"):
		var tv: Variant = marker.get_meta("target_size")
		if tv is Vector3:
			target = Vector3(tv)
	var ped_h := 0.0
	if marker.has_meta("pedestal_height"):
		ped_h = float(marker.get_meta("pedestal_height"))
	if plan.size() > 0:
		plan["slot"] = slot
	if plan.is_empty():
		if ped_h <= 0.0:
			stats["empty"] = int(stats["empty"]) + 1
			return
		# Kaideli eser slotu plansiz: bos kaide yerine secimsiz eser uretilir.
		plan = {"procedural": "relic", "pedestal": "plinth"}
	if not plan.has("height") and marker.has_meta("target_height"):
		var th := float(marker.get_meta("target_height"))
		if th > 0.0:
			plan["height"] = th
	if not plan.has("yaw") and catalog != null and catalog.has_method("get_front_yaw"):
		plan["yaw"] = float(catalog.call("get_front_yaw", slot))
	var anchor: Node = marker.get_node_or_null("ModelAnchor")
	if anchor == null or not (anchor is Node3D):
		anchor = marker
	var placed := apply_plan(anchor as Node3D, plan, target, String(marker.name))
	if placed == null:
		stats["empty"] = int(stats["empty"]) + 1
		return
	# Prosedurel yedek govde (avize) gercek model geldiyse gizlenir.
	var fallback: Node = marker.get_node_or_null("FallbackBody")
	if fallback != null:
		_hide_visuals(fallback)
	# Kitaplik modellerinin raflarina prosedurel kitap diz.
	var main: Node = placed.get_node_or_null("LoadedModel")
	if main != null:
		# Avize govdeleri (GLB dahil) tavan uzerinde halka golge lekesi
		# olusturmasin (Gemini tur 1, madde 5): isiklari golgesiz, govde yuzeyleri
		# golge dusurmez.
		if slot == "chandelier" or String(marker.name).begins_with("SalonAvize"):
			_disable_shadows(main)
		var cfg := _book_cfg(catalog, String(plan.get("path", "")))
		if cfg.size() > 0:
			var sc := 1.0
			if main.has_meta("applied_scale"):
				sc = float(main.get_meta("applied_scale"))
			var rows := Node3D.new()
			rows.name = "BookRowsHolder"
			rows.position = Vector3(0, 0, 0.02)
			main.add_child(rows)
			# Kitaplar modelin genisligini asmaz: aksı halde rafin disinda
			# havada asili renkli kutular olusuyordu.
			var box := _visual_aabb(main as Node3D)
			var max_span := 0.0
			if box.size.x > 0.3:
				max_span = box.size.x * 0.84
			add_book_rows(rows, cfg, sc, max_span)
		stats["models"] = int(stats["models"]) + 1
	elif String(plan.get("procedural", "")) != "":
		stats["procedural"] = int(stats["procedural"]) + 1


## Bir dugunun gorsel alt agacini gizler (isiklar calismaya devam eder).
static func _hide_visuals(node: Node) -> void:
	for c in node.get_children():
		if c is VisualInstance3D:
			(c as VisualInstance3D).visible = false
		else:
			_hide_visuals(c)


## Alt agactaki tum yuzeylerin golge dusurmesini kapatir (avize govdesi gibi
## tavanda leke birakan modeller icin).
static func _disable_shadows(node: Node) -> void:
	for c in node.get_children():
		if c is GeometryInstance3D:
			(c as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_disable_shadows(c)


## Dugunun gorsel alt agacinin birlesik AABB'si (model kendi yerel uzayinda).
static func _visual_aabb(node: Node3D) -> AABB:
	if node == null:
		return AABB()
	var out := AABB()
	var found := false
	var inv := node.global_transform.affine_inverse()
	var stack: Array = [node]
	while not stack.is_empty():
		var n: Node = stack.pop_back() as Node
		if n is VisualInstance3D and n != node:
			var vi := n as VisualInstance3D
			var xf: Transform3D = inv * vi.global_transform
			var ab := xf * vi.get_aabb()
			out = ab if not found else out.merge(ab)
			found = true
		for c in n.get_children():
			stack.append(c)
	if not found:
		return AABB()
	return out


static func _spawn_from_plan(path: String, rec: Dictionary, fallback_size: Vector3, slot: String) -> Node3D:
	var fit := fallback_size
	if rec.get("fit") is Array:
		var arr: Array = rec["fit"] as Array
		if arr.size() >= 3:
			fit = Vector3(float(arr[0]), float(arr[1]), float(arr[2]))
	var height := float(rec.get("height", 0.0))
	var yaw := float(rec.get("yaw", 0.0))
	var model := load_model(path, fit, height, yaw, slot)
	if model == null:
		return model
	if bool(rec.get("hang", false)):
		# Avize gibi tavana asilan parca: modelin UST u isaret yüksekligine sabitlenir.
		var hang_h := height
		if hang_h <= 0.0 and rec.get("fit") is Array:
			var fa: Array = rec["fit"] as Array
			if fa.size() >= 2:
				hang_h = float(fa[1])
		model.position.y -= maxf(hang_h, 0.1)
	var surface: Variant = rec.get("surface", null)
	if surface is Dictionary:
		var srec: Dictionary = surface as Dictionary
		var match_key := String(srec.get("match", ""))
		var tex_slot := String(srec.get("slot", ""))
		if match_key != "" and tex_slot != "":
			_override_surface_by_name(model, match_key, tex_slot)
	var mat_override := String(rec.get("mat_override", ""))
	if mat_override != "":
		# Gemini tur 2 (madde 5): GLB'in kendi vernikli malzemesi sehpa
		# ustunde ekranin yarini kaplayan beyaz lekeler uretiyordu.
		_override_all_materials(model, mat_override)
	var mat_tint: Variant = rec.get("mat_tint", null)
	if mat_tint is Dictionary:
		# Gemini tur 3 (madde 4/1): kitaplik/dolap govdeleri soluk acik MDF
		# gibi okunuyordu. Malzemeyi tamamen degistirmek doku uzerine
		# basilmis kitap sirtlarini da siler; bunun yerine doku korunur,
		# renk sicak koyu cevize carptirilir.
		_tint_all_materials(model, mat_tint as Dictionary)
	return model


## Modelin TUM yuzeylerindeki StandardMaterial3D'leri doku koruyarak
## karartir/sicaklastirir: albedo_color carpani + roughness/specular.
static func _tint_all_materials(node: Node, d: Dictionary) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		var col := Color(1.0, 1.0, 1.0)
		var cval: Variant = d.get("color", null)
		if cval is Array and (cval as Array).size() >= 3:
			var ca: Array = cval as Array
			col = Color(float(ca[0]), float(ca[1]), float(ca[2]))
		# NOT: get_active_material() icerde Mesh.get_surface_count() cagirdigi
		# icin henuz render edilmis PrimitiveMesh'lerde ayni hatayi uretiyordu;
			# su surumde PrimitiveMesh'in gomulu malzemesi dogrudan okunur.
		for i in range(_surface_count(mi.mesh)):
			var m: Material = null
			if mi.mesh is PrimitiveMesh:
				m = mi.get_surface_override_material(i)
				if m == null:
					m = (mi.mesh as PrimitiveMesh).material
			else:
				m = mi.get_active_material(i)
			if not (m is StandardMaterial3D):
				continue
			var dup := (m as StandardMaterial3D).duplicate(true) as StandardMaterial3D
			dup.albedo_color = dup.albedo_color * col
			if d.has("roughness"):
				dup.roughness = float(d["roughness"])
			if d.has("specular"):
				dup.metallic_specular = float(d["specular"])
			if d.has("metallic"):
				dup.metallic = float(d["metallic"])
			if d.has("normal_scale"):
				dup.normal_enabled = true
				dup.normal_scale = float(d["normal_scale"])
			mi.set_surface_override_material(i, dup)
	for c in node.get_children():
		_tint_all_materials(c, d)


## Modelin TUM yuzeylerine tek bir PBR slot malzemesi giydirir.
static func _override_all_materials(node: Node, tex_slot: String) -> void:
	if node is MeshInstance3D:
		(node as MeshInstance3D).material_override = _slot_material(
			tex_slot, Color("#5A3D22"), 0.66)
	for c in node.get_children():
		_override_all_materials(c, tex_slot)


## Model icinde adi match_key iceren yuzeylere dokuma slotu giydirir
## (or. cerceve icindeki "artwork" yuzeyine hat/parchment dokusu).
static func _override_surface_by_name(node: Node, match_key: String, tex_slot: String) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if String(mi.name).to_lower().contains(match_key):
			var mat: StandardMaterial3D = _slot_material(tex_slot, Color("#D8C9A8"), 0.6)
			if mat != null and mi.mesh != null:
				for i in range(_surface_count(mi.mesh)):
					mi.set_surface_override_material(i, mat)
	for c in node.get_children():
		_override_surface_by_name(c, match_key, tex_slot)


static func _vec3_of(value: Variant) -> Vector3:
	if value is Vector3:
		return value as Vector3
	if value is Array:
		var arr: Array = value as Array
		if arr.size() >= 3:
			return Vector3(float(arr[0]), float(arr[1]), float(arr[2]))
	return Vector3.ZERO


static func _rot_of(value: Variant, yaw_deg: float) -> Vector3:
	var rot := _vec3_of(value)
	return Vector3(deg_to_rad(rot.x), deg_to_rad(rot.y + yaw_deg), deg_to_rad(rot.z))


# ---------------------------------------------------------------------------
# Prosedurel mobilya (tek kutu DEGIL: çok parca, PBR slotlu)
# ---------------------------------------------------------------------------

## Adlandirilmis prosedurel model uretir. Boyut hedefi fallback_size'tan,
## plan.fit varsa ondan alinir.
static func build_procedural(kind: String, plan: Dictionary, fallback_size: Vector3) -> Node3D:
	var target := fallback_size
	if plan.get("fit") is Array:
		var arr: Array = plan["fit"] as Array
		if arr.size() >= 3:
			target = Vector3(float(arr[0]), float(arr[1]), float(arr[2]))
	match kind:
		"globe":
			return _proc_globe(target)
		"banner":
			return _proc_banner(target)
		"dome_model":
			return _proc_dome_model(target)
		"press":
			return _proc_press(target)
		"lectern":
			return _proc_lectern(target)
		"cannon":
			return _proc_cannon(target)
		"astrolabe":
			return _proc_astrolabe(target)
		"books":
			return _proc_book_stack(target)
		"relic":
			return _proc_relic(target)
	return null


## Oturumdaki autoload dugumu bulur (--script modunda null doner).
static func _autoload(node_name: String) -> Node:
	var loop := Engine.get_main_loop()
	if loop == null or not (loop is SceneTree):
		return null
	return (loop as SceneTree).root.get_node_or_null(node_name)


## asset_map kitaplik raf tanimi (katalog yoksa bos).
static func _book_cfg(catalog: Node, model_path: String) -> Dictionary:
	if catalog == null or not catalog.has_method("book_row_cfg"):
		return {}
	var cfg: Variant = catalog.call("book_row_cfg", model_path)
	if cfg is Dictionary:
		return cfg as Dictionary
	return {}


static func _slot_material(slot: String, fallback_color: Color, rough: float, metallic: float = 0.0) -> StandardMaterial3D:
	var mat: StandardMaterial3D = null
	var lib := _autoload("MaterialLibrary")
	if lib != null and lib.has_method("get_material"):
		mat = lib.call("get_material", slot) as StandardMaterial3D
	if mat != null:
		return mat
	var m := StandardMaterial3D.new()
	m.albedo_color = fallback_color
	m.roughness = rough
	m.metallic = metallic
	return m


static func _part(parent: Node3D, name: String, mesh: Mesh, pos: Vector3, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = name
	mi.mesh = mesh
	mi.position = pos
	mi.rotation = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(mi)
	return mi


static func _box_mesh(size: Vector3, mat: Material) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	b.material = mat
	return b


static func _cyl_mesh(top: float, bottom: float, height: float, mat: Material, rings: int = 12) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = maxf(top, 0.001)
	c.bottom_radius = maxf(bottom, 0.001)
	c.height = maxf(height, 0.001)
	c.radial_segments = rings
	c.rings = 1
	c.material = mat
	return c


static func _sphere_mesh(radius: float, mat: Material, height: float = 0.0) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = maxf(radius, 0.001)
	s.height = maxf(height, radius * 2.0)
	s.radial_segments = 16
	s.rings = 10
	s.material = mat
	return s


## Dunya kuresi: ayak + cember + kure + meridyen halikasi.
static func _proc_globe(target: Vector3) -> Node3D:
	var h := 0.92 if target.y <= 0.01 else target.y
	var r := h * 0.32
	var wood := _slot_material("walnut_tabletop", Color("#5A3D22"), 0.55)
	var brass := _slot_material("brass_antique", Color("#8A6D3B"), 0.34, 0.9)
	var leather := _slot_material("leather_espresso", Color("#4A2E1B"), 0.7)
	var root := Node3D.new()
	root.name = "ProcGlobe"
	_part(root, "Foot", _cyl_mesh(0.19, 0.24, 0.05, wood), Vector3(0, 0.025, 0))
	_part(root, "Post", _cyl_mesh(0.045, 0.06, h * 0.42, wood), Vector3(0, h * 0.21 + 0.05, 0))
	_part(root, "Crown", _cyl_mesh(0.11, 0.09, 0.04, brass), Vector3(0, h * 0.44 + 0.05, 0))
	var cy := h * 0.47 + r
	_part(root, "MeridianRing", _torus_mesh(r * 1.06, r * 1.13, brass), Vector3(0, cy, 0), Vector3(0, 0, deg_to_rad(23.4)))
	_part(root, "Sphere", _sphere_mesh(r, leather), Vector3(0, cy, 0), Vector3(0, 0, deg_to_rad(23.4)))
	_part(root, "TopPin", _sphere_mesh(r * 0.1, brass), Vector3(0, cy + r * 1.02, 0))
	_add_box_collision(root, Vector3(r * 2.3, h, r * 2.3))
	return root


## Hilafet sancagi: direk + alem + iki parca kumaş + püskül.
static func _proc_banner(target: Vector3) -> Node3D:
	var h := 1.15 if target.y <= 0.01 else target.y
	var brass := _slot_material("brass_antique", Color("#8A6D3B"), 0.34, 0.9)
	var silk := _slot_material("pillow_damask", Color("#9A3B3B"), 0.62)
	var gold := _slot_material("gilt_frame", Color("#B8963E"), 0.3, 0.85)
	var root := Node3D.new()
	root.name = "ProcBanner"
	_part(root, "Base", _cyl_mesh(0.11, 0.14, 0.05, brass), Vector3(0, 0.025, 0))
	_part(root, "Pole", _cyl_mesh(0.018, 0.022, h, brass), Vector3(0, h * 0.5, 0))
	_part(root, "Finial", _sphere_mesh(0.045, gold), Vector3(0, h + 0.03, 0))
	_part(root, "CrossBar", _box_mesh(Vector3(0.44, 0.02, 0.02), gold), Vector3(0.0, h - 0.08, 0))
	var cloth := _part(root, "ClothUpper", _box_mesh(Vector3(0.38, 0.42, 0.012), silk), Vector3(0.0, h - 0.32, 0.0))
	cloth.rotation.y = deg_to_rad(6.0)
	var lower := _part(root, "ClothLower", _box_mesh(Vector3(0.30, 0.26, 0.012), silk), Vector3(0.0, h - 0.63, 0.008))
	lower.rotation.y = deg_to_rad(-5.0)
	_part(root, "TrimTop", _box_mesh(Vector3(0.40, 0.03, 0.02), gold), Vector3(0.0, h - 0.11, 0.006))
	_part(root, "TasselL", _sphere_mesh(0.028, gold), Vector3(-0.18, h - 0.77, 0.01))
	_part(root, "TasselR", _sphere_mesh(0.028, gold), Vector3(0.18, h - 0.77, 0.01))
	return root


## Kulliye külliyesi maketi: kubbe + kasnak + 4 filayak + avlu duvari.
static func _proc_dome_model(target: Vector3) -> Node3D:
	var w := 0.62 if target.x <= 0.01 else target.x
	var stone := _slot_material("marble_cream_baroque", Color("#E8E0D0"), 0.55)
	var lead := _slot_material("iron_blackened", Color("#2A2A2E"), 0.55, 0.4)
	var tile := _slot_material("iznik_tile", Color("#2E6B7A"), 0.28)
	var root := Node3D.new()
	root.name = "ProcDomeModel"
	var s := w
	_part(root, "Plinth", _box_mesh(Vector3(s, 0.05, s), stone), Vector3(0, 0.025, 0))
	_part(root, "HallWall", _box_mesh(Vector3(s * 0.86, 0.16, 0.03), stone), Vector3(0, 0.13, s * 0.34))
	_part(root, "CourtyardWall", _box_mesh(Vector3(s * 0.86, 0.08, 0.02), stone), Vector3(0, 0.09, -s * 0.3))
	_part(root, "Drum", _cyl_mesh(s * 0.26, s * 0.28, 0.1, tile), Vector3(0, 0.3, 0))
	var dome := _part(root, "Dome", _sphere_mesh(s * 0.27, lead), Vector3(0, 0.35, 0))
	dome.scale = Vector3(1.0, 0.78, 1.0)
	for i in range(4):
		var fx := -0.34 * s if i % 2 == 0 else 0.34 * s
		var fz := -0.2 * s if i < 2 else 0.2 * s
		_part(root, "Pillar_%d" % i, _cyl_mesh(0.022, 0.026, 0.22, stone), Vector3(fx, 0.16, fz))
	_part(root, "Finial", _sphere_mesh(0.022, lead), Vector3(0, 0.35 + s * 0.21, 0))
	return root


## Matbaa presi: govde + vidalar + baski tablası + kaşık kolu.
static func _proc_press(target: Vector3) -> Node3D:
	var w := 0.5 if target.x <= 0.01 else target.x
	var wood := _slot_material("walnut_panel_dark", Color("#3E2A1A"), 0.6)
	var iron := _slot_material("iron_blackened", Color("#2A2A2E"), 0.5, 0.7)
	var paper := _slot_material("parchment", Color("#D8C9A8"), 0.85)
	var root := Node3D.new()
	root.name = "ProcPress"
	_part(root, "Base", _box_mesh(Vector3(w, 0.06, w * 0.7), wood), Vector3(0, 0.03, 0))
	_part(root, "Bed", _box_mesh(Vector3(w * 0.7, 0.03, w * 0.5), wood), Vector3(0, 0.16, 0))
	_part(root, "Paper", _box_mesh(Vector3(w * 0.5, 0.012, w * 0.36), paper), Vector3(0, 0.182, 0))
	_part(root, "Platen", _box_mesh(Vector3(w * 0.6, 0.05, w * 0.42), iron), Vector3(0, 0.3, 0))
	_part(root, "PostL", _box_mesh(Vector3(0.05, 0.5, 0.05), wood), Vector3(-w * 0.42, 0.28, 0))
	_part(root, "PostR", _box_mesh(Vector3(0.05, 0.5, 0.05), wood), Vector3(w * 0.42, 0.28, 0))
	_part(root, "Head", _box_mesh(Vector3(w, 0.07, w * 0.4), wood), Vector3(0, 0.56, 0))
	_part(root, "Screw", _cyl_mesh(0.03, 0.03, 0.22, iron), Vector3(0, 0.44, 0))
	_part(root, "Handle", _cyl_mesh(0.012, 0.012, w * 0.8, iron), Vector3(0, 0.5, 0), Vector3(0, 0, deg_to_rad(90)))
	_part(root, "HandleKnobL", _sphere_mesh(0.022, iron), Vector3(-w * 0.4, 0.5, 0))
	_part(root, "HandleKnobR", _sphere_mesh(0.022, iron), Vector3(w * 0.4, 0.5, 0))
	return root


## Ferman rahlesi: X ayak + gaga + rahle tahtasi + kitaba dayanak.
static func _proc_lectern(target: Vector3) -> Node3D:
	var h := 0.9 if target.y <= 0.01 else target.y
	var wood := _slot_material("walnut_panel_dark", Color("#3E2A1A"), 0.55)
	var brass := _slot_material("brass_antique", Color("#8A6D3B"), 0.35, 0.85)
	var root := Node3D.new()
	root.name = "ProcLectern"
	_part(root, "Foot", _cyl_mesh(0.2, 0.24, 0.04, wood), Vector3(0, 0.02, 0))
	_part(root, "LegA", _box_mesh(Vector3(0.05, h * 0.78, 0.05), wood), Vector3(-0.09, h * 0.39, 0.05), Vector3(deg_to_rad(8), 0, deg_to_rad(6)))
	_part(root, "LegB", _box_mesh(Vector3(0.05, h * 0.78, 0.05), wood), Vector3(0.09, h * 0.39, -0.05), Vector3(deg_to_rad(8), 0, deg_to_rad(-6)))
	_part(root, "Cross", _box_mesh(Vector3(0.26, 0.035, 0.035), wood), Vector3(0, h * 0.42, 0))
	_part(root, "Neck", _cyl_mesh(0.035, 0.04, 0.12, brass), Vector3(0, h * 0.76, 0))
	var desk := _part(root, "DeskTop", _box_mesh(Vector3(0.44, 0.028, 0.34), wood), Vector3(0, h * 0.9, -0.02), Vector3(deg_to_rad(-28), 0, 0))
	desk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_part(root, "Lip", _box_mesh(Vector3(0.44, 0.05, 0.02), brass), Vector3(0, h * 0.86, 0.13), Vector3(deg_to_rad(-28), 0, 0))
	_part(root, "TopRail", _box_mesh(Vector3(0.44, 0.03, 0.03), brass), Vector3(0, h * 0.97, -0.13), Vector3(deg_to_rad(-28), 0, 0))
	_add_box_collision(root, Vector3(0.5, h, 0.5))
	return root


## Şahi topu maketi: namlu + kama + tekerlekli arabali.
static func _proc_cannon(target: Vector3) -> Node3D:
	var L := 0.9 if target.z <= 0.01 else maxf(target.z, 0.5)
	var bronze := _slot_material("brass_antique", Color("#8A6D3B"), 0.35, 0.9)
	var wood := _slot_material("walnut_panel_dark", Color("#3E2A1A"), 0.6)
	var root := Node3D.new()
	root.name = "ProcCannon"
	_part(root, "Barrel", _cyl_mesh(0.055, 0.085, L * 0.8, bronze), Vector3(0, 0.2, -L * 0.06), Vector3(deg_to_rad(90), 0, 0))
	_part(root, "Muzzle", _cyl_mesh(0.075, 0.07, 0.05, bronze), Vector3(0, 0.2, -L * 0.48), Vector3(deg_to_rad(90), 0, 0))
	_part(root, "ReinforceRing", _torus_mesh(0.075, 0.09, bronze), Vector3(0, 0.2, -L * 0.24), Vector3(deg_to_rad(90), 0, 0))
	_part(root, "Cascabel", _sphere_mesh(0.05, bronze), Vector3(0, 0.2, L * 0.34))
	_part(root, "CarriageL", _box_mesh(Vector3(0.05, 0.16, L * 0.6), wood), Vector3(-0.13, 0.1, 0))
	_part(root, "CarriageR", _box_mesh(Vector3(0.05, 0.16, L * 0.6), wood), Vector3(0.13, 0.1, 0))
	_part(root, "Cheek", _box_mesh(Vector3(0.28, 0.06, L * 0.5), wood), Vector3(0, 0.16, 0.04))
	for i in range(4):
		var wx := -0.19 if i % 2 == 0 else 0.19
		var wz := -L * 0.18 if i < 2 else L * 0.18
		_part(root, "Wheel_%d" % i, _torus_mesh(0.06, 0.09, wood), Vector3(wx, 0.09, wz), Vector3(0, deg_to_rad(90), 0))
	return root


## Usturlap: disk + alidada + pimli kure + aski halkasi.
static func _proc_astrolabe(target: Vector3) -> Node3D:
	var d := 0.24 if target.x <= 0.01 else target.x
	var brass := _slot_material("brass_antique", Color("#8A6D3B"), 0.3, 0.95)
	var dark := _slot_material("iron_blackened", Color("#2A2A2E"), 0.45, 0.6)
	var root := Node3D.new()
	root.name = "ProcAstrolabe"
	_part(root, "Stand", _cyl_mesh(0.09, 0.12, 0.03, dark), Vector3(0, 0.015, 0))
	_part(root, "StandArm", _box_mesh(Vector3(0.03, d * 0.7, 0.03), dark), Vector3(0, d * 0.36, 0.06))
	_part(root, "BasePlate", _cyl_mesh(d * 0.5, d * 0.52, 0.012, brass), Vector3(0, d * 0.72, 0), Vector3(deg_to_rad(90), 0, 0))
	_part(root, "MaterDisk", _torus_mesh(d * 0.4, d * 0.5, brass), Vector3(0, d * 0.72, 0.004), Vector3(deg_to_rad(90), 0, 0))
	_part(root, "ReteRing", _torus_mesh(d * 0.26, d * 0.32, brass), Vector3(0.01, d * 0.74, 0.012), Vector3(deg_to_rad(90), 0, deg_to_rad(24)))
	_part(root, "Rule", _box_mesh(Vector3(d * 0.9, 0.014, 0.006), brass), Vector3(0, d * 0.72, 0.02), Vector3(0, 0, deg_to_rad(30)))
	_part(root, "Pin", _sphere_mesh(0.016, brass), Vector3(0, d * 0.72, 0.028))
	_part(root, "Shackle", _torus_mesh(0.014, 0.024, brass), Vector3(0, d * 0.72 + d * 0.52, 0), Vector3(deg_to_rad(90), 0, 0))
	return root


## Kitap yigini (kapak + sayfa bloklari, hafif daginik).
static func _proc_book_stack(target: Vector3) -> Node3D:
	var w := 0.3 if target.x <= 0.01 else target.x
	var root := Node3D.new()
	root.name = "ProcBookStack"
	var rng := RandomNumberGenerator.new()
	rng.seed = 20240117
	var covers: Array[Color] = [
		# Gemini tur 3 (madde 2): ilk kapak (kirmizi) nis gorselinde "kirmizi
		# zemin yamasi" gibi okunuyordu; kapaklar soluk musevi tonlara cekildi.
		Color("#4A342A"), Color("#2E3A4A"), Color("#3C4A38"),
		Color("#57431F"), Color("#3E3144"),
	]
	var y := 0.0
	# Gemini tur 4 (madde 11): yiginin kapaklari da uretilmis sirt atlasindan
	# hucre giyer (kapakta baslik levhasi, kenarda sayfa dokusu okunur).
	var atlas := book_spine_atlas()
	for i in range(4):
		var t := 0.032 + rng.randf() * 0.018
		var cw := w * (0.86 + rng.randf() * 0.14)
		var cd := w * 0.66 * (0.9 + rng.randf() * 0.16)
		var cover_mat := StandardMaterial3D.new()
		cover_mat.albedo_color = covers[i % covers.size()] * Color(1.25, 1.22, 1.18)
		cover_mat.albedo_texture = atlas
		cover_mat.uv1_triplanar = false
		cover_mat.uv1_world_triplanar = false
		cover_mat.uv1_scale = Vector3(0.125, 0.125, 1)
		cover_mat.uv1_offset = Vector3(float(i * 2 % 8) / 8.0, 0.375, 0)
		cover_mat.roughness = 0.82
		cover_mat.metallic_specular = 0.16
		_part(root, "Book_%d" % i, _box_mesh(Vector3(cw, t, cd), cover_mat),
			Vector3(rng.randf_range(-0.012, 0.012), y + t * 0.5, rng.randf_range(-0.01, 0.01)),
			Vector3(0, deg_to_rad(rng.randf_range(-4.0, 4.0)), 0))
		var page_mat := StandardMaterial3D.new()
		page_mat.albedo_color = Color(1.1, 1.06, 1.0)
		page_mat.albedo_texture = atlas
		page_mat.uv1_triplanar = false
		page_mat.uv1_world_triplanar = false
		page_mat.uv1_scale = Vector3(0.25, 0.25, 1)
		page_mat.uv1_offset = Vector3(0.0, 0.75, 0)
		page_mat.roughness = 0.9
		page_mat.metallic_specular = 0.1
		_part(root, "Pages_%d" % i, _box_mesh(Vector3(cw * 0.94, t * 0.72, cd * 0.9), page_mat),
			Vector3(0, y + t * 0.5, 0), Vector3(0, deg_to_rad(rng.randf_range(-9.0, 9.0)), 0))
		y += t
	return root


## Plansiz kalan eser kaideleri icin secimsiz muzze nesnesi:
## serili kumas + sandik + pirinç vazo + kitap (tek kutu degil).
static func _proc_relic(target: Vector3) -> Node3D:
	var w := 0.7 if target.x <= 0.01 else maxf(target.x, 0.4)
	var wood := _slot_material("walnut_panel_dark", Color("#3E2A1A"), 0.6)
	var brass := _slot_material("brass_antique", Color("#8A6D3B"), 0.34, 0.9)
	# Gemini tur 3 (madde 2): serili kumas parlak kirmizi yerine soluk tuil.
	var cloth := _slot_material("pillow_damask", Color("#5A3A32"), 0.8)
	var root := Node3D.new()
	root.name = "ProcRelic"
	_part(root, "Cloth", _box_mesh(Vector3(w * 0.94, 0.02, w * 0.88), cloth), Vector3(0, 0.01, 0))
	_part(root, "Chest", _box_mesh(Vector3(w * 0.6, 0.2, w * 0.4), wood), Vector3(-w * 0.12, 0.12, 0))
	_part(root, "Lid", _box_mesh(Vector3(w * 0.64, 0.06, w * 0.44), wood), Vector3(-w * 0.12, 0.25, 0))
	_part(root, "BandFront", _box_mesh(Vector3(w * 0.64, 0.03, 0.02), brass), Vector3(-w * 0.12, 0.18, w * 0.21))
	_part(root, "Lock", _box_mesh(Vector3(0.05, 0.07, 0.02), brass), Vector3(-w * 0.12, 0.22, w * 0.225))
	_part(root, "Vase", _cyl_mesh(0.05, 0.075, 0.2, brass), Vector3(w * 0.28, 0.12, 0.02))
	_part(root, "VaseNeck", _cyl_mesh(0.028, 0.05, 0.06, brass), Vector3(w * 0.28, 0.25, 0.02))
	_part(root, "VaseMouth", _torus_mesh(0.024, 0.036, brass), Vector3(w * 0.28, 0.283, 0.02),
		Vector3(deg_to_rad(90), 0, 0))
	var books := _proc_book_stack(Vector3(w * 0.44, 0, 0))
	books.position = Vector3(w * 0.05, 0.02, -w * 0.3)
	books.rotation.y = deg_to_rad(14.0)
	root.add_child(books)
	return root


static func _torus_mesh(inner: float, outer: float, mat: Material) -> TorusMesh:
	var t := TorusMesh.new()
	t.inner_radius = maxf(inner, 0.002)
	t.outer_radius = maxf(outer, t.inner_radius + 0.004)
	t.rings = 12
	t.ring_segments = 24
	t.material = mat
	return t


## Modelin altina basit kutu carpisma ekler (zemin 0'dan).
static func _add_box_collision(root: Node3D, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.name = "ProcCollision"
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(maxf(size.x, 0.05), maxf(size.y, 0.05), maxf(size.z, 0.05))
	cs.shape = box
	cs.position = Vector3(0, size.y * 0.5, 0)
	body.add_child(cs)
	root.add_child(body)


## Kitaplik modelinin raflarina prosedurel kitap dizer.
## cfg: {levels:[y...], inner:[genislik, derinlik], book_h:[min,max], depth}
static func add_book_rows(host: Node3D, cfg: Dictionary, scale: float, max_span: float = 0.0) -> void:
	var levels: Variant = cfg.get("levels", [])
	if not (levels is Array) or (levels as Array).is_empty():
		return
	var inner: Array = cfg.get("inner", [1.6, 0.4]) as Array
	var span := float(inner[0]) * scale
	if max_span > 0.3:
		span = minf(span, max_span)
	var depth := float(cfg.get("depth", 0.26)) * scale
	# Gemini tur 1 (madde 5): kitaplar rafin genisligine tam yayildigi icin kenar
	# panelleri kesiyor, onlari da asamadi. Iki yanda birer kademelik pay birakilir
	# ve dizi geriye alinir (sertisler raf agzindan hafice icida durur).
	var inset := 0.055 * scale
	var back_z := -0.035 * scale
	var bh: Array = cfg.get("book_h", [0.2, 0.3]) as Array
	var rows := Node3D.new()
	rows.name = "BookRows"
	host.add_child(rows)
	var rng := RandomNumberGenerator.new()
	# Her kitaplik farkli dizilsin: eskiden tohum sabitti (777), uic kitaplilardaki
	# kitaplar birebir ayni renkte/boyda diziliyordu (Gemini tur 1, madde 4).
	rng.seed = 777 + host.get_path().hash() % 65521
	# Raf araligindan yuksek kitap dikilmesin: bir ust raftahta mesafesi ust sinir.
	var sorted_levels: Array = []
	sorted_levels.append_array(levels as Array)
	sorted_levels.sort()
	var level_count: int = sorted_levels.size()
	# Gemini tur 4 (madde 11): kitaplar "yazisiz duz kutu" duvari gibi
	# okunuyordu; ustelik her kitap ayri BoxMesh + ayri StandardMaterial3D
	# idi (raf basina ~200 materyal / ~200 draw call). Artik:
	#  - 1024x1024 uretilmis deri SIPATLASI (8x8 hucre: deri sirt + altin
	#    bantlar + baslik levhasi / sayfa kenari / yipranmis sirt),
	#  - 12 ortak materyal (hucre secimi uv1_offset ile),
	#  - her kitap bir MultiMesh ornegi -> raf basina ~12 draw call.
	var atlas := book_spine_atlas()
	var mats: Array[StandardMaterial3D] = _book_materials(atlas)
	var inst: Array[Array] = []
	for v in range(mats.size()):
		inst.append([])
	var ci := 0
	for li in range(level_count):
		var lvl: Variant = sorted_levels[li]
		var y := float(lvl) * scale
		# Raf araligi kadar kitaptan yukarisi ust tahtaya batar (Gemini tur 1,
		# madde 4: "kitaplar raf araligina uyuyor mu").
		var gap := float(bh[1]) * scale
		if li + 1 < level_count:
			gap = (float(sorted_levels[li + 1]) - float(lvl)) * scale - 0.035 * scale
		var hmax: float = maxf(0.05, minf(float(bh[1]) * scale, gap))
		var hmin: float = minf(float(bh[0]) * scale, hmax * 0.72)
		var x := -span * 0.5 + inset
		while x < span * 0.5 - inset - 0.06:
			var bw := rng.randf_range(0.028, 0.062)
			if x + bw > span * 0.5 - inset:
				break
			var bhgt := rng.randf_range(hmin, hmax)
			var lean := rng.randf() < 0.12
			if lean:
				bw *= 0.7
			# Sayfa kenari ceken kitaplar atlasin "sayfa" satirindan secilir
			# (Gemini tur 2, madde 5: derinlik farkiyle sirtlar kabariktir).
			var page_edge := rng.randf() < 0.14
			# Varyant araligi MATERYAL sayisiyla sinirli olmali (12): 0-7 deri
			# sirt, 8-11 sayfa kenari. Eskiden 0-7 + 8 = 8-15 uretiyordu ve
			# 12-15 icin `inst[variant]` "Out of bounds" hatasi verip o
			# kitaplari dusuruyordu (raflarda eksik kitap).
			var variant: int = rng.randi_range(0, 7)
			if page_edge:
				variant = rng.randi_range(8, 11)
			var bdep := depth * rng.randf_range(0.72, 1.0)
			var pos := Vector3(x + bw * 0.5, y + bhgt * 0.5, back_z + (bdep - depth) * 0.5)
			var basis := Basis.IDENTITY.scaled(Vector3(bw, bhgt, bdep))
			if lean:
				basis = Basis(Vector3(0, 0, 1), deg_to_rad(rng.randf_range(7.0, 13.0))) * basis
			inst[variant].append(Transform3D(basis, pos))
			x += bw + rng.randf_range(0.002, 0.009)
			ci += 1
			if ci % 9 == 0 and rng.randf() < 0.5:
				x += rng.randf_range(0.03, 0.09)
	# Birim kutu mesh'i tum varyantlarda paylasilir; olcek ornek transformunda.
	var unit := BoxMesh.new()
	unit.size = Vector3(1, 1, 1)
	for v in range(mats.size()):
		var list: Array = inst[v]
		if list.is_empty():
			continue
		var mm := MultiMesh.new()
		# Godot 4'te mesh, MultiMesh'in ozelligidir; MultiMeshInstance3D'de
		# boyle bir `mesh` ozelligi YOK. `mmi.mesh = ...` atamasi "Invalid set
		# index 'mesh'" hatasi verip kitaplarin HIC cizilmemesine yol aciyordu.
		mm.mesh = unit
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = false
		mm.use_custom_data = false
		mm.instance_count = list.size()
		for i in range(list.size()):
			mm.set_instance_transform(i, list[i] as Transform3D)
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "BookMesh_%d" % v
		mmi.multimesh = mm
		mmi.material_override = mats[v]
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		rows.add_child(mmi)
	return


# ---------------------------------------------------------------------------
# Kitap sirt atlasi (Gemini tur 4, madde 11)
# ---------------------------------------------------------------------------

static var _atlas_tex: Texture2D = null
static var _book_mats: Array[StandardMaterial3D] = []

const ATLAS_PATH := "res://assets/library/textures_extra/book_spines_atlas.png"
const ATLAS_CELLS := 8
const ATLAS_CELL_PX := 128

## 1024x1024 deri kitap sirt atlasini dondurur. Once diskteki PNG denenir;
## yoksa bellekte uretilip diske yazilir. Prosedurel uretildigi icin .import
## dosyasi gerekmez: dosya dogrudan okunup ImageTexture'a cevrilir.
static func book_spine_atlas() -> Texture2D:
	if _atlas_tex != null:
		return _atlas_tex
	var gp := ProjectSettings.globalize_path(ATLAS_PATH)
	var img: Image = null
	if FileAccess.file_exists(gp):
		img = Image.load_from_file(gp)
	if img == null:
		img = _gen_spine_atlas()
		var dir := gp.get_base_dir()
		# Dizin repoya girmez (uretilmis doku); yoksa acilir, boylece atlas
		# bir kez yazilir ve sonraki acilislarda diskten okunur.
		if not DirAccess.dir_exists_absolute(dir):
			DirAccess.make_dir_recursive_absolute(dir)
		img.save_png(gp)
	# Mipmap sart: raflar uzaktan bakinca sirt dokusu olmadan titriyor
	# (moire). ImageTexture.create_from_image mipmap URETMEDIGI icin elle.
	if not img.has_mipmaps():
		img.generate_mipmaps()
	_atlas_tex = ImageTexture.create_from_image(img)
	return _atlas_tex


## Atlas 8x8 hucre: 0-5 ve 7. satirlar deri sirilar (altin bantli, baslik
## levhali), 6. satir sayfa kenarlari.
static func _gen_spine_atlas() -> Image:
	var n := ATLAS_CELLS * ATLAS_CELL_PX
	var img := Image.create(n, n, false, Image.FORMAT_RGB8)
	img.fill(Color("#2A2118"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 20251222
	var leathers: Array[Color] = [
		Color("#4E241E"), Color("#26364C"), Color("#3A4A30"), Color("#6B5326"),
		Color("#57324A"), Color("#2E4A47"), Color("#6B3A2A"), Color("#3B3B44"),
		Color("#5A2F22"), Color("#233043"), Color("#42402C"), Color("#4A2233"),
	]
	var gold := Color("#B99247")
	for row in range(ATLAS_CELLS):
		for col in range(ATLAS_CELLS):
			var ox := col * ATLAS_CELL_PX
			var oy := row * ATLAS_CELL_PX
			var base: Color
			if row == 6:
				base = Color("#C9B98F").lerp(Color("#E4D8B4"), rng.randf())
			elif row == 7:
				base = leathers[(col + row) % leathers.size()].darkened(0.35)
			else:
				base = leathers[(col + row * 3) % leathers.size()].lightened(rng.randf_range(-0.08, 0.14))
			img.fill_rect(Rect2i(ox, oy, ATLAS_CELL_PX, ATLAS_CELL_PX), base)
			if row == 6:
				# Sayfa kenari: dikey yaprak cizgileri.
				var lx := 2
				while lx < ATLAS_CELL_PX - 2:
					var shade := base.darkened(rng.randf_range(0.05, 0.3))
					img.fill_rect(Rect2i(ox + lx, oy + 4, 1, ATLAS_CELL_PX - 8), shade)
					lx += 2 + rng.randi_range(0, 2)
				continue
			# Deri sirt: ust/alt altin bantlar + baslik levhasi.
			var band_h := 4 + rng.randi_range(0, 5)
			for band_y in [12, 24, ATLAS_CELL_PX - 30, ATLAS_CELL_PX - 18]:
				img.fill_rect(Rect2i(ox + 4, oy + int(band_y), ATLAS_CELL_PX - 8, band_h),
					gold.lightened(rng.randf_range(-0.1, 0.15)))
			var ty := ATLAS_CELL_PX / 2 - 22
			img.fill_rect(Rect2i(ox + 12, oy + ty, ATLAS_CELL_PX - 24, 44), base.darkened(0.45))
			img.fill_rect(Rect2i(ox + 14, oy + ty + 2, ATLAS_CELL_PX - 28, 40), gold.darkened(0.25))
			# Baslik satirlari (okuma hissi icin ince koyu cizgiler).
			for t in range(3):
				img.fill_rect(Rect2i(ox + 24, oy + ty + 10 + t * 11, ATLAS_CELL_PX - 48, 3),
					base.darkened(0.6))
			# Yipranma: kenarlar koyulasir + acik lekeler.
			img.fill_rect(Rect2i(ox, oy, 5, ATLAS_CELL_PX), base.darkened(0.45))
			img.fill_rect(Rect2i(ox + ATLAS_CELL_PX - 5, oy, 5, ATLAS_CELL_PX), base.darkened(0.4))
			for s in range(6):
				var sw := rng.randi_range(3, 18)
				var speck := base.lightened(rng.randf_range(0.04, 0.12))
				img.fill_rect(Rect2i(ox + rng.randi_range(6, ATLAS_CELL_PX - 10),
					oy + rng.randi_range(6, ATLAS_CELL_PX - 10), sw, 2), speck)
	return img


## Kitap materyalleri: 0-7 deri sirt, 8-11 sayfa kenari. Hucre secimi
## uv1_scale/uv1_offset ile atlas uzerinde yapilir (triplanar KAPALI).
static func _book_materials(atlas: Texture2D) -> Array[StandardMaterial3D]:
	if not _book_mats.is_empty():
		return _book_mats
	var tints: Array[Color] = [
		Color(1.0, 0.98, 0.96), Color(0.85, 0.84, 0.84), Color(1.12, 1.08, 1.0),
		Color(0.72, 0.72, 0.74), Color(1.05, 0.95, 0.86), Color(0.9, 0.92, 1.0),
		Color(1.1, 1.02, 0.9), Color(0.66, 0.62, 0.6),
	]
	for v in range(12):
		var m := StandardMaterial3D.new()
		m.albedo_texture = atlas
		m.uv1_triplanar = false
		m.uv1_world_triplanar = false
		var col: int = v % ATLAS_CELLS
		var row: int = 3 + int(v / ATLAS_CELLS) if v < 8 else 6
		m.uv1_scale = Vector3(1.0 / ATLAS_CELLS, 1.0 / ATLAS_CELLS, 1.0)
		m.uv1_offset = Vector3(float(col) / ATLAS_CELLS, float(row) / ATLAS_CELLS, 0.0)
		m.roughness = 0.82
		m.metallic = 0.0
		m.metallic_specular = 0.16
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		m.albedo_color = tints[col]
		_book_mats.append(m)
	return _book_mats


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
