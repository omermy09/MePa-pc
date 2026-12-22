extends Node3D
## FireplaceFire: ocak agzini dolduran cok katmanli ateş.
##
## Katmanlar (asagidan yukari): kor yataği (emissive sabit plaka) -> ic cekirdek
## alevi (parlak, kisa omurlu) -> dis alev dili -> kivilcimar -> duman.
## Isik: ocak agzinda gölgeli ana isik + ocak önünde gölgesiz sicak sekonder.
## toggle()/set_active() disaridan (FPS dusurme / gun-duz modu) kullanilir.

var is_active: bool = true

var _core: GPUParticles3D
var _flames: GPUParticles3D
var _embers: GPUParticles3D
var _smoke: GPUParticles3D
var _glow: MeshInstance3D
var _glow_mat: StandardMaterial3D
var _light: OmniLight3D
var _fill: OmniLight3D
var _base_energy: float = 2.4
var _fill_energy: float = 1.5
var _base_pos: Vector3 = Vector3.ZERO
var _fill_pos: Vector3 = Vector3.ZERO
var _fade_tween: Tween


func _ready() -> void:
	add_to_group("fireplace_fire")
	_core = _make_core()
	_flames = _make_flames()
	_embers = _make_embers()
	_smoke = _make_smoke()
	_glow = _make_glow()
	_light = _make_light()
	_fill = _make_fill()
	add_child(_core)
	add_child(_flames)
	add_child(_embers)
	add_child(_smoke)
	add_child(_glow)
	add_child(_light)
	add_child(_fill)
	_base_pos = _light.position
	_fill_pos = _fill.position


func toggle() -> void:
	set_active(not is_active)


func set_active(value: bool) -> void:
	is_active = value
	for p in [_core, _flames, _embers, _smoke]:
		if p != null:
			p.emitting = value
	if _glow != null:
		_glow.visible = value
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	_fade_tween = create_tween()
	if value:
		_fade_tween.tween_property(_light, "light_energy", _base_energy, 0.25)
		_fade_tween.parallel().tween_property(_fill, "light_energy", _fill_energy, 0.25)
	else:
		_fade_tween.tween_property(_light, "light_energy", 0.0, 0.25)
		_fade_tween.parallel().tween_property(_fill, "light_energy", 0.0, 0.25)


## Kalan yakit/isi ayari (0..1): isik ve parçacik yogunlugunu olcekler.
func set_intensity(value: float) -> void:
	var k := clampf(value, 0.0, 1.4)
	_base_energy = 2.4 * k
	_fill_energy = 1.5 * k
	if is_active:
		_light.light_energy = _base_energy
		_fill.light_energy = _fill_energy
		_flames.amount = int(46.0 * k)
		_core.amount = int(20.0 * k)
		_embers.amount = int(38.0 * k)


func _process(_delta: float) -> void:
	if _light == null or not is_active:
		return
	var t: float = float(Time.get_ticks_msec()) / 1000.0
	var n: float = sin(t * 13.7) * 0.45 + sin(t * 7.3) * 0.3 + sin(t * 23.1) * 0.25
	var m: float = sin(t * 9.1 + 1.7) * 0.5 + sin(t * 19.3 + 0.4) * 0.5
	_light.light_energy = _base_energy * (1.0 + 0.22 * n)
	_light.position = _base_pos + Vector3(
		sin(t * 11.3) * 0.05, sin(t * 17.9) * 0.03, cos(t * 9.7) * 0.05)
	_fill.light_energy = _fill_energy * (1.0 + 0.16 * m)
	_fill.position = _fill_pos + Vector3(cos(t * 8.3) * 0.06, 0.0, 0.0)
	if _glow_mat != null:
		# Eski 2.2+1.1 -> kor yatagi doyup sarimsi-beyaz bir levhaya donusuyordu
		# (Gemini tur 1, madde 4). Yatak artik kor renginde kalir.
		# Gemini tur 4 (madde 7): kor emisyonu 0.35-0.45 bandina sabitlenir
		# (eski 0.42+0.28n 0.70'e kadar cikiyor, ocak agzi glow esigini
		# asip tasiyordu).
		_glow_mat.emission_energy_multiplier = 0.40 + 0.05 * n


func _create_flame_texture() -> ImageTexture:
	var img: Image = Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in range(64):
		for x in range(64):
			var u: float = float(x) / 63.0
			var v: float = float(y) / 63.0
			var alpha: float = 0.0
			if x >= 3 and x <= 60 and y >= 3 and y <= 60 and v >= 0.05 and v <= 0.98:
				var t: float = clampf((v - 0.05) / 0.93, 0.0, 1.0)
				var center: float = 0.5 + 0.05 * sin(t * 6.2)
				var width: float = 0.34 * pow(t, 0.45) * (1.0 - 0.34 * t)
				var distance: float = absf(u - center)
				var edge: float = 1.0 - smoothstep(width * 0.6, maxf(width, 0.001), distance)
				var base_fade: float = smoothstep(0.05, 0.16, v) * (1.0 - smoothstep(0.80, 0.98, v))
				alpha = clampf(edge * base_fade, 0.0, 1.0)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, alpha))
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	return tex


func _create_soft_circle_texture() -> ImageTexture:
	var img: Image = Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in range(64):
		for x in range(64):
			var dx: float = (float(x) - 31.5) / 31.5
			var dy: float = (float(y) - 31.5) / 31.5
			var radius: float = sqrt(dx * dx + dy * dy)
			var alpha: float = 0.0
			if radius < 0.92:
				var falloff: float = exp(-4.0 * radius * radius)
				alpha = falloff * (1.0 - smoothstep(0.78, 0.92, radius))
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, alpha))
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	return tex


func _make_ramp() -> GradientTexture1D:
	# Gemini tur 3 (madde 2): dis alev koyu turuncu-kirmiziya dogru kayar;
	# altin-sari "parlama" yerine isinarak sonen alev okunur.
	var grad: Gradient = Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.10, 0.35, 0.62, 0.85, 1.0])
	grad.colors = PackedColorArray([
		Color(0.95, 0.55, 0.18, 0.30),
		Color(0.92, 0.40, 0.10, 0.85),
		Color(0.85, 0.28, 0.05, 0.92),
		Color(0.66, 0.14, 0.02, 0.7),
		Color(0.40, 0.05, 0.01, 0.3),
		Color(0.20, 0.02, 0.01, 0.0),
	])
	var tex: GradientTexture1D = GradientTexture1D.new()
	tex.gradient = grad
	return tex


func _make_core_ramp() -> GradientTexture1D:
	# Gemini tur 3 (madde 2): ic cekirdek amber.
	var grad: Gradient = Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.3, 0.7, 1.0])
	grad.colors = PackedColorArray([
		Color(1.0, 0.78, 0.36, 0.55),
		Color(1.0, 0.66, 0.24, 0.95),
		Color(0.95, 0.45, 0.10, 0.85),
		Color(0.70, 0.15, 0.02, 0.0),
	])
	var tex: GradientTexture1D = GradientTexture1D.new()
	tex.gradient = grad
	return tex


func _make_ember_ramp() -> GradientTexture1D:
	var grad: Gradient = Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	grad.colors = PackedColorArray([
		Color(1.0, 0.75, 0.26, 0.95),
		Color(1.0, 0.38, 0.08, 0.72),
		Color(0.25, 0.03, 0.01, 0.0),
	])
	var tex: GradientTexture1D = GradientTexture1D.new()
	tex.gradient = grad
	return tex


func _make_smoke_ramp() -> GradientTexture1D:
	var grad: Gradient = Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	grad.colors = PackedColorArray([
		Color(0.20, 0.17, 0.15, 0.0),
		Color(0.20, 0.17, 0.15, 0.11),
		Color(0.20, 0.17, 0.15, 0.0),
	])
	var tex: GradientTexture1D = GradientTexture1D.new()
	tex.gradient = grad
	return tex


func _particle_material(texture: Texture2D, blend_mode: int) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = blend_mode
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = texture
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.billboard_keep_scale = true
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.emission_enabled = false
	return mat


func _make_core() -> GPUParticles3D:
	# Kisa omurlu, parlak sar-beyaz cekirdek: alevin dibi dolu gorunur.
	var pm: ParticleProcessMaterial = ParticleProcessMaterial.new()
	pm.direction = Vector3(0.0, 1.0, 0.0)
	pm.spread = 9.0
	pm.gravity = Vector3(0.0, 0.25, 0.0)
	pm.initial_velocity_min = 0.6
	pm.initial_velocity_max = 1.0
	pm.damping_min = 0.1
	pm.damping_max = 0.3
	pm.scale_min = 0.47
	pm.scale_max = 0.68
	pm.color_ramp = _make_core_ramp()
	var curve: Curve = Curve.new()
	curve.add_point(Vector2(0.0, 0.35))
	curve.add_point(Vector2(0.3, 1.0))
	curve.add_point(Vector2(1.0, 0.1))
	var curve_tex: CurveTexture = CurveTexture.new()
	curve_tex.curve = curve
	pm.scale_curve = curve_tex
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(0.46, 0.04, 0.17)
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(0.22, 0.26)
	# Cekirdek ADD degil MIX ile cizilir: partikuller ust uste bindiginde
	# toplamsal katman doyup yesilimsi-beyaz levhaya donusuyordu (Gemini tur 1,
	# madde 4). MIX'te amber rengi korunur.
	quad.material = _particle_material(_create_flame_texture(), BaseMaterial3D.BLEND_MODE_MIX)
	var particles: GPUParticles3D = GPUParticles3D.new()
	particles.name = "FireCore"
	particles.amount = 20
	particles.lifetime = 0.34
	particles.preprocess = 0.32
	particles.randomness = 0.35
	particles.process_material = pm
	particles.draw_pass_1 = quad
	particles.visibility_aabb = AABB(Vector3(-1.2, -0.4, -1.0), Vector3(2.4, 2.0, 2.0))
	return particles


func _make_flames() -> GPUParticles3D:
	# Gemini tur 1 (madde 7): alev dili ocak agzindan (ust sinir y=1.1) tasip
	# manton/tabloya kadar cikiyordu. Hiz omur ve dil olcegi kisildi; boylece
	# alevin ucu ocak agzini asagi yukari kapatir ama gengeye girmedigi gibi
	# saray halisina da tasip odayi kizila boyamaz.
	var pm: ParticleProcessMaterial = ParticleProcessMaterial.new()
	pm.direction = Vector3(0.0, 1.0, 0.0)
	pm.spread = 14.0
	pm.gravity = Vector3(0.0, 0.35, 0.0)
	pm.initial_velocity_min = 0.75
	pm.initial_velocity_max = 1.3
	pm.linear_accel_min = -0.05
	pm.linear_accel_max = 0.15
	pm.damping_min = 0.15
	pm.damping_max = 0.4
	pm.angular_velocity_min = -30.0
	pm.angular_velocity_max = 30.0
	# Gemini tur 4 (madde 7): alev ADD blend ile ust uste binince ocak agzinda
	# beyaza kasiyor, glow ile birlesip "isik patlamasi" olusuyordu. Alev
	# artik MIX blend ve olcek tavani 0.85 (spec: BLEND_MODE_MIX, scale 0.85).
	pm.scale_min = 0.62
	pm.scale_max = 0.85
	pm.color_ramp = _make_ramp()
	var scale_curve: Curve = Curve.new()
	scale_curve.add_point(Vector2(0.0, 0.55))
	scale_curve.add_point(Vector2(0.22, 1.0))
	scale_curve.add_point(Vector2(0.7, 0.55))
	scale_curve.add_point(Vector2(1.0, 0.08))
	var scale_texture: CurveTexture = CurveTexture.new()
	scale_texture.curve = scale_curve
	pm.scale_curve = scale_texture
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.55
	pm.turbulence_noise_scale = 0.9
	pm.turbulence_noise_speed = Vector3(0.3, 1.1, 0.3)
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(0.5, 0.05, 0.18)
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(0.34, 0.52)
	quad.material = _particle_material(_create_flame_texture(), BaseMaterial3D.BLEND_MODE_MIX)
	var particles: GPUParticles3D = GPUParticles3D.new()
	particles.name = "FireFlames"
	particles.amount = 46
	particles.lifetime = 0.72
	particles.preprocess = 0.6
	particles.randomness = 0.45
	particles.process_material = pm
	particles.draw_pass_1 = quad
	particles.visibility_aabb = AABB(Vector3(-1.4, -0.4, -1.2), Vector3(2.8, 3.2, 2.4))
	return particles


func _make_embers() -> GPUParticles3D:
	var pm: ParticleProcessMaterial = ParticleProcessMaterial.new()
	pm.direction = Vector3(0.0, 1.0, 0.0)
	pm.spread = 16.0
	pm.gravity = Vector3(0.0, 0.30, 0.0)
	pm.initial_velocity_min = 0.35
	pm.initial_velocity_max = 0.75
	pm.scale_min = 0.4
	pm.scale_max = 0.9
	pm.color_ramp = _make_ember_ramp()
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.35
	pm.turbulence_noise_scale = 1.0
	pm.turbulence_noise_speed = Vector3(0.0, 1.2, 0.0)
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(0.48, 0.06, 0.2)
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(0.024, 0.024)
	quad.material = _particle_material(_create_soft_circle_texture(), BaseMaterial3D.BLEND_MODE_ADD)
	var particles: GPUParticles3D = GPUParticles3D.new()
	particles.name = "FireEmbers"
	particles.amount = 38
	# Gemini tur 2 (madde 6): kiviteler 2,2 sn yukselip ocak agzinin ustunde
	# lentonun/gazetenin duvarinda beyaz kare noktalar olarak asili kaliyordu.
	# Ocak agzi icinde sonlanacak sekilde kisaltilir.
	particles.lifetime = 1.05
	particles.randomness = 0.6
	particles.process_material = pm
	particles.draw_pass_1 = quad
	particles.visibility_aabb = AABB(Vector3(-1.4, -0.5, -1.4), Vector3(2.8, 4.6, 2.8))
	return particles


func _make_smoke() -> GPUParticles3D:
	var pm: ParticleProcessMaterial = ParticleProcessMaterial.new()
	pm.direction = Vector3(0.0, 1.0, 0.0)
	pm.spread = 9.0
	pm.gravity = Vector3(0.0, 0.15, 0.0)
	pm.initial_velocity_min = 0.25
	pm.initial_velocity_max = 0.42
	pm.scale_min = 0.9
	pm.scale_max = 1.5
	pm.color_ramp = _make_smoke_ramp()
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.3
	pm.turbulence_noise_scale = 0.6
	pm.turbulence_noise_speed = Vector3(0.1, 0.7, 0.1)
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(0.3, 0.06, 0.14)
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(0.36, 0.36)
	quad.material = _particle_material(_create_soft_circle_texture(), BaseMaterial3D.BLEND_MODE_MIX)
	var particles: GPUParticles3D = GPUParticles3D.new()
	particles.name = "FireSmoke"
	particles.amount = 14
	# Duman da ocak agzi icinde kalmali; lentonun ustunde duvari lekelemesin.
	particles.lifetime = 1.3
	particles.randomness = 0.4
	particles.process_material = pm
	particles.draw_pass_1 = quad
	particles.visibility_aabb = AABB(Vector3(-1.4, -0.5, -1.4), Vector3(2.8, 5.0, 2.8))
	return particles


## Korumlu ocak zemininin ustunde sabit parlayan yuzey: alev kisaliginda bile
## ocak bossa gorunmez.
func _make_glow() -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.name = "EmberGlow"
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(1.12, 0.52)
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color(0.72, 0.20, 0.04, 1.0)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.emission_enabled = true
	# Gemini tur 3 (madde 2): kor parlamasi ocak zeminini kirmiziya boyuyordu;
	# enerji 0.45'e, renk koyu kor kizilina indirildi.
	mat.emission = Color(0.85, 0.22, 0.04)
	mat.emission_energy_multiplier = 0.45
	mat.albedo_texture = _create_soft_circle_texture()
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	quad.material = mat
	_glow_mat = mat
	mi.mesh = quad
	mi.rotation.x = -PI * 0.5
	mi.position = Vector3(0.0, 0.03, -0.02)
	return mi


func _make_light() -> OmniLight3D:
	var light: OmniLight3D = OmniLight3D.new()
	light.name = "FireLight"
	# Gemini tur 1 (madde 4/6): ocak isiginin menzili butun odayi kizila
	# boyuyordu. Renk bir kademe beyaza cekildi, menzil kisaltilip sonum
	# artirildi; isik ocagin onunde kalir, karsidaki kitapliga tasamaz.
	light.light_color = Color(1.0, 0.60, 0.30)
	light.light_energy = _base_energy
	light.omni_range = 6.0
	light.omni_attenuation = 1.45
	light.shadow_enabled = true
	light.position = Vector3(0.0, 0.62, 0.28)
	return light


## Ocak agzinin hemen oninde gölgesiz sicak dolgu: karsidaki kitaplilari ve
## halisi isittigi icin ateşin oldugu hissi odanin geneline yayilir.
func _make_fill() -> OmniLight3D:
	var light: OmniLight3D = OmniLight3D.new()
	light.name = "FireFill"
	light.light_color = Color(1.0, 0.66, 0.34)
	light.light_energy = _fill_energy
	light.omni_range = 4.2
	light.omni_attenuation = 1.6
	light.shadow_enabled = false
	light.position = Vector3(0.0, 0.34, 0.62)
	return light
