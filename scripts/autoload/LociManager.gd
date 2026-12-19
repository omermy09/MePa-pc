extends Node
## LociManager (Autoload)
##
## 109 Loci noktasi: study_niche_L2 + 36 padişah x 3 (portre, sol, sag).
## Leitner aralıklı tekrar: Tekrar=1g, Zor=x1.3, Biliyorum=1->3->7->14->30g.
## Kayit: user://loci_save.json (yoksa/bozuksa sessizce yeni baslat).

signal loci_changed(point_id: String)

const SAVE_PATH := "user://loci_save.json"
const LEITNER_STEPS: Array = [1, 3, 7, 14, 30]

# status: 0 Bos | 1 Atandi | 2 Ogrenildi
var points: Dictionary = {}


func _ready() -> void:
	_build_points()
	load_save()


func _build_points() -> void:
	points.clear()
	points["study_niche_L2"] = _new_point("study_niche_L2", "Calisma Odasi - Sergi Nisi", "", 0)
	for i in range(1, 37):
		var code := "%02d" % i
		points[code + "_portrait"] = _new_point(code + "_portrait", "Portre " + code, "", 0)
		points[code + "_left"] = _new_point(code + "_left", "Sol Eser " + code, "", 0)
		points[code + "_right"] = _new_point(code + "_right", "Sag Eser " + code, "", 0)


func _new_point(id: String, title: String, keyword: String, status: int) -> Dictionary:
	return {
		"id": id,
		"title": title,
		"keyword": keyword,
		"note": "",
		"status": status,
		"step": 0,
		"due": "",
		"reps": 0,
	}


func load_save() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if parsed is Dictionary:
		var saved: Dictionary = parsed as Dictionary
		for id in saved.keys():
			if points.has(id):
				var sp: Dictionary = saved[id] as Dictionary
				var p: Dictionary = points[id] as Dictionary
				p["keyword"] = String(sp.get("keyword", p["keyword"]))
				p["note"] = String(sp.get("note", ""))
				p["status"] = int(sp.get("status", 0))
				p["step"] = int(sp.get("step", 0))
				p["due"] = String(sp.get("due", ""))
				p["reps"] = int(sp.get("reps", 0))


func save() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(points, "\t"))
	f.close()


func reset_all() -> void:
	_build_points()
	save()
	for id in points.keys():
		loci_changed.emit(String(id))


func get_point(id: String) -> Dictionary:
	if points.has(id):
		return points[id] as Dictionary
	return {}


func all_points() -> Array:
	return points.values()


func set_note(id: String, keyword: String, note: String) -> void:
	if not points.has(id):
		return
	var p: Dictionary = points[id] as Dictionary
	p["keyword"] = keyword
	p["note"] = note
	if keyword.strip_edges() != "" or note.strip_edges() != "":
		if int(p["status"]) == 0:
			p["status"] = 1
	save()
	loci_changed.emit(id)


func set_status(id: String, status: int) -> void:
	if not points.has(id):
		return
	(points[id] as Dictionary)["status"] = status
	save()
	loci_changed.emit(id)


## grade: 0 Tekrar, 1 Zor, 2 Biliyorum
func record_review(id: String, grade: int) -> void:
	if not points.has(id):
		return
	var p: Dictionary = points[id] as Dictionary
	var step: int = int(p["step"])
	var days := 1
	match grade:
		0:
			step = 0
			days = 1
		1:
			days = int(round(float(LEITNER_STEPS[mini(step, LEITNER_STEPS.size() - 1)]) * 1.3))
		2:
			step = mini(step + 1, LEITNER_STEPS.size() - 1)
			days = int(LEITNER_STEPS[step])
			if int(p["status"]) < 2:
				p["status"] = 2
	p["step"] = step
	p["reps"] = int(p["reps"]) + 1
	p["due"] = _date_plus_days(days)
	save()
	loci_changed.emit(id)


func _date_plus_days(days: int) -> String:
	var now := Time.get_datetime_dict_from_system()
	var unix := Time.get_unix_time_from_datetime_dict(now)
	return Time.get_date_string_from_unix_time(int(unix) + days * 86400)


func _today() -> String:
	return Time.get_date_string_from_system()


func is_due(id: String) -> bool:
	if not points.has(id):
		return false
	var p: Dictionary = points[id] as Dictionary
	var due: String = String(p["due"])
	if due == "":
		return int(p["status"]) != 0
	return due <= _today()


func get_due_points() -> Array:
	var out: Array = []
	for id in points.keys():
		if is_due(String(id)):
			out.append(points[id])
	return out


func get_with_notes() -> Array:
	var out: Array = []
	for p in points.values():
		var d: Dictionary = p as Dictionary
		if String(d["note"]).strip_edges() != "":
			out.append(d)
	return out


func get_by_period(period: String) -> Array:
	var out: Array = []
	for p in points.values():
		var d: Dictionary = p as Dictionary
		var id: String = String(d["id"])
		if id.length() >= 2:
			var code := id.substr(0, 2)
			var sultan := AssetCatalog.get_sultan_by_code(code)
			if String(sultan.get("period", "")) == period:
				out.append(d)
	return out


func progress() -> Dictionary:
	var total := points.size()
	var learned := 0
	var assigned := 0
	for p in points.values():
		var st: int = int((p as Dictionary)["status"])
		if st == 2:
			learned += 1
		elif st == 1:
			assigned += 1
	var pct := 0.0
	if total > 0:
		pct = 100.0 * float(learned) / float(total)
	return {"total": total, "learned": learned, "assigned": assigned, "percent": pct}
