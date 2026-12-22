extends Area3D
class_name Interactable
## Interactable
##
## Ortak etkilesim sinifi. Layer 2 (Etkilesim). RayCast3D yalniz Layer 1+2
## tarar; duvar arkasindan tiklama olmaz. trigger() -> GameManager yonlendirir.
##
## KOK NEDEN NOTU (E etkilesimi hic calismiyordu): Bu script BuildScenes.gd
## tarafindan `godot --headless --script` ile, yani autoload'lar KAYITLI
## DEGILKEN yuklenip .tscn'e gomulur. Govdedeki dogrudan `GameManager.xxx`
## kullanimi o modda "Compile Error: Identifier not found: GameManager"
## uretiyordu. Derlenemeyen script yuzunden builder'daki
## `area.set("anchor_id"/"interact_type", ...)` cagrilari hicbir ise yaramamis,
## sahnede anchor_id bos / interact_type "loci" olarak yazilmisti. Sonuc: E
## her yerede bos bir loci paneli aciyor, kapi/somine/masa gecisleri hic
## tetiklenmiyordu. Bu yuzden GameManager artik DERLEME zamaninda degil
## CALISMA zamaninda root altindan bulunur.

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
	var gm: Node = _game_manager()
	if gm != null and gm.has_method("on_interact"):
		gm.call("on_interact", self)


## Autoload'u calisma zamaninda root altindan bulur. Derleme zamaninda
## `GameManager` kimligine bagimli degiliz; boylece builder `--script` modunda
## (autoload'lar kayitli degil) bu script sorunsuz derlenir ve anchor_id /
## interact_type .tscn'e gercek degerleriyle yazilir.
func _game_manager() -> Node:
	var loop := Engine.get_main_loop()
	if loop == null or not (loop is SceneTree):
		return null
	return (loop as SceneTree).root.get_node_or_null("GameManager")


func get_prompt() -> String:
	if label.strip_edges() != "":
		return "[E] " + label
	return "[E] Etkileşim"
