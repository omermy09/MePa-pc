extends Node
## DayNightController (Autoload)
##
## Varsayilan Aksam/Somine -> Gece -> Sabah -> Gunduz dongusu (T tusu).
## WorldEnvironment + grup isiklarini (daynight_window, daynight_sun) ayarlar.
## Node yoksa sessizce atlar.

const PRESETS: Array[String] = ["evening", "night", "morning", "day"]
const PRESET_NAMES: Dictionary = {
	"evening": "Akşam/Şömine",
	"night": "Gece",
	"morning": "Sabah",
	"day": "Gündüz",
}

var current_preset: String = "evening"


func cycle_time() -> void:
	var idx := PRESETS.find(current_preset)
	idx = (idx + 1) % PRESETS.size()
	apply_preset(PRESETS[idx])


func apply_preset(preset: String) -> void:
	if not PRESETS.has(preset):
		preset = "evening"
	current_preset = preset
	var env := _find_environment()
	if env != null:
		_apply_to_environment(env, preset)
	_apply_to_lights(preset)


func _find_environment() -> Environment:
	var scene := get_tree().current_scene
	if scene == null:
		return null
	var stack: Array = [scene]
	while not stack.is_empty():
		var n: Node = stack.pop_back() as Node
		if n is WorldEnvironment:
			return (n as WorldEnvironment).environment
		for c in n.get_children():
			stack.append(c)
	return null


func _apply_to_environment(env: Environment, preset: String) -> void:
	match preset:
		"evening":
			env.ambient_light_color = Color("#181C28")
			env.ambient_light_energy = 0.30
			env.background_color = Color("#0A0E18")
			env.tonemap_exposure = 1.12
		"night":
			env.ambient_light_color = Color("#0C1220")
			env.ambient_light_energy = 0.22
			env.background_color = Color("#05070D")
			env.tonemap_exposure = 1.05
		"morning":
			env.ambient_light_color = Color("#2A3040")
			env.ambient_light_energy = 0.32
			env.background_color = Color("#1A2438")
			env.tonemap_exposure = 1.05
		"day":
			env.ambient_light_color = Color("#4A5468")
			env.ambient_light_energy = 0.45
			env.background_color = Color("#3A4A66")
			env.tonemap_exposure = 1.10


func _apply_to_lights(preset: String) -> void:
	for n in get_tree().get_nodes_in_group("daynight_window"):
		if n is SpotLight3D:
			var s := n as SpotLight3D
			match preset:
				"evening":
					s.light_color = Color("#4B74B8")
					s.light_energy = 0.90
				"night":
					s.light_color = Color("#5B84C8")
					s.light_energy = 1.10
				"morning":
					s.light_color = Color("#8FA8D0")
					s.light_energy = 0.70
				"day":
					s.light_color = Color("#B8C8E0")
					s.light_energy = 0.55
	for n in get_tree().get_nodes_in_group("daynight_sun"):
		if n is DirectionalLight3D:
			var d := n as DirectionalLight3D
			match preset:
				"evening":
					d.light_energy = 0.0
				"night":
					d.light_energy = 0.0
				"morning":
					d.light_color = Color("#FFD9A8")
					d.light_energy = 0.35
				"day":
					d.light_color = Color("#FFF2DC")
					d.light_energy = 0.80
