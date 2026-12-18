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
	_ambient = AudioStreamPlayer.new()
	add_child(_ambient)
	var amb := _make(4.0, func(tt: float) -> float:
		var drone := sin(tt * TAU * 55.0) * 0.5 + sin(tt * TAU * 82.5) * 0.3 + sin(tt * TAU * 27.5) * 0.4
		var swell := 0.6 + 0.4 * sin(tt * TAU * 0.25)
		return drone * swell * 0.08 + (randf() * 2.0 - 1.0) * 0.015)
	amb.loop_mode = AudioStreamWAV.LOOP_FORWARD
	amb.loop_begin = 0
	amb.loop_end = int(4.0 * RATE) - 2
	_ambient.stream = amb
	_ambient.volume_db = -8.0
	if DisplayServer.get_name() != "headless":
		_ambient.play()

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
	if _ambient:
		if m:
			_ambient.stop()
		elif DisplayServer.get_name() != "headless":
			_ambient.play()
