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
const ASSET_MAP_PATH := "res://data/asset_map.json"

var _sultans: Array = []
var _map_models: Dictionary = {}
var _map_markers: Dictionary = {}
var _book_rows: Dictionary = {}


func _init() -> void:
	_load_sultans()
	_load_asset_map()
	_build_study_room()
	_build_corridor()
	print("[BuildScenes] Tamamlandi.")
	quit()


## asset_map.json builder tarafindan salt-okunur okunur (autoload yok: --script modu).
func _load_asset_map() -> void:
	if not FileAccess.file_exists(ASSET_MAP_PATH):
		print("[BuildScenes] asset_map.json yok: kaide/prosedurel kararlar varsayilana duser.")
		return
	var f := FileAccess.open(ASSET_MAP_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if not (parsed is Dictionary):
		return
	var d: Dictionary = parsed as Dictionary
	if d.get("models") is Dictionary:
		_map_models = (d["models"] as Dictionary).duplicate(true)
	if d.get("by_marker") is Dictionary:
		_map_markers = (d["by_marker"] as Dictionary).duplicate(true)
	if d.get("book_rows") is Dictionary:
		_book_rows = (d["book_rows"] as Dictionary).duplicate(true)
	print("[BuildScenes] asset_map: ", _map_models.size(), " slot, ", _map_markers.size(), " marker.")


## Marker icin yerlesim plani (marker kaydi slot kaydini ezer). Bos = plan yok.
func _plan_for(slot: String, marker: String) -> Dictionary:
	var out: Dictionary = {}
	if _map_models.has(slot):
		out = (_map_models[slot] as Dictionary).duplicate(true)
	if marker != "" and _map_markers.has(marker):
		var over: Variant = _map_markers[marker]
		if over is Dictionary:
			for k in (over as Dictionary).keys():
				out[String(k)] = (over as Dictionary)[k]
	return out


## Kaide kurulacak mi? Plan yoksa (model bulunamadi) kaide placeholder olarak kalir.
func _needs_pedestal(slot: String, marker: String) -> bool:
	var plan := _plan_for(slot, marker)
	if plan.is_empty():
		return true
	var kind := String(plan.get("pedestal", "none"))
	return kind == "plinth" or kind == "niche"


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


## Sarkit avize: tavana aski cabasi + pirinc halka + isik veren ampuller + isik.
## Koridorda "yuzen parlak nokta" gorunumunu kaldirmak icin govde zorunlu.
func _pendant(parent: Node, pos: Vector3, energy: float, rng: float) -> void:
	var lamp := Node3D.new()
	lamp.name = "Pendant"
	lamp.position = pos
	parent.add_child(lamp)
	var brass := _mat(Color("#8A6D3B"), 0.45, 0.55)
	var rod := MeshInstance3D.new()
	rod.name = "Rod"
	var rc := CylinderMesh.new()
	rc.top_radius = 0.018
	rc.bottom_radius = 0.018
	rc.height = 1.02
	rc.material = brass
	rod.mesh = rc
	rod.position = Vector3(0, 0.53, 0)
	lamp.add_child(rod)
	var canopy := MeshInstance3D.new()
	canopy.name = "Canopy"
	var cc := CylinderMesh.new()
	cc.top_radius = 0.09
	cc.bottom_radius = 0.055
	cc.height = 0.07
	cc.material = brass
	canopy.mesh = cc
	canopy.position = Vector3(0, 1.02, 0)
	lamp.add_child(canopy)
	var ring := MeshInstance3D.new()
	ring.name = "Ring"
	var tr := TorusMesh.new()
	tr.inner_radius = 0.20
	tr.outer_radius = 0.26
	tr.material = brass
	ring.mesh = tr
	ring.position = Vector3(0, -0.04, 0)
	lamp.add_child(ring)
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color("#FFC978")
	glow.emission_enabled = true
	glow.emission = Color("#FFB763")
	glow.emission_energy_multiplier = 1.6
	for i in range(4):
		var a := TAU * float(i) / 4.0
		var bulb := MeshInstance3D.new()
		bulb.name = "Bulb%d" % (i + 1)
		var sph := SphereMesh.new()
		sph.radius = 0.055
		sph.height = 0.11
		sph.material = glow
		bulb.mesh = sph
		bulb.position = Vector3(cos(a) * 0.23, 0.02, sin(a) * 0.23)
		lamp.add_child(bulb)
	for c in lamp.get_children():
		if c is VisualInstance3D:
			(c as VisualInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_omni(lamp, "Light", Vector3(0, -0.08, 0), Color(1.0, 0.78, 0.52), energy, rng, false, 1.35)


func _environment() -> Environment:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#121A2A")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	# Gemini tur 1 (madde 2/3): oda kizil-sari baskin ve alt yarisi kapkara.
	# Dolgu isik daha parlak ve daha az doygun bir mavi-gri; sicak uygulamali
	# isiklar onun ustunde kalir. Glow esigi yukseltilip siddeti dusurulur ki
	# parlak lekeler etrafinda halo ("ikinci ay") olmasin.
	# Gemini tur 3 (madde 4): dolgu sicak-notr (mavi-gri yikamayi kesmek icin),
	# enerji 0.45 + exposure 1.35; SSAO iki katina yaklasan siddetle temaslari
	# gorunur kirilir.
	# Gemini tur 4 (madde 10): aksam paleti daha da kisitilir - dolgu isi
	# 0.36/0.31/0.28 @ 0.40, exposure 1.24. onceki degerler (0.45 @ 1.35 +
	# glow 2.2) avize/sarkit ampullerinde beyaz tasma ve tavanda "isik lekesi"
	# yapiyordu; SSIL 0.25 ile renk sicinmasi sinirli tutulur.
	env.ambient_light_color = Color(0.36, 0.31, 0.28)
	env.ambient_light_energy = 0.40
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.24
	env.tonemap_white = 1.85
	env.ssao_enabled = true
	env.ssao_radius = 0.55
	env.ssao_intensity = 1.6
	env.ssao_power = 1.0
	env.ssil_enabled = true
	# ssil_intensity bu motorda VAR (probe ile dogrulandi); kontrollu atama
	# yalniz korama olarak birakildi (farkli bir motor derlemesinde dusse de
	# builder'in calismaya devam etmesi icin).
	if "ssil_intensity" in env:
		env.set("ssil_intensity", 0.25)
	env.sdfgi_enabled = true
	# Gemini tur 3 (madde 4): cok hafif sicak volumetrik sis ile tum sahne tek
	# muze paletine oturur (yogunluk 0.0045; FPS olculur, dusukse kaldirilir.)
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.0045
	env.volumetric_fog_albedo = Color(0.72, 0.62, 0.52)
	# Glow: esik 2.2 -> 1.6, siddet 0.16 -> 0.18. Esik yukariydken ampuller
	# oldugu gibi patliyor, dusuk ama genis lekeler ise halo olusturuyordu;
	# simdi yalniz gercek isik kaynaklari parlar.
	env.glow_enabled = true
	env.glow_intensity = 0.18
	env.glow_bloom = 0.02
	env.glow_hdr_threshold = 1.6
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	# Hafif vinyet kenarlari toparlar (0.15 <= 0.18 tavan).
	# DIKKAT: Godot 4.2'de Environment.vignette OZELLIGI KALDIRILDI (3.x
	# ozelligiydi; 4.x'te canvas-item shader'i yapildi). Duz atama calisma
	# zamaninda "Invalid set index" hatasi verip fonksiyonu sonlandiriyordu
	# -> environment Nil kaliyordu. Bu yuzden kontrollu atama: 4.2'de
	# sessizce atlanir, ozellik geri gelirse kendiliginden uygulanir.
	if "vignette" in env:
		env.set("vignette_enabled", true)
		env.set("vignette", 0.15)
	# Uzaki bulanikligi: koridorun ucu (22 m+) hafif yumusar, oda etkilenmez.
	# DIKKAT (bu motorda test edildi): Godot 4.2 CameraAttributesPhysical'de
	# dof_* / Environment'ta dof_* OZELLIGI YOK (CAP_COUNT 27, vulkan surucusu
	# ile de dogrulandi). Duz atama "Invalid set index" hatasi verip
	# _environment() fonksiyonunu ORTASINDA kesiyordu -> Environment Nil
	# kaliyor, sahne dolgu isigi olmadan yaziliyordu (kok hata). Kontrollu
	# atama: motor bu ozellikleri sunarsa uygulanir, sunmazsa sessizce atlanir.
	if "dof_blur_far_enabled" in env:
		env.set("dof_blur_far_enabled", true)
		env.set("dof_blur_far_distance", 22.0)
		env.set("dof_blur_far_amount", 0.035)
		env.set("dof_blur_far_transition", 0.6)
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.03
	env.adjustment_saturation = 0.90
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
	# Kaide yalnizca eser sunumu icin; mobilya dogrudan zemine oturur.
	var ped_h := 0.0
	if _needs_pedestal(slot, name):
		ped_h = float(_plan_for(slot, name).get("pedestal_height", 0.5))
		var ped_material: StandardMaterial3D = ModelLoader.placeholder_material(slot)
		# Gemini tur 2 (madde 1): duz gri kub kaide ucuz duruyordu. Taban +
		# govde + kapak levhali tas kaideye cevrilir; yuzeyler pbr_slot ile
		# kutuphanedeki koyu mermer dokusunu alir.
		var base_t := 0.06
		var cap_t := 0.05
		var plinth := _mesh(marker, "PedestalBase", Vector3(size.x + 0.10, base_t, size.z + 0.10),
			Vector3(0, base_t * 0.5, 0), ped_material)
		plinth.set_meta("pbr_slot", "marble_cream_baroque")
		var body_h := maxf(ped_h - base_t - cap_t, 0.08)
		var ped_body_mesh := _mesh(marker, "Pedestal", Vector3(size.x * 0.94, body_h, size.z * 0.94),
			Vector3(0, base_t + body_h * 0.5, 0), ped_material)
		ped_body_mesh.set_meta("pbr_slot", "marble_cream_baroque")
		var cap := _mesh(marker, "PedestalCap", Vector3(size.x + 0.12, cap_t, size.z + 0.12),
			Vector3(0, ped_h - cap_t * 0.5, 0), ped_material)
		cap.set_meta("pbr_slot", "marble_cream_baroque")
		# Gemini tur 3 (madde 2): ust tabla koyu damarli mermer olmali; krem
		# mermer gövdeyle ayni kalip "beyaz kablo" gibi okunuyordu.
		if ped_material is StandardMaterial3D:
			var cap_mat := (ped_material as StandardMaterial3D).duplicate(true) as StandardMaterial3D
			cap_mat.albedo_color = cap_mat.albedo_color * Color(0.58, 0.56, 0.53)
			cap_mat.roughness = 0.48
			cap_mat.metallic_specular = 0.28
			cap.material_override = cap_mat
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
	marker.set_meta("pedestal_height", ped_h)
	# Model bu dugume yerlesir (kaide varsa ustune cikar).
	var model_anchor := Node3D.new()
	model_anchor.name = "ModelAnchor"
	model_anchor.position = Vector3(0, ped_h, 0)
	marker.add_child(model_anchor)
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
		var iscript: Variant = load("res://scripts/interactables/Interactable.gd")
		area.set_script(iscript)
		# GUARD: Interactable.gd derlenmezse (ornek autoload kimligi --script
		# modunda cozulemezse) asagidaki set() cagrilari SESSIZCE hicbir ise
		# yaramaz ve .tscn'e anchor_id/interact_type hic yazilmaz. Etkilesim
		# boyle bozuldu; artik yuksek sesle hata veriyor.
		if not area.has_method("trigger"):
			push_error("BuildScenes: Interactable.gd derlenemedi -> props kaybediliyor!")
			print("HATA | Interactable.gd derlenemedi; anchor_id='%s' yazilamadi" % anchor)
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
	# Pencere onlari (aciklik y 0.0..0.72 arasi kapali; caddi boslugu kalmasin).
	_solid(arch, "NorthBelowLeft", Vector3(1.3, 0.72, 0.35), Vector3(-2.85, 0.36, -6.675), wood)
	_solid(arch, "NorthBelowRight", Vector3(1.3, 0.72, 0.35), Vector3(2.85, 0.36, -6.675), wood)
	# Guney duvar (kapi aciklikli).
	_solid(arch, "SouthLeft", Vector3(3.9, 3.4, 0.35), Vector3(-3.05, 1.7, 6.675), wood)
	_solid(arch, "SouthRight", Vector3(3.9, 3.4, 0.35), Vector3(3.05, 1.7, 6.675), wood)
	_solid(arch, "SouthAboveDoor", Vector3(2.2, 0.2, 0.35), Vector3(0, 3.3, 6.675), wood)
	# Cikis kapisi: kanatlar kapali (oyuncu bosluga/void'a giremez).
	_double_door(arch, "Oda", 6.675, 0.35, 3.13)
	# Yan duvarlar.
	_solid(arch, "WestWall", Vector3(0.35, 3.4, 13.7), Vector3(-5.175, 1.7, 0), wood)
	_solid(arch, "EastWall", Vector3(0.35, 3.4, 13.7), Vector3(5.175, 1.7, 0), wood)
	# Tavan: kasetli duz tas tavan. Duvarlarin ustunu (3.40) 0.68 m tasarak
	# kapatir; eski iki egimli panelin biraktigi uc/kose bosluklari kaldirlidi.
	_solid(arch, "CeilingSlab", Vector3(11.7, 0.4, 14.7), Vector3(0, 3.6, 0), plaster)
	# Gemini tur 4 (madde 6): kiriş uçları duvar cephesiyle TAM esduzlemde
	# bitiyordu (x ±5.00) -> birlesme hattinda kirpisan cizgi/z-fighting.
	# Kirisler artik duvara 3 cm gomer; ayrica boyuna gergef duvarlara
	# degcek kadar uzatildi (onceki 12.9 ile kosede 5 cm'lik bosluk kaliyordu).
	for z in [-6.0, -4.0, -2.0, 0.0, 2.0, 4.0, 6.0]:
		_solid(arch, "Beam_Z%d" % int(z), Vector3(10.06, 0.25, 0.34), Vector3(0, 3.275, z), walnut)
	for x in [-3.4, 0.0, 3.4]:
		_solid(arch, "Rib_X%d" % int(x * 10.0), Vector3(0.3, 0.22, 13.06), Vector3(x, 3.29, 0), walnut)
	# Kaset panelleri (kirisek arasi, hafif kabartma) + silme/supurgelik.
	var coffer_m := _mat(Color("#B7A687"), 0.93)
	var coffer_inner := _mat(Color("#A29172"), 0.94)
	# Gemini tur 2 (madde 5): metalik rozet kasette "kara delik" gibi
	# okunuyordu (parlama + koyuk yansima); mat, sicak stuko malzemeye doner.
	var rose_m := _mat(Color("#C6B083"), 0.86, 0.12)
	for z in [-5.0, -3.0, -1.0, 1.0, 3.0, 5.0]:
		for x in [-1.7, 1.7]:
			_mesh(arch, "Coffer", Vector3(2.86, 0.06, 1.5), Vector3(x, 3.37, z), coffer_m)
			# Gemini tur 2 (madde 3): kasetler duz krem plakaydi; ic cita ve
			# orta rozet ile hafif kabartma verilir (12 kaset x 3 ek nesne).
			_mesh(arch, "CofferInner", Vector3(2.42, 0.05, 1.06), Vector3(x, 3.325, z), coffer_inner)
			_mesh(arch, "CofferRose", Vector3(0.62, 0.05, 0.62), Vector3(x, 3.288, z), rose_m)
			_mesh(arch, "CofferBoss", Vector3(0.24, 0.05, 0.24), Vector3(x, 3.255, z), rose_m)
	_solid(arch, "CorniceNorth", Vector3(10.2, 0.14, 0.18), Vector3(0, 3.33, -6.41), plaster)
	_solid(arch, "CorniceSouth", Vector3(10.2, 0.14, 0.18), Vector3(0, 3.33, 6.41), plaster)
	_solid(arch, "CorniceWest", Vector3(0.18, 0.14, 13.0), Vector3(-4.99, 3.33, 0), plaster)
	_solid(arch, "CorniceEast", Vector3(0.18, 0.14, 13.0), Vector3(4.99, 3.33, 0), plaster)
	# Lambri + supurgelik.
	# Gemini tur 4 (madde 4/5): lambrinin ARKA yuzu duvarin ic cephesiyle
	# tam ayni duzlemdeydi (merkez ±4.97 / ±6.47, kalinlik 0.06 -> arka yuz
	# tam ±5.00 / ±6.50). Sonuc: duvar-lambri birlesim hatinda yuzey
	# cakismasi (z-fighting) ve egik bakista titreisen moire deseni.
	# Lambri artik duvar duzleminin uzerinde merkezlenir: 0.03 m duvarda,
	# 0.03 m odada -> esduzlem yuz kalmadi, kabari okunuyor.
	# Kuzey cephesi parcalandi: eskiden 10 m'lik tek parca lambri iki
	# pencerenin altini (y 0.72..1.10) kapatip camin onunde siyah bant
	# yapiyordu; artik esik hattinda kesiliyor.
	_solid(arch, "WainscotNorthL", Vector3(1.5, 1.1, 0.06), Vector3(-4.25, 0.55, -6.5), walnut)
	_solid(arch, "WainscotNorthMid", Vector3(4.4, 1.1, 0.06), Vector3(0, 0.55, -6.5), walnut)
	_solid(arch, "WainscotNorthR", Vector3(1.5, 1.1, 0.06), Vector3(4.25, 0.55, -6.5), walnut)
	_solid(arch, "WainscotSouthL", Vector3(3.9, 1.1, 0.06), Vector3(-3.05, 0.55, 6.5), walnut)
	_solid(arch, "WainscotSouthR", Vector3(3.9, 1.1, 0.06), Vector3(3.05, 0.55, 6.5), walnut)
	_solid(arch, "WainscotWest", Vector3(0.06, 1.1, 13.0), Vector3(-5.0, 0.55, 0), walnut)
	_solid(arch, "WainscotEast", Vector3(0.06, 1.1, 13.0), Vector3(5.0, 0.55, 0), walnut)
	# Lambri ust silmesi (kapak listi): kabarin ustu kiris gibi okunsun.
	var rail := _mat(Color("#3E2A1A"), 0.47)
	_mesh(arch, "WainscotRailWest", Vector3(0.09, 0.05, 13.0), Vector3(-4.985, 1.125, 0), rail)
	_mesh(arch, "WainscotRailEast", Vector3(0.09, 0.05, 13.0), Vector3(4.985, 1.125, 0), rail)
	_mesh(arch, "WainscotRailNorthL", Vector3(1.5, 0.05, 0.09), Vector3(-4.25, 1.125, -6.485), rail)
	_mesh(arch, "WainscotRailNorthMid", Vector3(4.4, 0.05, 0.09), Vector3(0, 1.125, -6.485), rail)
	_mesh(arch, "WainscotRailNorthR", Vector3(1.5, 0.05, 0.09), Vector3(4.25, 1.125, -6.485), rail)
	_mesh(arch, "WainscotRailSouthL", Vector3(3.9, 0.05, 0.09), Vector3(-3.05, 1.125, 6.485), rail)
	_mesh(arch, "WainscotRailSouthR", Vector3(3.9, 0.05, 0.09), Vector3(3.05, 1.125, 6.485), rail)
	# Somine govdesi.
	# Gemini tur 4 (madde 6): lentonun genisligi yan bloklarin dis yüzleriyle
	# TAM ayniydi (±1.30) -> ocagin iki ust kosesinde dikey z-fighting cizgisi.
	# Lentol 3 cm tasirilir; kosede artik tek bir on yuz var.
	_solid(arch, "FireLeft", Vector3(0.6, 3.65, 0.95), Vector3(-1.0, 1.825, -6.05), slate)
	_solid(arch, "FireRight", Vector3(0.6, 3.65, 0.95), Vector3(1.0, 1.825, -6.05), slate)
	_solid(arch, "FireLintel", Vector3(2.66, 2.55, 0.95), Vector3(0, 2.375, -6.05), slate)
	# Gemini tur 3 (madde 2): ocak içi dis cepheyle ayni tas malzemeyi kullaniyor,
	# agiz "duvara acilmis acik renkli kesik" gibi okunuyordu. Ocak ici ayri,
	# cok koyu isi karasi malzemeye gecirildi.
	var fire_inner := StandardMaterial3D.new()
	fire_inner.albedo_color = Color(0.14, 0.11, 0.09)
	fire_inner.roughness = 0.95
	fire_inner.metallic_specular = 0.10
	fire_inner.normal_enabled = true
	fire_inner.normal_scale = 0.60
	_solid(arch, "FireBack", Vector3(1.4, 1.1, 0.1), Vector3(0, 0.55, -6.35), fire_inner)
	_solid(arch, "Hearth", Vector3(2.0, 0.12, 0.6), Vector3(0, 0.06, -5.55), slate)
	# Gemini tur 3 (madde 3): mantel üzerinde noktasal beyaz parlama; ceviz
	# cilasi matlastirildi (avize isigi altinda ayna gibi okunuyordu).
	var walnut_matte := _mat(Color("#3E2A1A"), 0.74)
	_solid(arch, "Mantle", Vector3(2.9, 0.14, 0.52), Vector3(0, 1.3, -5.82), walnut_matte)
	# Gemini tur 2 (madde 2): ocak agzi duz duvara acilmis kesik bir delik gibi
	# duruyordu; disa tasiyan mantoluk + yan sove (karkit) eklenir.
	_mesh(arch, "MantleApron", Vector3(2.5, 0.12, 0.4), Vector3(0, 1.17, -5.85), walnut_matte)
	for qx in [-1.34, 1.34]:
		_mesh(arch, "Quoin_%s" % ("L" if qx < 0.0 else "R"), Vector3(0.24, 2.6, 0.2),
			Vector3(qx, 1.3, -5.95), slate)
		_mesh(arch, "QuoinBase_%s" % ("L" if qx < 0.0 else "R"), Vector3(0.32, 0.18, 0.3),
			Vector3(qx, 0.09, -5.92), slate)
		_mesh(arch, "QuoinCap_%s" % ("L" if qx < 0.0 else "R"), Vector3(0.32, 0.14, 0.3),
			Vector3(qx, 2.65, -5.92), slate)
	# --- Somine ici: isi, is, ızgara, kor yataği, kütükler, kül ---
	# Gemini tur 3 (madde 2): izgara metalik 0.65 (daha az ayni).
	var iron := _mat(Color("#2A2A2E"), 0.5, 0.65)
	var soot := StandardMaterial3D.new()
	soot.albedo_color = Color("#120E0C")
	soot.roughness = 0.98
	_mesh(arch, "SootBack", Vector3(1.36, 1.14, 0.03), Vector3(0, 0.57, -6.28), soot)
	for sx in [-0.62, 0.62]:
		_mesh(arch, "SootSide", Vector3(0.03, 1.1, 0.7), Vector3(sx, 0.55, -5.94), soot)
	var ash := _mat(Color("#332E28"), 0.98)
	_mesh(arch, "AshBed", Vector3(1.3, 0.05, 0.66), Vector3(0, 0.025, -5.94), ash)
	for i in range(6):
		# Gemini tur 4 (madde 7): izgara cabalari 4-5 cm'lik "kutu" gibi
		# okunuyordu; ince demir cubuk (0.026 m) + ayni adimli ust izgara.
		_mesh(arch, "GrateBar_%d" % i, Vector3(0.026, 0.028, 0.6), Vector3(-0.54 + float(i) * 0.216, 0.09, -5.94), iron)
	_mesh(arch, "GrateFront", Vector3(1.3, 0.04, 0.03), Vector3(0, 0.1, -5.62), iron)
	_mesh(arch, "GrateBack", Vector3(1.3, 0.04, 0.03), Vector3(0, 0.1, -6.24), iron)
	var ember := StandardMaterial3D.new()
	# Gemini tur 2 (madde 2): kor yatai ocak zeminini dolduran neon sari bir
	# kutuya donusmustu. Kor artik yalnizca kutuklerin altindaki dar bir serit;
	# zemin koyu kul/komur olarak kalir.
	# Gemini tur 3 (madde 2): kor rengi koyu turuncu-kirmizi (0.72/0.20/0.04),
	# emisyon enerji 0.40.
	ember.albedo_color = Color(0.72, 0.20, 0.04)
	ember.emission_enabled = true
	ember.emission = Color("#D8380A")
	ember.emission_energy_multiplier = 0.40
	ember.roughness = 0.95
	ember.metallic_specular = 0.1
	_mesh(arch, "EmberBed", Vector3(0.62, 0.03, 0.26), Vector3(0, 0.115, -5.9), ember)
	_build_fire_logs(arch)
	var charlog := _mat(Color("#241B14"), 0.92)
	# Gemini tur 2 (madde 2): eski 1,02 m'lik uclu "kirik kütük" demeti ocak
	# agzindan disari dogru egili duruyordu ve yeni kutuk yigininin ayni
	# adlarini tekrarlayarak "agizda capraz acik renkli borular" yaratirdi.
	# Yigin artik yalnızca _build_fire_logs() tarafindan kurulur.
	_mesh(arch, "Kindling", Vector3(0.4, 0.05, 0.24), Vector3(0.0, 0.16, -5.94), charlog,
		Vector3(0, deg_to_rad(28), 0))
	var poker := _mat(Color("#3A3630"), 0.45, 0.7)
	_mesh(arch, "Poker", Vector3(0.03, 0.78, 0.03), Vector3(1.02, 0.39, -5.7), poker,
		Vector3(deg_to_rad(8), 0, deg_to_rad(6)))
	# Kapi kanatlari _double_door tarafindan kurulur (eski tek parca DoorL/
	# DoorR kopyalari kanadi ve tasligi maskeliyordu, kaldirildi).
	# Somine ustu tablo (cerceve somine yuzeyinde).
	# Gemini tur 4 (madde 7): cerceve tek duz plaka ve ayni-parlak altin
	# malzemeydi (metallic 0.92) -> spot altinda kucuk ama siddetli beyaz
	# "hotspot" lekesi. Cerceve uc kademeli altin varaga cevrilir: her
	# kademenin roughness/metallic degeri farkli, yuzeyler esduzlem degil,
	# golge atarlar. Tablo 16 cm asagi alinir (somine-mantel baglantisi
	# okunsun); spot duvardan 0.53 m one, 42 derece koni, enerji 0.55.
	var paint_y := 2.32
	var gold_outer := StandardMaterial3D.new()
	gold_outer.albedo_color = Color("#8E6E32")
	gold_outer.metallic = 0.18
	gold_outer.metallic_specular = 0.20
	gold_outer.roughness = 0.76
	var gold_mid := StandardMaterial3D.new()
	gold_mid.albedo_color = Color("#B8963E")
	gold_mid.metallic = 0.25
	gold_mid.metallic_specular = 0.20
	gold_mid.roughness = 0.70
	var gold_lip := StandardMaterial3D.new()
	gold_lip.albedo_color = Color("#C8A24E")
	gold_lip.metallic = 0.28
	gold_lip.metallic_specular = 0.22
	gold_lip.roughness = 0.68
	# Gemini tur 4 (madde 7) duzeltme: eski "kademeli cerceve" ICICE DOLU
	# uc kutuydu; en ondeki kutu (Lip, 1.10 x 0.86, on yuzi z=-5.43) tuvali
	# (1.02 x 0.78, z=-5.445) TAMAMEN kapatiyordu -> tablo boş bir krem
	# levha gibi gorunuyordu (resim kayip). Kademeler artik 4'ser cubuktan
	# olusan gercek CERCEVE (halka): her kademenin ic acilimi tuvalden 1-2 cm
	# kucuk, yani cubuklar tuvalin kenarini uzerine biner.
	for tier in [
		["PaintingFrameOuter", Vector2(1.30, 1.06), 0.10, 0.07, -5.545, gold_outer],
		["PaintingFrameMid", Vector2(1.18, 0.94), 0.09, 0.09, -5.50, gold_mid],
		["PaintingFrameLip", Vector2(1.08, 0.84), 0.04, 0.04, -5.46, gold_lip],
	]:
		for bar_mi in _picture_frame(arch, String(tier[0]), tier[1] as Vector2, float(tier[2]),
				float(tier[3]), Vector3(0, paint_y, float(tier[4])), tier[5] as Material):
			bar_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			bar_mi.set_meta("pbr_slot", "gilt_frame")
	var canvas := MeshInstance3D.new()
	canvas.name = "PaintingCanvas"
	var cq := QuadMesh.new()
	cq.size = Vector2(1.02, 0.78)
	var canvas_material: StandardMaterial3D = _mat(Color(0.18, 0.14, 0.11), 0.88, 0.0)
	canvas_material.emission_enabled = false
	cq.material = canvas_material
	canvas.mesh = cq
	canvas.position = Vector3(0, paint_y, -5.445)
	arch.add_child(canvas)
	# Tablo isigi: somine gengesi ic kosekte kaldigi icin tuval hic
	# aydinlanmiyordu; tavandan asagiya bakan sicak bir spot eklenir.
	var painting_light := SpotLight3D.new()
	painting_light.name = "PaintingLight"
	# Gemini tur 4 (madde 7) ikinci deneme: ışık tuvalin hemen üstüne/önüne
	# (3.05 / z -5.05) konunca alt kademe tuvalden DAHA YAKIN kalıyordu ve
	# maksimum yoğunluk tablonun altına, çıtanın ortasına düşüyordu (02/03
	# karelerindeki parlak leke). Işık yükseltilip geriye alındı: demet artık
	# tuvale daha yatay açıyla geliyor, en parlak nokta tablonun ortasına
	# yayılıyor, çıta gölgede kalıyor.
	painting_light.position = Vector3(0.0, 3.30, -4.60)
	painting_light.light_color = Color("#FFCB8A")
	# Gemini tur 4 (madde 7) duzeltme: 42 daraci + 0.55 enerji tuvalin ortesinde
	# parlak bir "leke" birakiyordu. Konume yukari/geriye alindigi icin artik
	# daha yatay gelen demet 45 dereceyle tuvale yayilir; enerji hafif yukseldi
	# (mesafe artti) ama tepe nokta artik cikta degil tablonun ortasinda.
	painting_light.light_energy = 0.50
	painting_light.spot_range = 4.0
	painting_light.spot_angle = 45.0
	painting_light.spot_attenuation = 1.0
	painting_light.shadow_enabled = true
	# Gemini tur 2 (madde 2): cerceve golge atmadigi icin tablo "duvara
	# yapistirilmis cikartma" gibi okunuyordu; spot artik golge atar.
	painting_light.shadow_blur = 0.6
	painting_light.shadow_bias = 0.08
	root.add_child(painting_light)
	painting_light.look_at_from_position(Vector3(0.0, 3.30, -4.60), Vector3(0.0, 2.35, -5.45), Vector3.UP)
	# Hali.
	var decor := Node3D.new()
	decor.name = "Decor"
	root.add_child(decor)
	var rug := MeshInstance3D.new()
	rug.name = "Rug"
	var rug_mesh := PlaneMesh.new()
	# Gemini tur 3 (madde 3): 8.6x11.8 halı parkeyi tamamen yutuyordu; oturma
	# grubunun altına 4.2x5.8 m + cevrede okunur koyu parke.
	rug_mesh.size = Vector2(4.2, 5.8)
	rug_mesh.material = _mat(Color("#7A2E2E"), 0.92)
	rug.mesh = rug_mesh
	rug.set_meta("pbr_slot", "rug_persian")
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
	# Aplikler + masa lambasi (avizeler FurnitureSlots altindaki isaretlere asilir).
	# Aplikler duvara monteli (x = 4.9): eskiden 0.5 m havada duruyordu.
	# Gemini tur 4 (madde 8): aplik isigi ayri bir dugumdu (x = ±0.84) ve
	# 1.95 enerji / 10 m kapsamla odayi amber renkte yikayip tasma yapiyordu;
	# govdeden bagimsiz oldugu icin de isik "duvardan cikan gorunmez nokta"
	# gibi duruyordu. Artik isik armaturun cam kuresinin icinde (govdeyle
	# birlikte) ve spec degerlerinde: (1.0,0.76,0.46) @ 0.85, 5.8 m, golgesiz.
	for sx in [-4.9, 4.9]:
		for z in [-3.15, -0.55, 2.05]:
			_sconce(root, Vector3(sx, 1.86, z), -signf(sx))
	# Guney kapisi cephesi: kapinin ve cevreduvarin okunmasi icin iki aplik +
	# tavadan yikama. (Bu cephe hic isik almadigi icin tamamen siyah kaliyordu.)
	for dz in [-1.85, 1.85]:
		_lamp(root, "SouthDoorLamp_%d" % int(absf(dz) * 100.0), Vector3(dz, 2.28, 6.4), PI)
	_omni(root, "SouthDoorWash", Vector3(0.0, 2.6, 5.2), Color("#FFD2A4"), 2.1, 7.5, false, 1.25)
	_omni(root, "ConsoleLamp", Vector3(3.95, 1.35, -5.85), Color("#FFC584"), 2.2, 5.5, true)
	# Somine cephesi yikamasi: tasliklar ateş isigindan yalnizca ocak agzinda
	# pay aliyordu. Düsük enerjili, geriden gelen nötr yikama: cephe okunur,
	# ama duvarda beyaz patlama olusmaz (eskiden 1.8 enerjiyle 0.4 m mesafede
	# devasa bir beyaz leke birakirdi).
	# Gemini tur 4 (madde 7) duzeltme: yikama (1.95 / -4.45)'te, yani tam
	# tablonun alt kenari hizasinda ve duvara 1 m mesafedeydi; omni isigin
	# duvardaki en parlak noktasi karsisindaki noktadir -> cercevenin alt
	# ortasinda yuvarlak beyaz leke (02/03 kareleri; PaintingLight kapatilarak
	# kanitlandi). Işık tablo yuksekligine yapistirildi ve duvardan 1.5 m
	# geriye alindi: aydinlama genisleyip yumusadi, tepe noktasi artik
	# tablonun ortasina yayiliyor.
	_omni(root, "FireplaceWash", Vector3(0.0, 2.30, -3.95), Color("#FFE0BE"), 0.5, 6.0, false, 1.4)
	# Mobilya slotlari (asset_map.json: slot -> gercek .gltf modeli).
	var slots := Node3D.new()
	slots.name = "FurnitureSlots"
	root.add_child(slots)
	# Gemini tur 2 (madde 4): masanin ustundeki dikey kitap kitligi girinti
	# hattini kesiyordu; masa bati duvarina yaklastirilir, kitap kitligi
	# kapi -> somine ekseninden cikar. Yuvarlak tepeli dolap (credenza) sol
	# pencerenin onunden kaldirilip kuzeybati kosesine duvara yaslanir.
	_slot(slots, "executive_desk", Vector3(-3.05, 0, 2.35), 0.0, "desk", Vector3(1.34, 0.78, 0.83), 0.0, "executive_desk", "Çalışma Merkezi", "desk")
	_slot(slots, "desk_chair", Vector3(-3.05, 0, 1.15), deg_to_rad(162.0), "office_chair", Vector3(0.6, 1.05, 0.62), 0.0, "", "", "")
	_slot(slots, "left_back_credenza", Vector3(-4.75, 0, -6.0), deg_to_rad(90.0), "credenza", Vector3(0.95, 1.5, 0.5), 0.0, "", "", "")
	# Gemini tur 2 (madde 4): sehpa tam kapi -> somine ekseni uzerinde ve
	# uzerindeki dik kitap sirasi alevlerin alt yarisiyla cakisiyordu;
	# eksen kenarina alinir, govde alcaltilir, karsisindaki koltuk acisi
	# sevpa dogru cevrilir.
	_slot(slots, "hearth_coffee_table", Vector3(1.05, 0, -3.15), deg_to_rad(18.0), "coffee_table", Vector3(1.3, 0.44, 1.3), 0.0, "", "", "")
	_slot(slots, "armchair_left", Vector3(-1.85, 0, -4.75), deg_to_rad(38.0), "armchair", Vector3(0.86, 1.34, 0.8), 0.0, "", "", "")
	_slot(slots, "armchair_right", Vector3(2.45, 0, -4.35), deg_to_rad(-125.0), "armchair", Vector3(0.86, 1.34, 0.8), 0.0, "", "", "")
	# Gemini tur 2 (madde 4): sedir bati duvarindaki kitapligin tam onunde
	# duruyordu; somineye bakan oturma grubuna tasindi (orta eksen bos).
	_slot(slots, "chesterfield_sofa", Vector3(-2.65, 0, -2.3), deg_to_rad(10.0), "sofa", Vector3(2.45, 1.24, 0.86), 0.0, "", "", "")
	_slot(slots, "leather_ottoman", Vector3(2.55, 0, 3.35), 0.0, "ottoman", Vector3(0.95, 0.43, 0.95), 0.0, "", "", "")
	_slot(slots, "round_coffee_table", Vector3(1.35, 0, 1.55), 0.0, "round_table", Vector3(1.16, 0.82, 1.16), 0.0, "", "", "")
	_slot(slots, "round_end_table", Vector3(2.75, 0, -2.6), 0.0, "end_table", Vector3(0.46, 0.9, 0.46), 0.0, "", "", "")
	_slot(slots, "vintage_globe", Vector3(3.9, 0, -0.2), 0.0, "globe", Vector3(0.62, 0.92, 0.62), 0.0, "vintage_globe", "Sultan İndeksi", "globe")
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
		# Yerel eksen: genislik 2.0 (X), yukseklik 2.2 (Y), derinlik 0.6 (Z).
		# Marker yaw +/-90 ile yan duvara cevrilir -> duvar boyunca 2.0 m yer kaplar.
		_slot(slots, slot_name, Vector3(-4.62, 0, z), deg_to_rad(90.0), "bookshelf", Vector3(2.0, 2.2, 0.6), 0.0, anchor, label, itype)
		_slot(slots, "bookshelf_e_%d" % int(z), Vector3(4.62, 0, z), deg_to_rad(-90.0), "bookshelf", Vector3(2.0, 2.2, 0.6), 0.0, "", "", "")
	_slot(slots, "bookshelf_s_l", Vector3(-3.05, 0, 6.05), 0.0, "bookshelf", Vector3(2.0, 2.2, 0.6), 0.0, "", "", "")
	_slot(slots, "bookshelf_s_r", Vector3(3.05, 0, 6.05), 0.0, "bookshelf", Vector3(2.0, 2.2, 0.6), 0.0, "", "", "")
	_slot(slots, "right_console", Vector3(3.95, 0, -5.85), 0.0, "console", Vector3(1.6, 0.72, 0.42), 0.0, "", "", "")
	# Avize isaretleri: asset_map modeli asilir, yoksa prosedurel govde kalir.
	# Avizeler orta eksenden (kapi -> somine hattindan) yana alinir: eskiden tam
	# eksen üzerinde asildiklari icin somine ustü tablosunu kapisliyorlardi
	# (Gemini tur 1, madde 3). Simdi biri calisma masasinin, digeri okuma
	# kosesinin uzerinde; somine cephesi agik.
	# Gemini tur 3 (madde 3): sol avize kitaplik cephesine yakindi; 45 cm sola.
	# Gemini tur 4 (madde 9): avize isaretleri tavan duzleminin (3.40) 4 cm
	# altindaydi; .gltf avizenin tepesi tavana gomuluyordu ("avize tavanda
	# kayboluyor") ve govdenin tek isigi tavana yapisik oldugu icin oda
	# sönük okunuyordu. Isaret 3.36'ya iniyor, tavan rozeti + ana isik ayri
	# bir dugume tasiyor (ModelLoader yedek govdeyi gizleyince yok olmuyor).
	var av_y := 3.36
	var av_front := _slot(slots, "SalonAvize", Vector3(-2.75, av_y, -0.55), 0.0, "chandelier", Vector3(0.8, 0.95, 0.8), 0.0, "", "", "")
	_build_chandelier(av_front, "FallbackBody", Vector3(0, -0.55, 0))
	_chandelier_mount(av_front, 2.2, 11.0, true)
	var av_back := _slot(slots, "SalonAvizeBack", Vector3(2.45, av_y, -3.35), 0.0, "chandelier", Vector3(0.8, 0.95, 0.8), 0.0, "", "", "")
	_build_chandelier(av_back, "FallbackBody", Vector3(0, -0.55, 0))
	_chandelier_mount(av_back, 2.0, 10.5, false)
	_firewood_rack(decor, Vector3(-2.3, 0, -6.05))
	# Spawn + kapi.
	var spawn := Marker3D.new()
	spawn.name = "SpawnPoint"
	spawn.position = Vector3(0.35, 0.0, 4.15)
	root.add_child(spawn)
	var door := Area3D.new()
	door.name = "SouthDoorArea"
	door.collision_layer = 2
	door.collision_mask = 4
	door.position = Vector3(0, 1.6, 6.58)
	door.set_script(load("res://scripts/interactables/Interactable.gd"))
	door.set("anchor_id", "south_door")
	door.set("label", "Sultan Koridoru")
	door.set("interact_type", "door")
	var dcs := CollisionShape3D.new()
	var dshape := BoxShape3D.new()
	# Kapali kapi onunde dar gecis kutusu: oyuncu kanada degmeden tetiklenir,
	# isin kokeni kutu disarinda kaldigi icin E ile de gecilir.
	dshape.size = Vector3(2.2, 3.2, 0.25)
	dcs.shape = dshape
	door.add_child(dcs)
	root.add_child(door)
	_save(root, STUDY_PATH)
	root.free()


## Ocak ici: demir izgara + yatan kutukler. Alev partikulleri (0, 0.15,
## -6.05) noktasindan dogar; kutukler olmadan alevler havada duran bir
## sarı kutu gibi okunuyordu (Gemini tur 2, madde 2).
func _build_fire_logs(arch: Node) -> void:
	var iron := _mat(Color("#221D1A"), 0.5, 0.65)
	for i in range(3):
		_mesh(arch, "GrateBar_%d" % i, Vector3(1.16, 0.026, 0.026),
			Vector3(0, 0.145, -6.36 + float(i) * 0.16), iron)
	for gx in [-0.56, 0.56]:
		_mesh(arch, "GrateSide_%s" % ("L" if gx < 0.0 else "R"), Vector3(0.026, 0.045, 0.44),
			Vector3(gx, 0.14, -6.1), iron)
	# Gemini tur 3 (madde 2): kabuk koyu ama gorunur kahve (0.24/0.13/0.07);
	# korlenmis govde emisyonu yansina dusuruldu ki agizda esmer duruslar.
	var bark := _mat(Color(0.24, 0.13, 0.07), 0.90)
	var embered := _mat(Color("#2B1508"), 0.94)
	embered.emission_enabled = true
	embered.emission = Color("#6A2405")
	embered.emission_energy_multiplier = 0.35
	# [x, y, z, uzunluk, yarisicap, yun, kor_mu]
	# Gemini tur 2 (madde 2): kiviteler agzin onune tasmis, "havada asili
	# iki boru" gibi okunuyordu; hepsi ocak kasasinin icine alinir.
	# Tur 3: renkler korlenmis oduna cevrilir (agizda acik renkli silindir
	# lekesi olmasin), yunler kesisilmeyecek sekilde yakinsitilir.
	var logs: Array = [
		# Arkada duvara paralel iki kütük: alevlerin dibi.
		[-0.2, 0.3, -6.26, 0.6, 0.068, 3.0, true],
		[0.22, 0.3, -6.24, 0.56, 0.066, -4.0, true],
		# Önde ızgaraya dik iki kütük: ziyaretçiye bakan kor kesit yüzleri
		# (Gemini tur 2, madde 2'deki "agizda capraz acik renkli borular"
		# görünümü böylece ortadan kalkar).
		[-0.26, 0.18, -6.06, 0.5, 0.072, 92.0, true],
		[0.26, 0.18, -6.06, 0.5, 0.072, 87.0, true],
	]
	var cut := _mat(Color("#5E4227"), 0.92)
	# Kesit yuzleri isik almadiyi icin simsiyah kaliyordu; kor isigi verilir.
	cut.emission_enabled = true
	cut.emission = Color("#5A2005")
	cut.emission_energy_multiplier = 0.22
	for i in range(logs.size()):
		var d: Array = logs[i]
		var log := MeshInstance3D.new()
		log.name = "Log_%d" % i
		var cyl := CylinderMesh.new()
		cyl.top_radius = float(d[4])
		cyl.bottom_radius = float(d[4]) * 0.92
		cyl.height = float(d[3])
		cyl.radial_segments = 8
		cyl.rings = 2
		cyl.material = embered if bool(d[6]) else bark
		log.mesh = cyl
		log.position = Vector3(float(d[0]), float(d[1]), float(d[2]))
		log.rotation = Vector3(0.0, deg_to_rad(float(d[5])), PI * 0.5)
		log.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		arch.add_child(log)
		# Kütük kesit yuzleri: silindirin kapaklari isik almadigi icin
		# "siyah delik" gibi okunuyordu; acik renkli odun gerdani eklenir.
		var half := float(d[3]) * 0.5
		for e in range(2):
			var end := MeshInstance3D.new()
			end.name = "LogEnd_%d_%d" % [i, e]
			var ec := CylinderMesh.new()
			ec.top_radius = float(d[4]) * 0.86
			ec.bottom_radius = float(d[4]) * 0.86
			ec.height = 0.014
			ec.radial_segments = 8
			ec.material = cut
			end.mesh = ec
			var ey := half - 0.004
			if e == 0:
				ey = -ey
			end.position = Vector3(0.0, ey, 0.0)
			end.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			log.add_child(end)


func _build_window(decor: Node, root: Node, side: float) -> void:
	# Aciklik: x 2.2..3.5, y 0.0..2.2 (pencere alti paneli ayrica orulur).
	var x := 2.85 * side
	var frame := _mat(Color("#3E2A1A"), 0.47)
	var win := Node3D.new()
	win.name = "Window_%d" % int(side)
	win.position = Vector3(x, 0, -6.45)
	decor.add_child(win)
	_mesh(win, "JambL", Vector3(0.12, 1.62, 0.25), Vector3(-0.59, 1.45, 0), frame)
	_mesh(win, "JambR", Vector3(0.12, 1.62, 0.25), Vector3(0.59, 1.45, 0), frame)
	# Gemini tur 4 (madde 9 - "perde denizligi kesiyor"): denizlik 0.36 m
	# derinlikle odaya 0.26 m tasiyordu; perde kirisleri (z -6.36..-6.26)
	# denizligin icinden geciyordu. Denizlik 0.30 m derinlige dusurulup
	# duvara dogru alinir (odaya 0.13 m tasr), perdeler 12 cm odaya alinir.
	_mesh(win, "Sill", Vector3(1.5, 0.12, 0.30), Vector3(0, 0.69, -0.07), frame)
	_mesh(win, "Head", Vector3(1.5, 0.14, 0.25), Vector3(0, 2.27, 0), frame)
	_mesh(win, "MullionV", Vector3(0.06, 1.44, 0.08), Vector3(0, 1.46, 0), frame)
	_mesh(win, "MullionH", Vector3(1.18, 0.06, 0.08), Vector3(0, 1.46, 0), frame)
	var glass := MeshInstance3D.new()
	glass.name = "Glass"
	var gq := QuadMesh.new()
	gq.size = Vector2(1.18, 1.44)
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.08, 0.12, 0.18, 0.28)
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	# Yansima sogutulur: kaba pürüzlülük + metalik değil, aksi halde odadaki
	# iki aplik camda "ikinci bir ay" gibi parliyordu.
	gm.roughness = 0.32
	gm.metallic = 0.0
	gq.material = gm
	glass.mesh = gq
	glass.position = Vector3(0, 1.46, -0.05)
	win.add_child(glass)
	var backdrop := MeshInstance3D.new()
	backdrop.name = "Backdrop"
	var bq := QuadMesh.new()
	bq.size = Vector2(2.6, 2.4)
	var bm := StandardMaterial3D.new()
	bm.albedo_color = Color("#16294A")
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bq.material = bm
	backdrop.mesh = bq
	backdrop.position = Vector3(0, 1.5, -1.1)
	win.add_child(backdrop)
	var trees := MeshInstance3D.new()
	trees.name = "TreeBand"
	var tq := QuadMesh.new()
	tq.size = Vector2(2.6, 0.7)
	var tm := StandardMaterial3D.new()
	tm.albedo_color = Color("#0A1018")
	tm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tq.material = tm
	trees.mesh = tq
	trees.position = Vector3(0, 0.62, -1.05)
	win.add_child(trees)
	# Perde: kirisiklar birbirine degerek tek parca kumas paneli olusturur.
	# Yuvarlak silindirler "yesil boru / bambu" gibi okunuyordu (Gemini tur 2,
	# madde 5); derinlik eezilip kirisiklar genisletildi.
	# Gemini tur 4 (madde 9): kirisiklar 12 segmentli "kose kose boru" gibi
	# okunuyordu (20 segmente cikarilir) ve z -6.31'de denizligin icinden
	# geciyordu; 13 cm odaya alinir, aralarinda ~6 cm bosluk birakilir.
	var curtain := _mat(Color("#5B4F43"), 0.90)
	for cs_side in [-1.0, 1.0]:
		for f in range(4):
			var fold := MeshInstance3D.new()
			fold.name = "Curtain_%d_%d" % [int(side * cs_side), f]
			var fcm := CylinderMesh.new()
			fcm.top_radius = 0.085
			fcm.bottom_radius = 0.11
			fcm.height = 2.06 - 0.03 * float(f)
			fcm.radial_segments = 20
			fcm.material = curtain
			fold.mesh = fcm
			fold.set_meta("pbr_slot", "curtain_taupe")
			fold.scale = Vector3(1.0, 1.0, 0.72)
			fold.position = Vector3(x + (0.6 + 0.13 * float(f)) * cs_side, 1.33,
				-6.18 + (0.055 if f % 2 == 0 else -0.02))
			decor.add_child(fold)
	# Korns + toplar: eskiden yalniz incecik bir perde cubugu vardi (kumas
	# tavandan boslukta kaliyordu); korns perdelerin ustunu kapatir.
	var rod_mat := _mat(Color("#8A6D3B"), 0.45, 0.55)
	var cornice := _mesh(decor, "CurtainCornice_%d" % int(side), Vector3(2.14, 0.09, 0.13),
		Vector3(x, 2.46, -6.16), rod_mat)
	cornice.set_meta("pbr_slot", "brass_antique")
	_mesh(decor, "CurtainRod_%d" % int(side), Vector3(1.9, 0.05, 0.05), Vector3(x, 2.38, -6.18),
		rod_mat)
	for end_x in [-1.03, 1.03]:
		var fin := MeshInstance3D.new()
		fin.name = "CurtainFinial_%d_%s" % [int(side), ("L" if end_x < 0.0 else "R")]
		var fsp := SphereMesh.new()
		fsp.radius = 0.045
		fsp.height = 0.09
		fsp.radial_segments = 16
		fsp.rings = 8
		fsp.material = rod_mat
		fin.mesh = fsp
		fin.position = Vector3(x + end_x, 2.46, -6.16)
		fin.set_meta("pbr_slot", "brass_antique")
		decor.add_child(fin)
	# Ay: fon panosunun ustunda soluk isikli disk (gece gogusu okunsun).
	# Gemini tur 1 (madde 3): cap ve isik saçilimi kucultuldu.
	# Gemini tur 2 (madde 4): iki pencerede de birebir ayni pikselde duran
	# disk "kopya ay" hissi veriyordu; tek ortak ay soldaki pencerede kalir.
	if side < 0.0:
		var moon := MeshInstance3D.new()
		moon.name = "Moon"
		var mq := QuadMesh.new()
		mq.size = Vector2(0.13, 0.13)
		var mm := StandardMaterial3D.new()
		mm.albedo_color = Color("#D6D3C4")
		mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mm.emission_enabled = true
		mm.emission = Color("#B9C2AE")
		mm.emission_energy_multiplier = 0.28
		mq.material = mm
		moon.mesh = mq
		moon.position = Vector3(-0.42, 1.96, -1.06)
		win.add_child(moon)
		var halo := MeshInstance3D.new()
		halo.name = "MoonHalo"
		var hq := QuadMesh.new()
		hq.size = Vector2(0.22, 0.22)
		var hm := StandardMaterial3D.new()
		hm.albedo_color = Color(0.62, 0.68, 0.66, 0.16)
		hm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		hm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		hm.emission_enabled = true
		hm.emission = Color("#8E9AA6")
		hm.emission_energy_multiplier = 0.12
		hq.material = hm
		halo.mesh = hq
		halo.position = Vector3(-0.42, 1.96, -1.08)
		win.add_child(halo)
	var spot := SpotLight3D.new()
	spot.name = "Moonlight_%d" % int(side)
	spot.position = Vector3(x, 1.7, -6.3)
	spot.light_color = Color("#6E96D8")
	spot.light_energy = 0.6
	spot.spot_range = 12.0
	spot.spot_angle = 36.0
	spot.spot_attenuation = 1.2
	spot.shadow_enabled = true
	# Ay isigi avizenin/goclugun golgesini yere basmasin: golge kapali
	# (Gemini tur 1, golge madde'si).
	spot.shadow_enabled = false
	spot.add_to_group("daynight_window")
	root.add_child(spot)
	spot.look_at_from_position(Vector3(x, 1.7, -6.3), Vector3(x * 0.45, 0.0, -2.0), Vector3.UP)


## Resim cercevesi: 4 cubuktan olusan HALKA (içi bos kutu). Ici dolu kutu
## yapilirsa sergi yuzeyini (tuvali) kapatir - tur 4'te tam bu hata oldu.
## Doner: olusturulan MeshInstance3D listesi (cagiran tarafa isim/meta
## vermek icin).
func _picture_frame(parent: Node, base_name: String, outer: Vector2, bar: float,
		depth: float, pos: Vector3, mat: Material) -> Array:
	var made: Array = []
	var side_h: float = maxf(0.02, outer.y - 2.0 * bar)
	made.append(_mesh(parent, base_name + "Top", Vector3(outer.x, bar, depth),
			Vector3(pos.x, pos.y + outer.y * 0.5 - bar * 0.5, pos.z), mat))
	made.append(_mesh(parent, base_name + "Bottom", Vector3(outer.x, bar, depth),
			Vector3(pos.x, pos.y - outer.y * 0.5 + bar * 0.5, pos.z), mat))
	made.append(_mesh(parent, base_name + "Left", Vector3(bar, side_h, depth),
			Vector3(pos.x - outer.x * 0.5 + bar * 0.5, pos.y, pos.z), mat))
	made.append(_mesh(parent, base_name + "Right", Vector3(bar, side_h, depth),
			Vector3(pos.x + outer.x * 0.5 - bar * 0.5, pos.y, pos.z), mat))
	return made


func _build_chandelier(root: Node, name: String, pos: Vector3) -> void:
	var ch := Node3D.new()
	ch.name = name
	ch.position = pos
	root.add_child(ch)
	var brass := _mat(Color("#8A6D3B"), 0.45, 0.55)
	var chain := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.02
	cyl.bottom_radius = 0.02
	cyl.height = 0.62
	cyl.material = brass
	chain.mesh = cyl
	chain.position = Vector3(0, 0.33, 0)
	ch.add_child(chain)
	_mesh(ch, "CeilingRose", Vector3(0.22, 0.07, 0.22), Vector3(0, 0.64, 0), brass)
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.45
	torus.outer_radius = 0.55
	torus.material = brass
	ring.mesh = torus
	ch.add_child(ring)
	# Gemini tur 4 (madde 9): "sarkit ampul" yuzen parlak nokta gibi
	# duruyordu. Her ampulun ustuna pirinc kapak, altina isik veren opal
	# cam kase eklenir; emisyon (1.0,0.78,0.45) @ 0.92 - glow esiginin
	# (1.6) altinda, yani artik etrafinda beyaz halm yok.
	var cap_mat := _mat(Color("#8A6D3B"), 0.42, 0.6)
	var bowl := StandardMaterial3D.new()
	bowl.albedo_color = Color(1.0, 0.88, 0.68, 0.85)
	bowl.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bowl.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	bowl.roughness = 0.3
	bowl.emission_enabled = true
	bowl.emission = Color(1.0, 0.78, 0.45)
	bowl.emission_energy_multiplier = 0.92
	for i in range(6):
		var a := TAU * float(i) / 6.0
		var px := cos(a) * 0.5
		var pz := sin(a) * 0.5
		var bulb := MeshInstance3D.new()
		bulb.name = "Bulb%d" % (i + 1)
		var sph := SphereMesh.new()
		sph.radius = 0.042
		sph.height = 0.084
		sph.radial_segments = 16
		sph.rings = 8
		var bm := StandardMaterial3D.new()
		bm.albedo_color = Color("#FFD9A0")
		bm.emission_enabled = true
		bm.emission = Color(1.0, 0.78, 0.45)
		bm.emission_energy_multiplier = 0.95
		sph.material = bm
		bulb.mesh = sph
		bulb.position = Vector3(px, 0.06, pz)
		ch.add_child(bulb)
		var cp := _mesh(ch, "BulbCap%d" % (i + 1), Vector3(0.05, 0.05, 0.05),
			Vector3(px, 0.115, pz), cap_mat)
		cp.set_meta("pbr_slot", "brass_antique")
		var bowl_mi := MeshInstance3D.new()
		bowl_mi.name = "Bowl%d" % (i + 1)
		var bc := CylinderMesh.new()
		bc.top_radius = 0.028
		bc.bottom_radius = 0.062
		bc.height = 0.075
		bc.radial_segments = 20
		bc.material = bowl
		bowl_mi.mesh = bc
		bowl_mi.position = Vector3(px, -0.01, pz)
		ch.add_child(bowl_mi)
	# Avize govdesi golge yatirmaz: tavanin uzerinde leke gibi duran çift
	# halka golgesi bu yuzden olusuyordu.
	for c in ch.get_children():
		if c is VisualInstance3D:
			(c as VisualInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Avizenin tavana baglandigi nokta: rozet + govdenin altindaki ana isik.
## Bu dugumler yedek govde ("FallbackBody") degil, isaretin kendi cocugudur;
## ModelLoader gercek .gltf avizeyi yukleyip yedek govdeyi gizlediginde de
## hayatta kalirlar (eskiden isik yedek govdenin icindeydi ve avizenin
## tavaninda kaliyordu).
func _chandelier_mount(host: Node3D, energy: float, rng: float, shadow: bool) -> void:
	var mount := Node3D.new()
	mount.name = "ChandelierMount"
	host.add_child(mount)
	var brass := _mat(Color("#8A6D3B"), 0.45, 0.55)
	# Tavan duzlemi isaretten 0.04 m yukarida (isaret y = 3.36, tavan 3.40).
	var rose := MeshInstance3D.new()
	rose.name = "CeilingRose"
	var rc := CylinderMesh.new()
	rc.top_radius = 0.24
	rc.bottom_radius = 0.16
	rc.height = 0.07
	rc.radial_segments = 24
	rc.material = brass
	rose.mesh = rc
	rose.position = Vector3(0, -0.005, 0)
	rose.set_meta("pbr_slot", "brass_antique")
	# Rozet isigin hemen ustunde: golge atarsa tavanda siyah disk birakirdi.
	rose.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mount.add_child(rose)
	var light := _omni(mount, "MainLight", Vector3(0, -0.62, 0), Color(1.0, 0.78, 0.52),
		energy, rng, shadow, 1.25)
	if shadow:
		# Odaya dusen tek yumusak golge bu isikten gelir (spec: blur 1.8).
		light.shadow_blur = 1.8
		light.shadow_bias = 0.06



## Gemini tur 1 (madde 3): avize somine ustu tablosunun onune asiliyordu.
## Boyu/govdesi kucultulur ve yukari alinir (tavan roza hatti korunur).
func _shrink_chandelier(host: Node3D, s: float) -> void:
	host.scale = Vector3(s, s, s)


# ---------------------------------------------------------------------------
# SultanCorridor
# ---------------------------------------------------------------------------

func _build_corridor() -> void:
	var root := Node3D.new()
	root.name = "SultanCorridor"
	root.set_script(load("res://scripts/rooms/CorridorSetup.gd"))
	var we := WorldEnvironment.new()
	var corridor_environment: Environment = _environment()
	# Gemini tur 4 (madde 10): kordor dolgu isi odayla ayni sicak-notr aileye
	# cekildi (eski 0.55/0.48/0.40 @ 0.48 kordoru odadan kopuk, soluk beyaz
	# bir tünelden geciyormus gibi gostariyordu). Kordor uzun oldugu icin
	# enerji oda degerinin (0.40) bir kademe uzerinde birakildi.
	corridor_environment.ambient_light_color = Color(0.44, 0.38, 0.33)
	corridor_environment.ambient_light_energy = 0.44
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
	# Uc duvar: koridor z=-245'te kapali (bosluga dusme yok).
	_solid(arch, "EndWallFar", Vector3(7.1, 5.6, 0.35), Vector3(0, 2.8, -245.0), wood)
	_mesh(arch, "EndPanel", Vector3(3.4, 3.6, 0.08), Vector3(0, 2.1, -244.76), walnut)
	_mesh(arch, "EndPlinth", Vector3(4.6, 0.3, 0.5), Vector3(0, 0.15, -244.6), _mat(Color("#D8D2C4"), 0.4))
	var end_plaque := Label3D.new()
	end_plaque.name = "EndPlaque"
	end_plaque.text = "OSMANLI PADİŞAHLARI\n1299 — 1922\n36 HÜNKÂR, 36 ODACIK"
	end_plaque.position = Vector3(0, 2.5, -244.7)
	end_plaque.font_size = 96
	end_plaque.pixel_size = 0.004
	end_plaque.modulate = Color("#C9A227")
	end_plaque.outline_size = 8
	end_plaque.outline_modulate = Color("#1A1208")
	end_plaque.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	arch.add_child(end_plaque)
	_omni(arch, "EndLight", Vector3(0, 4.2, -242.6), Color(1.0, 0.82, 0.58), 2.6, 12.0, false, 1.3)
	# Giris kapisi (calisma odasına donus): kanatlar kapali, bosluga acilmaz.
	_double_door(arch, "Koridor", 5.175, 0.35, 3.2)
	# Koridor silmeleri (supurgelik + kemer üstü silme + tavan kirişi).
	_mesh(arch, "PlinthL", Vector3(0.1, 0.22, 244.8), Vector3(-3.15, 0.11, -122.4), walnut)
	_mesh(arch, "PlinthR", Vector3(0.1, 0.22, 244.8), Vector3(3.15, 0.11, -122.4), walnut)
	_mesh(arch, "CorniceL", Vector3(0.16, 0.16, 244.8), Vector3(-3.12, 5.42, -122.4), plaster)
	_mesh(arch, "CorniceR", Vector3(0.16, 0.16, 244.8), Vector3(3.12, 5.42, -122.4), plaster)
	_mesh(arch, "CeilingBand", Vector3(1.2, 0.1, 244.8), Vector3(0, 5.57, -122.4), walnut)
	# Kaset hissi: orta bandin iki yaninda boydan boya ikincil gergef; yatay
	# kirişlerle birlikte kirizli tavan izlenimi verir (Gemini tur 2, madde 3).
	_mesh(arch, "CeilingStringerL", Vector3(0.2, 0.12, 244.8), Vector3(-2.1, 5.55, -122.4), walnut)
	_mesh(arch, "CeilingStringerR", Vector3(0.2, 0.12, 244.8), Vector3(2.1, 5.55, -122.4), walnut)
	# Gemini tur 2 (madde 3): duz beyaz koridor tavani "ofis koridoru" gibi
	# okunuyordu; her odacik arasina bir yatay kirisek atilir, 100 m'lik hat
	# gozu yormadan bolume ayrilir.
	for i in range(36):
		var bz := -3.4 - float(i) * 6.8
		_mesh(arch, "CorridorBeam_%02d" % i, Vector3(6.4, 0.18, 0.26), Vector3(0, 5.5, bz), walnut)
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
	carpet.set_meta("pbr_slot", "corridor_carpet_runner")
	carpet.position = Vector3(0, 0.01, -122.4)
	decor.add_child(carpet)
	var hall_carpet := MeshInstance3D.new()
	hall_carpet.name = "HallCarpet"
	var hm := PlaneMesh.new()
	hm.size = Vector2(3.0, 5.0)
	hm.material = _mat(Color("#8B2323"), 0.92)
	hall_carpet.mesh = hm
	hall_carpet.set_meta("pbr_slot", "corridor_carpet_runner")
	hall_carpet.position = Vector3(0, 0.01, 2.5)
	decor.add_child(hall_carpet)
	# Odaciklar.
	for s in _sultans:
		var d: Dictionary = s as Dictionary
		_build_niche(root, arch, d)
	# Koridor isiklari: her 14 m'de bir sarkit avize (gorunur govde + isik).
	var lights := Node3D.new()
	lights.name = "CorridorLights"
	root.add_child(lights)
	for z in range(0, 245, 14):
		# Gemini tur 2 (madde 6): koridor duvarlari avizeler arasinda simsiyahti.
		_pendant(lights, Vector3(0, 4.55, -float(z) - 3.4), 6.2, 18.0)
	# Hol: giris kapisi cephesi ve oda kapisi ayri ayri okunabilsin.
	_pendant(lights, Vector3(0, 4.55, 2.5), 4.0, 12.0)
	_omni(lights, "HallDoorWash", Vector3(0, 3.4, 3.9), Color("#FFD2A4"), 2.8, 8.0, false, 1.25)
	_omni(lights, "HallRoomWash", Vector3(0, 3.4, 1.1), Color("#FFC078"), 1.8, 7.0, false, 1.25)
	# Spawn + donus kapisi.
	var spawn := Marker3D.new()
	spawn.name = "SpawnPoint"
	spawn.position = Vector3(0, 0.0, 2.5)
	root.add_child(spawn)
	var door := Area3D.new()
	door.name = "NorthDoorArea"
	door.collision_layer = 2
	door.collision_mask = 4
	door.position = Vector3(0, 1.6, 5.0)
	door.set_script(load("res://scripts/interactables/Interactable.gd"))
	door.set("anchor_id", "north_door")
	door.set("label", "Çalışma Odası")
	door.set("interact_type", "door")
	var dcs := CollisionShape3D.new()
	var dshape := BoxShape3D.new()
	# Kapi artik kapali: kutu kanatla oyuncu arasindadir (0.08 m bosluk).
	# Oyuncu kutuya girince body_entered gecisi tetikler; E icin isin kokeni
	# kutu disarinda kaldigindan iki yol da calisir.
	dshape.size = Vector3(2.2, 3.2, 0.25)
	dcs.shape = dshape
	door.add_child(dcs)
	root.add_child(door)
	_save(root, CORRIDOR_PATH)
	root.free()


func _build_corridor_wall(arch: Node, side: float, mat: Material) -> void:
	# Acliklar: tek id sol (-X), cift id sag (+X). Aciklik 3.4 genis, 3.8 yuksek.
	# z eksisi kuzeye (koridorun ucune) dogru buyur; giris z=0 tarafindadir.
	var tag := "L" if side < 0.0 else "R"
	var centers: Array = []
	for s in _sultans:
		var d: Dictionary = s as Dictionary
		var id: int = int(d.get("id", 0))
		var is_left := id % 2 == 1
		if (side < 0.0 and is_left) or (side > 0.0 and not is_left):
			centers.append(-float(id - 1) * 6.8 - 3.4)
	centers.sort()
	var x := 3.375 * side
	var cursor := 0.0
	for i in range(centers.size() - 1, -1, -1):
		var zf := float(centers[i])
		var near_edge := zf + 1.7
		var far_edge := zf - 1.7
		# Girise yakin tarafa dogru duvar ayagi (pier) one.
		if near_edge < cursor - 0.001:
			var pier_len := cursor - near_edge
			_solid(arch, "WallPier_%s_%d" % [tag, i], Vector3(0.35, 5.6, pier_len),
				Vector3(x, 2.8, cursor - pier_len * 0.5), mat)
		# Kemer ustu: aciklik 3.8'de biter, duvar 5.6'ya kadar surer.
		_solid(arch, "WallLintel_%s_%d" % [tag, i], Vector3(0.35, 1.8, 3.4), Vector3(x, 4.7, zf), mat)
		_opening_trim(arch, side, zf)
		cursor = far_edge
	var tail_len := cursor - (-244.8)
	if tail_len > 0.001:
		_solid(arch, "WallTail_%s" % tag, Vector3(0.35, 5.6, tail_len),
			Vector3(x, 2.8, cursor - tail_len * 0.5), mat)


## Kapali cift kanatli kapı: kanatlar StaticBody (bosluga düsme yok),
## söve / başlik / alinlik / kulp dekoru. Gorunen yuz -Z tarafindadir.
func _double_door(parent: Node, tag: String, z: float, thick: float, leaf_h: float) -> void:
	var walnut := _mat(Color("#3E2A1A"), 0.47)
	var gild := _mat(Color("#B8963E"), 0.30, 0.90)
	var panel_m := _mat(Color("#5A3D22"), 0.5)
	var t := 0.12
	# Panel/handle kanadin ODA tarafindan 5 cm tasacak sekilde konur; aksi
	# halde kanatla ayni duzlemde kalip hic gorunmuyorlardi.
	var face := z - t * 0.5 - 0.03
	for sgn in [-1.0, 1.0]:
		var key := "L" if sgn < 0.0 else "R"
		_solid(parent, "DoorLeaf_%s%s" % [tag, key], Vector3(1.08, leaf_h, t),
			Vector3(0.55 * sgn, leaf_h * 0.5, z), walnut)
		# Gemini tur 4 (madde 6): sove eskiden tam duvar kalinligindaydi
		# (yuzleri duvar cephesiyle esduzlem) -> kapı köşelerinde dikey
		# z-fighting. Sove artık her iki yanda 4.5 cm tasiyor (duvarda 4.5 cm
		# gomer); kanat-söve-düzlem ilişkisi okunuyor.
		_mesh(parent, "DoorJamb_%s%s" % [tag, key], Vector3(0.16, leaf_h + 0.3, thick + 0.09),
			Vector3(1.16 * sgn, (leaf_h + 0.3) * 0.5, z), walnut)
		var row := 0
		for dy in [leaf_h * 0.18, leaf_h * 0.5, leaf_h * 0.8]:
			row += 1
			# Panel kanadin kendi merkezinde durur (0.55); 0.95 tasligin
			# uzerine tasiyordu.
			_mesh(parent, "DoorPanel_%s%s_%d" % [tag, key, row], Vector3(0.72, leaf_h * 0.22, 0.06),
				Vector3(0.55 * sgn, dy, face), panel_m)
	# Kanatlarin birlesme dikişi: aradaki incecik araligi kapatan astragal
	# (koridor isigi buradan kirli bir cizgi gibi sicriyordu).
	_mesh(parent, "DoorAstragal_%s" % tag, Vector3(0.06, leaf_h, 0.05),
		Vector3(0.0, leaf_h * 0.5, z - t * 0.5 - 0.01), walnut)
	_mesh(parent, "DoorHead_%s" % tag, Vector3(2.56, 0.24, thick + 0.09), Vector3(0, leaf_h + 0.1, z), walnut)
	_mesh(parent, "DoorKeystone_%s" % tag, Vector3(0.34, 0.4, thick * 0.6),
		Vector3(0, leaf_h + 0.22, z + thick * 0.25), gild)
	var col := 0
	for dx in [-0.16, 0.16]:
		col += 1
		_mesh(parent, "DoorHandle_%s_%d" % [tag, col], Vector3(0.06, 0.3, 0.06),
			Vector3(dx, leaf_h * 0.45, face - 0.02), gild)


## Aciklik cevresi: yan sutunlar, kemer tasligi, esik (carpismasiz dekor).
func _opening_trim(arch: Node, side: float, zf: float) -> void:
	var tag := "_%d" % int(round(zf))
	var x := 3.19 * side
	var walnut := _mat(Color("#3E2A1A"), 0.47)
	var stone := _mat(Color("#B8A078"), 0.86)
	var gild := _mat(Color("#B8963E"), 0.30, 0.90)
	# Gemini tur 2 (madde 3): tasliklar duvar duzlemiyle ayni hizada oldugu
	# icin lentolarda kesik kesik beyaz cizgiler (z-fighting) olusuyordu.
	# Cephe parcalari kordor tarafina 5 cm alinir; duvarla esduzlem kalmaz.
	var xf := x - 0.05 * side
	for dz in [-1.78, 1.78]:
		_mesh(arch, "Jamb" + tag, Vector3(0.14, 3.86, 0.16), Vector3(xf, 1.93, zf + dz), walnut)
		_mesh(arch, "JambBase" + tag, Vector3(0.2, 0.16, 0.22), Vector3(xf, 0.08, zf + dz), stone)
		_mesh(arch, "JambCap" + tag, Vector3(0.2, 0.1, 0.22), Vector3(xf, 3.86, zf + dz), stone)
	_mesh(arch, "ArchHead" + tag, Vector3(0.16, 0.18, 3.72), Vector3(xf, 3.94, zf), stone)
	_mesh(arch, "ArchKeystone" + tag, Vector3(0.2, 0.3, 0.26), Vector3(xf, 4.06, zf), gild)
	# Esik: eskiden 0.5 m derinlikle kordora tasip "yatay bank" gibi
	# gorunuyordu (Gemini tur 2, madde 4); artik duvar yuzeyiyle eshizli.
	_mesh(arch, "Sill" + tag, Vector3(0.14, 0.05, 3.4), Vector3(3.12 * side, 0.025, zf), stone)


## Oda/agiz iclerine uygulanan kemerli ust kisim + niş aydindirmasi.
func _niche_partitions(arch: Node, sgn: float, zc: float, mat: Material) -> void:
	var tag := "_%d" % int(round(absf(zc)))
	# Nişin iki yana bölme duvari (yürüyüs yolunu odaciga çevirir).
	var dz_list := [-3.0, 3.0]
	for k in range(dz_list.size()):
		var dz: float = dz_list[k]
		_solid(arch, "NicheSide%d_%s" % [k + 1, tag], Vector3(6.0, 5.0, 0.3),
			Vector3(6.2 * sgn, 2.5, zc + dz), mat)
	# Bölme duvar üst korkulugu + niş çevre silmesi.
	var walnut := _mat(Color("#3E2A1A"), 0.47)
	for k in range(dz_list.size()):
		var dz2: float = dz_list[k]
		_mesh(arch, "NicheSideCap%d_%s" % [k + 1, tag], Vector3(6.1, 0.12, 0.42),
			Vector3(6.2 * sgn, 5.12, zc + dz2), walnut)
	_mesh(arch, "NicheCornice" + tag, Vector3(0.16, 0.16, 6.0), Vector3(3.22 * sgn, 4.9, zc), walnut)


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
	# Gemini tur 3 (madde 2): nis duvari portre tuvaliyle ayni tonda akiyordu;
	# duvar koyulastirilir, desen olcegi buyutulur (daha az tekrar, daha okunur).
	if mat is StandardMaterial3D:
		var wall_m := mat as StandardMaterial3D
		wall_m.albedo_color = wall_m.albedo_color * Color(0.68, 0.67, 0.66)
		wall_m.uv1_scale = wall_m.uv1_scale * 0.65
	# Arka duvar + tavan + bolme duvarlari.
	_solid(arch, "NicheBack_" + code, Vector3(0.35, 5.0, 6.0), Vector3(9.375 * sgn, 2.5, zc), mat)
	_solid(arch, "NicheCeil_" + code, Vector3(6.0, 0.15, 6.0), Vector3(6.2 * sgn, 5.075, zc),
		_mat(Color("#C9B99A"), 0.9))
	_niche_partitions(arch, sgn, zc, mat)
	# Niş arka duvari lambri + zemin şeridi (eserin okunurluğu icin).
	var walnut := _mat(Color("#5A3D22"), 0.5)
	_mesh(arch, "NicheWainscot_" + code, Vector3(0.06, 1.15, 5.9), Vector3(9.20 * sgn, 0.575, zc), walnut)
	_mesh(arch, "NicheRail_" + code, Vector3(0.1, 0.08, 5.9), Vector3(9.15 * sgn, 1.19, zc), walnut)
	var runner := MeshInstance3D.new()
	runner.name = "NicheRug_" + code
	var rq := PlaneMesh.new()
	# Gemini tur 3 (madde 3): nis yollugu odaya sigmiyan kirmizi bir göl gibi;
	# kucultuldu ve zemine yapistirildi (0.03'te kenari havada okunuyordu).
	rq.size = Vector2(3.8, 3.6)
	var rmat := _mat(Color("#8B2323"), 0.92)
	rq.material = rmat
	runner.mesh = rq
	runner.set_meta("pbr_slot", "rug_persian")
	runner.position = Vector3(6.4 * sgn, 0.012, zc)
	arch.get_parent().get_node("Decor").add_child(runner)
	# Portre (arka duvar, Y=2.35). Portre dugumunun yerel +YZonu nisin icine
	# bakmali: sag tarafta -X, sol tarafta +X. (Eski isaret ters oldugu icin
	# tablo duvara bakliyor, cerceve bos gorunuyordu.)
	# Dikkat: NicheBack kutusunun ic yuzu tam olarak |x| = 9.2'de. Tuval o
	# düzlemle ayni hiza konursa (eski durum) derinlik cakismasi (z-fighting)
	# olup portre yatay şeritler halinde duvar dokusuyla karisiyor. Bu yuzden
	# tuval duvar yuzunden 4 cm one alinir; cerceve parcalari zaten -0.02
	# yerel z ile duvara gömülür, bosluk kalmaz.
	var wall_x := 9.2 * sgn
	var px := wall_x - 0.04 * sgn
	var portrait_yaw := PI / 2.0 if sgn < 0.0 else -PI / 2.0
	var portrait := Node3D.new()
	portrait.name = "Portrait"
	portrait.position = Vector3(px, 2.35, zc)
	portrait.rotation.y = portrait_yaw
	niche.add_child(portrait)
	var img := MeshInstance3D.new()
	img.name = "PortraitImage"
	var iq := QuadMesh.new()
	iq.size = Vector2(1.4, 2.0)
	iq.material = _mat(Color("#D8C9A8"), 0.85)
	img.mesh = iq
	img.visible = false
	portrait.add_child(img)
	# Tuval ici runtime'da boyanir (CorridorSetup._paint_portrait); burada
	# yalnizca cerceve, ad levhasi ve yedek metin durur.
	var fallback := Label3D.new()
	fallback.name = "PortraitFallback"
	fallback.text = String(sultan.get("name", ""))
	fallback.position = Vector3(0, -0.78, 0.03)
	fallback.font_size = 44
	fallback.pixel_size = 0.0055
	fallback.modulate = Color("#E8DCC8")
	fallback.outline_size = 8
	fallback.outline_modulate = Color("#1A1208")
	portrait.add_child(fallback)
	var frame_mat := _mat(Color("#B8963E"), 0.30, 0.90)
	_mesh(portrait, "FrameTop", Vector3(1.56, 0.08, 0.05), Vector3(0, 1.04, -0.02), frame_mat)
	_mesh(portrait, "FrameBottom", Vector3(1.56, 0.08, 0.05), Vector3(0, -1.04, -0.02), frame_mat)
	_mesh(portrait, "FrameLeft", Vector3(0.08, 2.16, 0.05), Vector3(-0.74, 0, -0.02), frame_mat)
	_mesh(portrait, "FrameRight", Vector3(0.08, 2.16, 0.05), Vector3(0.74, 0, -0.02), frame_mat)
	var plaque := Label3D.new()
	plaque.name = "Plaque"
	plaque.text = code + " - " + String(sultan.get("name", "")) + "\n" + String(sultan.get("reign", "")) + " • " + String(sultan.get("period", ""))
	plaque.position = Vector3(0, -1.44, 0.1)
	# Gemini tur 2 (madde 1): levha yazisi devasadi ve odanin ortasinda
	# havada asili bir panoya donusmustu; müze etiketi olcegine indirilir.
	plaque.font_size = 26
	plaque.pixel_size = 0.0028
	plaque.modulate = Color("#D8C9A8")
	plaque.outline_size = 6
	plaque.outline_modulate = Color("#120C06")
	portrait.add_child(plaque)
	# Portre alti bronz levha: ad + saltanat yillari + dönem tek blokta okunur.
	_mesh(portrait, "NamePlateEdge", Vector3(1.44, 0.62, 0.02), Vector3(0, -1.32, 0.05), frame_mat)
	_mesh(portrait, "NamePlateBack", Vector3(1.32, 0.52, 0.024), Vector3(0, -1.32, 0.062),
		_mat(Color("#241C14"), 0.55, 0.35))
	var name_plate := Label3D.new()
	name_plate.name = "NamePlate"
	name_plate.text = String(sultan.get("name", "")) + "\n" + String(sultan.get("reign", ""))
	name_plate.position = Vector3(0, -1.22, 0.1)
	name_plate.font_size = 30
	name_plate.pixel_size = 0.0032
	name_plate.modulate = Color("#E3D2AC")
	name_plate.outline_size = 6
	name_plate.outline_modulate = Color("#0E0A06")
	portrait.add_child(name_plate)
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
	# Gemini tur 2 (madde 1): kaideler portre duvarina yapisik ve eserler
	# kordora bakmiyordu; portre levhasi kaide tarafindan kesiliyordu.
	# Kaideler nis ortasina alinir, yuksaklik 0.85'e dusurulur (levha sightline
	# ustu onde kalir) ve eser kapidan gelen ziyaretcinin gozune donuk yerlestirilir.
	# Gemini tur 2 (madde 1): eserler once 90 derece yan donuktu; kaide yonu
	# portre duvarina bakiyordu. Kordor ile nis arasindaki kapiya dik
	# duracak sekilde cevrilir (portre_yaw + 90), aralarinda hafif capraz
	# aci birakilir.
	var face_yaw := portrait_yaw + PI / 2.0
	var left_x := 5.4 * sgn
	var right_x := 7.5 * sgn
	var left_yaw := face_yaw + deg_to_rad(12.0)
	var right_yaw := face_yaw - deg_to_rad(14.0)
	_slot(niche, "LeftSlot", Vector3(left_x, 0, zc + 1.15), left_yaw, String(sultan.get("left_slot", "")), Vector3(0.7, 0.85, 0.7), 0.0, code + "_left", String(sultan.get("left_props", "")), "loci")
	_slot(niche, "RightSlot", Vector3(right_x, 0, zc - 1.15), right_yaw, String(sultan.get("right_slot", "")), Vector3(0.7, 0.85, 0.7), 0.0, code + "_right", String(sultan.get("right_props", "")), "loci")
	# Loci lambalari: portrenin iki yaninda birer aplik. Ustteki ucuncu
	# aplik (y=3.62) cercevenin 23 cm uzerinde tek basina asili duran
	# "kahverengi cikinti" gibi okunuyordu (Gemini tur 2, madde 5); kaldirilip
	# yerine gorunmez bir tepe yikama isigi konur.
	_lamp(niche, "LeftLamp", Vector3(wall_x - 0.14 * sgn, 2.45, zc - 1.12), portrait_yaw)
	_lamp(niche, "RightLamp", Vector3(wall_x - 0.14 * sgn, 2.45, zc + 1.12), portrait_yaw)
	_omni(niche, "PortraitWash", Vector3(wall_x - 1.3 * sgn, 2.9, zc), Color(1.0, 0.86, 0.68), 0.4, 3.2, false, 1.6)
	# Odacik isigi: portre cephesi genis, eser masasi odakli aydinlatilir.
	# Sicaklik biraz kirilarak kizil/sari baskinlik azaltilir (Gemini tur 1/6).
	# Gemini tur 2 (madde 5): tavan ve portre tuvali akiyordu; enerji dusurulur,
	# isik tavandan uzaklastirilir.
	_omni(niche, "NicheLight", Vector3(7.4 * sgn, 2.8, zc), Color(1.0, 0.85, 0.66), 2.7, 11.0, false, 1.4)
	_omni(niche, "NicheRelicLight", Vector3(6.2 * sgn, 1.55, zc), Color(1.0, 0.80, 0.56), 1.6, 3.8, false, 1.4)


func _lamp(parent: Node, name: String, pos: Vector3, yaw: float = 0.0) -> void:
	# Duvar aplikleri: pirinç plaka + kirik kol + mum + loci göstergesi ampul.
	var lamp := Node3D.new()
	lamp.name = name
	lamp.position = pos
	lamp.rotation.y = yaw
	parent.add_child(lamp)
	var brass := _mat(Color("#8A6D3B"), 0.45, 0.55)
	_mesh(lamp, "Plate", Vector3(0.14, 0.3, 0.022), Vector3(0, 0.04, 0.011), brass)
	_mesh(lamp, "Arm", Vector3(0.032, 0.032, 0.16), Vector3(0, -0.03, 0.08), brass)
	_mesh(lamp, "ArmRise", Vector3(0.03, 0.1, 0.03), Vector3(0, 0.02, 0.15), brass)
	var cup := MeshInstance3D.new()
	cup.name = "Cup"
	var cc := CylinderMesh.new()
	cc.top_radius = 0.055
	cc.bottom_radius = 0.03
	cc.height = 0.055
	cc.material = brass
	cup.mesh = cc
	cup.position = Vector3(0, 0.09, 0.15)
	lamp.add_child(cup)
	_mesh(lamp, "Candle", Vector3(0.044, 0.13, 0.044), Vector3(0, 0.18, 0.15),
		_mat(Color("#E8DCC0"), 0.72))
	# Gemini tur 2 (madde 5): tepsideki yuvarlak ampul "beyaz top" gibi
	# okunuyordu; fitil + damla alev (dis turuncu, ic sicak cekirdek) kurulur.
	_mesh(lamp, "Wick", Vector3(0.012, 0.035, 0.012), Vector3(0, 0.26, 0.15),
		_mat(Color("#1E1610"), 0.9))
	var flame := MeshInstance3D.new()
	flame.name = "Flame"
	var fsph := SphereMesh.new()
	fsph.radius = 0.026
	fsph.height = 0.052
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color("#FFB252")
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.emission_enabled = true
	fm.emission = Color("#FF9840")
	fm.emission_energy_multiplier = 1.9
	fsph.material = fm
	flame.mesh = fsph
	flame.scale = Vector3(1.0, 2.0, 1.0)
	flame.position = Vector3(0, 0.315, 0.15)
	lamp.add_child(flame)
	var core := MeshInstance3D.new()
	core.name = "FlameCore"
	var csph := SphereMesh.new()
	csph.radius = 0.014
	csph.height = 0.028
	var cm := StandardMaterial3D.new()
	cm.albedo_color = Color("#FFF0C8")
	cm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cm.emission_enabled = true
	cm.emission = Color("#FFE9B8")
	cm.emission_energy_multiplier = 2.6
	csph.material = cm
	core.mesh = csph
	core.scale = Vector3(1.0, 1.9, 1.0)
	core.position = Vector3(0, 0.302, 0.15)
	lamp.add_child(core)


## Somine yanina prosedurel odunluk: cerceve + ayaklar + kirik kütükler.
func _firewood_rack(parent: Node, pos: Vector3) -> void:
	var rack := Node3D.new()
	rack.name = "FirewoodRack"
	rack.position = pos
	parent.add_child(rack)
	var walnut := _mat(Color("#3E2A1A"), 0.6)
	var bark := _mat(Color("#3A2A1C"), 0.92)
	var cut := _mat(Color("#B99B6B"), 0.85)
	for sx in [-0.4, 0.4]:
		_mesh(rack, "PostL" if sx < 0.0 else "PostR", Vector3(0.06, 0.72, 0.06), Vector3(sx, 0.36, -0.17), walnut)
		_mesh(rack, "RailEnd", Vector3(0.06, 0.05, 0.36), Vector3(sx, 0.7, 0), walnut)
	for sy in [0.06, 0.34, 0.66]:
		_mesh(rack, "RailFront", Vector3(0.86, 0.05, 0.05), Vector3(0, sy, 0.17), walnut)
	_mesh(rack, "Base", Vector3(0.88, 0.05, 0.4), Vector3(0, 0.025, 0), walnut)
	var idx := 0
	for row in range(3):
		for col in range(4):
			var log := MeshInstance3D.new()
			log.name = "Wood_%d" % idx
			var lc := CylinderMesh.new()
			lc.top_radius = 0.055
			lc.bottom_radius = 0.058
			lc.height = 0.32
			lc.radial_segments = 8
			lc.material = bark
			log.mesh = lc
			log.position = Vector3(-0.3 + float(col) * 0.2 + float(row % 2) * 0.06, 0.14 + float(row) * 0.2, 0.0)
			log.rotation = Vector3(deg_to_rad(90), 0, 0)
			rack.add_child(log)
			var face := MeshInstance3D.new()
			face.name = "WoodFace_%d" % idx
			var fc := CylinderMesh.new()
			fc.top_radius = 0.045
			fc.bottom_radius = 0.045
			fc.height = 0.012
			fc.material = cut
			face.mesh = fc
			face.position = log.position + Vector3(0, 0.167, 0)
			rack.add_child(face)
			idx += 1
	var body := StaticBody3D.new()
	body.name = "RackBody"
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.92, 0.74, 0.42)
	cs.shape = shape
	cs.position = Vector3(0, 0.37, 0)
	body.add_child(cs)
	rack.add_child(body)


## Duvar apliki (pirinc yag lambasi: disc taban + boru kol + yag haznesi +
## amber cam kure + fitil alevi + kendi isigi).
## Gemini tur 4 (madde 8 - "aplikler 90 derece yan donuk"): govde zaten
## `facing` ile aynalamanca kuruluyor (kol/hazne ±X ekseninde). Eski kod bir
## de dugumu `rotation.y = 90*facing` ile ceviriyordu; cift donus yuzunden
## kol duvara PARALEL, yansitici plaka ise duvardan dik bir kanat gibi
## duruyordu. Cift donus kaldirildi: artik kol daima oda merkezine dogru.
func _sconce(parent: Node, pos: Vector3, facing: float) -> void:
	var s := Node3D.new()
	s.name = "Sconce"
	s.position = pos
	parent.add_child(s)
	# Oda merkezine bakan yon (test bu vectoru kullaniyor).
	s.set_meta("faces", Vector3(facing, 0.0, 0.0))
	var brass := _mat(Color("#8A6D3B"), 0.45, 0.55)
	var arm_x := 0.17 * facing
	# Duvara monteli disk plaka + kavisli yansitici (24 segment).
	var plate := MeshInstance3D.new()
	plate.name = "BackPlate"
	var pc := CylinderMesh.new()
	pc.top_radius = 0.085
	pc.bottom_radius = 0.085
	pc.height = 0.025
	pc.radial_segments = 24
	pc.rings = 1
	pc.material = _mat(Color("#A8813C"), 0.38, 0.85)
	plate.mesh = pc
	plate.rotation.z = deg_to_rad(90.0)
	plate.position = Vector3(-0.012 * facing, 0.04, 0)
	plate.set_meta("pbr_slot", "brass_antique")
	s.add_child(plate)
	var reflect := _mesh(s, "BackCurve", Vector3(0.02, 0.3, 0.17), Vector3(-0.005 * facing, 0.09, 0), brass)
	reflect.set_meta("pbr_slot", "brass_antique")
	_mesh(s, "Spine", Vector3(0.03, 0.2, 0.03), Vector3(0.02 * facing, 0.05, 0), brass)
	# Yatay kol (24 segmentli boru).
	var arm := MeshInstance3D.new()
	arm.name = "Arm"
	var ac := CylinderMesh.new()
	ac.top_radius = 0.017
	ac.bottom_radius = 0.021
	ac.height = absf(arm_x) + 0.02
	ac.radial_segments = 24
	ac.material = brass
	arm.mesh = ac
	arm.rotation.z = deg_to_rad(90.0) * facing
	arm.position = Vector3(arm_x * 0.5, -0.02, 0)
	s.add_child(arm)
	# Yag haznesi (font) + yakici basligi + fitil.
	var font := MeshInstance3D.new()
	font.name = "OilFont"
	var fc := CylinderMesh.new()
	fc.top_radius = 0.05
	fc.bottom_radius = 0.032
	fc.height = 0.08
	fc.radial_segments = 24
	fc.material = brass
	font.mesh = fc
	font.position = Vector3(arm_x, 0.08, 0)
	font.set_meta("pbr_slot", "brass_antique")
	s.add_child(font)
	var collar := MeshInstance3D.new()
	collar.name = "Burner"
	var bc := CylinderMesh.new()
	bc.top_radius = 0.03
	bc.bottom_radius = 0.038
	bc.height = 0.035
	bc.radial_segments = 24
	bc.material = brass
	collar.mesh = bc
	collar.position = Vector3(arm_x, 0.135, 0)
	s.add_child(collar)
	_mesh(s, "Wick", Vector3(0.014, 0.03, 0.014), Vector3(arm_x, 0.165, 0),
		_mat(Color("#1E1610"), 0.9))
	# Alev: damla (yukari uzamis), glow esiginin (1.6) altinda kalacak sekilde.
	var flame := MeshInstance3D.new()
	flame.name = "Flame"
	var fs := SphereMesh.new()
	fs.radius = 0.019
	fs.height = 0.038
	fs.radial_segments = 12
	fs.rings = 6
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(1.0, 0.86, 0.58)
	fm.emission_enabled = true
	fm.emission = Color(1.0, 0.78, 0.44)
	fm.emission_energy_multiplier = 1.35
	fs.material = fm
	flame.mesh = fs
	flame.scale = Vector3(1.0, 1.7, 1.0)
	flame.position = Vector3(arm_x, 0.2, 0)
	s.add_child(flame)
	# Amber cam kure: alpha 0.34 + sicak emisyon 0.58 (spec 0.30-0.40 / 0.45-0.70).
	var globe := MeshInstance3D.new()
	globe.name = "GlassGlobe"
	var gc := SphereMesh.new()
	gc.radius = 0.056
	gc.height = 0.112
	gc.radial_segments = 24
	gc.rings = 12
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(1.0, 0.74, 0.42, 0.34)
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	gm.roughness = 0.22
	gm.metallic = 0.0
	gm.emission_enabled = true
	gm.emission = Color(1.0, 0.78, 0.44)
	gm.emission_energy_multiplier = 0.58
	gc.material = gm
	globe.mesh = gc
	globe.position = Vector3(arm_x, 0.205, 0)
	globe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.add_child(globe)
	# Tepelik + kufre.
	var cap := MeshInstance3D.new()
	cap.name = "GlobeCap"
	var cc := CylinderMesh.new()
	cc.top_radius = 0.014
	cc.bottom_radius = 0.034
	cc.height = 0.03
	cc.radial_segments = 24
	cc.material = brass
	cap.mesh = cc
	cap.position = Vector3(arm_x, 0.275, 0)
	s.add_child(cap)
	var finial := MeshInstance3D.new()
	finial.name = "Finial"
	var sp := SphereMesh.new()
	sp.radius = 0.014
	sp.height = 0.028
	sp.radial_segments = 12
	sp.rings = 6
	sp.material = brass
	finial.mesh = sp
	finial.position = Vector3(arm_x, 0.3, 0)
	s.add_child(finial)
	for c in s.get_children():
		if c is VisualInstance3D:
			(c as VisualInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Isik kaynagi cam kurenin icinde: eski ayri/dusman "Sconce" isiki
	# (1.95 enerji, 10 m) kaldirildi - odayi amber renkte yikayip tasma
	# yapiyordu (spec: 0.55-0.90 enerji, 5.0-6.5 m, golgesiz).
	_omni(s, "LampLight", Vector3(arm_x, 0.2, 0), Color(1.0, 0.76, 0.46), 0.85, 5.8, false, 1.5)


