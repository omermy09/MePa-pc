extends Node
## AudioManager (Autoload)
##
## Acilista ve sahne gecisinde res://assets/library/music/ + sfx/ klasorlerini
## tarar. Dosya varsa Music bus uzerinde loop + 1.5 sn crossfade ile calar.
## Klasorler bossa sifir hata/popup ile sessiz kalir.

signal pomodoro_visual_needed

var muted: bool = false
var music_volume_db: float = 0.0

var _music_player: AudioStreamPlayer
var _sfx_player: AudioStreamPlayer
var _current_track: String = ""
var _crossfade_tween: Tween


func _ready() -> void:
	_music_player = AudioStreamPlayer.new()
	_music_player.bus = "Music"
	_music_player.name = "MusicPlayer"
	add_child(_music_player)
	_sfx_player = AudioStreamPlayer.new()
	_sfx_player.bus = "SFX"
	_sfx_player.name = "SfxPlayer"
	add_child(_sfx_player)
	refresh()


func refresh() -> void:
	AssetCatalog.scan_library()
	if _current_track == "":
		play_music()


func play_music() -> void:
	var tracks: Array = AssetCatalog.list_music()
	if tracks.is_empty():
		return
	var path: String = String(tracks[0])
	if path == _current_track and _music_player.playing:
		return
	var stream := _load_audio_stream(path)
	if stream == null:
		return
	_current_track = path
	_music_player.stream = stream
	_music_player.volume_db = -24.0
	_music_player.play()
	if _crossfade_tween != null and _crossfade_tween.is_valid():
		_crossfade_tween.kill()
	_crossfade_tween = create_tween()
	_crossfade_tween.tween_property(_music_player, "volume_db", music_volume_db, 1.5)


func stop_music() -> void:
	_music_player.stop()
	_current_track = ""


func play_sfx(path: String) -> bool:
	if path == "":
		return false
	var stream := _load_audio_stream(path)
	if stream == null:
		return false
	_sfx_player.stream = stream
	_sfx_player.play()
	return true


func play_pomodoro_done() -> void:
	var sfx: Array = AssetCatalog.list_sfx()
	var played := false
	if not sfx.is_empty():
		played = play_sfx(String(sfx[0]))
	if not played:
		pomodoro_visual_needed.emit()


func set_muted(value: bool) -> void:
	muted = value
	var master_idx := AudioServer.get_bus_index("Master")
	if master_idx >= 0:
		AudioServer.set_bus_mute(master_idx, value)


func set_music_volume(db: float) -> void:
	music_volume_db = db
	if _music_player != null:
		_music_player.volume_db = db


func set_master_volume(db: float) -> void:
	var master_idx := AudioServer.get_bus_index("Master")
	if master_idx >= 0:
		AudioServer.set_bus_volume_db(master_idx, db)


func _load_audio_stream(path: String) -> AudioStream:
	# Imported res:// stream first; raw data fallback remains Godot 4.2-safe.
	if path.begins_with("res://") and ResourceLoader.exists(path):
		var res: Resource = ResourceLoader.load(path)
		if res is AudioStream:
			return res as AudioStream
	var global_path: String = ProjectSettings.globalize_path(path) if path.begins_with("res://") else path
	if not FileAccess.file_exists(global_path):
		return null
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(global_path)
	if bytes.is_empty():
		return null
	var lower: String = path.to_lower()
	if lower.ends_with(".wav"):
		var wav: AudioStreamWAV = AudioStreamWAV.new()
		wav.data = bytes
		return wav
	if lower.ends_with(".mp3"):
		var mp3: AudioStreamMP3 = AudioStreamMP3.new()
		mp3.data = bytes
		return mp3
	if lower.ends_with(".ogg"):
		# Godot 4.2 OGG stream decoding differs by import/platform. Do not
		# call APIs that do not exist in 4.2; return silent fallback safely.
		push_warning("[AudioManager] Ham OGG desteklenmiyor; import edilen res:// kaynağı kullanılmalı: " + path)
	return null
