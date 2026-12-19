extends Node3D
## StudyRoomSetup (GrandStudyRoom kok)
##
## Mimari/Isik/carpisma .tscn icindedir (kalici). Bu script yalnizca
## kullanici .glb modellerini slotlara yerlestirir; model yoksa kaide +
## "Model Bekleniyor" etiketi gorunur kalir (Roblox obje YOK).

@onready var slots_root: Node3D = $FurnitureSlots


func _ready() -> void:
	for marker in slots_root.get_children():
		if marker is Marker3D:
			_populate(marker as Marker3D)


func _populate(marker: Marker3D) -> void:
	if not marker.has_meta("slot"):
		return
	var slot := String(marker.get_meta("slot"))
	var target_size := Vector3.ZERO
	if marker.has_meta("target_size"):
		var target_size_value: Variant = marker.get_meta("target_size")
		if target_size_value is Vector3:
			target_size = Vector3(target_size_value)
	var target_height := 0.0
	if marker.has_meta("target_height"):
		target_height = float(marker.get_meta("target_height"))
	var path := AssetCatalog.find_model(slot)
	if path == "":
		return
	var yaw := AssetCatalog.get_front_yaw(slot)
	var model := ModelLoader.load_model(path, target_size, target_height, yaw, slot)
	if model == null:
		return
	marker.add_child(model)
	var pedestal := marker.get_node_or_null("Pedestal")
	if pedestal != null:
		(pedestal as Node3D).visible = false
	var label := marker.get_node_or_null("PendingLabel")
	if label != null:
		(label as Node3D).visible = false
