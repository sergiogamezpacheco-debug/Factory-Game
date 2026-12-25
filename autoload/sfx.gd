extends Node
## Música ambiente y efectos de sonido (sintetizados en tools/make_audio.py).
## Ajustes guardados en user://ajustes.cfg: pista de música (o apagada) y efectos sí/no.

const TRACKS: Array = [["kalimba", "Kalimba lo-fi"], ["piano", "Piano suave"], ["marimba", "Marimba alegre"]]
const CFG: String = "user://ajustes.cfg"

var music: AudioStreamPlayer
var loop_player: AudioStreamPlayer
var amb_player: AudioStreamPlayer
var hum_player: AudioStreamPlayer
var _amb: String = ""
var pool: Array[AudioStreamPlayer] = []
var cache: Dictionary = {}
var track: String = "auto"
## Con "auto" cada sitio tiene su música: [pista, velocidad].
const PLACES: Dictionary = {"mapa": ["marimba", 1.0], "fabrica": ["kalimba", 1.0], "juego": ["marimba", 1.09], "cafe": ["piano", 1.0]}
var place_id: String = "mapa"
## Vibrar en aciertos y fallos solo cuando el teléfono está en silencio o en vibración.
var vibrate_on: bool = true
var sfx_on: bool = true
var last_level: int = -1
var last_coins: int = -1
var _last_play: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var cfg := ConfigFile.new()
	if cfg.load(CFG) == OK:
		# Antes solo había una pista para todo: se pasa a música por sitios una vez
		track = str(cfg.get_value("audio", "track", "auto")) if cfg.has_section_key("audio", "places") else ("off" if str(cfg.get_value("audio", "track", "")) == "off" else "auto")
		sfx_on = bool(cfg.get_value("audio", "sfx", true))
		vibrate_on = bool(cfg.get_value("audio", "vibrate", true))
	music = AudioStreamPlayer.new()
	music.volume_db = -11.0
	add_child(music)
	loop_player = AudioStreamPlayer.new()
	loop_player.volume_db = -12.0
	add_child(loop_player)
	amb_player = AudioStreamPlayer.new()
	amb_player.volume_db = -19.0
	add_child(amb_player)
	hum_player = AudioStreamPlayer.new()
	hum_player.volume_db = -24.0
	add_child(hum_player)
	for i: int in 6:
		var p := AudioStreamPlayer.new()
		p.volume_db = -5.0
		add_child(p)
		pool.append(p)
	play_music()


func _save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "track", track)
	cfg.set_value("audio", "places", true)
	cfg.set_value("audio", "sfx", sfx_on)
	cfg.set_value("audio", "vibrate", vibrate_on)
	cfg.save(CFG)


func set_vibrate(on: bool) -> void:
	vibrate_on = on
	_save()


## Modo de timbre de Android: 0 silencio, 1 vibración, 2 normal (-1 si no se puede saber).
func ringer_mode() -> int:
	if OS.get_name() != "Android":
		return -1
	var rt: Object = Engine.get_singleton("AndroidRuntime") if Engine.has_singleton("AndroidRuntime") else null
	if rt == null:
		return -1
	var ctx: Object = rt.call("getApplicationContext")
	if ctx == null:
		return -1
	var am: Object = ctx.call("getSystemService", "audio")
	if am == null:
		return -1
	return int(am.call("getRingerMode"))


var _ringer_t: int = -100000
var _ringer: int = -1


## Vibra solo si el ajuste está activo y el móvil no está en modo sonido normal.
func vibrate(ms: int = 40) -> void:
	if not vibrate_on:
		return
	var now: int = Time.get_ticks_msec()
	if now - _ringer_t > 3000:
		_ringer_t = now
		_ringer = ringer_mode()
	if _ringer == 0 or _ringer == 1:
		Input.vibrate_handheld(ms)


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
	var pl: Array = PLACES[place_id] if track == "auto" else [track, 1.0]
	var st := _stream("music_" + str(pl[0])) as AudioStreamOggVorbis
	if st == null:
		return
	music.pitch_scale = float(pl[1])
	if music.playing and music.stream == st:
		return
	st.loop = true
	music.stream = st
	music.play()


## Cambio de sitio: la música baja, cambia y vuelve a subir.
func place(p: String) -> void:
	if p == place_id:
		if p == "cafe":
			ambient("amb_cafe")
		return
	place_id = p
	if p == "cafe":
		ambient("amb_cafe")
	if track != "auto":
		return
	var tw := create_tween()
	tw.tween_property(music, "volume_db", -34.0, 0.25)
	tw.tween_callback(play_music)
	tw.tween_property(music, "volume_db", -11.0, 0.6)


func set_sfx(on: bool) -> void:
	sfx_on = on
	_save()
	if not on:
		loop(false)
		ambient("")
		hum(false)


## Efecto corto. No repite el mismo sonido más de una vez cada 60 ms.
func play(name: String, pitch: float = -1.0) -> void:
	if not sfx_on:
		return
	if pitch < 0.0:
		pitch = randf_range(0.97, 1.03)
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


## Ambiente de fondo en bucle (amb_sea, amb_day, amb_night); "" lo apaga.
func ambient(name: String) -> void:
	if name == _amb and (amb_player.playing or name == ""):
		return
	_amb = name
	if name == "" or not sfx_on:
		amb_player.stop()
		return
	var st := _stream(name) as AudioStreamOggVorbis
	if st == null:
		return
	st.loop = true
	amb_player.stream = st
	amb_player.play()


## Zumbido de la cinta mientras hay trabajadores trabajando.
func hum(on: bool) -> void:
	if not on or not sfx_on:
		hum_player.stop()
		return
	if hum_player.playing:
		return
	var st := _stream("sfx_belt") as AudioStreamOggVorbis
	if st == null:
		return
	st.loop = true
	hum_player.stream = st
	hum_player.play()


## Doble pulso (avería).
func vibrate_double() -> void:
	vibrate(60)
	get_tree().create_timer(0.15).timeout.connect(func() -> void: vibrate(60))
