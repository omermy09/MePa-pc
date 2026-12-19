extends Node
## GameManager (Autoload)
##
## Dogrulamali sahne gecisi (Layer 1 zemin kontrolu), fade, ayar kaydi,
## spawn guvenligi, kapi cooldown ve InputMap garantisi.
## Hedef sahne bozuksa gecisi iptal eder, oyuncu yerinde kalir, Turkce uyarir.

signal scene_changed(scene_name: String)
signal toast_requested(message: String)

const STUDY_SCENE := "res://scenes/GrandStudyRoom.tscn"
const CORRIDOR_SCENE := "res://scenes/SultanCorridor.tscn"
const SETTINGS_PATH := "user://settings.json"
const DOOR_COOLDOWN := 1.5

var current_scene_name: String = ""
var current_spawn: Node3D = null
var settings: Dictionary = {
	"mouse_sensitivity": 0.0022,
	"fov": 60.0,
	"master_volume_db": 0.0,
	"music_volume_db": 0.0,
	"quality": "high",
	"time_preset": "evening",
	"invert_normal_y": false,
}

var _door_timer: float = 0.0
var _changing: bool = false


func _ready() -> void:
	_ensure_input_actions()
	load_settings()
	apply_settings()


func _process(delta: float) -> void:
	if _door_timer > 0.0:
		_door_timer -= delta


# ---------------------------------------------------------------------------
# InputMap garantisi (project.godot disinda da calisir)
# ---------------------------------------------------------------------------

func _ensure_input_actions() -> void:
	_add_key_action("move_forward", KEY_W)
	_add_key_action("move_back", KEY_S)
	_add_key_action("move_left", KEY_A)
	_add_key_action("move_right", KEY_D)
	_add_key_action("sprint", KEY_SHIFT)
	_add_key_action("interact", KEY_E)
	_add_key_action("toggle_index", KEY_TAB)
	_add_key_action("open_quiz", KEY_Q)
	_add_key_action("cycle_time", KEY_T)
	_add_key_action("toggle_mute", KEY_M)
	_add_key_action("pause", KEY_ESCAPE)


func _add_key_action(action: String, keycode: Key) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
		var ev := InputEventKey.new()
		ev.physical_keycode = keycode
		InputMap.action_add_event(action, ev)


# ---------------------------------------------------------------------------
# Ayarlar
# ---------------------------------------------------------------------------

func load_settings() -> void:
	if not FileAccess.file_exists(SETTINGS_PATH):
		return
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if parsed is Dictionary:
		for k in (parsed as Dictionary).keys():
			settings[k] = (parsed as Dictionary)[k]


func save_settings() -> void:
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(settings, "\t"))
	f.close()


func apply_settings() -> void:
	MaterialLibrary.set_invert_normal_y(bool(settings.get("invert_normal_y", false)))
	AudioManager.set_master_volume(float(settings.get("master_volume_db", 0.0)))
	AudioManager.set_music_volume(float(settings.get("music_volume_db", 0.0)))
	DayNightController.apply_preset(String(settings.get("time_preset", "evening")))
	_apply_quality(String(settings.get("quality", "high")))
	var player: Node = get_tree().get_first_node_in_group("player")
	if player != null and player.has_method("apply_settings"):
		player.call("apply_settings")


func _apply_quality(quality: String) -> void:
	var env := _find_environment()
	if env == null:
		return
	if quality == "high":
		env.sdfgi_enabled = true
		env.ssil_enabled = true
		env.ssao_enabled = true
	else:
		env.sdfgi_enabled = false
		env.ssil_enabled = false
		env.ssao_enabled = true
		print("[GameManager] Orta kalite: SDFGI/SSIL kapali, SSAO+ReflectionProbe acik.")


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


# ---------------------------------------------------------------------------
# Sahne gecisi (dogrulamali)
# ---------------------------------------------------------------------------

func load_initial_scene() -> void:
	change_scene(STUDY_SCENE, "SpawnPoint")


func change_scene(path: String, spawn_id: String) -> bool:
	if _changing:
		return false
	if not _validate_scene(path):
		toast_requested.emit("Hedef sahne yüklenemedi, geçiş iptal edildi.")
		print("[GameManager] Gecis iptal: ", path)
		return false
	_changing = true
	_door_timer = DOOR_COOLDOWN
	var fade := _get_fade_rect()
	if fade != null:
		var tw := create_tween()
		tw.tween_property(fade, "modulate:a", 1.0, 0.35)
		await tw.finished
	_do_change_scene(path, spawn_id)
	if fade != null:
		var tw2 := create_tween()
		tw2.tween_property(fade, "modulate:a", 0.0, 0.35)
		await tw2.finished
	_changing = false
	return true


func _do_change_scene(path: String, spawn_id: String) -> void:
	var container := _get_scene_container()
	if container == null:
		return
	for c in container.get_children():
		c.queue_free()
	var packed: PackedScene = ResourceLoader.load(path) as PackedScene
	if packed == null:
		return
	var inst: Node = packed.instantiate()
	container.add_child(inst)
	current_scene_name = path.get_file().get_basename()
	current_spawn = _find_spawn(inst, spawn_id)
	MaterialLibrary.refresh_current_scene()
	DayNightController.apply_preset(String(settings.get("time_preset", "evening")))
	AudioManager.refresh()
	scene_changed.emit(current_scene_name)
	_teleport_player_to_spawn()


func _validate_scene(path: String) -> bool:
	if not ResourceLoader.exists(path):
		return false
	var packed: PackedScene = ResourceLoader.load(path) as PackedScene
	if packed == null:
		return false
	var inst: Node = packed.instantiate()
	var ok := _has_layer1_body(inst)
	inst.free()
	return ok


func _has_layer1_body(node: Node) -> bool:
	if node is StaticBody3D:
		var body: StaticBody3D = node as StaticBody3D
		if (body.collision_layer & 1) != 0:
			for child: Node in body.get_children():
				if child is CollisionShape3D and (child as CollisionShape3D).shape != null:
					return true
	for c in node.get_children():
		if _has_layer1_body(c):
			return true
	return false


func _find_spawn(root: Node, spawn_id: String) -> Node3D:
	var found: Node3D = null
	var stack: Array = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back() as Node
		if n is Marker3D and (n.name == spawn_id or n.name == "SpawnPoint"):
			found = n as Node3D
			break
		for c in n.get_children():
			stack.append(c)
	if found == null:
		# Yedek: ilk Marker3D.
		stack = [root]
		while not stack.is_empty():
			var n: Node = stack.pop_back() as Node
			if n is Marker3D:
				found = n as Node3D
				break
			for c in n.get_children():
				stack.append(c)
	return found


func _get_scene_container() -> Node:
	var main := get_tree().current_scene
	if main == null:
		return null
	var c := main.get_node_or_null("CurrentScene")
	return c


func _get_fade_rect() -> ColorRect:
	var main := get_tree().current_scene
	if main == null:
		return null
	var n := main.get_node_or_null("FadeLayer/FadeRect")
	if n is ColorRect:
		return n as ColorRect
	return null


func _teleport_player_to_spawn() -> void:
	var player: Node = get_tree().get_first_node_in_group("player")
	if player == null or current_spawn == null:
		return
	var pos: Vector3 = current_spawn.global_position
	var safe: Dictionary = _find_safe_ground(pos)
	if safe.has("position"):
		var safe_position: Variant = safe.get("position")
		if safe_position is Vector3:
			pos = Vector3(safe_position)
	if player is Node3D:
		var player_3d: Node3D = player as Node3D
		player_3d.global_position = pos + Vector3(0, 0.1, 0)
		player_3d.rotation = Vector3.ZERO
	if player.has_method("reset_velocity"):
		player.call("reset_velocity")


## Y+1.5'ten -4.0'a Layer 1 raycast; zemin yoksa boş Dictionary.
func _find_safe_ground(from_pos: Vector3) -> Dictionary:
	var world: World3D = get_tree().root.get_world_3d()
	if world == null:
		return {}
	var space: PhysicsDirectSpaceState3D = world.direct_space_state
	var params: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		from_pos + Vector3(0, 1.5, 0), from_pos + Vector3(0, -4.0, 0), 1)
	var hit: Dictionary = space.intersect_ray(params)
	if hit.is_empty():
		print("[GameManager] Spawn altinda zemin yok, yedek SpawnPoint kullaniliyor.")
		return {}
	var hit_position: Vector3 = from_pos
	var position_value: Variant = hit.get("position", from_pos)
	if position_value is Vector3:
		hit_position = Vector3(position_value)
	return {"position": hit_position + Vector3(0, 0.05, 0)}


func teleport_to_sultan(id: int) -> void:
	var sultan := AssetCatalog.get_sultan(id)
	if sultan.is_empty():
		return
	if current_scene_name != "SultanCorridor":
		change_scene(CORRIDOR_SCENE, "SpawnPoint")
		# Sahne gecisi async; kisa bekleme sonrasi isinlanir.
		await get_tree().create_timer(0.8).timeout
	var side: String = String(sultan.get("corridor_side", "left"))
	var x := -1.2 if side == "left" else 1.2
	var z := -float(id - 1) * 6.8 - 3.4
	var player: Node = get_tree().get_first_node_in_group("player")
	if player == null:
		return
	var target := Vector3(x, 0.1, z)
	var safe: Dictionary = _find_safe_ground(target)
	if safe.has("position"):
		var safe_position: Variant = safe.get("position")
		if safe_position is Vector3:
			target = Vector3(safe_position)
	if player is Node3D:
		var player_3d: Node3D = player as Node3D
		player_3d.global_position = target
		# Odaciga donuk bakis: sol odacik +X, sag odacik -X.
		var yaw: float = -PI / 2.0 if side == "left" else PI / 2.0
		player_3d.rotation = Vector3(0, yaw, 0)
	if player.has_method("reset_velocity"):
		player.call("reset_velocity")


func door_cooldown_active() -> bool:
	return _door_timer > 0.0


# ---------------------------------------------------------------------------
# Etkilesim yonlendirme
# ---------------------------------------------------------------------------

func on_interact(interactable: Node) -> void:
	if interactable == null:
		return
	var anchor: String = String(interactable.get("anchor_id")) if interactable.get("anchor_id") != null else ""
	var itype: String = String(interactable.get("interact_type")) if interactable.get("interact_type") != null else ""
	var ui: Node = get_tree().get_first_node_in_group("ui")
	match itype:
		"fireplace":
			var fire: Node = get_tree().get_first_node_in_group("fireplace_fire")
			if fire != null and fire.has_method("toggle"):
				fire.call("toggle")
		"desk":
			if ui != null and ui.has_method("open_desk"):
				ui.call("open_desk")
		"globe":
			if ui != null and ui.has_method("open_index"):
				ui.call("open_index")
		"loci":
			if ui != null and ui.has_method("open_loci"):
				ui.call("open_loci", anchor)
		"door":
			_go_through_door(anchor)
		_:
			if ui != null and ui.has_method("open_loci"):
				ui.call("open_loci", anchor)


func _go_through_door(anchor: String) -> void:
	if door_cooldown_active():
		return
	if anchor == "south_door":
		change_scene(CORRIDOR_SCENE, "SpawnPoint")
	elif anchor == "north_door":
		change_scene(STUDY_SCENE, "SpawnPoint")
