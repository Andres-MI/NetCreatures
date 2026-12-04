extends Node
## Persists GameState to user:// (atomic write, versioned, migrations) and handles
## export/import (plain JSON and "NC1:" + base64(gzip(JSON))). No game rules here.
## File download/upload in the browser is done by the UI via export_json()/import_text().

signal saved
signal import_failed(reason: String)
signal import_ready(summary: Dictionary)

const SAVE_VERSION: int = 1
const CODE_PREFIX: String = "NC1:"
const MAX_INPUT_BYTES: int = 2 * 1024 * 1024
const MAX_DECOMPRESSED_BYTES: int = 5 * 1024 * 1024
const AUTOSAVE_DELAY_S: float = 1.0
const CHUNK_BYTES: int = 4096
## from_version -> Callable(Dictionary) -> Dictionary (returns the data at from_version + 1).
const MIGRATIONS: Dictionary = {}

const REASON_TEXT: Dictionary = {
	"too_large": "El archivo o código es demasiado grande.",
	"decompress_too_large": "El código ocupa demasiado al descomprimirse.",
	"bad_code": "El código no es válido o está incompleto.",
	"invalid_json": "El contenido no es un JSON válido.",
	"not_object": "El contenido no es una partida.",
	"version_invalid": "La versión de la partida no es válida.",
	"version_newer": "Es una partida de una versión más nueva del juego.",
	"structure": "La estructura de la partida no es correcta.",
	"unknown_species": "La partida usa una criatura que no existe.",
	"unknown_move": "La partida usa un movimiento que no existe.",
	"unknown_network": "La partida usa una red que no existe.",
	"unknown_uid": "La partida hace referencia a una criatura que no existe.",
	"bad_ip": "La partida contiene una dirección IP que no pertenece a su red.",
	"no_data": "No hay nada que importar.",
}

var save_path: String = "user://save.json"
var backup_path: String = "user://save_backup.json"
## Test seam: write the temporary file but fail before replacing the real save.
var simulate_write_failure: bool = false

var _timer: Timer
var _pending_import: Dictionary = {}


func _ready() -> void:
	_timer = Timer.new()
	_timer.one_shot = true
	_timer.wait_time = AUTOSAVE_DELAY_S
	_timer.timeout.connect(_on_autosave_timeout)
	add_child(_timer)
	for sig: Signal in [GameState.team_changed, GameState.storage_changed]:
		sig.connect(request_autosave)
	GameState.capture_resolved.connect(func(_r: String, _u: String, _d: Dictionary) -> void: request_autosave())
	GameState.creature_status_changed.connect(func(_u: String) -> void: request_autosave())
	GameState.network_changed.connect(func(_n: String) -> void: request_autosave())
	GameState.stats_changed.connect(func(_t: String) -> void: request_autosave())
	GameState.flag_changed.connect(func(_k: String) -> void: request_autosave())
	GameState.encounter_changed.connect(func(active: bool) -> void:
		if not active:
			request_autosave())


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_FOCUS_OUT \
			or what == NOTIFICATION_APPLICATION_PAUSED:
		if GameState.active and not GameState.is_encounter_active():
			save_now()


# ---------- save / load ----------

func has_save() -> bool:
	return FileAccess.file_exists(save_path)


## Debounced: several requests inside AUTOSAVE_DELAY_S produce one write.
func request_autosave() -> void:
	if GameState.active and _timer != null and _timer.is_stopped():
		_timer.start()


func _on_autosave_timeout() -> void:
	if GameState.is_encounter_active():
		return  # saved when the encounter ends
	save_now()


func build_save() -> Dictionary:
	var d: Dictionary = GameState.to_dict()
	d["save_version"] = SAVE_VERSION
	d["game_version"] = str(ProjectSettings.get_setting("application/config/version", "0.0.0"))
	d["saved_at"] = Time.get_datetime_string_from_system(true) + "Z"
	return d


func save_now() -> bool:
	if not GameState.active:
		return false
	if not _write_atomic(save_path, JSON.stringify(build_save())):
		return false
	saved.emit()
	return true


## Writes to `<path>.tmp`, verifies it, then renames over `path`. The old file is only
## replaced by a complete, readable temporary file.
func _write_atomic(path: String, text: String) -> bool:
	var tmp: String = path + ".tmp"
	var f: FileAccess = FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(text)
	f.close()
	if simulate_write_failure or FileAccess.get_file_as_string(tmp) != text:
		return false
	return DirAccess.rename_absolute(tmp, path) == OK


func load_game() -> bool:
	if not has_save():
		return false
	var r: Dictionary = _parse_validate(FileAccess.get_file_as_string(save_path))
	if not bool(r["ok"]):
		return false
	return GameState.load_dict(r["data"])


# ---------- export ----------

func export_json() -> String:
	return JSON.stringify(build_save(), "\t")


func export_code() -> String:
	return CODE_PREFIX + Marshalls.raw_to_base64(_gzip(JSON.stringify(build_save()).to_utf8_buffer()))


func _gzip(bytes: PackedByteArray) -> PackedByteArray:
	var gz := StreamPeerGZIP.new()
	gz.start_compression(false)
	var out := PackedByteArray()
	var pos: int = 0
	while pos < bytes.size():
		var part: Array = gz.put_partial_data(bytes.slice(pos, pos + CHUNK_BYTES))
		pos += int(part[1])
		var avail: int = gz.get_available_bytes()
		if avail > 0:
			out.append_array(gz.get_data(avail)[1])
	gz.finish()
	var tail: int = gz.get_available_bytes()
	if tail > 0:
		out.append_array(gz.get_data(tail)[1])
	return out


# ---------- import ----------

## Validates `text` (JSON file contents or NC1 code). Does not touch GameState.
func import_text(text: String) -> Dictionary:
	_pending_import = {}
	var r: Dictionary = _parse_validate(text)
	if not bool(r["ok"]):
		import_failed.emit(r["reason"])
		return {"ok": false, "reason": r["reason"], "summary": {}}
	var d: Dictionary = r["data"]
	_pending_import = d
	var summary: Dictionary = {"name": d["player"]["name"], "badges": (d["badges"] as Array).size(),
		"creatures": (d["creatures"] as Dictionary).size(), "saved_at": str(d.get("saved_at", ""))}
	import_ready.emit(summary)
	return {"ok": true, "reason": "", "summary": summary}


## Replaces the game with the validated import. Backs up the current game first.
func confirm_import() -> bool:
	if _pending_import.is_empty():
		return false
	if GameState.active:
		_write_atomic(backup_path, JSON.stringify(build_save()))
	var snapshot: Dictionary = GameState.to_dict() if GameState.active else {}
	if not GameState.load_dict(_pending_import):
		if not snapshot.is_empty():
			GameState.load_dict(snapshot)
		return false
	_pending_import = {}
	return save_now()


func has_backup() -> bool:
	return FileAccess.file_exists(backup_path)


func reason_text(reason: String) -> String:
	return str(REASON_TEXT.get(reason, reason))


## Full pipeline: size limit, NC1/JSON decoding, version, migration, validation.
## Returns {ok, reason, data}.
func _parse_validate(text: String) -> Dictionary:
	var t: String = text.strip_edges()
	if t.is_empty():
		return _fail("no_data")
	if t.to_utf8_buffer().size() > MAX_INPUT_BYTES:
		return _fail("too_large")
	var json_text: String = t
	if t.begins_with(CODE_PREFIX):
		var dec: Dictionary = _decode_code(t.trim_prefix(CODE_PREFIX))
		if not bool(dec["ok"]):
			return dec
		json_text = dec["text"]
	var json := JSON.new()
	if json.parse(json_text) != OK:
		return _fail("invalid_json")
	if not (json.data is Dictionary):
		return _fail("not_object")
	var d: Dictionary = json.data
	var ver: Variant = d.get("save_version")
	if not DataValidator.is_int(ver) or int(ver) < 1:
		return _fail("version_invalid")
	if int(ver) > SAVE_VERSION:
		return _fail("version_newer")
	d = migrate(d, SAVE_VERSION)
	var reason: String = SaveValidator.validate(d, DataLoader.creatures, DataLoader.moves, DataLoader.networks,
		GameState.team_max(), int(DataLoader.get_balance("combat.max_moves")))
	if not reason.is_empty():
		return _fail(reason)
	return {"ok": true, "reason": "", "data": d}


## Applies migrate_N_to_N+1 steps until `target`. `migrations` is injectable for tests.
func migrate(d: Dictionary, target: int, migrations: Dictionary = MIGRATIONS) -> Dictionary:
	var cur: Dictionary = d
	var v: int = int(cur.get("save_version", 1))
	while v < target:
		if not migrations.has(v):
			break
		cur = (migrations[v] as Callable).call(cur)
		v += 1
		cur["save_version"] = v
	return cur


func _decode_code(b64: String) -> Dictionary:
	var rx := RegEx.new()
	rx.compile("^[A-Za-z0-9+/]+={0,2}$")
	if rx.search(b64) == null:
		return _fail("bad_code")
	var raw: PackedByteArray = Marshalls.base64_to_raw(b64)
	if raw.size() < 2 or raw[0] != 0x1f or raw[1] != 0x8b:  # gzip magic number
		return _fail("bad_code")
	var gz := StreamPeerGZIP.new()
	if gz.start_decompression(false, CHUNK_BYTES * 16) != OK:
		return _fail("bad_code")
	var out := PackedByteArray()
	var pos: int = 0
	while pos < raw.size():
		var part: Array = gz.put_partial_data(raw.slice(pos, pos + CHUNK_BYTES))
		if int(part[0]) != OK:
			return _fail("bad_code")
		var sent: int = int(part[1])
		pos += sent
		var avail: int = gz.get_available_bytes()
		if avail > 0:
			out.append_array(gz.get_data(avail)[1])
			if out.size() > MAX_DECOMPRESSED_BYTES:
				return _fail("decompress_too_large")
		elif sent == 0:
			return _fail("bad_code")
	if out.is_empty():
		return _fail("bad_code")
	if out.size() > MAX_DECOMPRESSED_BYTES:
		return _fail("decompress_too_large")
	return {"ok": true, "reason": "", "text": out.get_string_from_utf8()}


func _fail(reason: String) -> Dictionary:
	return {"ok": false, "reason": reason, "data": {}}
