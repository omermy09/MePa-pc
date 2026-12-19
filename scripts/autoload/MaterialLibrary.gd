extends Node
## MaterialLibrary (Autoload)
##
## PBR manifesti yalnızca res://assets/library/textures/ altından yüklenir.
## Manifest yolları bu köke göreli olmalıdır; kök dışına çıkan ve başka
## res:// alanlarına işaret eden yollar güvenli şekilde reddedilir.
## Kitap ciltleri leather_cognac/leather_espresso kullanır; sayfa kenarları
## için kitap dokusu yerine sade krem fallback materyali vardır.

const MANIFEST_PATH := "res://assets/library/textures/textures_manifest.json"
const TEXTURES_BASE := "res://assets/library/textures/"

## wall_wooden_planks normal Y kanali ters cevrilecek mi? (Ayarlar menusu)
var invert_normal_y: bool = false

var _cache: Dictionary = {}
var _manifest: Dictionary = {}
var _manifest_loaded: bool = false
var _normal_flip_cache: Dictionary = {}

const KNOWN_SLOTS: Array[String] = [
	"wall_wooden_planks", "walnut_panel_dark", "walnut_tabletop",
	"wood_floor_parquet", "plaster_vault_warm", "slate_stone_fireplace",
	"leather_cognac", "leather_espresso", "rug_persian",
	"corridor_carpet_runner", "curtain_taupe", "pillow_damask",
	"brass_antique", "iron_blackened", "gilt_frame", "sandstone_kurulus",
	"iznik_tile", "marble_cream_baroque", "marble_dark_bronze",
	"emerald_plaster_late", "book_page_cream",
	"pedestal_marble", "pedestal_bronze", "glass_window", "parchment",
	"backdrop_sky", "backdrop_trees", "lamp_shade", "candle_bulb",
]

const FALLBACK_COLORS: Dictionary = {
	"wall_wooden_planks": Color("#6B4A2F"),
	"walnut_panel_dark": Color("#3E2A1A"),
	"walnut_tabletop": Color("#5A3D22"),
	"wood_floor_parquet": Color("#7A5A38"),
	"plaster_vault_warm": Color("#C9B99A"),
	"slate_stone_fireplace": Color("#4A4440"),
	"leather_cognac": Color("#8B5A2B"),
	"leather_espresso": Color("#4A2E1B"),
	"rug_persian": Color("#7A2E2E"),
	"corridor_carpet_runner": Color("#8B2323"),
	"curtain_taupe": Color("#5B4F43"),
	"pillow_damask": Color("#9A3B3B"),
	"brass_antique": Color("#8A6D3B"),
	"iron_blackened": Color("#2A2A2E"),
	"gilt_frame": Color("#B8963E"),
	"sandstone_kurulus": Color("#B8A078"),
	"iznik_tile": Color("#2E6B7A"),
	"marble_cream_baroque": Color("#E8E0D0"),
	"marble_dark_bronze": Color("#3A3630"),
	"emerald_plaster_late": Color("#203B34"),
	"book_page_cream": Color("#D8C9A8"),
	"pedestal_marble": Color("#D8D2C4"),
	"pedestal_bronze": Color("#4A4038"),
	"glass_window": Color(0.08, 0.12, 0.18, 0.28),
	"parchment": Color("#D8C9A8"),
	"backdrop_sky": Color("#16294A"),
	"backdrop_trees": Color("#0A1018"),
	"lamp_shade": Color("#FFB562"),
	"candle_bulb": Color("#FFC978"),
}


func _ready() -> void:
	load_manifest()


func load_manifest() -> void:
	_manifest.clear()
	_manifest_loaded = false
	if not FileAccess.file_exists(MANIFEST_PATH):
		# Senaryo A: manifest yok -> temiz fallback modu. Hata yok.
		print("[MaterialLibrary] Manifest bulunamadi, fallback modunda calisiliyor: ", MANIFEST_PATH)
		return
	var f := FileAccess.open(MANIFEST_PATH, FileAccess.READ)
	if f == null:
		print("[MaterialLibrary] Manifest acilamadi, fallback modu.")
		return
	var text := f.get_as_text()
	f.close()
	var parsed: Variant = JSON.parse_string(text)
	if parsed == null:
		print("[MaterialLibrary] Manifest JSON bozuk, fallback modu.")
		return
	_manifest = _normalize_manifest(parsed)
	_manifest_loaded = true
	print("[MaterialLibrary] Manifest yuklendi: ", _manifest.size(), " slot.")


func _normalize_manifest(parsed: Variant) -> Dictionary:
	var out: Dictionary = {}
	if parsed is Dictionary:
		var d: Dictionary = parsed as Dictionary
		if d.has("textures") and d["textures"] is Dictionary:
			d = d["textures"] as Dictionary
		elif d.has("slots"):
			var slots: Variant = d["slots"]
			if slots is Dictionary:
				d = slots as Dictionary
			elif slots is Array:
				for item in slots as Array:
					if item is Dictionary:
						var e: Dictionary = item as Dictionary
						var slot_name: String = String(e.get("slot", e.get("name", "")))
						if not slot_name.is_empty():
							out[slot_name] = e
				return out
		for key in d.keys():
			out[String(key)] = d[key]
	elif parsed is Array:
		for item in (parsed as Array):
			if item is Dictionary:
				var e: Dictionary = item as Dictionary
				var slot_name: String = String(e.get("name", e.get("slot", "")))
				if not slot_name.is_empty():
					out[slot_name] = e
	return out


func is_manifest_loaded() -> bool:
	return _manifest_loaded


func list_slots() -> Array:
	var slots: Array = []
	for s in KNOWN_SLOTS:
		slots.append(s)
	for k in _manifest.keys():
		if not slots.has(k):
			slots.append(k)
	return slots


func has_real_textures(slot: String) -> bool:
	if not _manifest.has(slot):
		return false
	var entry: Variant = _manifest[slot]
	if entry is String:
		return _load_texture(String(entry)) != null
	if entry is Dictionary:
		var e: Dictionary = entry as Dictionary
		return _first_texture(e, ["albedo", "albedo_path", "albedo_file", "diffuse", "map"]) != null
	return false


func get_material(slot: String) -> StandardMaterial3D:
	if _cache.has(slot):
		return _cache[slot] as StandardMaterial3D
	var mat: StandardMaterial3D
	if _manifest.has(slot):
		mat = _build_from_entry(slot, _manifest[slot])
	else:
		mat = _fallback_material(slot)
	_cache[slot] = mat
	return mat


func get_fallback_color(slot: String) -> Color:
	if FALLBACK_COLORS.has(slot):
		return Color(FALLBACK_COLORS[slot])
	return Color("#8A7A66")


func set_invert_normal_y(value: bool) -> void:
	invert_normal_y = value
	_normal_flip_cache.clear()
	_cache.clear()


func refresh_current_scene() -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	_apply_to_tree(scene)


func apply_slot_to_mesh(mi: MeshInstance3D, slot: String) -> void:
	if mi != null:
		mi.material_override = get_material(slot)


func _apply_to_tree(node: Node) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.has_meta("pbr_slot"):
			mi.material_override = get_material(String(mi.get_meta("pbr_slot")))
	for child in node.get_children():
		_apply_to_tree(child)


# ---------------------------------------------------------------------------
# Materyal uretimi
# ---------------------------------------------------------------------------

func _build_from_entry(slot: String, entry: Variant) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = get_fallback_color(slot)
	if entry is String:
		var tex := _load_texture(String(entry))
		if tex != null:
			mat.albedo_texture = tex
	elif entry is Dictionary:
		var e: Dictionary = entry as Dictionary
		var albedo: Texture2D = _first_texture(e, ["albedo", "albedo_path", "albedo_file", "diffuse", "map"])
		if albedo != null:
			mat.albedo_texture = albedo
		var normal: Texture2D = _first_texture(e, ["normal", "normal_path", "normal_map", "normal_file", "normal_gl"])
		if normal != null:
			mat.normal_enabled = true
			mat.normal_texture = normal
		var rough: Texture2D = _first_texture(e, ["roughness", "roughness_path", "roughness_map"])
		if rough != null:
			mat.roughness_texture = rough
		var metal: Texture2D = _first_texture(e, ["metallic", "metallic_path", "metalness", "metallic_map"])
		if metal != null:
			mat.metallic_texture = metal
		if e.has("albedo_color_tint"):
			var tint: Color = _parse_color(e["albedo_color_tint"])
			if tint.a > 0.0:
				mat.albedo_color = tint
	_apply_slot_rules(mat, slot)
	return mat


func _fallback_material(slot: String) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = get_fallback_color(slot)
	_apply_slot_rules(mat, slot)
	if slot == "glass_window":
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.roughness = 0.05
		mat.metallic = 0.10
	elif slot == "backdrop_sky" or slot == "backdrop_trees":
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	elif slot == "lamp_shade":
		mat.emission_enabled = true
		mat.emission = Color("#FFB562")
		mat.emission_energy_multiplier = 1.5
	elif slot == "candle_bulb":
		mat.emission_enabled = true
		mat.emission = Color("#FFC978")
		mat.emission_energy_multiplier = 2.0
	elif slot == "book_page_cream":
		# Sayfa kenarı: sade, düz krem mat; prosedürel bump/doku yok.
		mat.roughness = 0.88
	else:
		# NoiseTexture2D bump fallback (ince yuzey varyasyonu).
		var noise_tex := _make_noise_bump()
		if noise_tex != null:
			mat.normal_enabled = true
			mat.normal_scale = 0.25
			mat.normal_texture = noise_tex
	return mat


func _apply_slot_rules(mat: StandardMaterial3D, slot: String) -> void:
	# Varsayilan: mimari yuzeylerde world triplanar (uzama onlenir).
	var planar: bool = slot in ["rug_persian", "corridor_carpet_runner", "iznik_tile", "parchment", "glass_window", "backdrop_sky", "backdrop_trees"]
	if not planar:
		mat.uv1_triplanar = true
		mat.uv1_world_triplanar = true
		mat.uv1_scale = Vector3(0.6, 0.6, 0.6)
	match slot:
		"wall_wooden_planks":
			mat.normal_enabled = true
			mat.normal_scale = 0.90
			mat.roughness = 0.65
			mat.uv1_scale = Vector3(0.62, 0.62, 0.62)
		"walnut_panel_dark":
			mat.roughness = 0.47
			mat.uv1_scale = Vector3(0.58, 0.58, 0.58)
		"walnut_tabletop":
			mat.roughness = 0.33
			mat.clearcoat_enabled = true
			mat.clearcoat = 0.48
			mat.clearcoat_roughness = 0.25
		"wood_floor_parquet":
			mat.albedo_color = Color(0.62, 0.50, 0.42)
			mat.roughness = 0.41
			mat.clearcoat_enabled = true
			mat.clearcoat = 0.38
			mat.clearcoat_roughness = 0.32
			mat.uv1_scale = Vector3(0.66, 0.66, 0.66)
		"plaster_vault_warm":
			mat.roughness = 0.91
			mat.uv1_scale = Vector3(0.45, 0.45, 0.45)
		"slate_stone_fireplace":
			mat.normal_enabled = true
			mat.normal_scale = 1.15
			mat.roughness = 0.87
			mat.uv1_scale = Vector3(0.5, 0.5, 0.5)
		"leather_cognac", "leather_espresso":
			mat.roughness = 0.54
		"rug_persian":
			mat.uv1_scale = Vector3(1, 1, 1)
			mat.roughness = 0.92
			mat.metallic = 0.0
			mat.clearcoat_enabled = false
		"corridor_carpet_runner":
			mat.roughness = 0.92
			mat.metallic = 0.0
		"curtain_taupe":
			mat.albedo_color = Color(0.55, 0.48, 0.42)
			mat.roughness = 0.90
		"pillow_damask":
			mat.normal_enabled = false
			mat.roughness = 0.85
			mat.metallic = 0.0
		"brass_antique", "iron_blackened", "gilt_frame":
			mat.metallic = 0.92
			mat.roughness = 0.35
		"sandstone_kurulus":
			mat.normal_enabled = true
			mat.normal_scale = 1.05
			mat.roughness = 0.86
			mat.uv1_scale = Vector3(0.5, 0.5, 0.5)
		"iznik_tile":
			mat.roughness = 0.28
			mat.uv1_scale = Vector3(1, 1, 1)
		"marble_cream_baroque":
			mat.roughness = 0.33
		"marble_dark_bronze":
			mat.roughness = 0.30
		"emerald_plaster_late":
			mat.albedo_color = Color(0.55, 0.78, 0.62)
			mat.roughness = 0.88
		"book_page_cream":
			mat.albedo_color = Color("#D8C9A8")
			mat.roughness = 0.88
		"pedestal_marble":
			mat.roughness = 0.40
		"pedestal_bronze":
			mat.metallic = 0.60
			mat.roughness = 0.45
		"glass_window":
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.roughness = 0.05
			mat.metallic = 0.10
		"backdrop_sky", "backdrop_trees":
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		"lamp_shade":
			mat.emission_enabled = true
			mat.emission = Color("#FFB562")
			mat.emission_energy_multiplier = 1.5
		"candle_bulb":
			mat.emission_enabled = true
			mat.emission = Color("#FFC978")
			mat.emission_energy_multiplier = 2.0
		_:
			mat.roughness = 0.75


# ---------------------------------------------------------------------------
# Doku yukleme (guvenli)
# ---------------------------------------------------------------------------

func _first_texture(entry: Dictionary, keys: Array) -> Texture2D:
	for key in keys:
		if entry.has(key):
			var tex: Texture2D = _load_texture(String(entry[key]))
			if tex != null:
				return tex
	# Imported manifest records store maps under files, keyed by filename
	# (for example normal_gl.jpg), rather than direct albedo/normal fields.
	if entry.get("files") is Dictionary:
		var files: Dictionary = entry["files"] as Dictionary
		var candidates: Array[String] = []
		for key in keys:
			match String(key):
				"albedo", "albedo_path", "albedo_file", "diffuse", "map":
					candidates.append_array(["albedo.jpg", "albedo.png", "diffuse.jpg"])
				"normal", "normal_path", "normal_map", "normal_file", "normal_gl":
					candidates.append_array(["normal_gl.jpg", "normal.jpg", "normal.png"])
				"roughness", "roughness_path", "roughness_map":
					candidates.append_array(["roughness.jpg", "roughness.png"])
				"metallic", "metallic_path", "metalness", "metallic_map":
					candidates.append_array(["metallic.jpg", "metallic.png"])
		for filename in candidates:
			if files.has(filename):
				var tex: Texture2D = _load_texture(String(files[filename]))
				if tex != null:
					return tex
	return null


func _resolve_path(rel: String) -> String:
	var p := rel.strip_edges().replace("\\", "/")
	if p.is_empty():
		return ""
	if p.begins_with("res://"):
		if p.begins_with(TEXTURES_BASE) and not _path_escapes_texture_root(p.trim_prefix(TEXTURES_BASE)):
			return p
		push_warning("[MaterialLibrary] Doku yolu textures kökü dışında reddedildi: " + p)
		return ""
	if p.begins_with("user://") or p.begins_with("/") or p.contains("://"):
		push_warning("[MaterialLibrary] Manifest yolu göreli değil, reddedildi: " + p)
		return ""
	if _path_escapes_texture_root(p):
		push_warning("[MaterialLibrary] Doku yolu textures kökünün dışına çıkıyor: " + p)
		return ""
	return TEXTURES_BASE + p


func _path_escapes_texture_root(path: String) -> bool:
	for part in path.split("/"):
		if part == "..":
			return true
	return false


func _load_texture(rel: String) -> Texture2D:
	if rel.strip_edges() == "":
		return null
	var path := _resolve_path(rel)
	if path.is_empty():
		return null
	# 1) Import edilmis kaynak olarak dene.
	if ResourceLoader.exists(path):
		var res: Resource = ResourceLoader.load(path)
		if res is Texture2D:
			var imported: Texture2D = res as Texture2D
			if invert_normal_y and _looks_like_normal(rel):
				var imported_image: Image = imported.get_image()
				if imported_image != null:
					return ImageTexture.create_from_image(_flip_green_channel(imported_image, path))
			return imported
	# 2) Runtime fallback: Image.load_from_file.
	var global := ProjectSettings.globalize_path(path)
	if not FileAccess.file_exists(global):
		return null
	var img := Image.load_from_file(global)
	if img == null:
		return null
	if invert_normal_y and _looks_like_normal(rel):
		img = _flip_green_channel(img, path)
	if img == null:
		return null
	return ImageTexture.create_from_image(img)


func _looks_like_normal(rel: String) -> bool:
	var lower := rel.to_lower()
	return lower.contains("normal") or lower.contains("nrm") or lower.contains("bump")


func _flip_green_channel(img: Image, cache_key: String) -> Image:
	if _normal_flip_cache.has(cache_key):
		return _normal_flip_cache[cache_key] as Image
	var copy: Image = img.duplicate() as Image
	if copy == null:
		return img
	copy.convert(Image.FORMAT_RGBA8)
	var w := copy.get_width()
	var h := copy.get_height()
	for y in range(h):
		for x in range(w):
			var c := copy.get_pixel(x, y)
			c.g = 1.0 - c.g
			copy.set_pixel(x, y, c)
	_normal_flip_cache[cache_key] = copy
	return copy


func _make_noise_bump() -> NoiseTexture2D:
	var nt := NoiseTexture2D.new()
	nt.width = 256
	nt.height = 256
	nt.seamless = true
	var fn := FastNoiseLite.new()
	fn.noise_type = FastNoiseLite.TYPE_SIMPLEX
	fn.frequency = 0.04
	nt.noise = fn
	return nt


func _parse_color(value: Variant) -> Color:
	if value is Array:
		var channels: Array = value as Array
		if channels.size() >= 3:
			return Color(float(channels[0]), float(channels[1]), float(channels[2]), 1.0)
	var t: String = String(value).strip_edges()
	if t.is_empty():
		return Color.TRANSPARENT
	if t.begins_with("#"):
		return Color(t)
	if t.begins_with("Color(") or t.begins_with("Color "):
		var inner: String = t.trim_prefix("Color(").trim_suffix(")").trim_prefix("Color ").strip_edges()
		var parts: PackedStringArray = inner.split(",")
		if parts.size() >= 3:
			var r: float = float(parts[0].strip_edges())
			var g: float = float(parts[1].strip_edges())
			var b: float = float(parts[2].strip_edges())
			var a: float = 1.0
			if parts.size() >= 4:
				a = float(parts[3].strip_edges())
			return Color(r, g, b, a)
	return Color.TRANSPARENT
