extends Node
## Música ambiente y efectos de sonido (sintetizados en tools/make_audio.py).
## Ajustes guardados en user://ajustes.cfg: pista de música (o apagada) y efectos sí/no.

const TRACKS: Array = [["kalimba", "Kalimba lo-fi"], ["piano", "Piano suave"], ["marimba", "Marimba alegre"]]
const CFG: String = "user://ajustes.cfg"

var music: AudioStreamPlayer
var loop_player: AudioStreamPlayer
var pool: Array[AudioStreamPlayer] = []
var cache: Dictionary = {}
var track: String = "kalimba"
var sfx_on: bool = true
var last_level: int = -1
var last_coins: int = -1
var _last_play: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var cfg := ConfigFile.new()
	if cfg.load(CFG) == OK:
		track = str(cfg.get_value("audio", "track", "kalimba"))
		sfx_on = bool(cfg.get_value("audio", "sfx", true))
	music = AudioStreamPlayer.new()
	music.volume_db = -11.0
	add_child(music)
	loop_player = AudioStreamPlayer.new()
	loop_player.volume_db = -12.0
	add_child(loop_player)
	for i: int in 6:
		var p := AudioStreamPlayer.new()
		p.volume_db = -5.0
		add_child(p)
		pool.append(p)
	play_music()


func _save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "track", track)
	cfg.set_value("audio", "sfx", sfx_on)
	cfg.save(CFG)


func _stream(name: String) -> AudioStream:
	if not cache.has(name):
		var path: String = "res://assets/audio/%s.ogg" % name
		cache[name] = load(path) if ResourceLoader.exists(path) else null
	return cache[name]


## "off" apaga la música.
func set_track(t: String) -> void:
	track = t
	_save()
	play_music()


func play_music() -> void:
	if track == "off":
		music.stop()
		return
	var st := _stream("music_" + track) as AudioStreamOggVorbis
	if st == null:
		return
	st.loop = true
	music.stream = st
	music.play()


func set_sfx(on: bool) -> void:
	sfx_on = on
	_save()
	if not on:
		loop(false)


## Efecto corto. No repite el mismo sonido más de una vez cada 60 ms.
func play(name: String, pitch: float = 1.0) -> void:
	if not sfx_on:
		return
	var now: int = Time.get_ticks_msec()
	if now - int(_last_play.get(name, -1000)) < 60:
		return
	_last_play[name] = now
	var st: AudioStream = _stream("sfx_" + name)
	if st == null:
		return
	for p: AudioStreamPlayer in pool:
		if not p.playing:
			p.stream = st
			p.pitch_scale = pitch
			p.play()
			return
	pool[0].stream = st
	pool[0].play()


## Sonido continuo (vertido): se enciende y se apaga.
func loop(on: bool, name: String = "pour") -> void:
	if not on or not sfx_on:
		if loop_player.playing:
			loop_player.stop()
		return
	if loop_player.playing:
		return
	var st := _stream("sfx_" + name) as AudioStreamOggVorbis
	if st == null:
		return
	st.loop = true
	loop_player.stream = st
	loop_player.play()


## Llamado al refrescar la barra superior: subida de nivel y monedas que entran.
func watch(level: int, coins: int) -> void:
	if last_level >= 0 and level > last_level:
		play("levelup")
	elif last_coins >= 0 and coins - last_coins >= 10:
		play("coin")
	last_level = level
	last_coins = coins
