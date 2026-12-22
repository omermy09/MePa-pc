extends CanvasLayer
## UIController
##
## Turkce muze arayuzu: HUD, Sultan Indeksi (Tab), Quiz (Q), Calisma Merkezi
## (masa), Loci notu, Pomodoro, Duraklatma/Ayarlar (Esc).
## Panel acilinca MOUSE_MODE_VISIBLE + oyuncu kilidi; kapaninca CAPTURED.

const PANEL_BG := Color("#241A12")
const PANEL_BORDER := Color("#B8963E")
const CREAM := Color("#E8DCC8")
const BRONZE := Color("#B8963E")

var _open_panel: Control = null
var _current_loci_id: String = ""
var _quiz_point: Dictionary = {}
var _quiz_mode: int = 0  # 0 Mekan->Bilgi, 1 Bilgi->Mekan
var _toast_timer: float = 0.0
var _pomo_running: bool = false
var _pomo_break: bool = false
var _pomo_seconds: float = 25.0 * 60.0

@onready var hud: Control = $HUD
@onready var prompt_label: Label = $HUD/PromptLabel
@onready var toast_label: Label = $HUD/ToastLabel
@onready var index_panel: PanelContainer = $IndexPanel
@onready var sultan_list: ItemList = $IndexPanel/VBox/SultanList
@onready var quiz_panel: PanelContainer = $QuizPanel
@onready var filter_option: OptionButton = $QuizPanel/VBox/FilterOption
@onready var question_label: Label = $QuizPanel/VBox/QuestionLabel
@onready var answer_label: Label = $QuizPanel/VBox/AnswerLabel
@onready var desk_panel: PanelContainer = $DeskPanel
@onready var summary_label: Label = $DeskPanel/VBox/SummaryLabel
@onready var pomodoro_label: Label = $DeskPanel/VBox/PomodoroLabel
@onready var light_button: Button = $DeskPanel/VBox/LightButton
@onready var loci_panel: PanelContainer = $LociPanel
@onready var loci_title: Label = $LociPanel/VBox/LociTitle
@onready var keyword_edit: LineEdit = $LociPanel/VBox/KeywordEdit
@onready var note_edit: TextEdit = $LociPanel/VBox/NoteEdit
@onready var status_label: Label = $LociPanel/VBox/StatusLabel
@onready var pause_panel: PanelContainer = $PausePanel
@onready var settings_panel: PanelContainer = $SettingsPanel
@onready var sens_slider: HSlider = $SettingsPanel/VBox/SensSlider
@onready var fov_slider: HSlider = $SettingsPanel/VBox/FovSlider
@onready var master_slider: HSlider = $SettingsPanel/VBox/MasterSlider
@onready var music_slider: HSlider = $SettingsPanel/VBox/MusicSlider
@onready var quality_option: OptionButton = $SettingsPanel/VBox/QualityOption
@onready var time_option: OptionButton = $SettingsPanel/VBox/TimeOption
@onready var invert_check: CheckBox = $SettingsPanel/VBox/InvertCheck


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("ui")
	_style_all()
	_wire_buttons()
	GameManager.toast_requested.connect(show_toast)
	AudioManager.pomodoro_visual_needed.connect(_on_pomodoro_visual)
	hide_prompt()
	toast_label.modulate.a = 0.0
	_close_all_panels()


func _style_all() -> void:
	var panels: Array = [index_panel, quiz_panel, desk_panel, loci_panel, pause_panel, settings_panel]
	for p in panels:
		var sb := StyleBoxFlat.new()
		sb.bg_color = PANEL_BG
		sb.border_color = PANEL_BORDER
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(8)
		sb.content_margin_left = 18.0
		sb.content_margin_right = 18.0
		sb.content_margin_top = 14.0
		sb.content_margin_bottom = 14.0
		(p as PanelContainer).add_theme_stylebox_override("panel", sb)
		_style_labels(p as Control)
		_style_buttons(p as Control)
	for lbl in [prompt_label, toast_label]:
		lbl.add_theme_color_override("font_color", CREAM)
		lbl.add_theme_font_size_override("font_size", 20)


func _style_labels(node: Node) -> void:
	if node is Label:
		(node as Label).add_theme_color_override("font_color", CREAM)
		(node as Label).add_theme_font_size_override("font_size", 18)
	for c in node.get_children():
		_style_labels(c)


func _style_buttons(node: Node) -> void:
	if node is Button:
		var b := node as Button
		b.add_theme_color_override("font_color", CREAM)
		var normal := StyleBoxFlat.new()
		normal.bg_color = Color("#3A2C1C")
		normal.border_color = BRONZE
		normal.set_border_width_all(1)
		normal.set_corner_radius_all(6)
		normal.content_margin_left = 12.0
		normal.content_margin_right = 12.0
		normal.content_margin_top = 8.0
		normal.content_margin_bottom = 8.0
		var hover: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
		hover.bg_color = Color("#4A3824")
		b.add_theme_stylebox_override("normal", normal)
		b.add_theme_stylebox_override("hover", hover)
		b.add_theme_stylebox_override("pressed", hover)
	for c in node.get_children():
		_style_buttons(c)


func _wire_buttons() -> void:
	($IndexPanel/VBox/CloseIndexButton as Button).pressed.connect(close_all_panels)
	sultan_list.item_selected.connect(_on_sultan_selected)
	($QuizPanel/VBox/CloseQuizButton as Button).pressed.connect(close_all_panels)
	($QuizPanel/VBox/GradeRow/GradeAgainButton as Button).pressed.connect(func() -> void: _grade_quiz(0))
	($QuizPanel/VBox/GradeRow/GradeHardButton as Button).pressed.connect(func() -> void: _grade_quiz(1))
	($QuizPanel/VBox/GradeRow/GradeKnowButton as Button).pressed.connect(func() -> void: _grade_quiz(2))
	filter_option.item_selected.connect(func(_i: int) -> void: _next_quiz_question())
	($DeskPanel/VBox/StartQuizButton as Button).pressed.connect(open_quiz)
	($DeskPanel/VBox/PomodoroRow/PomoStartButton as Button).pressed.connect(_pomo_start)
	($DeskPanel/VBox/PomodoroRow/PomoPauseButton as Button).pressed.connect(func() -> void: _pomo_running = false)
	($DeskPanel/VBox/PomodoroRow/PomoResetButton as Button).pressed.connect(_pomo_reset)
	light_button.pressed.connect(_cycle_light)
	($DeskPanel/VBox/CloseDeskButton as Button).pressed.connect(close_all_panels)
	($LociPanel/VBox/SaveLociButton as Button).pressed.connect(_save_loci)
	($LociPanel/VBox/CloseLociButton as Button).pressed.connect(close_all_panels)
	($PausePanel/VBox/ResumeButton as Button).pressed.connect(close_all_panels)
	($PausePanel/VBox/SettingsButton as Button).pressed.connect(open_settings)
	($PausePanel/VBox/QuitButton as Button).pressed.connect(_quit_to_study)
	($PausePanel/VBox/ExitGameButton as Button).pressed.connect(_exit_game)
	sens_slider.value_changed.connect(_on_sens_changed)
	fov_slider.value_changed.connect(_on_fov_changed)
	master_slider.value_changed.connect(_on_master_changed)
	music_slider.value_changed.connect(_on_music_changed)
	quality_option.item_selected.connect(_on_quality_changed)
	time_option.item_selected.connect(_on_time_changed)
	invert_check.toggled.connect(_on_invert_toggled)
	($SettingsPanel/VBox/ResetButton as Button).pressed.connect(_reset_saves)
	($SettingsPanel/VBox/ExportButton as Button).pressed.connect(_export_save)
	($SettingsPanel/VBox/CloseSettingsButton as Button).pressed.connect(close_all_panels)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_index"):
		if _open_panel == index_panel:
			close_all_panels()
		else:
			open_index()
	elif event.is_action_pressed("open_quiz"):
		if _open_panel == quiz_panel:
			close_all_panels()
		else:
			open_quiz()
	elif event.is_action_pressed("cycle_time"):
		DayNightController.cycle_time()
		GameManager.settings["time_preset"] = DayNightController.current_preset
		GameManager.save_settings()
		show_toast("Işık: " + String(DayNightController.PRESET_NAMES.get(DayNightController.current_preset, "")))
	elif event.is_action_pressed("toggle_mute"):
		AudioManager.set_muted(not AudioManager.muted)
		show_toast("Ses kapatıldı" if AudioManager.muted else "Ses açıldı")
	elif event.is_action_pressed("pause"):
		if _open_panel != null:
			close_all_panels()
		else:
			open_pause()


func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			toast_label.modulate.a = 0.0
	if _pomo_running:
		_pomo_seconds -= delta
		if _pomo_seconds <= 0.0:
			_pomo_running = false
			AudioManager.play_pomodoro_done()
			if _pomo_break:
				_pomo_break = false
				_pomo_seconds = 25.0 * 60.0
				show_toast("Mola bitti, çalışma zamanı.")
			else:
				_pomo_break = true
				_pomo_seconds = 5.0 * 60.0
				show_toast("Pomodoro tamamlandı, 5 dakika mola.")
		_update_pomodoro_label()


# ---------------------------------------------------------------------------
# HUD
# ---------------------------------------------------------------------------

func show_prompt(text: String) -> void:
	prompt_label.text = text
	prompt_label.visible = true


func hide_prompt() -> void:
	prompt_label.visible = false


func show_toast(message: String) -> void:
	toast_label.text = message
	toast_label.modulate.a = 1.0
	_toast_timer = 3.0


# ---------------------------------------------------------------------------
# Panel yonetimi
# ---------------------------------------------------------------------------

func _show_panel(panel: PanelContainer) -> void:
	_close_all_panels()
	_open_panel = panel
	panel.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var player: Node = get_tree().get_first_node_in_group("player")
	if player != null and player.has_method("set_controls_locked"):
		player.call("set_controls_locked", true)


func _close_all_panels() -> void:
	close_all_panels()


func close_all_panels() -> void:
	for panel: Variant in [index_panel, quiz_panel, desk_panel, loci_panel, pause_panel, settings_panel]:
		if is_instance_valid(panel) and panel is Control:
			(panel as Control).visible = false
	_open_panel = null
	if is_inside_tree():
		get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var player: Node = get_tree().get_first_node_in_group("player") if is_inside_tree() else null
	if is_instance_valid(player) and player.has_method("set_controls_locked"):
		player.call("set_controls_locked", false)


# ---------------------------------------------------------------------------
# Sultan Indeksi (Tab)
# ---------------------------------------------------------------------------

func open_index() -> void:
	sultan_list.clear()
	sultan_list.add_item("Çalışma Odası")
	for s in AssetCatalog.get_sultans():
		var d := s as Dictionary
		sultan_list.add_item(String(d.get("code", "")) + " - " + String(d.get("name", "")))
	_show_panel(index_panel)


func _on_sultan_selected(index: int) -> void:
	close_all_panels()
	if index == 0:
		GameManager.change_scene(GameManager.STUDY_SCENE, "SpawnPoint")
	else:
		GameManager.teleport_to_sultan(index)


# ---------------------------------------------------------------------------
# Quiz (Q)
# ---------------------------------------------------------------------------

func open_quiz() -> void:
	_show_panel(quiz_panel)
	_next_quiz_question()


func _quiz_pool() -> Array:
	match filter_option.selected:
		1:
			return LociManager.get_due_points()
		2:
			var periods: PackedStringArray = ["kurulus", "yukselme", "duraklama", "gerileme", "dagilma"]
			var period: String = periods[randi() % periods.size()]
			return LociManager.get_by_period(period)
		3:
			return LociManager.get_with_notes()
		_:
			return LociManager.all_points()


func _next_quiz_question() -> void:
	var pool := _quiz_pool()
	if pool.is_empty():
		question_label.text = "Bu filtrede soru yok."
		answer_label.text = ""
		_quiz_point = {}
		return
	_quiz_point = pool[randi() % pool.size()] as Dictionary
	_quiz_mode = randi() % 2
	var title: String = String(_quiz_point.get("title", ""))
	var keyword: String = String(_quiz_point.get("keyword", ""))
	var note: String = String(_quiz_point.get("note", ""))
	if _quiz_mode == 0:
		question_label.text = "Mekân: " + title
		answer_label.text = "Anahtar kelime: " + (keyword if keyword != "" else "(henüz yok)")
	else:
		question_label.text = "Bilgi: " + (keyword if keyword != "" else note)
		answer_label.text = "Mekân: " + title


func _grade_quiz(grade: int) -> void:
	if _quiz_point.is_empty():
		return
	LociManager.record_review(String(_quiz_point.get("id", "")), grade)
	_next_quiz_question()


# ---------------------------------------------------------------------------
# Calisma Merkezi (masa)
# ---------------------------------------------------------------------------

func open_desk() -> void:
	var prog := LociManager.progress()
	summary_label.text = "Dönem ilerleme: %%%d  (%d/%d öğrenildi, %d atandı)" % [
		int(prog["percent"]), int(prog["learned"]), int(prog["total"]), int(prog["assigned"])]
	light_button.text = "Işık: " + String(DayNightController.PRESET_NAMES.get(DayNightController.current_preset, ""))
	_update_pomodoro_label()
	_show_panel(desk_panel)


func _cycle_light() -> void:
	DayNightController.cycle_time()
	GameManager.settings["time_preset"] = DayNightController.current_preset
	GameManager.save_settings()
	light_button.text = "Işık: " + String(DayNightController.PRESET_NAMES.get(DayNightController.current_preset, ""))


func _pomo_start() -> void:
	_pomo_running = true
	_update_pomodoro_label()


func _pomo_reset() -> void:
	_pomo_running = false
	_pomo_break = false
	_pomo_seconds = 25.0 * 60.0
	_update_pomodoro_label()


func _update_pomodoro_label() -> void:
	var total := int(_pomo_seconds)
	var mm := total / 60
	var ss := total % 60
	var prefix := "Mola" if _pomo_break else "Pomodoro"
	pomodoro_label.text = "%s: %02d:%02d" % [prefix, mm, ss]


func _on_pomodoro_visual() -> void:
	show_toast("Pomodoro tamamlandı.")


# ---------------------------------------------------------------------------
# Loci notu
# ---------------------------------------------------------------------------

func open_loci(id: String) -> void:
	_current_loci_id = id
	var p := LociManager.get_point(id)
	if p.is_empty():
		return
	loci_title.text = "Loci: " + String(p.get("title", id))
	keyword_edit.text = String(p.get("keyword", ""))
	note_edit.text = String(p.get("note", ""))
	var status: int = int(p.get("status", 0))
	status_label.text = "Durum: " + ["Boş", "Atandı", "Öğrenildi"][clampi(status, 0, 2)]
	_show_panel(loci_panel)


func _save_loci() -> void:
	LociManager.set_note(_current_loci_id, keyword_edit.text, note_edit.text)
	show_toast("Loci notu kaydedildi.")
	close_all_panels()


# ---------------------------------------------------------------------------
# Duraklatma / Ayarlar
# ---------------------------------------------------------------------------

func open_pause() -> void:
	# Calisma Odasi'nda zaten oradayiz: "Calisma Odasina Don" dugmesi gizlenir.
	# (Duraklatma paneli PROCESS_MODE_ALWAYS altinda oldugu icin dugmeler
	# duraklatilmis agacta da tiklanabilir.)
	($PausePanel/VBox/QuitButton as Button).visible = GameManager.current_scene_name != "GrandStudyRoom"
	_show_panel(pause_panel)
	get_tree().paused = true


func open_settings() -> void:
	sens_slider.value = float(GameManager.settings.get("mouse_sensitivity", 0.0022))
	fov_slider.value = float(GameManager.settings.get("fov", 60.0))
	master_slider.value = float(GameManager.settings.get("master_volume_db", 0.0))
	music_slider.value = float(GameManager.settings.get("music_volume_db", 0.0))
	quality_option.selected = 0 if String(GameManager.settings.get("quality", "high")) == "high" else 1
	time_option.selected = DayNightController.PRESETS.find(String(GameManager.settings.get("time_preset", "evening")))
	invert_check.button_pressed = bool(GameManager.settings.get("invert_normal_y", false))
	_show_panel(settings_panel)


func _quit_to_study() -> void:
	close_all_panels()
	GameManager.change_scene(GameManager.STUDY_SCENE, "SpawnPoint")


## Esc menusundeki "Oyundan Cik": once duraklatmayi kaldir, fareyi serbest
## birak, sonra uygulamadan cik. (Duraklatilmis agacta quit cagrilmasi
## pencereyi kapatmiyordu; pause paneli PROCESS_MODE_ALWAYS olmali.)
func _exit_game() -> void:
	_open_panel = null
	if is_inside_tree():
		get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().quit()


func _on_sens_changed(value: float) -> void:
	GameManager.settings["mouse_sensitivity"] = value
	GameManager.save_settings()
	GameManager.apply_settings()


func _on_fov_changed(value: float) -> void:
	GameManager.settings["fov"] = value
	GameManager.save_settings()
	GameManager.apply_settings()


func _on_master_changed(value: float) -> void:
	GameManager.settings["master_volume_db"] = value
	GameManager.save_settings()
	GameManager.apply_settings()


func _on_music_changed(value: float) -> void:
	GameManager.settings["music_volume_db"] = value
	GameManager.save_settings()
	GameManager.apply_settings()


func _on_quality_changed(index: int) -> void:
	GameManager.settings["quality"] = "high" if index == 0 else "medium"
	GameManager.save_settings()
	GameManager.apply_settings()


func _on_time_changed(index: int) -> void:
	var preset: String = DayNightController.PRESETS[clampi(index, 0, DayNightController.PRESETS.size() - 1)]
	GameManager.settings["time_preset"] = preset
	GameManager.save_settings()
	GameManager.apply_settings()


func _on_invert_toggled(pressed: bool) -> void:
	GameManager.settings["invert_normal_y"] = pressed
	GameManager.save_settings()
	GameManager.apply_settings()
	MaterialLibrary.refresh_current_scene()
	show_toast("Duvar normali çevrildi." if pressed else "Duvar normali eski haline döndü.")


func _reset_saves() -> void:
	LociManager.reset_all()
	show_toast("Loci kayıtları sıfırlandı.")


func _export_save() -> void:
	var f := FileAccess.open("user://loci_export.json", FileAccess.WRITE)
	if f == null:
		show_toast("Dışa aktarma başarısız.")
		return
	f.store_string(JSON.stringify(LociManager.points, "\t"))
	f.close()
	show_toast("Kayıt dışa aktarıldı: user://loci_export.json")
