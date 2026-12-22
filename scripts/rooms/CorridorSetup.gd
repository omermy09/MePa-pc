extends Node3D
## CorridorSetup (SultanCorridor kok)
##
## Mimari/Isik/carpisma .tscn icindedir (kalici). Bu script:
## - asset_map.json planina gore 72 eser modelini/kaidesini yerlestirir,
## - 36 portreyi cerceveye sarar (yoksa parsomen levha + ayri tabela),
## - Loci durum lambalarini (gri/amber/zumrut) gunceller.

const LAMP_COLORS: Array = [Color("#6B6459"), Color("#FFA84E"), Color("#2ECC71")]

## Portre paleti: [fon koyu, fon açik, kaftan, sarik, yuz, kabartma].
## Hazir gorsel olmayan her padisah icin tuval bu paletle prosedurel boyanir.
const PORTRAIT_PALETTE: Array = [
	["#1E1A15", "#3A322A", "#7A1E22", "#D9CBA8", "#C08E63", "#B8963E"],
	["#181D22", "#2E3842", "#1E4B6E", "#C8B896", "#B98A5E", "#A88A4E"],
	["#1F1A22", "#372E3E", "#2F5D46", "#E0D2AE", "#C59468", "#C0A060"],
	["#221D16", "#3E3427", "#6E4A1E", "#CBB98F", "#B8885C", "#B8963E"],
	["#1A1E20", "#2F3A3C", "#4A2E6E", "#D4C6A2", "#C08F66", "#AFA07A"],
	["#20191A", "#3A2C2C", "#24413F", "#CDAF7E", "#BB8B60", "#C0A060"],
]

const PORTRAIT_W: int = 264
const PORTRAIT_H: int = 352

var _lamp_materials: Dictionary = {}
var _paint_cache: Dictionary = {}


func _ready() -> void:
	LociManager.loci_changed.connect(_on_loci_changed)
	var stats := ModelLoader.populate_markers(self)
	print("[CorridorSetup] Model yerlesimi: ", stats)
	for niche in get_children():
		if niche is Node3D and (niche as Node).name.begins_with("Niche"):
			_setup_niche(niche as Node3D)
	_update_all_lamps()


func _setup_niche(niche: Node3D) -> void:
	if not niche.has_meta("code"):
		return
	var code := String(niche.get_meta("code"))
	_setup_portrait(niche, code)
	_register_lamp(niche, "PortraitLamp", code + "_portrait")
	_register_lamp(niche, "LeftLamp", code + "_left")
	_register_lamp(niche, "RightLamp", code + "_right")


## Portreyi cerceveye yerlestirir. Gorsel yoksa tek ve net bir levha birakilir:
## tuval uzerinde adi/saltanati, altinda no + donem tabelasi (ikiz metin yok).
func _setup_portrait(niche: Node3D, code: String) -> void:
	var portrait := niche.get_node_or_null("Portrait") as Node3D
	if portrait == null:
		return
	var image_quad := portrait.get_node_or_null("PortraitImage") as MeshInstance3D
	var fallback := portrait.get_node_or_null("PortraitFallback") as Label3D
	var plaque := portrait.get_node_or_null("Plaque") as Label3D
	var sultan: Dictionary = AssetCatalog.get_sultan_by_code(code)
	var path := AssetCatalog.find_portrait(code)
	var tex: Texture2D = null
	if path != "" and image_quad != null:
		tex = _load_texture(path)
	if tex == null:
		# Hazir gorsel yok: tuval bos kalmaz, minyatur prosedurel boyanir.
		tex = _paint_portrait(code, sultan)
	if tex == null:
		# Boyama da olmazsa (beklenmedik): ad levhasini tuvale tasi.
		if image_quad != null:
			image_quad.visible = false
		if fallback != null:
			fallback.visible = true
			fallback.text = _portrait_plate_text(sultan)
			fallback.position = Vector3(0, 0.12, 0.02)
		if plaque != null:
			plaque.visible = true
			plaque.text = _plaque_text(sultan)
		return
	_hide_box_miniature(portrait)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.roughness = 0.62
	mat.metallic = 0.0
	mat.uv1_scale = Vector3(1, 1, 1)
	image_quad.material_override = mat
	# En-boy oranini koru: max 1.4 x 1.98 (cerceve agzi).
	var img_size := tex.get_size()
	var aspect := float(img_size.x) / float(maxi(img_size.y, 1))
	var w := 1.4
	var h := w / aspect
	if h > 1.98:
		h = 1.98
		w = h * aspect
	var mesh := image_quad.mesh as QuadMesh
	if mesh != null:
		mesh.size = Vector2(w, h)
	# Cerceve parcalari tuvale gore yeniden olculur (taban: 1.56 x 2.16).
	var ft := portrait.get_node_or_null("FrameTop") as Node3D
	var fb := portrait.get_node_or_null("FrameBottom") as Node3D
	var fl := portrait.get_node_or_null("FrameLeft") as Node3D
	var fr := portrait.get_node_or_null("FrameRight") as Node3D
	if ft != null:
		ft.scale.x = (w + 0.16) / 1.56
		ft.position.y = h * 0.5 + 0.04
	if fb != null:
		fb.scale.x = (w + 0.16) / 1.56
		fb.position.y = -h * 0.5 - 0.04
	if fl != null:
		fl.scale.y = (h + 0.16) / 2.16
		fl.position.x = -w * 0.5 - 0.04
	if fr != null:
		fr.scale.y = (h + 0.16) / 2.16
		fr.position.x = w * 0.5 + 0.04
	image_quad.visible = true
	if fallback != null:
		fallback.visible = false
	if plaque != null:
		plaque.visible = true
		plaque.text = _plaque_text(sultan)


## Portre gorseli olmayan padisahlar icin tuvali prosedurel boyar: klasik
## minyatur duzeni (kemerv pano, kaftan, omuz, bas, sarik, vignett, zarf).
func _paint_portrait(code: String, sultan: Dictionary) -> Texture2D:
	var key := code
	if _paint_cache.has(key):
		return _paint_cache[key] as Texture2D
	var id_raw: Variant = sultan.get("id", 0)
	var id_num := int(id_raw) if str(id_raw).is_valid_int() else (int(code) if code.is_valid_int() else 1)
	var pal: Array = PORTRAIT_PALETTE[(id_num - 1) % PORTRAIT_PALETTE.size()] as Array
	var bg_a := Color(str(pal[0]))
	var bg_b := Color(str(pal[1]))
	var robe := Color(str(pal[2]))
	var turban := Color(str(pal[3]))
	var face := Color(str(pal[4]))
	var gilt := Color(str(pal[5]))
	# Her padisahta kaftan tonu hafif kayar: 36 tuval ayni gorunmesin.
	var hue := fmod(robe.h + float(id_num) * 0.021, 1.0)
	# Gemini tur 2 (madde 5): kaftanlar asit sari/yesil parlakiyordu; deger
	# tavan1 dusurulur, doygunluk korunur (lal/siyah yesil/bordo minyatur tonu).
	robe = Color.from_hsv(hue, clampf(robe.s * 1.25, 0.35, 0.95), clampf(robe.v * 0.82, 0.1, 0.62))
	var w := PORTRAIT_W
	var h := PORTRAIT_H
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1301 + id_num * 977
	for y in range(h):
		for x in range(w):
			var u := float(x) / float(w)
			var v := float(y) / float(h)
			var col: Color = bg_a.lerp(bg_b, v)
			if _portrait_in_arch(u, v):
				# Gemini tur 2 (madde 5): kemer acik kreme aydinlatinca
				# figurun cevresinde devasa gri bir hale olusuyordu; fon
				# koyu ve sicak tutulur, yalnizca tepede hafif bir isik kalir.
				col = col.lerp(Color("#2B1F14"), 0.22)
				if v < 0.42:
					col = col.lightened(0.03 * (1.0 - v / 0.42))
			if v > 0.86:
				col = col.lerp(robe.darkened(0.62), 0.5)
			# Kaftan: omuzdan etege genisleyen yamuk (eskiden 0.34 yaricapla
			# tuvali bir basdan bir basa dolduruyordu).
			if v > 0.44:
				var t := clampf((v - 0.44) / 0.56, 0.0, 1.0)
				var half := lerpf(0.1, 0.245, t * t * 0.7 + t * 0.3)
				if absf(u - 0.5) < half:
					col = robe * (1.06 - 0.3 * t)
					if absf(absf(u - 0.5) - (0.03 + 0.04 * t)) < 0.011:
						col = gilt.darkened(0.2)
			# Omuz hattı.
			if v > 0.375 and v <= 0.475:
				var sh := 0.2 - 0.5 * absf(v - 0.425)
				if absf(u - 0.5) < sh:
					col = robe.lightened(0.08)
			# Kusak: cabraz bant.
			if v > 0.5 and v < 0.86 and absf((u - 0.5) - (v - 0.5) * 0.62) < 0.026:
				col = turban.darkened(0.42)
			# Boyun.
			if v > 0.335 and v < 0.41 and absf(u - 0.5) < 0.042:
				col = face.darkened(0.34)
			# Bas (kucultuldu, yumusak isiklandirma).
			var hx := (u - 0.5) / 0.088
			var hy := (v - 0.288) / 0.108
			if hx * hx + hy * hy < 1.0:
				col = face * (0.92 + 0.62 * clampf(u - 0.41, 0.0, 0.18))
			# Sakal: cene altinda koyu yay.
			var bx := (u - 0.5) / 0.072
			var by := (v - 0.338) / 0.058
			if bx * bx + by * by < 1.0 and v > 0.318:
				col = col.lerp(face.darkened(0.58), 0.8)
			# Bik cizgisi.
			if v > 0.252 and v < 0.268 and absf(u - 0.5) < 0.078:
				col = col.lerp(Color("#2C1F14"), 0.55)
			# Gozler.
			for ex in [-0.031, 0.031]:
				if absf(u - (0.5 + ex)) < 0.01 and absf(v - 0.284) < 0.007:
					col = Color("#241A12")
			# Sarik: iki katmanli kuah + tepe.
			var tx := (u - 0.5) / 0.142
			var ty := (v - 0.185) / 0.082
			if tx * tx + ty * ty < 1.0:
				col = turban * (0.86 + 0.3 * clampf(v - 0.1, 0.0, 0.16))
			if v > 0.208 and v < 0.245 and absf(u - 0.5) < 0.132:
				col = turban.lightened(0.12)
			var vx := (u - 0.5) / 0.06
			var vy := (v - 0.098) / 0.036
			if vx * vx + vy * vy < 1.0:
				col = turban.lightened(0.2)
			# Vignett + doku.
			var dx := (u - 0.5) * 2.0
			var dy := (v - 0.5) * 2.0
			col = col * (1.0 - 0.34 * clampf(dx * dx * 0.55 + dy * dy * 0.45, 0.0, 1.0))
			col = col * (1.0 + (rng.randf() - 0.5) * 0.07)
			# Zarf: pirinc kenar + ic gogus.
			if x < 4 or y < 4 or x >= w - 4 or y >= h - 4:
				col = gilt * (0.72 if (x < 2 or y < 2 or x >= w - 2 or y >= h - 2) else 1.0)
			elif x == 4 or y == 4 or x == w - 5 or y == h - 5:
				col = Color(0.06, 0.045, 0.03)
			img.set_pixel(x, y, col)
	var tex := ImageTexture.create_from_image(img)
	_paint_cache[key] = tex
	return tex


## Portre panosunun kemerv siniri (u,v normalize 0..1).
func _portrait_in_arch(u: float, v: float) -> bool:
	if u < 0.11 or u > 0.89 or v < 0.055 or v > 0.905:
		return false
	if v > 0.34:
		return true
	var ax := (u - 0.5) / 0.39
	var ay := (v - 0.34) / 0.285
	return ax * ax + ay * ay < 1.0


## Prosedurel kutu minyatur (boya tuvali gelince gereksiz) gizlenir.
func _hide_box_miniature(portrait: Node3D) -> void:
	for c in portrait.get_children():
		var n := String((c as Node).name)
		if n == "PortraitGround" or n == "PortraitMatte" or n.begins_with("Figure"):
			(c as VisualInstance3D).visible = false


## Tuvale yazilan levha metni (portre gorseli olmadiginda).
func _portrait_plate_text(sultan: Dictionary) -> String:
	var name_txt := String(sultan.get("name", "")).strip_edges()
	var reign := String(sultan.get("reign", "")).strip_edges()
	var out := name_txt
	if reign != "":
		out += "\n" + reign
	return out


## Cerceve altindaki muzze tabelasi: sira no + donem (tuval metnini tekrarlamaz).
func _plaque_text(sultan: Dictionary) -> String:
	var no := int(sultan.get("id", 0))
	var period := String(sultan.get("period_name_tr", sultan.get("period", "")))
	var out := ""
	if no > 0:
		out += "%d. Padişah" % no
	if period != "":
		if out != "":
			out += " · "
		out += _period_title(period)
	return out


func _period_title(period: String) -> String:
	match period:
		"kurulus":
			return "Kuruluş Dönemi"
		"yukselme":
			return "Yükselme Dönemi"
		"duraklama":
			return "Duraklama Dönemi"
		"gerileme":
			return "Gerileme Dönemi"
		"dagilma":
			return "Dağılma Dönemi"
	return period.capitalize()


## Uygulamadan gelen ampul dugumunu (Node3D/Cup/Stem/Bulb) bulunur.
func _find_bulb(node: Node) -> MeshInstance3D:
	if node == null:
		return null
	if node is MeshInstance3D and (node as Node).name == "Bulb":
		return node as MeshInstance3D
	for child in node.get_children():
		var found := _find_bulb(child)
		if found != null:
			return found
	return null


func _register_lamp(niche: Node3D, lamp_name: String, loci_id: String) -> void:
	var bulb := _find_bulb(niche.get_node_or_null(lamp_name))
	if bulb == null:
		return
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(LAMP_COLORS[0])
	mat.emission_enabled = true
	mat.emission = Color(LAMP_COLORS[0])
	mat.emission_energy_multiplier = 1.6
	bulb.material_override = mat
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
	mat.emission_energy_multiplier = 1.6 if status == 0 else 2.6


func _load_texture(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		var res: Resource = ResourceLoader.load(path)
		if res is Texture2D:
			return res as Texture2D
	var global := ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(global):
		var img := Image.load_from_file(global)
		if img != null:
			# Gemini tur 3 (madde 1): uzaktan titremesin; portreler kucuk
			# tuvalde durdugu icin mipmap zinciri sart.
			img.generate_mipmaps()
			return ImageTexture.create_from_image(img)
	return null
