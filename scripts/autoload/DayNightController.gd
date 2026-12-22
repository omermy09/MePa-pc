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

## Gemini tur 4 (madde 10): her Environment'in kendi dolgu tabani (sahneye
## ozgu; kordor odadan daha uzun ve daha karanlik bir gecit) burada
## saklanir. Presetler mutlak enerji atamak yerine bu tabani carpar, boylece
## kordorun nispi dolgusu korunur. Taban, Environment'in kendi meta'sinda
## tutulur (scene degisince kendisiyle birlikte serbest kalir).
const PRESET_BASE_ENERGY := 0.40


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
	# Gece müzesi: serin ay gorulusu dolu bir dolgu, sicak uygulamali isiklar
	# onun ustunde kalir. Ambient cok dusuk kalirsa oda okunmuyor (kabul testi).
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	match preset:
		"evening":
			# Gemini tur 2 (madde 2): mavi-gri dolgu koridor duvarlarini
			# yikamisti; enerji dusurulur, renk notrlestirilir, exposure ile
			# okunabilirlik geri alinir.
			# Gemini tur 3 (madde 4): dolgu sicak-notr (0.38/0.34/0.31 @ 0.45),
			# exposure 1.35 - serin yikama tamamen kesilir.
			# Gemini tur 4 (madde 10): VARSAYILAN PRESET bu oldugu icin bu
			# degerler BuildScenes._environment() degerlerini EZIYOR (eski
			# turlerdeki environment ayarlari bu yuzden ekrana hic
			# yansimamisti). Aksam paleti spec degerlerine cekildi:
			# (0.36,0.31,0.28), dolgu 0.40 tabani, exposure 1.24.
			env.ambient_light_color = Color(0.36, 0.31, 0.28)
			_ambient_with_base(env, 0.40)
			env.background_color = Color("#1A1A24")
			env.tonemap_exposure = 1.24
		"night":
			env.ambient_light_color = Color("#2E3852")
			_ambient_with_base(env, 0.42)
			env.background_color = Color("#080D18")
			env.tonemap_exposure = 1.28
		"morning":
			env.ambient_light_color = Color("#6A7288")
			_ambient_with_base(env, 1.05)
			env.background_color = Color("#243450")
			env.tonemap_exposure = 1.15
		"day":
			env.ambient_light_color = Color("#8892A6")
			_ambient_with_base(env, 1.60)
			env.background_color = Color("#4A5A76")
			env.tonemap_exposure = 1.05
	# Tum presetlerde ortak son dokus: filmic beyaz noktasi dusuk, glow yavas,
	# ayar katmani kizil/sari doygunlugunu kirpar (Gemini tur 1, madde 2).
	# Gemini tur 4 (madde 10): glow esigi 2.2 -> 1.6, siddet 0.16 -> 0.18.
	# NOT: Bu satirlar BuildScenes._environment() degerlerini EZER; eski
	# turlarda environment'ta yapilan glow/exposure ayarlarinin ekrana
	# yansimamasinin kok nedeni buydu. Iki taraf artik ayni degerlerde.
	env.tonemap_white = 1.85
	env.glow_enabled = true
	env.glow_intensity = 0.18
	env.glow_bloom = 0.02
	env.glow_hdr_threshold = 1.6
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.03
	env.adjustment_saturation = 0.90
	env.adjustment_brightness = 1.0


## Sahneye ozgu dolgu seviyesini koru: environment'in ilk goruldugundeki
## ambiyans enerjisi "taban" olarak saklanir, preset yalniz carpan olarak
## uygulanir. Boylece kordor (taban 0.44) oda ile ayni preseti alirken de
## kendine payini korur; presetler arasinda gidip gelme birikme yapmaz.
func _ambient_with_base(env: Environment, preset: float) -> void:
	const KEY := &"mepa_ambient_base"
	if not env.has_meta(KEY):
		env.set_meta(KEY, env.ambient_light_energy)
	var base_e: float = float(env.get_meta(KEY))
	env.ambient_light_energy = clampf(base_e * (preset / PRESET_BASE_ENERGY), 0.02, 3.0)


func _apply_to_lights(preset: String) -> void:
	for n in get_tree().get_nodes_in_group("daynight_window"):
		if n is SpotLight3D:
			var s := n as SpotLight3D
			match preset:
				"evening":
					s.light_color = Color("#6E96D8")
					s.light_energy = 0.75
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
