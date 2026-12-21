class_name Sound
extends Node
## Hieu ung va nhac nen. Goi Sound.play("ten") tu bat cu dau.

const MUSIC_DB := -12.0

static var inst: Sound

var muted := false
var _pool: Array[AudioStreamPlayer] = []
var _next := 0
var _last := {}  # ten -> moc ms, tranh mot tieng chong len nhau
var _music: Array[AudioStreamPlayer] = []
var _active := 0
var track := ""
var engine: AudioStreamPlayer


func _ready() -> void:
	inst = self
	for i in 12:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool.append(p)
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.volume_db = -60.0
		add_child(p)
		_music.append(p)
	engine = AudioStreamPlayer.new()
	engine.stream = _looped("engine")
	engine.volume_db = -14.0
	add_child(engine)


func _looped(name_: String) -> AudioStreamWAV:
	var s: AudioStreamWAV = load("res://audio/%s.wav" % name_)
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_end = int(s.get_length() * s.mix_rate)
	return s


static func play(name_: String, volume := 0.0, pitch := 1.0) -> void:
	if inst and not inst.muted:
		inst._play(name_, volume, pitch)


func _play(name_: String, volume: float, pitch: float) -> void:
	var now := Time.get_ticks_msec()
	if now - int(_last.get(name_, -1000)) < 70:
		return
	_last[name_] = now
	var p := _pool[_next]
	_next = (_next + 1) % _pool.size()
	p.stream = load("res://audio/%s.wav" % name_)
	p.volume_db = volume - 4.0
	p.pitch_scale = pitch * randf_range(0.95, 1.05)
	p.play()


func music(name_: String) -> void:
	if name_ == track:
		return
	track = name_
	_active = 1 - _active
	_music[_active].stream = _looped("music_" + name_)
	_music[_active].play()


func drive(speed: float, driving: bool) -> void:
	if driving and not muted:
		if not engine.playing:
			engine.play()
		engine.pitch_scale = 0.8 + clampf(speed / 2600.0, 0.0, 1.0) * 1.3
	elif engine.playing:
		engine.stop()


func _process(delta: float) -> void:
	for i in 2:
		var goal := MUSIC_DB if i == _active and not muted else -60.0
		_music[i].volume_db = move_toward(_music[i].volume_db, goal, delta * 40.0)
		if i != _active and _music[i].volume_db <= -59.0 and _music[i].playing:
			_music[i].stop()
