extends Node3D
## FireplaceFire
##
## 4 katmanli gercekci somine atesi: alev + kor/kivilcim + ince duman +
## titreyen isik. Koni/kure/kutu alev YOK; yalniz GPUParticles3D.
## E ile ac/kapat (Interactable -> GameManager -> toggle()).

var is_active: bool = true

var _flames: GPUParticles3D
var _embers: GPUParticles3D
var _smoke: GPUParticles3D
var _light: OmniLight3D
var _base_energy: float = 5.0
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
		var t := float(Time.get_ticks_msec()) / 1000.0
		var n := sin(t * 13.7) * 0.5 + sin(t * 7.3) * 0.3 + sin(t * 23.1) * 0.2
		_light.light_energy = _base_energy * (1.0 + 0.12 * n)
		_light.position = _base_pos + Vector3(
			sin(t * 11.3) * 0.03, sin(t * 17.9) * 0.02, cos(t * 9.7) * 0.03)


func _soft_texture() -> GradientTexture2D:
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 1.0])
	grad.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	tex.width = 64
	tex.height = 64
	return tex


func _ramp(colors: Array, offsets: Array) -> GradientTexture1D:
	var grad := Gradient.new()
	var off := PackedFloat32Array()
	for o in offsets:
		off.append(float(o))
	var cols := PackedColorArray()
	for c: Variant in colors:
		cols.append(Color(c))
	grad.offsets = off
	grad.colors = cols
	var tex := GradientTexture1D.new()
	tex.gradient = grad
	return tex


func _particle_material(blend_add: bool, tex: Texture2D) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_texture = tex
	m.albedo_color = Color(1, 1, 1, 1)
	m.disable_fog = true
	if blend_add:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	return m


func _make_flames() -> GPUParticles3D:
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 18.0
	pm.gravity = Vector3(0, 0.4, 0)
	pm.initial_velocity_min = 0.75
	pm.initial_velocity_max = 1.35
	pm.linear_accel_min = 0.0
	pm.linear_accel_max = 0.3
	pm.damping_min = 0.2
	pm.damping_max = 0.5
	pm.scale_min = 0.18
	pm.scale_max = 0.38
	pm.color_ramp = _ramp(
		[Color("#FFF5C4"), Color("#FF9A2E"), Color("#B82808"), Color(0, 0, 0, 0)],
		[0.0, 0.35, 0.7, 1.0])
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.35
	pm.turbulence_noise_scale = 0.8
	pm.turbulence_noise_speed = Vector3(0.0, 1.2, 0.0)
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(0.45, 0.08, 0.25)
	var quad := QuadMesh.new()
	quad.size = Vector2(1, 1)
	quad.material = _particle_material(true, _soft_texture())
	var p := GPUParticles3D.new()
	p.amount = 46
	p.lifetime = 0.62
	p.randomness = 0.35
	p.process_material = pm
	p.draw_pass_1 = quad
	p.visibility_aabb = AABB(Vector3(-3, -1, -3), Vector3(6, 4, 6))
	return p


func _make_embers() -> GPUParticles3D:
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 25.0
	pm.gravity = Vector3(0, 0.15, 0)
	pm.initial_velocity_min = 0.3
	pm.initial_velocity_max = 0.6
	pm.scale_min = 0.015
	pm.scale_max = 0.03
	pm.color_ramp = _ramp(
		[Color("#FFD27A"), Color("#FF8A2A"), Color(0, 0, 0, 0)],
		[0.0, 0.5, 1.0])
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.5
	pm.turbulence_noise_scale = 1.2
	pm.turbulence_noise_speed = Vector3(0.0, 1.5, 0.0)
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(0.4, 0.05, 0.2)
	var quad := QuadMesh.new()
	quad.size = Vector2(1, 1)
	quad.material = _particle_material(true, _soft_texture())
	var p := GPUParticles3D.new()
	p.amount = 20
	p.lifetime = 2.0
	p.randomness = 0.5
	p.process_material = pm
	p.draw_pass_1 = quad
	p.visibility_aabb = AABB(Vector3(-3, -1, -3), Vector3(6, 5, 6))
	return p


func _make_smoke() -> GPUParticles3D:
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 12.0
	pm.gravity = Vector3(0, 0.2, 0)
	pm.initial_velocity_min = 0.5
	pm.initial_velocity_max = 0.8
	pm.scale_min = 0.5
	pm.scale_max = 0.9
	pm.color_ramp = _ramp(
		[Color(0.25, 0.24, 0.23, 0.0), Color(0.25, 0.24, 0.23, 0.14), Color(0.2, 0.19, 0.18, 0.0)],
		[0.0, 0.4, 1.0])
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(0.3, 0.1, 0.18)
	var quad := QuadMesh.new()
	quad.size = Vector2(1, 1)
	quad.material = _particle_material(false, _soft_texture())
	var p := GPUParticles3D.new()
	p.amount = 14
	p.lifetime = 2.0
	p.randomness = 0.4
	p.process_material = pm
	p.draw_pass_1 = quad
	p.visibility_aabb = AABB(Vector3(-3, -1, -3), Vector3(6, 6, 6))
	return p


func _make_light() -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = Color("#FF852B")
	l.light_energy = _base_energy
	l.omni_range = 10.5
	l.omni_attenuation = 1.8
	l.shadow_enabled = true
	l.position = Vector3(0, 0.55, 0.1)
	return l
