extends Node3D
## Main (kok sahne)
##
## Aktif sahne konteyneri + FadeLayer + Vignette + UI + Player.
## Ilk sahneyi (GrandStudyRoom) GameManager uzerinden guvenli yukler.

func _ready() -> void:
	call_deferred("_load_first_scene")


func _load_first_scene() -> void:
	GameManager.load_initial_scene()
