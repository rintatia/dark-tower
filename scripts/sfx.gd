extends Node
## Tiny synthesized sound kit (autoload "Sfx"). All sounds are generated at
## startup from math, so the game ships with no third-party audio files.

const RATE := 22050
var _sounds: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _ambient: AudioStreamPlayer
var muted: bool = false

func _ready() -> void:
	if OS.has_feature("nosfx"):
		return
	_build.call_deferred()

func _build() -> void:
	_sounds["click"] = _make(0.05, func(tt: float) -> float: return sin(tt * TAU * 520.0) * (1.0 - tt / 0.05) * 0.4)
	_sounds["build"] = _make(0.35, func(tt: float) -> float:
		var e := exp(-tt * 9.0)
		return (sin(tt * TAU * 110.0) * 0.6 + (randf() * 2.0 - 1.0) * 0.4) * e * 0.6)
	_sounds["done"] = _make(0.6, func(tt: float) -> float:
		var f := 330.0 if tt < 0.2 else (392.0 if tt < 0.4 else 494.0)
		return sin(tt * TAU * f) * exp(-fmod(tt, 0.2) * 6.0) * 0.35)
	_sounds["coin"] = _make(0.18, func(tt: float) -> float: return sin(tt * TAU * (880.0 + tt * 2000.0)) * exp(-tt * 18.0) * 0.35)
	_sounds["alarm"] = _make(0.8, func(tt: float) -> float:
		var f := 440.0 if fmod(tt, 0.2) < 0.1 else 330.0
		return (1.0 if sin(tt * TAU * f) > 0.0 else -1.0) * 0.18 * (1.0 - tt / 0.8))
	_sounds["error"] = _make(0.2, func(tt: float) -> float: return (1.0 if sin(tt * TAU * 140.0) > 0.0 else -1.0) * 0.18 * (1.0 - tt / 0.2))
	for i in range(6):
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	# background music: a pre-rendered Ogg loop (tools/gen_music.py)
	_ambient = AudioStreamPlayer.new()
	add_child(_ambient)
	var st := load(MUSIC_PATH) as AudioStreamOggVorbis
	if st != null:
		st.loop = true
		_ambient.stream = st
		_ambient.volume_db = -7.0
	_load_settings()
	_update_music()

const MUSIC_PATH := "res://art/music/bgm_waltz.ogg"
const SETTINGS := "user://settings.cfg"
var music_on: bool = true

func _load_settings() -> void:
	var cf := ConfigFile.new()
	if cf.load(SETTINGS) == OK:
		music_on = bool(cf.get_value("audio", "music", true))
		muted = bool(cf.get_value("audio", "muted", false))

func _save_settings() -> void:
	var cf := ConfigFile.new()
	cf.set_value("audio", "music", music_on)
	cf.set_value("audio", "muted", muted)
	cf.save(SETTINGS)

func _update_music() -> void:
	if _ambient == null or _ambient.stream == null:
		return
	var want := music_on and not muted and DisplayServer.get_name() != "headless"
	if want and not _ambient.playing:
		_ambient.play()
	elif not want and _ambient.playing:
		_ambient.stop()

func set_music(on: bool) -> void:
	music_on = on
	_save_settings()
	_update_music()

## Silent frames after every sound. Godot's mixer interpolates with the next
## sample, so without padding it reads past the buffer end; strict Android
## memory protection (e.g. Xiaomi 17T Pro) kills the app for that.
const PAD_FRAMES := 64

func _make(seconds: float, fn: Callable) -> AudioStreamWAV:
	var n := int(seconds * RATE)
	var data := PackedByteArray()
	data.resize((n + PAD_FRAMES) * 2)
	data.fill(0)
	for i in range(n):
		var v := clampf(float(fn.call(float(i) / RATE)), -1.0, 1.0)
		data.encode_s16(i * 2, int(v * 32000.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.stereo = false
	s.data = data
	return s

func play(name: String) -> void:
	if muted or not _sounds.has(name):
		return
	for p in _players:
		if not p.playing:
			p.stream = _sounds[name]
			p.play()
			return

func set_muted(m: bool) -> void:
	muted = m
	_save_settings()
	_update_music()