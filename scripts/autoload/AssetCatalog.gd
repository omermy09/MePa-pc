extends Node
## AssetCatalog (Autoload)
##
## res://assets/library/ altini ozyinelemeli tarar; modelleri slotlara,
## portreleri kodlara, muzigi/sfx'i listelere ayirir. res://data/asset_map.json
## dosyasini guncellemeye calisir (yazilamazsa sessizce atlar).
## Kutuphane bossa sifir hata ile bos katalog dondurur.

const LIBRARY_ROOT := "res://assets/library/"
const ASSET_MAP_PATH := "res://data/asset_map.json"
const SULTANS_PATH := "res://data/sultans.json"

var models: Dictionary = {}        # slot -> Array[String] (res:// yollar)
var portraits: Dictionary = {}     # "01" -> res:// yolu
var music_files: Array = []
var sfx_files: Array = []
var _sultans: Array = []

const SLOT_KEYWORDS: Dictionary = {
	"desk": ["desk", "masa", "calisma", "yazi", "writing"],
	"office_chair": ["office_chair", "ofis", "koltuk", "sandalye", "chair"],
	"armchair": ["armchair", "berjer", "tekli", "koltuk"],
	"sofa": ["sofa", "chesterfield", "kanepe", "divan"],
	"chesterfield": ["chesterfield", "sofa", "kanepe"],
	"ottoman": ["ottoman", "puf", "tabure"],
	"coffee_table": ["coffee_table", "sehpa", "orta"],
	"round_table": ["round_table", "yuvarlak", "round"],
	"end_table": ["end_table", "yan", "konsol", "console"],
	"credenza": ["credenza", "konsol", "console", "dolap"],
	"console": ["console", "konsol", "credenza"],
	"bookshelf": ["bookshelf", "bookcase", "kitaplik", "kutuphane", "raf"],
	"bookcase": ["bookcase", "bookshelf", "kitaplik"],
	"table_lamp": ["table_lamp", "masa_lambasi", "abajur", "lamp"],
	"floor_lamp": ["floor_lamp", "yer_lambasi", "abajur", "lamp"],
	"wall_sconce": ["wall_sconce", "sconce", "aplik", "duvar"],
	"chandelier": ["chandelier", "avize"],
	"book": ["book", "kitap"],
	"open_book": ["open_book", "acik", "kitap"],
	"globe": ["globe", "kure", "dunya"],
	"inkwell": ["inkwell", "divit", "hokka"],
	"bowl": ["bowl", "kase"],
	"tray": ["tray", "tepsi"],
	"frame": ["frame", "cerceve"],
	"statue": ["statue", "heykel", "bust", "bust"],
	"bust": ["bust", "heykel", "statue"],
	"firewood_rack": ["firewood", "odun", "rack"],
	"basket": ["basket", "sepet", "hasir"],
	"wall": ["wall", "duvar"],
	"arch": ["arch", "kemer"],
	"pillar": ["pillar", "column", "sutun"],
	"column": ["column", "pillar", "sutun"],
	"floor": ["floor", "zemin", "doseme"],
	"ceiling": ["ceiling", "vault", "tavan", "tonoz"],
	"vault": ["vault", "ceiling", "tonoz", "tavan"],
	"door": ["door", "kapi", "double_door"],
	"double_door": ["double_door", "door", "kapi"],
	"window": ["window", "pencere"],
	"fireplace": ["fireplace", "somine", "ocak"],
	"curtain": ["curtain", "perde"],
	"rug": ["rug", "carpet", "hali"],
	"carpet": ["carpet", "rug", "hali", "yolluk"],
	"pedestal": ["pedestal", "kaide", "stand"],
	"kilic_kalkan_migfer": ["kilic", "kalkan", "migfer", "sword", "shield", "helmet"],
	"sahi_topu": ["top", "cannon", "sahi"],
	"fetih_haritasi": ["harita", "map", "fetih"],
	"kadirga_maketi": ["kadirga", "galley", "gemi", "ship"],
	"usturlap": ["usturlap", "astrolabe"],
	"iznik_cini_panosu": ["iznik", "cini", "tile", "pano"],
	"kulliye_kubbe_maketi": ["kulliye", "kubbe", "dome", "maket"],
	"ferman_rahlesi": ["ferman", "rahle", "lectern"],
	"dunya_kuresi": ["dunya", "kure", "globe", "world"],
	"nisan_kutusu": ["nisan", "kutu", "seal", "box"],
	"divit_takimi": ["divit", "inkwell", "takim"],
	"matbaa_baski": ["matbaa", "baski", "press", "print"],
	"hilafet_sancagi": ["sancak", "hilafet", "banner", "flag"],
	"hat_levhasi": ["hat", "levha", "calligraphy", "panel"],
}


func _ready() -> void:
	_load_sultans()
	scan_library()


func _load_sultans() -> void:
	_sultans.clear()
	if not FileAccess.file_exists(SULTANS_PATH):
		return
	var f := FileAccess.open(SULTANS_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if parsed is Dictionary and (parsed as Dictionary).has("sultans"):
		_sultans = (parsed as Dictionary)["sultans"] as Array


func get_sultans() -> Array:
	return _sultans


func get_sultan(id: int) -> Dictionary:
	for s in _sultans:
		if s is Dictionary and int((s as Dictionary).get("id", -1)) == id:
			return s as Dictionary
	return {}


func get_sultan_by_code(code: String) -> Dictionary:
	for s in _sultans:
		if s is Dictionary and String((s as Dictionary).get("code", "")) == code:
			return s as Dictionary
	return {}


func scan_library() -> void:
	models.clear()
	portraits.clear()
	music_files.clear()
	sfx_files.clear()
	if not DirAccess.dir_exists_absolute(LIBRARY_ROOT):
		print("[AssetCatalog] Kutuphane yok, bos katalog: ", LIBRARY_ROOT)
		return
	_scan_dir(LIBRARY_ROOT, "")
	_write_asset_map()
	print("[AssetCatalog] Tarama bitti: ", models.size(), " slot, ",
		portraits.size(), " portre, ", music_files.size(), " muz ik, ",
		sfx_files.size(), " sfx.")


func _scan_dir(dir_path: String, rel: String) -> void:
	var da := DirAccess.open(dir_path)
	if da == null:
		return
	da.list_dir_begin()
	var fname := da.get_next()
	while fname != "":
		if fname != "." and fname != "..":
			var full := dir_path + fname
			if da.current_is_dir():
				_scan_dir(full + "/", rel + fname + "/")
			else:
				_classify(full, rel + fname)
		fname = da.get_next()
	da.list_dir_end()


func _classify(full_path: String, rel_path: String) -> void:
	var lower := rel_path.to_lower()
	if lower.ends_with(".glb") or lower.ends_with(".gltf"):
		var slot := _slot_for_filename(lower)
		if slot != "":
			if not models.has(slot):
				models[slot] = []
			(models[slot] as Array).append(full_path)
		else:
			# Bilinmeyen model: genel havuza at (slot = dosya adi kok).
			var base := lower.get_file().get_basename()
			if not models.has(base):
				models[base] = []
			(models[base] as Array).append(full_path)
	elif lower.ends_with(".jpg") or lower.ends_with(".jpeg") or lower.ends_with(".png") or lower.ends_with(".webp"):
		# Portre: 01.jpg .. 36.jpg veya portraits/ altinda.
		var base := lower.get_file().get_basename()
		if base.length() == 2 and base.is_valid_int():
			portraits[base] = full_path
		elif lower.contains("portrait") or lower.contains("portre"):
			portraits[base] = full_path
	elif lower.ends_with(".ogg") or lower.ends_with(".mp3") or lower.ends_with(".wav"):
		if lower.contains("sfx") or lower.contains("effect"):
			sfx_files.append(full_path)
		else:
			music_files.append(full_path)


func _slot_for_filename(lower_name: String) -> String:
	var best := ""
	var best_score := 0
	for slot in SLOT_KEYWORDS.keys():
		var keywords: Array = SLOT_KEYWORDS[slot] as Array
		var score := 0
		for kw in keywords:
			if lower_name.contains(String(kw)):
				score += 1
		if score > best_score:
			best_score = score
			best = String(slot)
	return best


func find_model(slot: String) -> String:
	if models.has(slot):
		var arr: Array = models[slot] as Array
		if arr.size() > 0:
			return String(arr[0])
	# Yakinda arama: alt slotlar (sofa <-> chesterfield vb.).
	for alias in _aliases_for(slot):
		if models.has(alias):
			var arr: Array = models[alias] as Array
			if arr.size() > 0:
				return String(arr[0])
	return ""


func _aliases_for(slot: String) -> Array:
	match slot:
		"sofa":
			return ["chesterfield"]
		"chesterfield":
			return ["sofa"]
		"bookshelf":
			return ["bookcase"]
		"bookcase":
			return ["bookshelf"]
		"credenza":
			return ["console"]
		"console":
			return ["credenza"]
		"rug":
			return ["carpet"]
		"carpet":
			return ["rug"]
		"pillar":
			return ["column"]
		"column":
			return ["pillar"]
		"ceiling":
			return ["vault"]
		"vault":
			return ["ceiling"]
		"door":
			return ["double_door"]
		"double_door":
			return ["door"]
		"statue":
			return ["bust"]
		"bust":
			return ["statue"]
	return []


func find_portrait(code: String) -> String:
	if portraits.has(code):
		return String(portraits[code])
	return ""


func list_music() -> Array:
	return music_files


func list_sfx() -> Array:
	return sfx_files


func get_front_yaw(slot: String) -> float:
	# asset_map.json icindeki front_yaw_deg alanindan okunur (varsayilan 0).
	if FileAccess.file_exists(ASSET_MAP_PATH):
		var f := FileAccess.open(ASSET_MAP_PATH, FileAccess.READ)
		if f != null:
			var parsed: Variant = JSON.parse_string(f.get_as_text())
			f.close()
			if parsed is Dictionary:
				var d := parsed as Dictionary
				if d.has("front_yaw_deg") and d["front_yaw_deg"] is Dictionary:
					var fy := d["front_yaw_deg"] as Dictionary
					if fy.has(slot):
						return float(fy[slot])
	return 0.0


func _write_asset_map() -> void:
	var data := {
		"generated": "runtime",
		"models": models,
		"portraits": portraits,
		"music": music_files,
		"sfx": sfx_files,
	}
	var text := JSON.stringify(data, "\t")
	var f := FileAccess.open(ASSET_MAP_PATH, FileAccess.WRITE)
	if f == null:
		# Export edilmis oyunda res:// salt-okunur olabilir; sessizce atla.
		return
	f.store_string(text)
	f.close()
