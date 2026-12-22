extends Node3D
## Main (kok sahne)
##
## Aktif sahne konteyneri + FadeLayer + Vignette + UI + Player.
## Ilk sahneyi (GrandStudyRoom) GameManager uzerinden guvenli yukler.
##
## MEPA_CAPTURE ortam degiskeni doluysa kabul rigini (dogrulama + ekran
## goruntusu) ekler; degisken bosken oyun normal davranir.

func _ready() -> void:
	call_deferred("_load_first_scene")
	var cap: String = OS.get_environment("MEPA_CAPTURE")
	print("[Main] MEPA_CAPTURE='%s'" % cap)
	if cap == "":
		return
	call_deferred("_add_rig")


func _add_rig() -> void:
	var scr: Variant = load("res://scripts/tools/ValidateAndCapture.gd")
	print("[Main] rig script -> ", scr)
	if scr == null:
		return
	var rig := Node.new()
	rig.name = "ValidateAndCapture"
	rig.set_script(scr)
	add_child(rig)
	print("[Main] rig eklendi, node_ready=%s" % str(rig.is_node_ready()))


func _load_first_scene() -> void:
	GameManager.load_initial_scene()
