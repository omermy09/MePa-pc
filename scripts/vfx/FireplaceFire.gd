extends Node3D
## FireplaceFire: restrained, soft procedural flames with warm embers and smoke.

var is_active: bool = true

var _flames: GPUParticles3D
var _embers: GPUParticles3D
var _smoke: GPUParticles3D
var _light: OmniLight3D
var _base_energy: float = 2.4
var _base_pos: Vector3 = Vector3.ZERO
var _fade_tween: Tween


func _ready() -> void:
	add_to_group("fireplace_fire")
	_flames = _make_flames()
	_embers = _make_embers()
	_smoke = _make_smoke()
	_light = _make_light()
	add_child(_flames)
	add_child(_embers)
	add_child(_smoke)
	add_child(_light)
	_base_pos = _light.position


func toggle() -> void:
	set_active(not is_active)


func set_active(value: bool) -> void:
	is_active = value
	_flames.emitting = value
	_embers.emitting = value
	_smoke.emitting = value
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	_fade_tween = create_tween()
	if value:
		_fade_tween.tween_property(_light, "light_energy", _base_energy, 0.25)
	else:
		_fade_tween.tween_property(_light, "light_energy", 0.0, 0.25)


func _process(_delta: float) -> void:
	if _light == null:
		return
	if is_active:
		var t: float = float(Time.get_ticks_msec()) / 1000.0
		var n: float = sin(t * 13.7) * 0.5 + sin(t * 7.3) * 0.3 + sin(t * 23.1) * 0.2
		_light.light_energy = _base_energy * (1.0 + 0.15 * n)
		_light.position = _base_pos + Vector3(
			sin(t * 11.3) * 0.03, sin(t * 17.9) * 0.02, cos(t * 9.7) * 0.03)


func _create_flame_texture() -> ImageTexture:
	var img: Image = Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in range(64):
		for x in range(64):
			var u: float = float(x) / 63.0
			var v: float = float(y) / 63.0
			var alpha: float = 0.0
			if x >= 3 and x <= 60 and y >= 3 and y <= 60 and v >= 0.08 and v <= 0.96:
				var t: float = clampf((v - 0.08) / 0.88, 0.0, 1.0)
				var center: float = 0.5 + 0.035 * sin(t * 7.0)
				var width: float = 0.29 * pow(t, 0.58) * (1.0 - 0.28 * t)
				var distance: float = absf(u - center)
				var edge: float = 1.0 - smoothstep(width * 0.68, maxf(width, 0.001), distance)
				var base_fade: float = smoothstep(0.08, 0.20, v) * (1.0 - smoothstep(0.84, 0.96, v))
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
	var grad: Gradient = Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.15, 0.50, 0.85, 1.0])
	grad.colors = PackedColorArray([
		Color(1.0, 0.80, 0.25, 0.0),
		Color(1.0, 0.62, 0.14, 0.85),
		Color(0.95, 0.30, 0.04, 0.65),
		Color(0.55, 0.08, 0.02, 0.25),
		Color(0.25, 0.03, 0.01, 0.0),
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
	grad.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
	grad.colors = PackedColorArray([
		Color(0.18, 0.15, 0.13, 0.0),
		Color(0.18, 0.15, 0.13, 0.14),
		Color(0.18, 0.15, 0.13, 0.0),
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


func _make_flames() -> GPUParticles3D:
	var pm: ParticleProcessMaterial = ParticleProcessMaterial.new()
	pm.direction = Vector3(0.0, 1.0, 0.0)
	pm.spread = 16.0
	pm.gravity = Vector3(0.0, 0.15, 0.0)
	pm.initial_velocity_min = 0.35
	pm.initial_velocity_max = 0.70
	pm.linear_accel_min = -0.05
	pm.linear_accel_max = 0.12
	pm.damping_min = 0.3
	pm.damping_max = 0.6
	pm.scale_min = 0.8
	pm.scale_max = 1.0
	pm.color_ramp = _make_ramp()
	var scale_curve: Curve = Curve.new()
	scale_curve.add_point(Vector2(0.0, 0.5))
	scale_curve.add_point(Vector2(0.25, 1.0))
	scale_curve.add_point(Vector2(1.0, 0.15))
	var scale_texture: CurveTexture = CurveTexture.new()
	scale_texture.curve = scale_curve
	pm.scale_curve = scale_texture
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.25
	pm.turbulence_noise_scale = 0.8
	pm.turbulence_noise_speed = Vector3(0.25, 0.85, 0.25)
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(0.32, 0.08, 0.16)
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(0.30, 0.48)
	quad.material = _particle_material(_create_flame_texture(), BaseMaterial3D.BLEND_MODE_MIX)
	var particles: GPUParticles3D = GPUParticles3D.new()
	particles.amount = 18
	particles.lifetime = 0.75
	particles.preprocess = 0.5
	particles.randomness = 0.4
	particles.process_material = pm
	particles.draw_pass_1 = quad
	particles.visibility_aabb = AABB(Vector3(-1.0, -0.4, -1.0), Vector3(2.0, 2.6, 2.0))
	return particles


func _make_embers() -> GPUParticles3D:
	var pm: ParticleProcessMaterial = ParticleProcessMaterial.new()
	pm.direction = Vector3(0.0, 1.0, 0.0)
	pm.spread = 28.0
	pm.gravity = Vector3(0.0, 0.12, 0.0)
	pm.initial_velocity_min = 0.25
	pm.initial_velocity_max = 0.55
	pm.scale_min = 0.6
	pm.scale_max = 1.0
	pm.color_ramp = _make_ember_ramp()
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.4
	pm.turbulence_noise_scale = 1.0
	pm.turbulence_noise_speed = Vector3(0.0, 1.2, 0.0)
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(0.3, 0.05, 0.14)
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(0.025, 0.025)
	quad.material = _particle_material(_create_soft_circle_texture(), BaseMaterial3D.BLEND_MODE_MIX)
	var particles: GPUParticles3D = GPUParticles3D.new()
	particles.amount = 20
	particles.lifetime = 1.7
	particles.randomness = 0.5
	particles.process_material = pm
	particles.draw_pass_1 = quad
	particles.visibility_aabb = AABB(Vector3(-1.0, -0.5, -1.0), Vector3(2.0, 3.5, 2.0))
	return particles


func _make_smoke() -> GPUParticles3D:
	var pm: ParticleProcessMaterial = ParticleProcessMaterial.new()
	pm.direction = Vector3(0.0, 1.0, 0.0)
	pm.spread = 10.0
	pm.gravity = Vector3(0.0, 0.18, 0.0)
	pm.initial_velocity_min = 0.20
	pm.initial_velocity_max = 0.35
	pm.scale_min = 0.8
	pm.scale_max = 1.2
	pm.color_ramp = _make_smoke_ramp()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(0.24, 0.06, 0.12)
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(0.35, 0.35)
	quad.material = _particle_material(_create_soft_circle_texture(), BaseMaterial3D.BLEND_MODE_MIX)
	var particles: GPUParticles3D = GPUParticles3D.new()
	particles.amount = 10
	particles.lifetime = 1.8
	particles.randomness = 0.4
	particles.process_material = pm
	particles.draw_pass_1 = quad
	particles.visibility_aabb = AABB(Vector3(-1.0, -0.5, -1.0), Vector3(2.0, 3.5, 2.0))
	return particles


func _make_light() -> OmniLight3D:
	var light: OmniLight3D = OmniLight3D.new()
	light.light_color = Color(1.0, 0.55, 0.22)
	light.light_energy = _base_energy
	light.omni_range = 10.0
	light.omni_attenuation = 1.3
	light.shadow_enabled = true
	light.position = Vector3(0.0, 0.55, 0.25)
	return light
