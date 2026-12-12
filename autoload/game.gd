extends Node
## Mantiene la partida del jugador y la guarda en el dispositivo.

const SAVE_PATH: String = "user://sortfactory_save.json"

var company: Company
var saving: bool = true
var _dirty: bool = false
var _timer: float = 0.0


func _ready() -> void:
	saving = OS.get_environment("SF_NO_SAVE") == ""
	company = _load()
	company.changed.connect(func() -> void: _dirty = true)


func _process(delta: float) -> void:
	company.tick(delta)
	_timer += delta
	if _dirty and _timer > 3.0:
		save()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		save()


func save() -> void:
	_dirty = false
	_timer = 0.0
	if not saving:
		return
	var tmp: String = SAVE_PATH + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(company.to_dict()))
	f.close()
	DirAccess.rename_absolute(tmp, SAVE_PATH)


func reset() -> void:
	company = Company.create()
	company.changed.connect(func() -> void: _dirty = true)
	save()


func _load() -> Company:
	if saving and FileAccess.file_exists(SAVE_PATH):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
		if parsed is Dictionary:
			return Company.from_dict(parsed)
	return Company.create()
