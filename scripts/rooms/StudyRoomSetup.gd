extends Node3D
## StudyRoomSetup (GrandStudyRoom kok)
##
## Mimari/Isik/carpisma .tscn icindedir (kalici). Bu script:
## - data/asset_map.json planina gore model/prosedurel yerlesim yapar,
## - somine ustu tabloyu prosedurel boyar ( aksi halde cercevede bos bir
##   kara leke duruyordu),
## - pencere fonundaki ayi kare degil disk olarak gosterir.

const PAINT_W: int = 224
const PAINT_H: int = 168


func _ready() -> void:
	var stats := ModelLoader.populate_markers(self)
	print("[StudyRoomSetup] Model yerlesimi: ", stats)
	_paint_fireplace_painting()
	_round_moons()
	# Gemini tur 4 (madde 6/7): ocak tasligi + ocak ici ayari. MaterialLibrary
	# malzemeleri sahneye bu _ready'den SONRA giydiriliyor
	# (GameManager.change_scene -> refresh_current_scene), bu yuzden islem
	# kuyruga alinir; aksi halde material_override'umuz ezilir.
	_tune_fireplace.call_deferred()


# ---------------------------------------------------------------------------
# Somine: tas malzeme + ocak ici tugla (Gemini tur 4, madde 6/7)
# ---------------------------------------------------------------------------

## Ocak tasligi parcalari (govde + taslik).
func _is_stone_part(nm: String) -> bool:
	return nm in ["FireLeft", "FireRight", "FireLintel", "Hearth", "Quoin_L", "Quoin_R",
		"QuoinBase_L", "QuoinBase_R", "QuoinCap_L", "QuoinCap_R"]


## Ocak ici yuzeyleri (is/isi/kul).
func _is_inner_part(nm: String) -> bool:
	return nm in ["FireBack", "SootBack", "SootSide_L", "SootSide_R", "AshBed"]


func _tune_fireplace() -> void:
	var arch := get_node_or_null("Architecture")
	if arch == null:
		return
	var brick: Texture2D = _brick_normal_map()
	for c in arch.get_children():
		if not (c is MeshInstance3D):
			continue
		var mi := c as MeshInstance3D
		var nm := String(mi.name)
		var stone := _is_stone_part(nm)
		var inner := _is_inner_part(nm)
		if not stone and not inner:
			continue
		var base: StandardMaterial3D = null
		if mi.material_override is StandardMaterial3D:
			base = mi.material_override as StandardMaterial3D
		elif mi.mesh is PrimitiveMesh and (mi.mesh as PrimitiveMesh).material is StandardMaterial3D:
			base = (mi.mesh as PrimitiveMesh).material as StandardMaterial3D
		if base == null:
			continue
		# HER PARCA AYRI kopya: boylece hafif ton farki verilebiliyor ve
		# parcalar birbirinin malzeme kaynasini paylasmıyor.
		var m := base.duplicate() as StandardMaterial3D
		if m == null:
			continue
		if stone:
			# Dunya-uzayi triplanar + tek sabit olcek: bitisik bloklar tek
			# bir ocak cephesi gibi okunur, derz/desen kaymasi kaybolur.
			m.uv1_triplanar = true
			m.uv1_world_triplanar = true
			m.uv1_scale = Vector3(0.24, 0.24, 0.24)
			# Hafif ton farki (adidan turetilir, her calismada ayni): yuzey
			# "tek duz renk blok" gibi durmasin.
			var j := 0.97 + 0.06 * float(abs(nm.hash()) % 100) / 100.0
			m.albedo_color = m.albedo_color * Color(0.76, 0.75, 0.74) * j
			m.roughness = 0.88
			m.metallic = 0.0
			m.metallic_specular = 0.16
			if m.normal_texture != null:
				m.normal_enabled = true
				m.normal_scale = 0.52
				# NOT: 4.2'de BaseMaterial3D.normal_texture_filter OZELLIGI YOK
				# (4.3'te geldi). Duz atama "Godot 3.x SpatialMaterial remapped
				# parameter not found" uyarisi uretiyordu. Yumusak ornekleme
				# zaten asagidaki ortak texture_filter ile saglaniyor.
			if m.albedo_texture != null:
				m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		else:
			# Ocak ici: isi karasi tugla. (0.14,0.11,0.09) / rough 0.95 /
			# spec 0.10 / uretilmis tugla normal haritasi 0.60.
			m.albedo_color = Color(0.14, 0.11, 0.09) if nm == "FireBack" else m.albedo_color
			m.roughness = 0.95
			m.metallic = 0.0
			m.metallic_specular = 0.10
			m.normal_enabled = true
			m.normal_texture = brick
			m.normal_scale = 0.60
			m.uv1_triplanar = true
			m.uv1_world_triplanar = true
			m.uv1_scale = Vector3(0.9, 0.9, 0.9)
		mi.material_override = m


## Prosedurel tugla normal haritasi (128x128, 4 sira x 3 sutun, derzler girinti).
func _brick_normal_map() -> Texture2D:
	var n := 128
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var rows := 4.0
	var cols := 3.0
	var bh := float(n) / rows
	var bw := float(n) / cols
	var g := 3.0
	for y in range(n):
		for x in range(n):
			var r := clampi(int(float(y) / bh), 0, int(rows) - 1)
			var off := bw * 0.5 if r % 2 == 1 else 0.0
			var lx := fposmod(float(x) + off, bw)
			var ly := float(y) - float(r) * bh
			var edge := minf(minf(lx, bw - lx), minf(ly, bh - ly))
			var groove := 1.0 - clampf(edge / g, 0.0, 1.0)
			var nx := 0.0
			var ny := 0.0
			if lx < g:
				nx = (g - lx) / g
			elif bw - lx < g:
				nx = -(g - (bw - lx)) / g
			if ly < g:
				ny = (g - ly) / g
			elif bh - ly < g:
				ny = -(g - (bh - ly)) / g
			var v := Vector3(nx * groove, ny * groove, 1.0 - 0.45 * groove).normalized()
			img.set_pixel(x, y, Color(0.5 + 0.5 * v.x, 0.5 + 0.5 * v.y, 0.5 + 0.5 * v.z, 1.0))
	return ImageTexture.create_from_image(img)



# ---------------------------------------------------------------------------
# Somine ustu tablo: gece silueti (kubbe + iki minare + hilal + yildiz + su)
# ---------------------------------------------------------------------------

func _paint_fireplace_painting() -> void:
	var canvas := _find_named(self, "PaintingCanvas") as MeshInstance3D
	if canvas == null:
		return
	# Gemini tur 3 (madde 1): internet kotası kalktı; gercek kamu mali Istanbul
	# yagliboyasi (Wikimedia) once denenir, yoksa prosedurel gece silueti kalir.
	# Import beklemeden de calissin diye dosyadan dogrudan yukleme yedegi var.
	var painting_path := "res://assets/library/portraits/istanbul_view.jpg"
	var file_tex: Texture2D = null
	if ResourceLoader.exists(painting_path):
		file_tex = load(painting_path) as Texture2D
	if file_tex == null:
		var global_path := ProjectSettings.globalize_path(painting_path)
		if FileAccess.file_exists(global_path):
			var loaded_img := Image.load_from_file(global_path)
			if loaded_img != null:
				file_tex = ImageTexture.create_from_image(loaded_img)
	if file_tex != null:
		var fmat := StandardMaterial3D.new()
		fmat.albedo_texture = file_tex
		fmat.roughness = 0.86
		fmat.metallic_specular = 0.14
		canvas.material_override = fmat
		canvas.visible = true
		canvas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		return
	var w := PAINT_W
	var h := PAINT_H
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var sky_top := Color("#16294A")
	var sky_mid := Color("#3E5A82")
	var sky_low := Color("#C08A4E")
	var ink := Color("#0A1119")
	var gold := Color("#FFEAA6")
	# Yildiz konumleri onceden sabitlenir (her kosuda ayni tablo).
	var stars: Array = []
	for i in range(70):
		stars.append([rng.randf(), rng.randf_range(0.02, 0.52), rng.randf_range(0.35, 1.0)])
	for y in range(h):
		for x in range(w):
			var u := float(x) / float(w)
			var v := float(y) / float(h)
			var col: Color
			if v < 0.60:
				var t := v / 0.60
				col = sky_top.lerp(sky_mid, clampf(t * 1.5, 0.0, 1.0))
				if t > 0.55:
					col = col.lerp(sky_low, (t - 0.55) / 0.45 * 0.85)
			else:
				col = Color("#1B3050").lerp(Color("#101E32"), (v - 0.60) / 0.40)
			for s in stars:
				var sx: float = s[0]
				var sy: float = s[1]
				var sb: float = s[2]
				if absf(u - sx) < 0.0045 and absf(v - sy) < 0.0060:
					col = col.lerp(Color("#E8EEF8"), 0.85 * sb)
			# Hilal: altin disk + ufuk rengiyle kazinmis disk.
			var mx := (u - 0.755) / 0.052
			var my := (v - 0.185) / 0.069
			if mx * mx + my * my < 1.0:
				col = gold
			var nx := (u - 0.727) / 0.05
			var ny := (v - 0.166) / 0.067
			if nx * nx + ny * ny < 1.0:
				col = sky_top.lerp(sky_mid, 0.25)
			# Siluet: kubbe + kuleler + kale duvari.
			if _skyline(u, v):
				col = ink
			# Su yansimasi: ayin altinda kirik bantlar. Gemini tur 2 (madde 5):
			# dusuk frekansli bantlar "iki soluk yatay cubuk" gibi okunuyordu;
			# incecik ve titrek dalgaciklara cevrilir.
			if v > 0.62 and v < 0.92 and absf(u - 0.755) < 0.085:
				var ripple := sin(v * 190.0 + u * 26.0) * 0.5 + 0.5
				ripple *= 0.75 + (rng.randf() - 0.5) * 0.5
				var k := (1.0 - (v - 0.62) / 0.30) * 0.34
				if ripple > 0.68:
					col = col.lerp(gold, 0.26 * k)
			# Vignett + tuval dokusu. Alfa kanali 1.0'da kalmali: renk carpani
			# albayi da asagidan asagi sekillendirip yari saydam doku uretiyordu.
			var dx := (u - 0.5) * 2.0
			var dy := (v - 0.5) * 2.0
			var vig := 1.0 - 0.26 * clampf(dx * dx * 0.5 + dy * dy * 0.5, 0.0, 1.0)
			var grain := 1.0 + (rng.randf() - 0.5) * 0.05
			# Godot'ta Image'in 0. satiri dokunun UV v=0 kenaridir ve bu kenar
			# QuadMesh'te UST kenara denk gelir. Boyama uzayinda y=0 da gökyüzünün
			# tepe noktas oldugu icin satirlar dogrudan yazilir; bir kez daha
			# cevrilince tablo ters (ay asagida, siluet yukarida) cikiyordu.
			img.set_pixel(x, y, Color(col.r * vig * grain, col.g * vig * grain,
				col.b * vig * grain, 1.0))
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.roughness = 0.82
	mat.metallic = 0.0
	canvas.material_override = mat
	canvas.visible = true


## Tablodaki yapilari tanimlar: kubbe, iki minare, kubbe alemi, kale duvari.
func _skyline(u: float, v: float) -> bool:
	if v > 0.62 and v < 0.665 and u > 0.02 and u < 0.98:
		return true
	if v > 0.60 and v < 0.72 and u > 0.36 and u < 0.64:
		return true
	var dx := (u - 0.5) / 0.145
	var dy := (v - 0.60) / 0.175
	if v < 0.60 and dx * dx + dy * dy < 1.0:
		return true
	var tx := (u - 0.5) / 0.028
	var ty := (v - 0.40) / 0.028
	if tx * tx + ty * ty < 1.0:
		return true
	for m in [0.235, 0.765]:
		var mx: float = float(m)
		if absf(u - mx) < 0.016 and v > 0.30 and v < 0.63:
			return true
		if absf(u - mx) < 0.026 and v > 0.44 and v < 0.465:
			return true
		var cdx := (u - mx) / 0.026
		var cdy := (v - 0.30) / 0.055
		if cdx * cdx + cdy * cdy < 1.0:
			return true
	return false


# ---------------------------------------------------------------------------
# Pencere fonundaki ay: kare doku yerine yumusak disk
# ---------------------------------------------------------------------------

func _round_moons() -> void:
	var found: Array = []
	_collect_named(self, "Moon", found)
	if found.is_empty():
		return
	var n := 48
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in range(n):
		for x in range(n):
			var dxx := (float(x) - 23.5) / 21.0
			var dyy := (float(y) - 23.5) / 21.0
			var r := sqrt(dxx * dxx + dyy * dyy)
			var a := 1.0 - smoothstep(0.72, 1.0, r)
			var core := 1.0 - 0.35 * smoothstep(0.0, 0.9, r)
			img.set_pixel(x, y, Color(0.95 * core, 0.96 * core, 0.88 * core, a))
	var tex := ImageTexture.create_from_image(img)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_texture = tex
	mat.emission_enabled = true
	mat.emission = Color("#D8E0CC")
	mat.emission_energy_multiplier = 0.7
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	for node in found:
		var mi := node as MeshInstance3D
		if mi != null:
			mi.material_override = mat
	# Ayin etrafindaki hale: dokusuz kare quad oldugu icin pencerede
	# "kutu icinde ay" gibi okunuyordu (Gemini tur 2, madde 5). Kenarlari
	# sifira inen radyal bir hale dokusu giydirilir.
	var halos: Array = []
	_collect_named(self, "MoonHalo", halos)
	if halos.is_empty():
		return
	var himg := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in range(n):
		for x in range(n):
			var hxx := (float(x) - 23.5) / 23.5
			var hyy := (float(y) - 23.5) / 23.5
			var hr := clampf(sqrt(hxx * hxx + hyy * hyy), 0.0, 1.0)
			var ha := pow(1.0 - hr, 2.6) * 0.55
			himg.set_pixel(x, y, Color(0.72, 0.78, 0.84, ha))
	var hmat := StandardMaterial3D.new()
	hmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	hmat.albedo_texture = ImageTexture.create_from_image(himg)
	hmat.emission_enabled = true
	hmat.emission = Color("#93A2B4")
	hmat.emission_energy_multiplier = 0.35
	hmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	for node in halos:
		var hi := node as MeshInstance3D
		if hi != null:
			hi.material_override = hmat


func _collect_named(node: Node, target: String, out: Array) -> void:
	for c in node.get_children():
		if String((c as Node).name) == target:
			out.append(c)
		_collect_named(c, target, out)


func _find_named(node: Node, target: String) -> Node:
	for c in node.get_children():
		if String((c as Node).name) == target:
			return c
		var found := _find_named(c, target)
		if found != null:
			return found
	return null
