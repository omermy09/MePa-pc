extends CharacterBody3D
## PlayerController
##
## WASD + Shift, fare bakis, E etkilesim (<=3.5m), Y<-2.0 acil kurtarma.
## Layer 3 (Oyuncu) -> yalniz Layer 1 ile carpisir.

const GRAVITY := 22.0
const WALK_SPEED := 3.2
const SPRINT_SPEED := 5.6
const INTERACT_RANGE := 3.5

var mouse_sensitivity: float = 0.0022
var _pitch: float = 0.0
var _controls_locked: bool = false

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D
@onready var ray: RayCast3D = $Head/Camera3D/RayCast3D


func _ready() -> void:
	add_to_group("player")
	apply_settings()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func apply_settings() -> void:
	mouse_sensitivity = float(GameManager.settings.get("mouse_sensitivity", 0.0022))
	if camera != null:
		camera.fov = float(GameManager.settings.get("fov", 60.0))


func reset_velocity() -> void:
	velocity = Vector3.ZERO


func set_controls_locked(value: bool) -> void:
	_controls_locked = value


func _unhandled_input(event: InputEvent) -> void:
	if _controls_locked:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var motion := event as InputEventMouseMotion
		rotate_y(-motion.relative.x * mouse_sensitivity)
		_pitch = clampf(_pitch - motion.relative.y * mouse_sensitivity, deg_to_rad(-85.0), deg_to_rad(85.0))
		if head != null:
			head.rotation.x = _pitch
	if event.is_action_pressed("interact"):
		try_interact()


func _physics_process(delta: float) -> void:
	# Acil bosluk koruma: Y < -2.0 -> SpawnPoint'e don.
	if global_position.y < -2.0:
		_rescue()
		return
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = -0.5
	var speed := SPRINT_SPEED if Input.is_action_pressed("sprint") else WALK_SPEED
	if _controls_locked:
		speed = 0.0
	var input_vec := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var wish := (transform.basis * Vector3(input_vec.x, 0, input_vec.y))
	wish.y = 0
	wish = wish.normalized() * speed
	velocity.x = wish.x
	velocity.z = wish.z
	move_and_slide()
	_update_prompt()


func _rescue() -> void:
	velocity = Vector3.ZERO
	var spawn := GameManager.current_spawn
	if spawn != null:
		global_position = spawn.global_position + Vector3(0, 0.1, 0)
		rotation = Vector3.ZERO
		_pitch = 0.0
		if head != null:
			head.rotation.x = 0.0
		print("[Player] Bosluk kurtarma: SpawnPoint'e donuldu.")
	else:
		global_position = Vector3(0, 0.1, 4.15)
		print("[Player] Bosluk kurtarma: yedek konum.")


func try_interact() -> void:
	if ray == null:
		return
	ray.force_raycast_update()
	if not ray.is_colliding():
		return
	var collider: Object = ray.get_collider()
	if collider is Interactable:
		var dist := global_position.distance_to((collider as Node3D).global_position)
		if dist <= INTERACT_RANGE + 1.5:
			(collider as Interactable).trigger()


func _update_prompt() -> void:
	var ui: Node = get_tree().get_first_node_in_group("ui")
	if ui == null or not ui.has_method("show_prompt"):
		return
	if ray != null and ray.is_colliding():
		var collider: Object = ray.get_collider()
		if collider is Interactable:
			ui.call("show_prompt", (collider as Interactable).get_prompt())
			return
	ui.call("hide_prompt")
