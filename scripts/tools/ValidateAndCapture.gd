extends Node
## ValidateAndCapture - kalici kabul rigi (MEPA_CAPTURE ortam degiskeni ile acilir)
##
## Oyun normal sekilde (pencere + GPU) calisir; rig sirayla:
##  1) her gorunume isinlar, kisa bir sure bekler, JPG kaydeder,
##  2) zemin/tavan/bosluk raycast'larini ve node sagligini dogrular,
##  3) [CHECK] / [CAPTURE] satirlariyla rapor basar ve cikar.
##
## Kullanim:
##   $env:MEPA_CAPTURE = "C:\path\cikti"; godot --path . res://scenes/Main.tscn
##
## Bu dosya oyunu degistirmez: yalnizca oyuncunun konumunu/bakisini ayarlar.

const STUDY := "res://scenes/GrandStudyRoom.tscn"
const CORRIDOR := "res://scenes/SultanCorridor.tscn"

var out_dir: String = ""
var _shots: int = 0
var _fails: int = 0
var _log_path: String = ""
var _t0: int = 0
var _gm: Node = null
var _default_eye: float = -1.0
# Kare hizi ornekleri: anlik FPS yaniltici olabiliyor (kontrollar CPU'yu
# mesgul ediyor), bu yuzden kosu geneli ortalamasi da raporlanir.
var _fps_sum: float = 0.0
var _fps_n: int = 0
var _fps_min: float = 1.0e9


func _process(_delta: float) -> void:
	var fps := Engine.get_frames_per_second()
	if fps > 0.5:
		_fps_sum += fps
		_fps_n += 1
		_fps_min = minf(_fps_min, fps)


func _log(message: String) -> void:
	var line := "[%8.1fs] %s" % [float(Time.get_ticks_msec() - _t0) / 1000.0, message]
	print(line)
	if _log_path == "":
		return
	var f := FileAccess.open(_log_path, FileAccess.READ_WRITE)
	var tail := ""
	if f != null:
		f.seek(0)
		tail = f.get_as_text()
		f.seek(0)
	else:
		f = FileAccess.open(_log_path, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(tail + line + "\n")
	f.flush()
	f = null


## Gercek sure bekler (FPS dusuk olsa bile ilerler).
func _wait_ms(ms: float) -> void:
	var until := Time.get_ticks_msec() + int(ms)
	while Time.get_ticks_msec() < until:
		await get_tree().process_frame


func _budget_left() -> bool:
	# Sure bicigi: 22 kare + kabul kontrolleri (sahne gecisleri, E testleri,
	# 2 x 60 kare FPS ornegi) GPU'da ~8 dk suruyor. Onceki 420 sn'lik bicak
	# kontrollerin son kismini kirpiyordu.
	return float(Time.get_ticks_msec() - _t0) / 1000.0 < 720.0


# ---------------------------------------------------------------------------
# Gorunum tanimi: {name, scene, pos, yaw_deg, pitch_deg}
# ---------------------------------------------------------------------------

func _views() -> Array:
	var v: Array = []
	v.append({"name": "01_oda_genel", "scene": STUDY, "pos": Vector3(0.0, 0, 4.3),
		"yaw": 0.0, "pitch": 0.0})
	v.append({"name": "02_somine_ates", "scene": STUDY, "pos": Vector3(0.0, 0, -3.4),
		"yaw": 0.0, "pitch": 0.0})
	v.append({"name": "03_somine_yakindan", "scene": STUDY, "pos": Vector3(0.0, 0, -2.6),
		"yaw": 0.0, "pitch": -4.0})
	v.append({"name": "04_kitaplik_dogu", "scene": STUDY, "pos": Vector3(2.6, 0, 0.75),
		"yaw": -90.0, "pitch": 4.0})
	v.append({"name": "05_kitaplik_bati", "scene": STUDY, "pos": Vector3(-2.6, 0, -1.85),
		"yaw": 90.0, "pitch": 4.0})
	v.append({"name": "06_tavan_kaset", "scene": STUDY, "pos": Vector3(0.0, 0, -1.0),
		"yaw": 0.0, "pitch": 52.0})
	v.append({"name": "07_oda_guney_kapisi", "scene": STUDY, "pos": Vector3(0.0, 0, 2.2),
		"yaw": 180.0, "pitch": 0.0})
	v.append({"name": "08_koridor_ileri", "scene": CORRIDOR, "pos": Vector3(0.0, 0, 3.4),
		"yaw": 0.0, "pitch": 0.0})
	# Nis icleri: z = -(id-1)*6.8-3.4; sag cift, sol tek id.
	v.append({"name": "09_koridor_sag_nis_ic", "scene": CORRIDOR, "pos": Vector3(5.8, 0, -23.8),
		"yaw": -90.0, "pitch": 5.0})
	v.append({"name": "10_koridor_sol_nis_ic", "scene": CORRIDOR, "pos": Vector3(-5.8, 0, -30.6),
		"yaw": 90.0, "pitch": 5.0})
	v.append({"name": "11_nis_agzi_koridordan", "scene": CORRIDOR, "pos": Vector3(2.3, 0, -10.2),
		"yaw": -90.0, "pitch": 2.0})
	v.append({"name": "12_koridor_uk_duvar", "scene": CORRIDOR, "pos": Vector3(0.0, 0, -236.0),
		"yaw": 0.0, "pitch": 0.0})
	v.append({"name": "13_koridor_giris_kapisi", "scene": CORRIDOR, "pos": Vector3(0.0, 0, 1.0),
		"yaw": 180.0, "pitch": 0.0})
	# Gemini tur 1'in istedigini ek acidalar (tur2 karsilastirmasi icin).
	# 14: ocak agzini ocak seviyesinden gosterir (goz 0.8 m).
	v.append({"name": "14_somine_ocak_gozu", "scene": STUDY, "pos": Vector3(0.0, 0, -3.4),
		"yaw": 0.0, "pitch": -5.0, "eye": 0.8})
	# 15: kuzey son duvar + giris kapisi, kapidan ~5 m.
	v.append({"name": "15_koridor_kuzey_kapi", "scene": CORRIDOR, "pos": Vector3(0.0, 0, -240.0),
		"yaw": 0.0, "pitch": 0.0, "eye": 1.6})
	# 16: carpraz nis agzi - 2. sag nis ağzina 45 derece.
	v.append({"name": "16_nis_agzi_carpraz", "scene": CORRIDOR, "pos": Vector3(0.0, 0, -6.2),
		"yaw": -48.0, "pitch": 2.0, "eye": 1.6})
	# 17: kitaplik yan aci - raflarin derinligi gorsun (goz 1.2 m, 20 derece).
	v.append({"name": "17_kitaplik_yan_aci", "scene": STUDY, "pos": Vector3(2.8, 0, 1.4),
		"yaw": -70.0, "pitch": 0.0, "eye": 1.2})
	# --- Gemini tur 2'nin istedigi ek acilar (18-22) ---
	# 18: sol ust kosedan mobilya hatlari + hali borduru kontrolu.
	v.append({"name": "18_oda_sol_kose_ustten", "scene": STUDY, "pos": Vector3(-4.2, 0, 4.8),
		"yaw": -30.0, "pitch": -7.0, "eye": 2.3})
	# 19: sol pencere + dis gece (tek ay burada; kopya ay kontrolu).
	v.append({"name": "19_pencere_dis_gece", "scene": STUDY, "pos": Vector3(-2.85, 0, -3.6),
		"yaw": 0.0, "pitch": 0.0, "eye": 1.6})
	# 20: koridor giris kapisi + hol (duvar/cerceve boslugu).
	v.append({"name": "20_koridor_baslangic_kapisi", "scene": CORRIDOR, "pos": Vector3(0.0, 0, -2.0),
		"yaw": 180.0, "pitch": 0.0, "eye": 1.6})
	# 21: koridorun uzak bitisi (36. nis sonrasi kapanis + aydinlatma).
	v.append({"name": "21_koridor_uzak_bitis", "scene": CORRIDOR, "pos": Vector3(0.0, 0, -230.0),
		"yaw": 0.0, "pitch": 0.0, "eye": 1.6})
	# 22: nis eser yakin - 2. nis kaidelerine 45 derecelik capraz.
	v.append({"name": "22_nis_eser_yakin", "scene": CORRIDOR, "pos": Vector3(3.6, 0, -7.4),
		"yaw": -47.5, "pitch": -7.0, "eye": 1.3})
	return v


func _ready() -> void:
	print("[Rig] _ready girildi")
	_t0 = Time.get_ticks_msec()
	if out_dir == "":
		out_dir = OS.get_environment("MEPA_CAPTURE")
	if out_dir == "":
		out_dir = OS.get_user_data_dir().path_join("mepa_capture")
	out_dir = out_dir.replace("\\", "/")
	DirAccess.make_dir_recursive_absolute(out_dir)
	_log_path = out_dir.path_join("_ilerleme.log")
	_gm = get_tree().root.get_node_or_null("GameManager")
	_log("baslangic | cikti: " + out_dir + " | gm=" + str(_gm != null))
	DisplayServer.window_set_size(Vector2i(1600, 900))
	_log("pencere: %s" % str(DisplayServer.window_get_size()))
	_run()


func _player() -> Node3D:
	return get_tree().get_first_node_in_group("player") as Node3D


func _run() -> void:
	if _gm == null:
		_fail("GameManager bulunamadi")
		get_tree().quit()
		return
	_log("sahne hazir bekleniyor")
	await _wait_scene_ready()
	_log("sahne hazir: %s" % _gm.current_scene_name)
	_boost_lighting()
	for _i in range(60):
		await get_tree().process_frame
	_log("isindma sonrasi FPS: %.1f" % Engine.get_frames_per_second())
	var views: Array = _views()
	for view in views:
		if not _budget_left():
			_fail("sure bicigi doldu, kalan kareler atlandi")
			break
		var rec: Dictionary = view as Dictionary
		var scene_path := String(rec["scene"])
		var want := scene_path.get_file().get_basename()
		if _gm.current_scene_name != want:
			_log("sahne gecisi -> " + want)
			_gm.call("change_scene", scene_path, "SpawnPoint")
			await _wait_scene_named(want, 45.0)
			_boost_lighting()
		_place(Vector3(rec["pos"]), float(rec["yaw"]), float(rec["pitch"]),
			float(rec.get("eye", 0.0)))
		await _wait_ms(900.0)
		await get_tree().process_frame
		if OS.get_environment("MEPA_DUMP") != "" \
				and String(rec["name"]).begins_with(OS.get_environment("MEPA_DUMP")):
			_dump_frustum(String(rec["name"]))
		_log("kare: %s @ %s yaw %.0f" % [String(rec["name"]), str(rec["pos"]), float(rec["yaw"])])
		await _shoot(String(rec["name"]))
	await _run_checks()
	_log("OZET | FPS ort: %.1f | min: %.1f | anlik: %.1f | ekran: %d | hata: %d"
		% [_fps_sum / float(maxi(_fps_n, 1)), _fps_min, Engine.get_frames_per_second(),
			_shots, _fails])
	await get_tree().process_frame
	get_tree().quit()


## Teshis (MEPA_DUMP ile secili kare icin): kameranin gördügü kirmizi tonlu
## düz yüzeyleri yazar. "Halinin üstündeki kirmizi yama" gibi hayalet
## geometrileri kaynagina kadar izlemek icin kullanilir.
func _dump_frustum(tag: String) -> void:
	var cam := get_tree().root.get_viewport().get_camera_3d()
	if cam == null:
		_log("DUMP %s | kamera yok" % tag)
		return
	var stack: Array = [get_tree().root]
	var n := 0
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		for c in node.get_children():
			stack.append(c)
		if not (node is VisualInstance3D):
			continue
		var vi := node as VisualInstance3D
		if not vi.is_visible_in_tree():
			continue
		var aabb: AABB = vi.global_transform * vi.get_aabb()
		if not _aabb_in_view(cam, aabb):
			continue
		var mi2 := node as MeshInstance3D
		if mi2 == null:
			n += 1
			_log("DUMP %s | [diger] %s | c=%s | s=%s" % [tag, String(vi.get_path()),
				str(aabb.get_center()), str(aabb.size)])
			continue
		var mi := node as MeshInstance3D
		if mi.mesh == null:
			continue
		var col := Color(0, 0, 0, 0)
		var tex := "-"
		var uv := Vector3.ONE
		var hit := false
		for s in range(1 if mi.mesh is PrimitiveMesh else mi.mesh.get_surface_count()):
			var m: Material = mi.get_active_material(s)
			if not (m is StandardMaterial3D):
				continue
			var sm := m as StandardMaterial3D
			col = sm.albedo_color
			if sm.albedo_texture != null:
				tex = String(sm.albedo_texture.resource_path).get_file()
			uv = sm.uv1_scale
			hit = true
		if not hit:
			continue
		var flat := aabb.size.y < 0.2 and aabb.size.length() > 0.6
		if not flat and not (col.r >= 0.3 and col.r >= col.g * 1.3):
			continue
		n += 1
		_log("DUMP %s | %s | albedo %.2f/%.2f/%.2f tex=%s uv=%s | c=%s | s=%s" % [
			tag, String(mi.get_path()), col.r, col.g, col.b, tex, str(uv),
			str(Vector3(roundf(aabb.get_center().x), roundf(aabb.get_center().y),
				roundf(aabb.get_center().z))), str(aabb.size)])
	_log("DUMP %s | toplam %d" % [tag, n])


## AABB'nin en az bir kösesi kameranin görülmeli hacminde mi? (Kabin uzun
## düzlemleri için merkez testi yaniltici olur.)
func _aabb_in_view(cam: Camera3D, aabb: AABB) -> bool:
	var inv := cam.global_transform.affine_inverse()
	var half := Vector2(tan(deg_to_rad(cam.fov * 0.5)),
		tan(deg_to_rad(cam.fov * 0.5)) * float(get_viewport().size.y)
		/ float(maxi(get_viewport().size.x, 1)))
	for i in range(8):
		var corner := aabb.position + Vector3(
			aabb.size.x * float(i & 1), aabb.size.y * float((i >> 1) & 1),
			aabb.size.z * float((i >> 2) & 1))
		var v: Vector3 = inv * corner
		if v.z >= -0.05 or v.z < -cam.far:
			continue
		var nx := absf(v.x) / (-v.z * half.x)
		var ny := absf(v.y) / (-v.z * half.y)
		if nx <= 1.05 and ny <= 1.05:
			return true
	return false


func _wait_scene_ready() -> void:
	var tries := 0
	while _gm.current_scene_name == "" and tries < 1200:
		if tries % 60 == 0:
			_log("  ilk sahne bekleniyor (%d kare)" % tries)
		await get_tree().process_frame
		tries += 1


## Sahne adinin degismesini gercek sure siniriyla bekler.
func _wait_scene_named(want: String, max_sec: float) -> void:
	var start := Time.get_ticks_msec()
	while _gm.current_scene_name != want:
		if float(Time.get_ticks_msec() - start) / 1000.0 > max_sec:
			_fail("sahne yuklenmedi: " + want)
			return
		await get_tree().process_frame
	for _i in range(45):
		await get_tree().process_frame


## Tani modu: isiklandirmayi suni olarak yukseltip geometrinin/dokunun dogru
## okundugunu ayirt etmeyi saglar (MEPA_LIGHT_TEST doluysa calisir).
func _boost_lighting() -> void:
	if OS.get_environment("MEPA_LIGHT_TEST") == "":
		return
	var scene := _scene_root(String(_gm.current_scene_name))
	if scene == null:
		return
	var stack: Array = [scene]
	while not stack.is_empty():
		var n: Node = stack.pop_back() as Node
		if n is WorldEnvironment:
			var env: Environment = (n as WorldEnvironment).environment
			env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
			env.ambient_light_color = Color(0.75, 0.72, 0.68)
			env.ambient_light_energy = 2.6
			env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
			env.tonemap_exposure = 1.35
			env.ssao_enabled = false
			env.ssil_enabled = false
			env.sdfgi_enabled = false
		for c in n.get_children():
			stack.append(c)


func _place(pos: Vector3, yaw_deg: float, pitch_deg: float, eye: float = 0.0) -> void:
	var p := _player()
	if p == null:
		_fail("oyuncu bulunamadi")
		return
	p.global_position = pos + Vector3(0, 0.1, 0)
	p.rotation = Vector3(0, deg_to_rad(yaw_deg), 0)
	if p.has_method("reset_velocity"):
		p.call("reset_velocity")
	var head: Node = p.get_node_or_null("Head")
	if head is Node3D:
		if _default_eye < 0.0:
			_default_eye = (head as Node3D).position.y
		# "eye" verilmisse kamera govdesi o yukseklige cekilir (ocak agzi / raf
		# seviyesi kareleri icin); verilmediyse oyuncunun normal goz hizi.
		(head as Node3D).position.y = eye if eye > 0.25 else _default_eye
		(head as Node3D).rotation = Vector3(deg_to_rad(pitch_deg), 0, 0)


func _shoot(capture_name: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	if img == null or img.get_width() < 8:
		_fail("ekran goruntusu alinamadi: " + capture_name)
		return
	var target := out_dir.path_join(capture_name + ".jpg")
	var err := img.save_jpg(target, 0.9)
	if err != OK:
		_fail("kayit hatasi (%d): %s" % [err, target])
		return
	_shots += 1
	_log("[CAPTURE] %s  %dx%d  %s" % [capture_name, img.get_width(), img.get_height(), target])


# ---------------------------------------------------------------------------
# Geometri dogrulamasi
# ---------------------------------------------------------------------------

func _run_checks() -> void:
	await _check_scene(CORRIDOR, "SultanCorridor")
	await _check_scene(STUDY, "GrandStudyRoom")
	await _test_interactions()
	await _check_pause_menu()
	await _measure_fps("calisma_odasi")
	_gm.call("change_scene", CORRIDOR, "SpawnPoint")
	await _wait_scene_named("SultanCorridor", 60.0)
	_place(Vector3(0.0, 0, 3.4), 0.0, 0.0)
	await _wait_ms(900.0)
	_probe_corridor_ends()
	await _measure_fps("koridor")


func _check_scene(path: String, label: String) -> void:
	if _gm.current_scene_name != label:
		_log("kontrol icin sahne gecisi -> " + label)
		_gm.call("change_scene", path, "SpawnPoint")
		await _wait_scene_named(label, 60.0)
	var scene: Node = _scene_root(label)
	if scene == null:
		_fail(label + ": sahne koku bulunamadi")
		return
	_log("[CHECK] --- %s ---" % label)
	var counts := _count_nodes(scene)
	_log("[CHECK] %s dugum: %s" % [label, counts])
	_check_transforms(scene, label)
	_check_camera_near()
	_check_orphan_shapes(scene, label)
	_probe_ground_and_ceiling(label)
	if label == "SultanCorridor":
		_probe_niches(scene)
	else:
		_check_sconces(scene)
		_check_curtain_sill(scene)
		_check_chandelier(scene)


func _scene_root(label: String) -> Node:
	var container := get_tree().current_scene.get_node_or_null("CurrentScene")
	if container == null:
		return null
	for c in container.get_children():
		if c.name == label:
			return c
	return null


func _count_nodes(root: Node) -> Dictionary:
	var out := {"total": 0, "mesh": 0, "light": 0, "body": 0, "marker": 0, "particles": 0,
		"model": 0, "procedural": 0, "bookrows": 0}
	var stack: Array = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back() as Node
		out["total"] = int(out["total"]) + 1
		if n is MeshInstance3D:
			out["mesh"] = int(out["mesh"]) + 1
		if n is OmniLight3D or n is SpotLight3D or n is DirectionalLight3D:
			out["light"] = int(out["light"]) + 1
		if n is StaticBody3D:
			out["body"] = int(out["body"]) + 1
		if n is Marker3D:
			out["marker"] = int(out["marker"]) + 1
		if n is GPUParticles3D:
			out["particles"] = int(out["particles"]) + 1
		match String(n.name):
			"LoadedModel":
				out["model"] = int(out["model"]) + 1
			"PlacedModel":
				pass
		if String(n.name).begins_with("Proc"):
			out["procedural"] = int(out["procedural"]) + 1
		if String(n.name) == "BookRows":
			out["bookrows"] = int(out["bookrows"]) + 1
		for c in n.get_children():
			stack.append(c)
	return out


func _check_transforms(root: Node, label: String) -> void:
	var bad := 0
	var stack: Array = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back() as Node
		if n is Node3D:
			var t: Transform3D = (n as Node3D).transform
			for axis in [t.origin.x, t.origin.y, t.origin.z]:
				if not is_finite(axis):
					bad += 1
					break
		for c in n.get_children():
			stack.append(c)
	if bad > 0:
		_fail(label + ": sonlu olmayan transform: %d" % bad)
	else:
		_log("[CHECK] %s transformler sonlu: OK" % label)


func _space() -> PhysicsDirectSpaceState3D:
	var world: World3D = get_tree().root.get_world_3d()
	if world == null:
		return null
	return world.direct_space_state


func _ray(from: Vector3, to: Vector3) -> bool:
	var space := _space()
	if space == null:
		return false
	var q := PhysicsRayQueryParameters3D.create(from, to, 1)
	return not space.intersect_ray(q).is_empty()


## Zemin/tavan kapsamasini or. agi uzerinden kontrol eder.
func _probe_ground_and_ceiling(label: String) -> void:
	var ground_miss: Array = []
	var ceiling_miss: Array = []
	if label == "SultanCorridor":
		var zi := 4
		while zi >= -244:
			for x in [-3.0, 0.0, 3.0]:
				var p := Vector3(x, 1.2, float(zi))
				if not _ray(p, p + Vector3(0, -3.0, 0)):
					ground_miss.append("z=%d x=%.1f" % [zi, x])
				if not _ray(p, p + Vector3(0, 6.0, 0)):
					ceiling_miss.append("z=%d x=%.1f" % [zi, x])
			zi -= 12
	else:
		var zi := 6
		while zi >= -6:
			for x in [-4.0, -2.0, 0.0, 2.0, 4.0]:
				var p := Vector3(x, 1.2, float(zi))
				if not _ray(p, p + Vector3(0, -3.0, 0)):
					ground_miss.append("z=%d x=%.1f" % [zi, x])
				if not _ray(p, p + Vector3(0, 3.0, 0)):
					ceiling_miss.append("z=%d x=%.1f" % [zi, x])
			zi -= 2
	_report_probe(label + " zemin", ground_miss)
	_report_probe(label + " tavan", ceiling_miss)


func _report_probe(title: String, misses: Array) -> void:
	if misses.is_empty():
		_log("[CHECK] %s: tam kapali (0 kacik)" % title)
		return
	_fails += misses.size()
	var head := ""
	for i in range(mini(misses.size(), 12)):
		head += String(misses[i]) + " "
	_log("[CHECK] %s: %d kacik -> %s%s" % [title, misses.size(), head,
		"..." if misses.size() > 12 else ""])


## Her odacigin icini (zemin + tavan + arka duvar + yan bolmeler) yoklar.
func _probe_niches(scene: Node) -> void:
	var missing_back := 0
	var missing_floor := 0
	var missing_side := 0
	var checked := 0
	for n in scene.get_children():
		if not (n.name.begins_with("Niche")) or not n.has_meta("code"):
			continue
		var side := String(n.get_meta("side"))
		var sgn := -1.0 if side == "left" else 1.0
		var code := String(n.get_meta("code"))
		var id := int(code)
		var zc := -float(id - 1) * 6.8 - 3.4
		var c := Vector3(6.2 * sgn, 1.2, zc)
		checked += 1
		if not _ray(c, c + Vector3(0, -2.5, 0)):
			missing_floor += 1
			_log("[CHECK] nis %s: zemin yok" % code)
		if not _ray(c, c + Vector3(0, 4.2, 0)):
			_log("[CHECK] nis %s: tavan yok" % code)
		if not _ray(c, c + Vector3(3.6 * sgn, 0, 0)):
			missing_back += 1
			_log("[CHECK] nis %s: arka duvar yok" % code)
		if not _ray(c, c + Vector3(0, 0, 3.4)):
			missing_side += 1
			_log("[CHECK] nis %s: yan bolme yok (+z)" % code)
		if not _ray(c, c + Vector3(0, 0, -3.4)):
			missing_side += 1
			_log("[CHECK] nis %s: yan bolme yok (-z)" % code)
	_log("[CHECK] odacik sayildi: %d | zemin eksik: %d | arka duvar eksik: %d | bolme eksik: %d"
		% [checked, missing_floor, missing_back, missing_side])


func _fail(message: String) -> void:
	_fails += 1
	_log("[CHECK] HATA: " + message)


# ---------------------------------------------------------------------------
# Gemini tur 4 kabul kontrolleri
#
# Bunlar video/screenshot'ta gorulup kodda dogrulanamayan seyleri olcer:
#  - E etkilesimi gercekten sahne degistiriyor mu (anchor_id .tscn'e yazildi mi)
#  - Esc menuyu "Oyundan Cik" dugmesi var ve bagli mi
#  - aplikler odaya mi bakıyor (90 derece donme hatasinin kalici testi)
#  - perde ile pencere denizligi cakisiyor mu
#  - avize isigi ModelLoader govdeyi gizleyince yasiyor mu
#  - kamera yakin duzlemi (duvar icine girmeyi engelleyen deger)
#  - CollisionShape3D'ler gercekten bir govdeye bagli mi (orphan sekil)
#  - FPS (oda ve kordor ayri ayri, 60 kare ortalamasi)
# ---------------------------------------------------------------------------

func _walk(root: Node) -> Array:
	var out: Array = []
	var stack: Array = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back() as Node
		out.append(n)
		for c in n.get_children():
			stack.append(c)
	return out


## Null-guvenli string okuma: `String(null)` calisma zamaninda hata verir.
func _prop(node: Node, key: String) -> String:
	var v: Variant = node.get(key)
	if v == null:
		return ""
	return String(v)


func _check_camera_near() -> void:
	var cam := get_tree().root.get_viewport().get_camera_3d()
	if cam == null:
		_fail("kamera bulunamadi")
		return
	var near := cam.near
	var ok := near >= 0.05 and near <= 0.10
	_log("[CHECK] Camera3D.near: %.3f -> %s (hedef 0.05-0.10)" % [near, "PASS" if ok else "FAIL"])
	if not ok:
		_fails += 1


## Orphan sekiller: CollisionShape3D ama ust dugumu PhysicsBody3D degil ->
## fizikte hicbir ise yaramayan, bellek/Yuks maliyeti getiren cakisma gomlegi.
func _check_orphan_shapes(root: Node, label: String) -> void:
	var orphan_shape := 0
	var bodyless := 0
	var no_mat := 0
	var interactables := 0
	var anchored := 0
	var by_type := {}
	for n in _walk(root):
		if n is CollisionShape3D:
			# Cakisma gomlegi bir CollisionObject3D'nin (StaticBody3D,
			# CharacterBody3D, Area3D...) altinda ise gecerlidir. Eski test
			# Area3D'yi saymiyordu ve 109 etkilesim alanini "orphan" gibi
			# gosteriyordu (yanlis pozitif).
			if not ((n as CollisionShape3D).get_parent() is CollisionObject3D):
				orphan_shape += 1
		elif n is StaticBody3D:
			var has_shape := false
			for c in _walk(n as Node):
				if c is CollisionShape3D:
					has_shape = true
					break
			if not has_shape:
				bodyless += 1
		elif n is MeshInstance3D:
			var mi := n as MeshInstance3D
			if mi.material_override == null and mi.mesh is PrimitiveMesh \
					and (mi.mesh as PrimitiveMesh).material == null:
				no_mat += 1
		elif n is Area3D and n.is_in_group("interactable"):
			interactables += 1
			var it := _prop(n, "interact_type")
			by_type[it] = int(by_type.get(it, 0)) + 1
			if _prop(n, "anchor_id") != "":
				anchored += 1
	_log("[CHECK] %s | true_orphan_shapes: %d | cakismasiz govde: %d | malzemesiz primitive: %d"
		% [label, orphan_shape, bodyless, no_mat])
	_log("[CHECK] %s | interactable: %d | anchor_id dolu: %d | turler: %s"
		% [label, interactables, anchored, by_type])
	if orphan_shape > 0 or bodyless > 0:
		_fails += 1
	if anchored == 0:
		_fail(label + ": hicbir etkilesimin anchor_id'si yok (E calismaz)")


func _check_sconces(scene: Node) -> void:
	var total := 0
	var aligned := 0
	var toward_center := 0
	for n in _walk(scene):
		if not (n is Node3D) or not (n as Node3D).has_meta("faces"):
			continue
		var body := n as Node3D
		var faces: Vector3 = body.get_meta("faces")
		if faces.length_squared() < 1.0e-6:
			continue
		total += 1
		var plate := body.get_node_or_null("BackPlate") as MeshInstance3D
		var globe := body.get_node_or_null("GlassGlobe") as MeshInstance3D
		if plate != null and globe != null:
			var dir := globe.global_position - plate.global_position
			dir.y = 0.0
			if dir.length_squared() > 1.0e-8 and dir.normalized().dot(faces.normalized()) > 0.9:
				aligned += 1
		# Beklenen yon: aplikin duvardan odaya dogru bakmasi. Aplikler yan
		# duvarlarda (x = +/-5.0) oldugu icin dogru olcu duvarin ic normali.
		# "Oda merkezine bakis" olcusu kosedeki apliklerde yanlis FAIL
		# uretiyordu: merkez vektoru ile duvar normali arasindaki nokta
		# urunu kose apliklerinde ~0.7 kalir (esik 0.9).
		var inward := Vector3(-signf(body.global_position.x), 0.0, 0.0)
		if absf(body.global_position.x) > 0.5 \
				and inward.dot(faces.normalized()) > 0.9:
			toward_center += 1
	var ok := total >= 6 and aligned == total and toward_center == total
	var pct := 100.0 * float(mini(aligned, toward_center)) / float(maxi(total, 1))
	_log("[CHECK] aplik yon: kol-govde %d/%d, duvar ici yon %d/%d -> %.0f%% | %s"
		% [aligned, total, toward_center, total, pct, "PASS" if ok else "FAIL"])
	if not ok:
		_fails += 1


## Perde katlari ile pencere denizligi ayni hacmi paylasmamali (z-fighting /
## "perde denizlige gomuk" sikayetinin kalici testi).
func _check_curtain_sill(scene: Node) -> void:
	var sills: Array[AABB] = []
	var fabrics: Array[AABB] = []
	for n in _walk(scene):
		if not (n is MeshInstance3D):
			continue
		var mi := n as MeshInstance3D
		if not mi.visible or mi.mesh == null:
			continue
		var nm := String(mi.name)
		var box := mi.global_transform * mi.get_aabb()
		if nm == "Sill":
			sills.append(box)
		elif nm.begins_with("Curtain_"):
			fabrics.append(box)
	var overlaps := 0
	for a in sills:
		for b in fabrics:
			if a.intersects(b):
				overlaps += 1
	var ok := overlaps == 0 and not fabrics.is_empty()
	_log("[CHECK] perde-denizlik cakismasi: %d (denizlik %d, perde parca %d) -> %s"
		% [overlaps, sills.size(), fabrics.size(), "PASS" if ok else "FAIL"])
	if not ok:
		_fails += 1


## Avize isigi "ChandelierMount" altinda olmali: ModelLoader gercek modeli
## yukleyip yedek govdeyi (FallbackBody) gizlediginde isik yok oluyordu.
func _check_chandelier(scene: Node) -> void:
	var mounts := 0
	var lights := 0
	var live := 0
	var energy := 0.0
	for n in _walk(scene):
		if String(n.name) != "ChandelierMount":
			continue
		mounts += 1
		var l := (n as Node).get_node_or_null("MainLight") as OmniLight3D
		if l == null:
			continue
		lights += 1
		energy = l.light_energy
		# OmniLight3D'de `enabled` diye bir özellik yok (Light2D / CPU parçacık
		# API'si); görünürlük `visible` ile sorgulanır.
		if l.visible and l.light_energy > 0.5 and l.is_visible_in_tree():
			live += 1
	var ok := mounts >= 2 and lights == mounts and live == mounts
	_log("[CHECK] avize: mount %d | MainLight %d | aktif %d (enerji %.2f) -> %s"
		% [mounts, lights, live, energy, "PASS" if ok else "FAIL"])
	if not ok:
		_fails += 1


func _find_door(label: String, anchor: String) -> Area3D:
	var scene := _scene_root(label)
	if scene == null:
		return null
	for n in _walk(scene):
		if n is Area3D and _prop(n, "interact_type") == "door" and _prop(n, "anchor_id") == anchor:
			return n as Area3D
	return null


## E etkilesiminin UCL testleri: kapi ile sahne gecisi + oda ici panel.
func _test_interactions() -> void:
	_log("[CHECK] --- E etkilesim gecisi ---")
	var door := _find_door("GrandStudyRoom", "south_door")
	if door == null:
		_fail("güney kapı etkileşim alanı bulunamadı (anchor_id: south_door)")
	else:
		# Kapi bunlugunun (door_cooldown) sifirlanmasina firsat ver.
		await _wait_ms(3000.0)
		door.call("trigger")
		await _wait_scene_named("SultanCorridor", 60.0)
		var ok: bool = String(_gm.current_scene_name) == "SultanCorridor"
		_log("[CHECK] E guney kapi (oda -> kordor): %s" % ("PASS" if ok else "FAIL"))
		if not ok:
			_fails += 1
	var back := _find_door("SultanCorridor", "north_door")
	if back == null:
		_fail("kuzey kapı etkileşim alanı bulunamadı (anchor_id: north_door)")
	else:
		await _wait_ms(3000.0)
		back.call("trigger")
		await _wait_scene_named("GrandStudyRoom", 60.0)
		var ok2: bool = String(_gm.current_scene_name) == "GrandStudyRoom"
		_log("[CHECK] E kuzey kapi (kordor -> oda): %s" % ("PASS" if ok2 else "FAIL"))
		if not ok2:
			_fails += 1
	# Oda ici: bir rafta/nota dayali etkilesim panel acmali.
	var ui := get_tree().get_first_node_in_group("ui")
	if ui == null:
		_fail("ui grubu bulunamadi (panel testi atlandi)")
		return
	var target: Area3D = null
	var scene := _scene_root("GrandStudyRoom")
	if scene != null:
		for n in _walk(scene):
			if n is Area3D and n.is_in_group("interactable"):
				var t := _prop(n, "interact_type")
				if t == "desk" or t == "globe" or t == "loci":
					target = n as Area3D
					break
	if target == null:
		_fail("oda ici etkilesim alani bulunamadi")
		return
	if ui.has_method("close_all_panels"):
		ui.call("close_all_panels")
	target.call("trigger")
	await _wait_ms(500.0)
	var panel: Variant = ui.get("_open_panel")
	var ok3: bool = panel != null
	_log("[CHECK] E oda disi etkilesim (%s -> panel): %s"
		% [_prop(target, "interact_type"), "PASS" if ok3 else "FAIL"])
	if not ok3:
		_fails += 1
	if ui.has_method("close_all_panels"):
		ui.call("close_all_panels")


## Esc menuyundaki "Oyundan Cik": dugme sahne agacinda var mi, gorunur mu,
## bir isleve bagli mi? (Cikis gercekten test edilmez - rig'i oldururdu.)
func _check_pause_menu() -> void:
	var ui := get_tree().get_first_node_in_group("ui")
	if ui == null or not ui.has_method("open_pause"):
		_fail("UIController bulunamadi (Esc menu testi atlandi)")
		return
	ui.call("open_pause")
	await _wait_ms(400.0)
	var btn := ui.get_node_or_null("PausePanel/VBox/ExitGameButton") as Button
	if btn == null:
		_fail("Esc menu: 'Oyundan Cik' dugmesi yok")
	else:
		var conns: Array = btn.get_signal_connection_list("pressed")
		var txt := String(btn.text)
		var ok := btn.visible and txt.to_lower().contains("oyundan") and not conns.is_empty()
		_log("[CHECK] Esc menu 'Oyundan Cik': %s | text='%s' | gorunur=%s | press baglantisi=%d"
			% ["PASS" if ok else "FAIL", txt, str(btn.visible), conns.size()])
		if not ok:
			_fails += 1
	if ui.has_method("close_all_panels"):
		ui.call("close_all_panels")
	get_tree().paused = false
	await _wait_ms(250.0)


## Koridor sonlari: kuzeyde uc duvar, guneyde yan paneller kapali olmali
## (orta gecit kapidir). Isin ici -> disi yonunde, duvara carpmali.
func _probe_corridor_ends() -> void:
	var hits := 0
	var total := 0
	for x in [-2.0, 0.0, 2.0]:
		total += 1
		if _ray(Vector3(x, 1.4, -240.0), Vector3(x, 1.4, -252.0)):
			hits += 1
	for x in [-2.6, 2.6]:
		total += 1
		if _ray(Vector3(x, 1.4, 3.0), Vector3(x, 1.4, 11.0)):
			hits += 1
	var ok := hits == total
	_log("[CHECK] koridor sonlari kapali: %d/%d -> %s (orta gecit = kapi alani)"
		% [hits, total, "PASS" if ok else "FAIL"])
	if not ok:
		_fails += 1


## 60 karelik FPS ornegi (anlik FPS yaniltici olabiliyor).
func _measure_fps(tag: String) -> void:
	_fps_sum = 0.0
	_fps_n = 0
	_fps_min = 1.0e9
	for _i in range(60):
		await get_tree().process_frame
	_log("OZET | FPS[%s] 60 kare | ort: %.1f | min: %.1f"
		% [tag, _fps_sum / float(maxi(_fps_n, 1)), _fps_min])
