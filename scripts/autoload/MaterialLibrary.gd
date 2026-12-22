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

## Slot -> doku kaynagi eslemesi. Bir slotun kendi dokusu sahnede kotu
## okunuyorsa, kutuphanedeki baska bir dokuya yonlendirilir (dosya indirme
## yok, mevcut varliklar yeniden kullanilir).
const TEXTURE_ALIAS: Dictionary = {
	# slate_floor -> sandstone_blocks_05: somine tasligi kirik cakamur gibi
	# duruyordu; dogramtas blogu gibi durmasi icin.
	"slate_stone_fireplace": "sandstone_kurulus",
}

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
	# Somine tasligi "slate_floor" dokusuyla cakamur/kiriktas gibi okunuyordu
	# (Gemini tur 1, madde 7). Ayni kutuphanedeki dogramtas blogu dokusuna
	# eslenir; slot kurallari (renk/olcek) yine somine kuralindan gelir.
	var tex_key: String = String(TEXTURE_ALIAS.get(slot, slot))
	if _manifest.has(tex_key):
		mat = _build_from_entry(slot, _manifest[tex_key])
	else:
		mat = _fallback_material(slot)
	_tune_common(mat)
	_cache[slot] = mat
	return mat


## Yuzey gurultusunu azaltan ortak ayarlar:
## - anizotropik filtre (egik bakislarda titreme/parilti),
## - dielektriklerde dusuk specular (isik noktalanmasi),
## - normal harita siddeti tavani (kabarta/golga kasintisi).
func _tune_common(mat: StandardMaterial3D) -> void:
	if mat == null:
		return
	if mat.albedo_texture != null:
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if mat.metallic < 0.3:
		mat.metallic_specular = minf(mat.metallic_specular, 0.28)
	else:
		mat.metallic_specular = minf(mat.metallic_specular, 0.60)
	if mat.normal_enabled:
		mat.normal_scale = clampf(mat.normal_scale, -0.6, 0.6)
		if mat.normal_texture != null:
			# Godot 4.2'de BaseMaterial3D.normal_texture_filter YOK (4.3
			# ozelligi). Duz atama her malzeme icin "Godot 3.x SpatialMaterial
			# remapped parameter not found" uyarisi uretiyordu (18 uyarı).
			# Yumusak ornekleme asagidaki ortak texture_filter ile aliniyor.
			pass


## Duzlem yuzeylerde (PlaneMesh) dokuyu metreye gore kareler: tek malzemenin
## 3 x 245 m yolluk ile 4.6 x 4.4 halida ayni anda dogru gorunmesi icin.
const PLANE_TILE_METERS: Dictionary = {
	"rug_persian": 2.4,
	"corridor_carpet_runner": 3.2,
}

## Kutu/CSG yuzeylerde (duvar, taslik, somine govdesi) UV0 yuzeye gore uzar;
## 2.6 x 2.5 m'lik taslikta doku 40 kat genisleyip "catlak/cizgi bulutu"
## gibi gorunuyordu. Gorunur ana yuze gore UV1 olcegi verilerek doku
## metrekare olcegi korunur (triplanar yerine: ayni gorunum ~10 kat ucuz).
const BOX_TILE_METERS: Dictionary = {
	# Gemini tur 2 (madde 3): olcek onerileri uv1_scale'in 0.5-0.85 kati
	# yani "basina dusen metre" buyur (daha iri blok / daha az tekrarlama).
	"wall_wooden_planks": 3.8,
	"walnut_panel_dark": 3.4,
	"walnut_tabletop": 1.8,
	"slate_stone_fireplace": 4.2,
	"plaster_vault_warm": 2.6,
	"sandstone_kurulus": 4.4,
	"marble_dark_bronze": 2.6,
	"marble_cream_baroque": 2.2,
	"iznik_tile": 1.2,
	"emerald_plaster_late": 2.6,
	"leather_espresso": 1.6,
	"leather_cognac": 1.6,
}

## Gemini tur 4 (madde 4/6): dunya-uzayi triplanar kalan mimari yuzeyler.
## Bunlarda mesh boyutuna gore UV1 olcegi URETILMEZ; tek sabit olcek kullanimi
## yan yana bloklarin deseninin devam etmesini saglar (somine tasinda derz
## gibi kesik desen + lambride moire koklu cozum).
const WORLD_TRIPLANAR_SLOTS: Array[String] = [
	"slate_stone_fireplace",
	"sandstone_kurulus",
	"walnut_panel_dark",
	"wall_wooden_planks",
]

var _scaled_mat_cache: Dictionary = {}

var _plane_mat_cache: Dictionary = {}


func _tiled_plane_material(slot: String, size: Vector2) -> StandardMaterial3D:
	var key := "%s|%.2f|%.2f" % [slot, size.x, size.y]
	if _plane_mat_cache.has(key):
		return _plane_mat_cache[key] as StandardMaterial3D
	var base: StandardMaterial3D = get_material(slot)
	if base == null:
		return null
	var m: StandardMaterial3D = base.duplicate() as StandardMaterial3D
	if m == null:
		return base
	var per := float(PLANE_TILE_METERS[slot])
	m.uv1_triplanar = false
	m.uv1_world_triplanar = false
	m.uv1_offset = Vector3(0, 0, 0)
	if slot == "rug_persian":
		# Gemini tur 2 (madde 4): halilar 3-4 bordur tekrariyla "serit serit"
		# ve nis yollugu 4 kare halinin yamasi gibi duruyordu.
		var longest := maxf(size.x, size.y)
		var shortest := minf(size.x, size.y)
		if shortest > 3.0:
			# Buyuk oda halisi ve nis yollugu: desen tek parca haritalanir.
			m.uv1_scale = Vector3(size.x / longest, size.y / longest, 1.0)
		elif longest / maxf(shortest, 0.01) > 1.8:
			# Yolluk: desen yalnızca uzun eksende tekrarlanir (kenar borduru
			# iki yanda da eksiksiz kalir).
			var rep := maxf(longest / 3.2, 1.0)
			if size.x > size.y:
				m.uv1_scale = Vector3(rep, 1.0, 1.0)
			else:
				m.uv1_scale = Vector3(1.0, rep, 1.0)
		else:
			m.uv1_scale = Vector3(maxf(size.x / per, 0.5), maxf(size.y / per, 0.5), 1.0)
	else:
		m.uv1_scale = Vector3(maxf(size.x / per, 0.5), maxf(size.y / per, 0.5), 1.0)
	_plane_mat_cache[key] = m
	return m


func get_fallback_color(slot: String) -> Color:
	if FALLBACK_COLORS.has(slot):
		return Color(FALLBACK_COLORS[slot])
	return Color("#8A7A66")


func set_invert_normal_y(value: bool) -> void:
	invert_normal_y = value
	_normal_flip_cache.clear()
	_cache.clear()
	_scaled_mat_cache.clear()
	_plane_mat_cache.clear()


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
			var slot := String(mi.get_meta("pbr_slot"))
			var mat: StandardMaterial3D = null
			if PLANE_TILE_METERS.has(slot) and mi.mesh is PlaneMesh:
				mat = _tiled_plane_material(slot, (mi.mesh as PlaneMesh).size)
			if mat == null:
				mat = get_material(slot)
			# WORLD_TRIPLANAR_SLOTS: bu yuzeylerde doku DUNYA koordinatinda
			# tekrarlar. Mesh boyutuna gore UV1 olcegi vermek (asagidaki
			# _scaled_variant) yan yana iki blogun olceginin farkli olmasina
			# -> somine tasinda/ahsapta "derz" gibi kesik desene yol aciyordu
			# (Gemini tur 4, madde 4/6). Bu slotlarda olcek sabit kalir.
			if mat != null and mat.albedo_texture != null and mi.mesh != null \
					and BOX_TILE_METERS.has(slot) and not WORLD_TRIPLANAR_SLOTS.has(slot):
				var bs: Vector3 = (mi.mesh as BoxMesh).size if mi.mesh is BoxMesh \
					else mi.mesh.get_aabb().size
				if bs.x > 0.01 or bs.y > 0.01 or bs.z > 0.01:
					mat = _scaled_variant(slot, mat, _box_uv_scale(bs, float(BOX_TILE_METERS[slot])))
			mi.material_override = mat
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
	# Doku yuklendiyse koyu "fallback" renk dokuyu yutmasin: carpana yuksek
	# tutulur. (Koyu ceviz dokusu x #3E2A1A kapilari tam siyaha ceviriyordu;
	# odada hicbir yuzey okunmuyordu.) Not: eskiden carpana sicakti
	# (0.88/0.83/0.76) ve ahşap dokularla üst üste binince oda kızıla boyanıyordu
	# (Gemini tur 1, madde 2) — artık neredeyse notr, hafif sicak.
	var tinted: bool = entry is Dictionary and (entry as Dictionary).has("albedo_color_tint")
	if mat.albedo_texture != null and not tinted:
		mat.albedo_color = Color(0.90, 0.88, 0.90)
	_apply_slot_rules(mat, slot)
	return mat


## Kovu/govde seklindeki yuzeyler icin UV1 olcegi uretir: en ince eksene
## bakan (yani gorunen) cift yuz temel alinir, boylece duvar/tahta/tas
## dokusu metrekare basina ayni sıklıkta oturur.
static func _box_uv_scale(size: Vector3, per: float) -> Vector2:
	var m := maxf(per, 0.25)
	var u := 1.0
	var v := 1.0
	if size.x <= size.y and size.x <= size.z:
		u = size.z
		v = size.y
	elif size.y <= size.x and size.y <= size.z:
		u = size.x
		v = size.z
	else:
		u = size.x
		v = size.y
	return Vector2(clampf(u / m, 0.35, 48.0), clampf(v / m, 0.35, 48.0))


## Ayni slotun olcekli varyanti (belli basli olcek sayisi kadar kopya).
func _scaled_variant(slot: String, base: StandardMaterial3D, us: Vector2) -> StandardMaterial3D:
	var key := "%s|%.2f|%.2f" % [slot, us.x, us.y]
	if _scaled_mat_cache.has(key):
		return _scaled_mat_cache[key] as StandardMaterial3D
	var m: StandardMaterial3D = base.duplicate() as StandardMaterial3D
	if m == null:
		return base
	m.uv1_scale = Vector3(us.x, us.y, 1.0)
	_scaled_mat_cache[key] = m
	return m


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
	# Varsayilan: mimari yuzeylerde world triplanar (uzama onlenir). Kumaş/kağıt
	# ve quad yuzeyler UV'yi oldugu gibi kullanir.
	var planar: bool = slot in ["rug_persian", "corridor_carpet_runner", "parchment", "glass_window", "backdrop_sky", "backdrop_trees"]
	if not planar:
		mat.uv1_triplanar = true
		mat.uv1_world_triplanar = true
		mat.uv1_scale = Vector3(0.6, 0.6, 0.6)
	match slot:
		"wall_wooden_planks":
			mat.normal_enabled = true
			mat.normal_scale = 0.45
			mat.roughness = 0.82
			mat.metallic_specular = 0.14
			# Oda kizil basmisti (Gemini tur 1, madde 2): doku kirmizisi notr
			# carpana yedirilir. Gemini tur 2 (madde 3): koridordaki beyaz
			# noktacikli gurultu icin roughness yukseltildi, specular tavlendi.
			# Gemini tur 2 (madde 6): koridor duvari okunasin diye sicak ton
			# denendi ama oda kirmizi kutuya dondu; notr-serin carpan geri.
			# Gemini tur 3 (madde 1): tam-serin carpan duvari mavi-gri yikadi;
			# sicak-notr denge (kizila degil krem tarafina 1 kademe).
			if mat.albedo_texture != null:
				mat.albedo_color = Color(0.89, 0.86, 0.83)
			mat.uv1_scale = Vector3(0.45, 0.45, 0.45)
		"walnut_panel_dark":
			# Gemini tur 4 (madde 4): kiriş/lambri ahşabı vernikli gibi
			# parlıyordu (roughness 0.58 + bantlanmamis specular) -> tavan
			# kirişlerinde beyaz bantlar. Mat ahşap: roughness 0.80,
			# specular 0.16, normal 0.50 (spec 0.76-0.84 / 0.14-0.18 / 0.45-0.55).
			mat.normal_enabled = true
			mat.normal_scale = 0.50
			mat.roughness = 0.80
			mat.metallic_specular = 0.16
			# Kirmiti tavan kirişleri/ahşap panellerde kırmızı baskınlık
			# istenmez: doku notr-serin çarpanla yumuşatılır (Gemini tur 1, madde 2).
			if mat.albedo_texture != null:
				mat.albedo_color = Color(0.86, 0.86, 0.92)
			mat.uv1_scale = Vector3(0.52, 0.52, 0.52)
		"walnut_tabletop":
			# Gemini tur 2 (madde 5): yuvarlak sehpada devasa beyaz specular
			# leke vardi; cila/parlaklik kirilir.
			mat.roughness = 0.66
			mat.metallic = 0.0
			mat.metallic_specular = 0.08
			mat.clearcoat_enabled = true
			mat.clearcoat = 0.06
			mat.clearcoat_roughness = 0.6
		"wood_floor_parquet":
			# Koridor/oda zemani karelerde neredeyse siyah okunuyordu.
			# Gemini tur 3 (madde 3): kenarlarda koyu baliksirti parke;
			# roughness 0.48, specular 0.28.
			mat.albedo_color = Color(0.78, 0.66, 0.54)
			mat.roughness = 0.48
			mat.metallic_specular = 0.28
			mat.clearcoat_enabled = true
			mat.clearcoat = 0.38
			mat.clearcoat_roughness = 0.32
			mat.uv1_scale = Vector3(0.66, 0.66, 0.66)
		"plaster_vault_warm":
			mat.roughness = 0.94
			# Gemini tur 3 (madde 1): koridor tavan şeritleri ince beyaz
			# çizgiler gibi parlıyordu; sıva specular'ı mat seviyeye indi.
			mat.metallic_specular = 0.14
			mat.normal_scale = 0.35
			# Gemini tur 2 (madde 3): duz beyaz tavan/duvar "ofis koridoru"
			# gibi okunuyordu; sicak siva tonu + daha gorunur doku olcegi.
			if mat.albedo_texture != null:
				mat.albedo_color = Color(0.88, 0.82, 0.70)
			mat.uv1_scale = Vector3(0.62, 0.62, 0.62)
		"slate_stone_fireplace":
			# Gemini tur 2 (madde 2/3): somine tasi yan duvarlara kore cok
			# acik/soguk kaliyordu; sicak-koyu tint + iri yuzey olcegi.
			# Gemini tur 4 (madde 6): ocak tasinda derz/cizgi bulutu ve
			# kosede parlama vardi -> normal harita yumsatilir (0.52),
			# specular 0.16'ya indirilir, dunya-uzayi triplanar zaten varsayilan
			# (planar listesi disinda) ve olcek buyutulur (daha az tekrar).
			mat.normal_enabled = true
			mat.normal_scale = 0.52
			mat.roughness = 0.88
			mat.metallic_specular = 0.16
			if mat.albedo_texture != null:
				mat.albedo_color = Color(0.76, 0.72, 0.67)
			mat.uv1_scale = Vector3(0.24, 0.24, 0.24)
		"leather_cognac", "leather_espresso":
			# Gemini tur 3 (madde 1): sedir sunta gibi parliyordu; deri
			# matlasir (roughness 0.80, dusuk specular).
			mat.roughness = 0.80
			mat.metallic_specular = 0.14
			mat.clearcoat_enabled = false
		"rug_persian":
			mat.uv1_scale = Vector3(1, 1, 1)
			mat.roughness = 0.96
			# Gemini tur 3 (madde 3): normal 0.25, specular 0.08.
			mat.normal_scale = 0.25
			mat.metallic = 0.0
			mat.metallic_specular = 0.08
			mat.clearcoat_enabled = false
			# Gemini tur 2 (madde 3): halida parlaklik haritasi "islak"
			# hissi veriyordu; dusuk specular + roughness haritasi kaldirilir.
			mat.roughness_texture = null
			# Oda bastan basa kizildi (Gemini tur 1, madde 2): halinin kirmizisi
			# bir kademe koyulastirilir, parke okunur kalir.
			if mat.albedo_texture != null:
				mat.albedo_color = Color(0.74, 0.68, 0.70)
		"corridor_carpet_runner":
			mat.roughness = 0.95
			mat.normal_scale = 0.30
			mat.metallic = 0.0
			mat.metallic_specular = 0.10
			# Gemini tur 2 (madde 3): yolluk soluk turuncuydu; koyu bordo/kiremit
			# tint ile koridor halisi gibi okunur.
			if mat.albedo_texture != null:
				mat.albedo_color = Color(0.62, 0.40, 0.38)
		"curtain_taupe":
			# Kumas: duz yesil boya gibi degil, hafif desenli ve ipek parlak
			# kumaş okunsun (Gemini tur 2, madde 5). Doku geri getirilir,
			# kirmizi damask koyu taupe ile soldurulur.
			# Gemini tur 4 (madde 9): kumas "iplik demeti" gibi parliyordu;
			# mat kumas: roughness 0.90, specular 0.09 (spec 0.88-0.94 / 0.08-0.10).
			mat.albedo_color = Color("#4E443B")
			mat.roughness = 0.90
			mat.metallic = 0.0
			mat.metallic_specular = 0.09
		"book_leather":
			# Gemini tur 4 (madde 11): prosedurel kitaplar tek renk "duz kutu"
			# idi. Uretilen sirt atlasini giyen deri: triplanar kapali (atlas
			# hucreleri UV0 ile secilir), mat deri, dusuk specular.
			mat.uv1_triplanar = false
			mat.uv1_world_triplanar = false
			mat.uv1_scale = Vector3(1, 1, 1)
			mat.roughness = 0.82
			mat.metallic = 0.0
			mat.metallic_specular = 0.16
		"pillow_damask":
			mat.normal_enabled = false
			mat.roughness = 0.85
			mat.metallic = 0.0
		"brass_antique", "iron_blackened":
			mat.metallic = 0.92
			mat.roughness = 0.35
		"gilt_frame":
			# Gemini tur 4 (madde 7): altin cerceve pirinc gibi ayna
			# (metallic 0.92) oldugu icin tablo spotunun altinda kucuk ama
			# siddetli beyaz "hotspot" lekesi birakiyordu. Gercek altin varak
			# ayna degildir: metallik 0.22, roughness 0.72, specular 0.20.
			mat.metallic = 0.22
			mat.roughness = 0.72
			mat.metallic_specular = 0.20
			mat.clearcoat_enabled = false
		"sandstone_kurulus":
			# Gemini tur 2 (madde 3): derzler cok kucuk/kontrastliydi; iri blok
			# + yumusak normal + sicak-koyu tint (nis portreden rol calmasin).
			mat.normal_enabled = true
			mat.normal_scale = 0.62
			mat.roughness = 0.89
			mat.metallic_specular = 0.18
			if mat.albedo_texture != null:
				mat.albedo_color = Color(0.79, 0.75, 0.70)
			mat.uv1_scale = Vector3(0.28, 0.28, 0.28)
		"iznik_tile":
			mat.roughness = 0.40
			mat.metallic_specular = 0.20
			mat.uv1_scale = Vector3(1.25, 1.25, 1.25)
		"marble_cream_baroque":
			# Koridor duvarlarinda kumlu specular parilti gürültüsü olusuyordu
			# (Gemini tur 1, madde 7): duvar olarak kullanilan mermerlerde
			# pürüzlülük yükseltilip specular bantlanir.
			mat.roughness = 0.55
			mat.metallic_specular = 0.18
		"marble_dark_bronze":
			mat.roughness = 0.52
			mat.metallic_specular = 0.18
		"emerald_plaster_late":
			mat.albedo_color = Color(0.55, 0.78, 0.62)
			mat.roughness = 0.90
			mat.metallic_specular = 0.16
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
