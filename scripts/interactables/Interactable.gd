extends Area3D
class_name Interactable
## Interactable
##
## Ortak etkilesim sinifi. Layer 2 (Etkilesim). RayCast3D yalniz Layer 1+2
## tarar; duvar arkasindan tiklama olmaz. trigger() -> GameManager yonlendirir.

signal triggered(interactable: Interactable)

@export var anchor_id: String = ""
@export var label: String = ""
@export var interact_type: String = "loci"


func _ready() -> void:
	add_to_group("interactable")
	collision_layer = 2
	if interact_type == "door":
		# Kapi: oyuncu (Layer 3) vucudunu algilar, yuruyerek gecis tetikler.
		collision_mask = 4
		monitoring = true
		body_entered.connect(_on_body_entered)
	else:
		collision_mask = 0
		monitoring = false
	monitorable = true


func _on_body_entered(body: Node3D) -> void:
	if body != null and body.is_in_group("player"):
		trigger()


func trigger() -> void:
	triggered.emit(self)
	GameManager.on_interact(self)


func get_prompt() -> String:
	if label.strip_edges() != "":
		return "[E] " + label
	return "[E] Etkileşim"
