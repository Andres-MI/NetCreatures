class_name DataValidator
extends RefCounted
## Pure validation of parsed data/*.json dictionaries (see docs/data_schemas.md).
## Every validate_* returns the list of error messages (Spanish); empty means valid.

const SCHEMA_VERSION: int = 1
const ID_REGEX: String = "^[a-z][a-z0-9_]*$"
const TYPE_IDS: Array[String] = ["physical", "datalink", "network", "transport", "application"]
const TYPE_LAYERS: Array[int] = [1, 2, 3, 4, 7]
const EFFECTIVENESS_VALUES: Array[float] = [0.5, 1.0, 2.0]
const ROLES: Array[String] = ["attack", "status", "defense", "info"]
const STATES: Array[String] = ["interference", "encrypted", "dns_cache", "firewall"]
const STATS: Array[String] = ["atk", "def", "spd", "evasion", "accuracy"]
const NET_KINDS: Array[String] = ["class", "subnet", "apipa", "dhcp_reservation"]
const CLASS_PREFIX: Dictionary = {"C": 24, "B": 16, "A": 8}
const CLASS_BLOCK: Dictionary = {"A": "10.0.0.0/8", "B": "172.16.0.0/12", "C": "192.168.0.0/16"}
const FIELD_USE_KINDS: Array[String] = ["detect_hidden", "show_route", "travel_by_name", "tunnel_disguise"]

## Effect catalog: kind -> {"req": {param: type}, "opt": {param: type}, "target": default}.
## Param types: bool, int, num, str, arr, any (an enum or union checked separately).
const EFFECTS: Dictionary = {
	"damage": {"req": {}, "opt": {}},
	"two_turn_charge": {"req": {"charge_text": "str", "hit_never_misses": "bool"}, "opt": {}},
	"delayed_damage": {"req": {"delay_turns": "int"}, "opt": {}},
	"reveal": {"req": {"what": "str"}, "opt": {"layers": "arr"}},
	"stat_stage": {"req": {"stat": "str", "stages": "int"}, "opt": {}},
	"apply_state": {"req": {"state": "str", "turns": "int"}, "opt": {}},
	"clear_states": {"req": {"which": "any"}, "opt": {}},
	"immune_to_state": {"req": {"state": "str", "turns": "int"}, "opt": {}},
	"block_layer": {"req": {"turns": "int", "layer": "any"}, "opt": {}},
	"block_move": {"req": {"pick": "str"}, "opt": {}},
	"reduce_damage": {"req": {"multiplier": "num"}, "opt": {"turns": "int", "hits": "int"}},
	"priority_boost": {"req": {"moves": "int"}, "opt": {"turns": "int"}},
	"retry_last_if_missed": {"req": {"never_misses": "bool", "except_moves": "arr"}, "opt": {}},
	"copy_last_if_unencrypted": {"req": {}, "opt": {}},
	"nat_reply_only": {"req": {"turns": "int"}, "opt": {}},
	"fails_against_state": {"req": {"state": "str"}, "opt": {}},
	"ignore_evasion": {"req": {}, "opt": {}},
	"ignore_state": {"req": {"state": "str"}, "opt": {}},
	"heal_lost_hp": {"req": {"of": "str", "fraction": "num"}, "opt": {}},
}
const DAMAGE_KINDS: Array[String] = ["damage", "delayed_damage"]


# ---------- generic helpers ----------

static func is_int(v: Variant) -> bool:
	return typeof(v) == TYPE_INT or (typeof(v) == TYPE_FLOAT and v == floorf(v))


static func is_num(v: Variant) -> bool:
	return typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT


static func _is_id(v: Variant) -> bool:
	if typeof(v) != TYPE_STRING:
		return false
	var rx := RegEx.new()
	rx.compile(ID_REGEX)
	return rx.search(v) != null


static func _nonempty_str(v: Variant) -> bool:
	return typeof(v) == TYPE_STRING and not (v as String).strip_edges().is_empty()


static func _check_root(d: Variant, file: String, errs: PackedStringArray) -> bool:
	if typeof(d) != TYPE_DICTIONARY:
		errs.append("%s: la raíz debe ser un objeto JSON." % file)
		return false
	if not (d as Dictionary).has("schema"):
		errs.append("%s: falta el campo 'schema'." % file)
		return false
	if not is_int(d["schema"]) or int(d["schema"]) != SCHEMA_VERSION:
		errs.append("%s: versión de esquema no soportada (%s), se esperaba %d." % [file, str(d["schema"]), SCHEMA_VERSION])
		return false
	return true


## Checks that every key in `req` exists with the right kind and that no unknown keys exist.
static func _check_fields(o: Dictionary, req: Dictionary, opt: Dictionary, where: String, errs: PackedStringArray) -> void:
	for k: String in req:
		if not o.has(k):
			errs.append("%s: falta el campo obligatorio '%s'." % [where, k])
		elif not _type_ok(o[k], req[k]):
			errs.append("%s > %s: tipo incorrecto, se esperaba %s." % [where, k, req[k]])
	for k: String in opt:
		if o.has(k) and not _type_ok(o[k], opt[k]):
			errs.append("%s > %s: tipo incorrecto, se esperaba %s." % [where, k, opt[k]])
	for k: Variant in o:
		if not req.has(k) and not opt.has(k):
			errs.append("%s: campo desconocido '%s'." % [where, str(k)])


static func _type_ok(v: Variant, t: String) -> bool:
	match t:
		"str": return typeof(v) == TYPE_STRING
		"nestr": return _nonempty_str(v)
		"int": return is_int(v)
		"num": return is_num(v)
		"bool": return typeof(v) == TYPE_BOOL
		"arr": return typeof(v) == TYPE_ARRAY
		"obj": return typeof(v) == TYPE_DICTIONARY
		"any": return true
		"int_or_null": return v == null or is_int(v)
		"str_or_null": return v == null or typeof(v) == TYPE_STRING
		"num_or_str": return is_num(v) or typeof(v) == TYPE_STRING
	return false


## Validates id uniqueness and format over an array of objects. Returns objects that are dictionaries.
static func _check_ids(items: Variant, file: String, errs: PackedStringArray) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if typeof(items) != TYPE_ARRAY:
		errs.append("%s: la lista debe ser un array." % file)
		return out
	var seen: Dictionary = {}
	var i: int = 0
	for it: Variant in items:
		if typeof(it) != TYPE_DICTIONARY:
			errs.append("%s[%d]: debe ser un objeto." % [file, i])
		else:
			var o: Dictionary = it
			if not o.has("id") or not _is_id(o["id"]):
				errs.append("%s[%d]: 'id' ausente o no es snake_case." % [file, i])
			elif seen.has(o["id"]):
				errs.append("%s > %s: id duplicado." % [file, o["id"]])
			else:
				seen[o["id"]] = true
			out.append(o)
		i += 1
	return out


static func _idstr(o: Dictionary, file: String) -> String:
	return "%s > %s" % [file, str(o.get("id", "?"))]


# ---------- IPv4 helpers ----------

## Thin wrapper over IPv4.parse (kept for callers/tests): -1 if invalid.
static func ip_to_int(s: Variant) -> int:
	return IPv4.parse(s)


static func _class_block_ok(cls: String, ip: int) -> bool:
	match cls:
		"A": return ip == 0x0A000000
		"B": return (ip & 0xFFF00000) == 0xAC100000
		"C": return (ip & 0xFFFF0000) == 0xC0A80000
	return false


# ---------- type_chart ----------

static func validate_type_chart(d: Variant) -> PackedStringArray:
	var f: String = "type_chart.json"
	var errs := PackedStringArray()
	if not _check_root(d, f, errs):
		return errs
	var root: Dictionary = d
	_check_fields(root, {"types": "arr", "effectiveness": "obj"}, {"schema": "int"}, f, errs)
	var ids: Array[String] = []
	var layers: Array[int] = []
	if root.get("types") is Array:
		for o: Dictionary in _check_ids(root["types"], f + " > types", errs):
			var w: String = _idstr(o, f)
			_check_fields(o, {"id": "str", "layer": "int", "name_es": "nestr"}, {}, w, errs)
			if o.has("id"):
				if not TYPE_IDS.has(o["id"]):
					errs.append("%s: tipo desconocido (permitidos: %s)." % [w, ", ".join(TYPE_IDS)])
				ids.append(str(o["id"]))
			if is_int(o.get("layer")):
				var l: int = int(o["layer"])
				if not TYPE_LAYERS.has(l):
					errs.append("%s > layer: capa %d no permitida (1, 2, 3, 4 o 7)." % [w, l])
				elif layers.has(l):
					errs.append("%s > layer: capa %d repetida." % [w, l])
				layers.append(l)
		for t: String in TYPE_IDS:
			if not ids.has(t):
				errs.append("%s: falta el tipo '%s'." % [f, t])
	if root.get("effectiveness") is Dictionary:
		var eff: Dictionary = root["effectiveness"]
		for a: String in TYPE_IDS:
			if not eff.has(a) or typeof(eff[a]) != TYPE_DICTIONARY:
				errs.append("%s > effectiveness > %s: falta la fila." % [f, a])
				continue
			var row: Dictionary = eff[a]
			for b: String in TYPE_IDS:
				var w2: String = "%s > effectiveness > %s > %s" % [f, a, b]
				if not row.has(b):
					errs.append("%s: falta la celda." % w2)
				elif not is_num(row[b]) or not EFFECTIVENESS_VALUES.has(float(row[b])):
					errs.append("%s: valor %s no válido (solo 0.5, 1 o 2; nunca 0)." % [w2, str(row[b])])
				elif (a == "application" or b == "application") and float(row[b]) != 1.0:
					errs.append("%s: Aplicación debe ser neutral (1)." % w2)
			for k: Variant in row:
				if not TYPE_IDS.has(k):
					errs.append("%s > effectiveness > %s: clave extra '%s'." % [f, a, str(k)])
		for k: Variant in eff:
			if not TYPE_IDS.has(k):
				errs.append("%s > effectiveness: fila extra '%s'." % [f, str(k)])
	return errs


# ---------- balance ----------

static func validate_balance(d: Variant) -> PackedStringArray:
	var f: String = "balance.json"
	var errs := PackedStringArray()
	if not _check_root(d, f, errs):
		return errs
	var r: Dictionary = d
	_check_fields(r, {"stab": "num", "damage": "obj", "stat_stage": "obj", "stat_formula": "obj",
		"combat": "obj", "capture": "obj", "experience": "obj"}, {"schema": "int", "state_defaults": "obj"}, f, errs)
	if is_num(r.get("stab")) and float(r["stab"]) < 1.0:
		errs.append("%s > stab: debe ser >= 1." % f)
	if r.get("damage") is Dictionary:
		var dm: Dictionary = r["damage"]
		_check_fields(dm, {"level_mult": "int", "level_div": "int", "level_add": "int", "divisor": "int", "flat_add": "int"}, {}, f + " > damage", errs)
		for k: String in ["level_div", "divisor"]:
			if is_int(dm.get(k)) and int(dm[k]) <= 0:
				errs.append("%s > damage > %s: debe ser > 0." % [f, k])
	if r.get("stat_stage") is Dictionary:
		var ss: Dictionary = r["stat_stage"]
		_check_fields(ss, {"min": "int", "max": "int", "base": "int"}, {}, f + " > stat_stage", errs)
		if is_int(ss.get("min")) and is_int(ss.get("max")) and not (int(ss["min"]) < 0 and int(ss["max"]) > 0):
			errs.append("%s > stat_stage: se exige min < 0 < max." % f)
		if is_int(ss.get("base")) and int(ss["base"]) <= 0:
			errs.append("%s > stat_stage > base: debe ser > 0." % f)
	if r.get("stat_formula") is Dictionary:
		var sf: Dictionary = r["stat_formula"]
		_check_fields(sf, {"hp_level_add": "int", "other_add": "int", "base_div": "int"}, {}, f + " > stat_formula", errs)
		if is_int(sf.get("base_div")) and int(sf["base_div"]) <= 0:
			errs.append("%s > stat_formula > base_div: debe ser > 0." % f)
	if r.get("combat") is Dictionary:
		var c: Dictionary = r["combat"]
		_check_fields(c, {"max_moves": "int", "team_max": "int", "min_accuracy": "int", "ai_best_move_chance": "num"}, {}, f + " > combat", errs)
		if is_num(c.get("ai_best_move_chance")) and (float(c["ai_best_move_chance"]) < 0.0 or float(c["ai_best_move_chance"]) > 1.0):
			errs.append("%s > combat > ai_best_move_chance: debe estar entre 0 y 1." % f)
		if is_int(c.get("max_moves")) and (int(c["max_moves"]) < 1 or int(c["max_moves"]) > 8):
			errs.append("%s > combat > max_moves: debe estar entre 1 y 8." % f)
		if is_int(c.get("team_max")) and int(c["team_max"]) < 1:
			errs.append("%s > combat > team_max: debe ser >= 1." % f)
	if r.get("experience") is Dictionary:
		var ex: Dictionary = r["experience"]
		_check_fields(ex, {"win_per_foe_level": "int", "next_level_per_level": "int", "max_level": "int"}, {}, f + " > experience", errs)
		for k: String in ex:
			if is_int(ex[k]) and int(ex[k]) < 1:
				errs.append("%s > experience > %s: debe ser >= 1." % [f, k])
		if is_int(ex.get("max_level")) and int(ex["max_level"]) > 100:
			errs.append("%s > experience > max_level: debe ser <= 100." % f)
	if r.get("capture") is Dictionary:
		var cp: Dictionary = r["capture"]
		_check_fields(cp, {"apipa_failure_rate": "num", "dhcp_reservation_failure_rate": "num",
			"max_attempts_per_encounter": "int"}, {}, f + " > capture", errs)
		if is_int(cp.get("max_attempts_per_encounter")) and int(cp["max_attempts_per_encounter"]) < 1:
			errs.append("%s > capture > max_attempts_per_encounter: debe ser >= 1." % f)
		for k: String in cp:
			if k != "max_attempts_per_encounter" and is_num(cp[k]) and (float(cp[k]) < 0.0 or float(cp[k]) > 1.0):
				errs.append("%s > capture > %s: debe estar entre 0 y 1." % [f, k])
	return errs


# ---------- moves ----------

## `badge_ids` may be empty to skip the field_use.badge cross-reference.
static func validate_moves(d: Variant, type_ids: Array, badge_ids: Array = []) -> PackedStringArray:
	var f: String = "moves.json"
	var errs := PackedStringArray()
	if not _check_root(d, f, errs):
		return errs
	_check_fields(d, {"moves": "arr"}, {"schema": "int"}, f, errs)
	if not (d["moves"] is Array):
		return errs
	var items: Array[Dictionary] = _check_ids(d["moves"], f, errs)
	var move_ids: Array = []
	for o: Dictionary in items:
		move_ids.append(o.get("id"))
	for o: Dictionary in items:
		var w: String = _idstr(o, f)
		_check_fields(o, {"id": "str", "name": "nestr", "type": "str", "role": "str", "power": "int",
			"accuracy": "int_or_null", "uses": "int", "real_function": "nestr", "teaches": "nestr", "effects": "arr"},
			{"priority": "int", "port": "any", "affected_by": "arr", "encrypted": "bool", "sniffable": "bool",
			"is_metaphor": "nestr", "miss_text": "nestr", "field_use": "obj"}, w, errs)
		if typeof(o.get("type")) == TYPE_STRING and not type_ids.has(o["type"]):
			errs.append("%s > type: el tipo '%s' no existe en type_chart.json." % [w, o["type"]])
		if typeof(o.get("role")) == TYPE_STRING and not ROLES.has(o["role"]):
			errs.append("%s > role: valor '%s' no permitido." % [w, o["role"]])
		if is_int(o.get("power")) and (int(o["power"]) < 0 or int(o["power"]) > 200):
			errs.append("%s > power: debe estar entre 0 y 200." % w)
		if is_int(o.get("accuracy")) and (int(o["accuracy"]) < 1 or int(o["accuracy"]) > 100):
			errs.append("%s > accuracy: debe estar entre 1 y 100 (o null)." % w)
		if is_int(o.get("uses")) and (int(o["uses"]) < 1 or int(o["uses"]) > 40):
			errs.append("%s > uses: debe estar entre 1 y 40." % w)
		if is_int(o.get("priority")) and absi(int(o["priority"])) > 3:
			errs.append("%s > priority: debe estar entre -3 y 3." % w)
		if o.has("port") and o["port"] != null:
			var ports: Array = o["port"] if o["port"] is Array else [o["port"]]
			for p: Variant in ports:
				if not is_int(p) or int(p) < 1 or int(p) > 65535:
					errs.append("%s > port: %s no es un puerto válido (1-65535)." % [w, str(p)])
		if o.get("affected_by") is Array:
			for s: Variant in o["affected_by"]:
				if not STATES.has(s):
					errs.append("%s > affected_by: estado desconocido '%s'." % [w, str(s)])
		if o.get("encrypted", false) == true and o.get("sniffable", false) == true:
			errs.append("%s: un movimiento no puede ser 'encrypted' y 'sniffable' a la vez." % w)
		if o.get("field_use") is Dictionary:
			var fu: Dictionary = o["field_use"]
			_check_fields(fu, {"kind": "str", "badge": "str", "text": "nestr"}, {}, w + " > field_use", errs)
			if typeof(fu.get("kind")) == TYPE_STRING and not FIELD_USE_KINDS.has(fu["kind"]):
				errs.append("%s > field_use > kind: '%s' no permitido." % [w, fu["kind"]])
			if not badge_ids.is_empty() and typeof(fu.get("badge")) == TYPE_STRING and not badge_ids.has(fu["badge"]):
				errs.append("%s > field_use > badge: la insignia '%s' no existe en badges.json." % [w, fu["badge"]])
		if o.get("effects") is Array:
			_validate_effects(o, w, move_ids, errs)
	return errs


static func _validate_effects(m: Dictionary, w: String, move_ids: Array, errs: PackedStringArray) -> void:
	var effects: Array = m["effects"]
	if effects.is_empty():
		errs.append("%s > effects: debe haber al menos un efecto." % w)
	var has_damage: bool = false
	var has_reveal: bool = false
	var i: int = 0
	for e: Variant in effects:
		var ew: String = "%s > effects[%d]" % [w, i]
		i += 1
		if typeof(e) != TYPE_DICTIONARY:
			errs.append("%s: debe ser un objeto." % ew)
			continue
		var eo: Dictionary = e
		_check_fields(eo, {"kind": "str", "params": "obj"}, {"target": "str", "chance": "int"}, ew, errs)
		if typeof(eo.get("kind")) != TYPE_STRING:
			continue
		var kind: String = eo["kind"]
		if not EFFECTS.has(kind):
			errs.append("%s > kind: '%s' desconocido." % [ew, kind])
			continue
		if DAMAGE_KINDS.has(kind) or (kind == "two_turn_charge"):
			has_damage = true
		if kind == "reveal":
			has_reveal = true
		if eo.has("target") and not ["self", "foe"].has(eo["target"]):
			errs.append("%s > target: debe ser 'self' o 'foe'." % ew)
		if is_int(eo.get("chance")) and (int(eo["chance"]) < 0 or int(eo["chance"]) > 100):
			errs.append("%s > chance: debe estar entre 0 y 100." % ew)
		if eo.get("params") is Dictionary:
			var spec: Dictionary = EFFECTS[kind]
			_check_fields(eo["params"], spec["req"], spec["opt"], ew + " > params", errs)
			_check_effect_values(kind, eo["params"], ew + " > params", move_ids, errs)
	var role: Variant = m.get("role")
	var power: Variant = m.get("power")
	if is_int(power):
		if has_damage and int(power) <= 0:
			errs.append("%s > power: debe ser > 0 si hay un efecto de daño." % w)
		elif not has_damage and int(power) != 0:
			errs.append("%s > power: debe ser 0 si no hay efecto de daño." % w)
	if role == "attack" and not has_damage:
		errs.append("%s: un movimiento de rol 'attack' necesita un efecto de daño." % w)
	if role == "info" and not has_reveal:
		errs.append("%s: un movimiento de rol 'info' necesita un efecto 'reveal'." % w)


static func _check_effect_values(kind: String, p: Dictionary, w: String, move_ids: Array, errs: PackedStringArray) -> void:
	for k: String in ["turns", "delay_turns", "moves"]:
		if is_int(p.get(k)) and int(p[k]) < 1:
			errs.append("%s > %s: debe ser >= 1." % [w, k])
	if p.has("hits") and is_int(p["hits"]) and int(p["hits"]) < 1:
		errs.append("%s > hits: debe ser >= 1." % w)
	if typeof(p.get("state")) == TYPE_STRING:
		var allowed: Array = ["nat"] if kind in ["fails_against_state", "ignore_state"] else STATES.duplicate()
		if kind == "immune_to_state":
			allowed.append("negative")
		if not allowed.has(p["state"]):
			errs.append("%s > state: '%s' no permitido." % [w, p["state"]])
	match kind:
		"stat_stage":
			if typeof(p.get("stat")) == TYPE_STRING and not STATS.has(p["stat"]):
				errs.append("%s > stat: '%s' no permitido." % [w, p["stat"]])
			if is_int(p.get("stages")) and (int(p["stages"]) == 0 or absi(int(p["stages"])) > 6):
				errs.append("%s > stages: debe ser distinto de 0 y estar entre -6 y 6." % w)
		"reveal":
			var whats: Array = ["type", "hp", "moves", "weakness", "moves_of_layers"]
			if typeof(p.get("what")) == TYPE_STRING and not whats.has(p["what"]):
				errs.append("%s > what: '%s' no permitido." % [w, p["what"]])
			if p.has("layers") and p.get("what") != "moves_of_layers":
				errs.append("%s > layers: solo se admite con 'moves_of_layers'." % w)
		"reduce_damage":
			if is_num(p.get("multiplier")) and not (float(p["multiplier"]) > 0.0 and float(p["multiplier"]) < 1.0):
				errs.append("%s > multiplier: debe estar entre 0 y 1 (exclusivo)." % w)
			if not p.has("turns") and not p.has("hits"):
				errs.append("%s: hace falta 'turns' o 'hits'." % w)
		"heal_lost_hp":
			if is_num(p.get("fraction")) and not (float(p["fraction"]) > 0.0 and float(p["fraction"]) <= 1.0):
				errs.append("%s > fraction: debe estar entre 0 (exclusivo) y 1." % w)
			if p.get("of") != "last_turn_damage":
				errs.append("%s > of: solo se admite 'last_turn_damage'." % w)
		"block_move":
			if p.get("pick") != "seen_by_player":
				errs.append("%s > pick: solo se admite 'seen_by_player'." % w)
		"retry_last_if_missed":
			if p.get("except_moves") is Array:
				for mid: Variant in p["except_moves"]:
					if not move_ids.has(mid):
						errs.append("%s > except_moves: el movimiento '%s' no existe." % [w, str(mid)])


# ---------- creatures ----------

static func validate_creatures(d: Variant, move_ids: Array, type_ids: Array, max_moves: int) -> PackedStringArray:
	var f: String = "creatures.json"
	var errs := PackedStringArray()
	if not _check_root(d, f, errs):
		return errs
	_check_fields(d, {"creatures": "arr"}, {"schema": "int"}, f, errs)
	if not (d["creatures"] is Array):
		return errs
	for o: Dictionary in _check_ids(d["creatures"], f, errs):
		var w: String = _idstr(o, f)
		_check_fields(o, {"id": "str", "name": "nestr", "types": "arr", "region": "int", "rare": "bool",
			"base_stats": "obj", "learnset": "arr", "capture_requirement": "obj", "sprite": "obj",
			"description": "nestr"}, {"wild_levels": "arr"}, w, errs)
		if o.get("types") is Array:
			var ts: Array = o["types"]
			if ts.is_empty() or ts.size() > 2:
				errs.append("%s > types: debe tener 1 o 2 tipos." % w)
			for t: Variant in ts:
				if not type_ids.has(t):
					errs.append("%s > types: el tipo '%s' no existe en type_chart.json." % [w, str(t)])
			if ts.size() == 2 and ts[0] == ts[1]:
				errs.append("%s > types: tipos repetidos." % w)
		if is_int(o.get("region")) and (int(o["region"]) < 1 or int(o["region"]) > 4):
			errs.append("%s > region: debe estar entre 1 y 4." % w)
		if o.get("base_stats") is Dictionary:
			var bs: Dictionary = o["base_stats"]
			_check_fields(bs, {"hp": "int", "atk": "int", "def": "int", "spd": "int"}, {}, w + " > base_stats", errs)
			for k: Variant in bs:
				if is_int(bs[k]) and (int(bs[k]) < 1 or int(bs[k]) > 255):
					errs.append("%s > base_stats > %s: debe estar entre 1 y 255." % [w, str(k)])
		if o.get("wild_levels") is Array:
			var wl: Array = o["wild_levels"]
			if wl.size() != 2 or not is_int(wl[0]) or not is_int(wl[1]) \
					or int(wl[0]) < 1 or int(wl[1]) > 100 or int(wl[0]) > int(wl[1]):
				errs.append("%s > wild_levels: debe ser [min, max] con 1 <= min <= max <= 100." % w)
		if o.get("learnset") is Array:
			_validate_learnset(o["learnset"], w, move_ids, max_moves, errs)
		if o.get("sprite") is Dictionary:
			_check_fields(o["sprite"], {"front": "nestr"}, {"back": "str", "icon": "str"}, w + " > sprite", errs)
		if o.get("capture_requirement") is Dictionary:
			_validate_capture_req(o["capture_requirement"], w + " > capture_requirement", errs)
	return errs


static func _validate_learnset(ls: Array, w: String, move_ids: Array, max_moves: int, errs: PackedStringArray) -> void:
	var seen: Array = []
	var at_one: int = 0
	for e: Variant in ls:
		if typeof(e) != TYPE_DICTIONARY:
			errs.append("%s > learnset: cada entrada debe ser un objeto." % w)
			continue
		var eo: Dictionary = e
		_check_fields(eo, {"level": "int", "move": "str"}, {}, w + " > learnset", errs)
		if is_int(eo.get("level")):
			var lv: int = int(eo["level"])
			if lv < 1 or lv > 100:
				errs.append("%s > learnset: nivel %d fuera de 1-100." % [w, lv])
			if lv == 1:
				at_one += 1
		if typeof(eo.get("move")) == TYPE_STRING:
			if not move_ids.has(eo["move"]):
				errs.append("%s > learnset: el movimiento '%s' no existe en moves.json." % [w, eo["move"]])
			if seen.has(eo["move"]):
				errs.append("%s > learnset: el movimiento '%s' está duplicado." % [w, eo["move"]])
			seen.append(eo["move"])
	if at_one < 1:
		errs.append("%s > learnset: debe haber al menos un movimiento de nivel 1." % w)
	elif at_one > max_moves:
		errs.append("%s > learnset: más de %d movimientos de nivel 1." % [w, max_moves])


static func _validate_capture_req(cr: Dictionary, w: String, errs: PackedStringArray) -> void:
	match cr.get("kind"):
		"class":
			_check_fields(cr, {"kind": "str", "min_class": "str"}, {}, w, errs)
			if typeof(cr.get("min_class")) == TYPE_STRING and not CLASS_PREFIX.has(cr["min_class"]):
				errs.append("%s > min_class: debe ser C, B o A." % w)
		"subnet":
			_check_fields(cr, {"kind": "str", "network": "str", "prefix": "int"}, {}, w, errs)
			var ip: int = ip_to_int(cr.get("network"))
			if typeof(cr.get("network")) == TYPE_STRING and ip < 0:
				errs.append("%s > network: IPv4 no válida." % w)
			if is_int(cr.get("prefix")):
				var pf: int = int(cr["prefix"])
				if pf < 16 or pf > 30:
					errs.append("%s > prefix: debe estar entre 16 y 30." % w)
				elif ip >= 0:
					if (ip & IPv4.mask_int(pf)) != ip:
						errs.append("%s > network: no es dirección de red para /%d." % [w, pf])
					if not IPv4.is_private_rfc1918(ip):
						errs.append("%s > network: debe estar dentro de RFC 1918." % w)
		_:
			errs.append("%s > kind: debe ser 'class' o 'subnet'." % w)


# ---------- capture_networks ----------

## `balance` is the parsed balance.json, used to resolve "@balance.a.b" references.
static func validate_networks(d: Variant, balance: Dictionary) -> PackedStringArray:
	var f: String = "capture_networks.json"
	var errs := PackedStringArray()
	if not _check_root(d, f, errs):
		return errs
	_check_fields(d, {"networks": "arr"}, {"schema": "int"}, f, errs)
	if not (d["networks"] is Array):
		return errs
	var classes: Array = []
	var ranges: Array = []  # [id, ip, prefix]
	for o: Dictionary in _check_ids(d["networks"], f, errs):
		var w: String = _idstr(o, f)
		_check_fields(o, {"id": "str", "name": "nestr", "kind": "str", "class": "str_or_null", "network": "str_or_null",
			"prefix": "int_or_null", "gateway": "str_or_null", "region_unlocked": "int", "failure_rate": "num_or_str",
			"needs_router": "bool", "description": "nestr"}, {}, w, errs)
		var kind: Variant = o.get("kind")
		if typeof(kind) == TYPE_STRING and not NET_KINDS.has(kind):
			errs.append("%s > kind: '%s' no permitido." % [w, kind])
			continue
		if is_int(o.get("region_unlocked")) and (int(o["region_unlocked"]) < 1 or int(o["region_unlocked"]) > 4):
			errs.append("%s > region_unlocked: debe estar entre 1 y 4." % w)
		var rate: float = _resolve_rate(o.get("failure_rate"), balance, w, errs)
		if rate > 0.0 and kind != "apipa":
			errs.append("%s > failure_rate: solo 'apipa' puede fallar." % w)
		var cls: Variant = o.get("class")
		if (kind == "class") != (cls != null):
			errs.append("%s > class: solo las redes 'class' llevan clase (A, B o C)." % w)
		if kind == "dhcp_reservation":
			for k: String in ["network", "prefix", "gateway"]:
				if o.get(k) != null:
					errs.append("%s > %s: debe ser null en 'dhcp_reservation'." % [w, k])
			continue
		var ip: int = ip_to_int(o.get("network"))
		var pf: int = int(o["prefix"]) if is_int(o.get("prefix")) else -1
		if o.get("network") == null or o.get("prefix") == null:
			errs.append("%s: 'network' y 'prefix' no pueden ser null." % w)
			continue
		if ip < 0:
			errs.append("%s > network: IPv4 no válida ('%s')." % [w, str(o["network"])])
		if pf < 8 or pf > 30:
			errs.append("%s > prefix: debe estar entre 8 y 30." % w)
		if kind == "subnet" and pf >= 8 and pf < 16:
			errs.append("%s > prefix: en 'subnet' debe estar entre 16 y 30." % w)
		if ip < 0 or pf < 8 or pf > 30:
			continue
		if (ip & IPv4.mask_int(pf)) != ip:
			errs.append("%s > network: %s no es dirección de red para /%d." % [w, o["network"], pf])
		if kind == "apipa":
			if ip != ip_to_int("169.254.0.0") or pf != 16:
				errs.append("%s: APIPA debe ser exactamente 169.254.0.0/16." % w)
			if o.get("gateway") != null:
				errs.append("%s > gateway: debe ser null en 'apipa'." % w)
			continue
		if not IPv4.is_private_rfc1918(ip):
			errs.append("%s > network: debe estar dentro de RFC 1918." % w)
		if kind == "class":
			if CLASS_PREFIX.has(cls):
				if int(CLASS_PREFIX[cls]) != pf:
					errs.append("%s > prefix: la clase %s requiere /%d." % [w, cls, CLASS_PREFIX[cls]])
				if classes.has(cls):
					errs.append("%s > class: la clase %s ya está definida en otra red." % [w, cls])
				classes.append(cls)
				if not _class_block_ok(str(cls), ip):
					errs.append("%s > network: la clase %s privada debe estar en %s." % [w, cls, CLASS_BLOCK[cls]])
			elif cls != null:
				errs.append("%s > class: debe ser A, B o C." % w)
		var gw: int = ip_to_int(o.get("gateway"))
		if gw < 0:
			errs.append("%s > gateway: IPv4 no válida o ausente." % w)
		elif (gw & IPv4.mask_int(pf)) != ip:
			errs.append("%s > gateway: %s no pertenece a la red %s/%d." % [w, o["gateway"], o["network"], pf])
		elif gw != ip + 1:
			errs.append("%s > gateway: debe ser la primera IP útil (network+1)." % w)
		for r: Array in ranges:
			var m: int = IPv4.mask_int(mini(pf, int(r[2])))
			if (ip & m) == (int(r[1]) & m):
				errs.append("%s: se solapa con la red '%s'." % [w, r[0]])
		ranges.append([o.get("id"), ip, pf])
	return errs


## Returns the numeric failure rate (0 if invalid); appends errors for bad refs/ranges.
static func resolve_failure_rate(v: Variant, balance: Dictionary) -> float:
	if typeof(v) == TYPE_STRING and (v as String).begins_with("@balance."):
		var cur: Variant = balance
		for key: String in (v as String).trim_prefix("@balance.").split("."):
			if typeof(cur) == TYPE_DICTIONARY and (cur as Dictionary).has(key):
				cur = cur[key]
			else:
				return -1.0
		return float(cur) if is_num(cur) else -1.0
	return float(v) if is_num(v) else -1.0


static func _resolve_rate(v: Variant, balance: Dictionary, w: String, errs: PackedStringArray) -> float:
	if typeof(v) == TYPE_STRING and not (v as String).begins_with("@balance."):
		errs.append("%s > failure_rate: texto no válido, solo se admite '@balance.<ruta>'." % w)
		return 0.0
	if typeof(v) != TYPE_STRING and not is_num(v):
		return 0.0  # type error already reported by _check_fields
	var r: float = resolve_failure_rate(v, balance)
	if r < 0.0:
		errs.append("%s > failure_rate: la referencia '%s' no se resuelve a un número." % [w, str(v)])
		return 0.0
	if r > 1.0:
		errs.append("%s > failure_rate: debe estar entre 0 y 1." % w)
	return r


# ---------- badges / topics ----------

static func validate_badges(d: Variant) -> PackedStringArray:
	return _validate_simple_list(d, "badges.json", "badges", ["gym"])


static func validate_topics(d: Variant) -> PackedStringArray:
	return _validate_simple_list(d, "topics.json", "topics", [])


static func _validate_simple_list(d: Variant, f: String, key: String, extra: Array) -> PackedStringArray:
	var errs := PackedStringArray()
	if not _check_root(d, f, errs):
		return errs
	_check_fields(d, {key: "arr"}, {"schema": "int"}, f, errs)
	if not (d[key] is Array):
		return errs
	var req: Dictionary = {"id": "str", "name_es": "nestr"}
	for x: String in extra:
		req[x] = "nestr"
	for o: Dictionary in _check_ids(d[key], f, errs):
		_check_fields(o, req, {}, _idstr(o, f), errs)
	return errs


# ---------- zones / dialogues / feedback ----------

## `file` is only used in messages (e.g. "zones/pueblo_bus.json").
static func validate_zones(d: Variant, file: String, species_ids: Array) -> PackedStringArray:
	var errs := PackedStringArray()
	if not _check_root(d, file, errs):
		return errs
	_check_fields(d, {"zones": "arr"}, {"schema": "int"}, file, errs)
	if not (d["zones"] is Array):
		return errs
	var seen: Dictionary = {}
	var i: int = 0
	for it: Variant in d["zones"]:
		var w: String = "%s[%d]" % [file, i]
		i += 1
		if not (it is Dictionary):
			errs.append("%s: debe ser un objeto." % w)
			continue
		var z: Dictionary = it
		if not _is_id(z.get("zone_id")):
			errs.append("%s: 'zone_id' ausente o no es snake_case." % w)
		else:
			w = "%s > %s" % [file, z["zone_id"]]
			if seen.has(z["zone_id"]):
				errs.append("%s: zone_id duplicado." % w)
			seen[z["zone_id"]] = true
		_check_fields(z, {"zone_id": "str", "encounter_rate": "num", "entries": "arr"}, {"environment": "obj"}, w, errs)
		if is_num(z.get("encounter_rate")) and (float(z["encounter_rate"]) < 0.0 or float(z["encounter_rate"]) > 1.0):
			errs.append("%s > encounter_rate: debe estar entre 0 y 1." % w)
		if z.get("entries") is Array:
			if (z["entries"] as Array).is_empty():
				errs.append("%s > entries: no puede estar vacío." % w)
			for e: Variant in z["entries"]:
				if not (e is Dictionary):
					errs.append("%s > entries: cada entrada debe ser un objeto." % w)
					continue
				_check_fields(e, {"species": "str", "weight": "num"}, {}, w + " > entries", errs)
				if typeof(e.get("species")) == TYPE_STRING and not species_ids.has(e["species"]):
					errs.append("%s > entries: la especie '%s' no existe en creatures.json." % [w, e["species"]])
				if is_num(e.get("weight")) and float(e["weight"]) <= 0.0:
					errs.append("%s > entries > weight: debe ser > 0." % w)
	return errs


static func validate_dialogue(d: Variant, file: String) -> PackedStringArray:
	var errs := PackedStringArray()
	if not _check_root(d, file, errs):
		return errs
	_check_fields(d, {"id": "str", "lines": "arr"}, {"schema": "int", "speaker": "str"}, file, errs)
	if d.get("id") is String and not _is_id(d["id"]):
		errs.append("%s > id: no es snake_case." % file)
	if d.get("lines") is Array:
		if (d["lines"] as Array).is_empty():
			errs.append("%s > lines: no puede estar vacío." % file)
		for l: Variant in d["lines"]:
			if not _nonempty_str(l):
				errs.append("%s > lines: cada línea debe ser un texto no vacío." % file)
	return errs


static func validate_feedback(d: Variant, required_keys: Array) -> PackedStringArray:
	var f: String = "dialogues/capture_feedback.json"
	var errs := PackedStringArray()
	if not _check_root(d, f, errs):
		return errs
	_check_fields(d, {"feedback": "obj"}, {"schema": "int"}, f, errs)
	if d.get("feedback") is Dictionary:
		var fb: Dictionary = d["feedback"]
		for k: String in required_keys:
			if not _nonempty_str(fb.get(k)):
				errs.append("%s > feedback: falta el texto de '%s'." % [f, k])
	return errs


static func validate_battle_text(d: Variant, required_keys: Array) -> PackedStringArray:
	var f: String = "battle_text.json"
	var errs := PackedStringArray()
	if not _check_root(d, f, errs):
		return errs
	_check_fields(d, {"text": "obj", "stats": "obj"}, {"schema": "int"}, f, errs)
	for pair: Array in [["text", required_keys], ["stats", STATS]]:
		if d.get(pair[0]) is Dictionary:
			for k: String in pair[1]:
				if not _nonempty_str(d[pair[0]].get(k)):
					errs.append("%s > %s: falta el texto de '%s'." % [f, pair[0], k])
	return errs


# ---------- gyms ----------

static func validate_gyms(d: Variant, puzzle_ids: Array, badge_ids: Array, topic_ids: Array, species_ids: Array) -> PackedStringArray:
	var f: String = "gyms.json"
	var errs := PackedStringArray()
	if not _check_root(d, f, errs):
		return errs
	_check_fields(d, {"gyms": "arr"}, {"schema": "int"}, f, errs)
	if not (d["gyms"] is Array):
		return errs
	for g: Dictionary in _check_ids(d["gyms"], f, errs):
		var w: String = _idstr(g, f)
		_check_fields(g, {"id": "str", "name_es": "nestr", "puzzle": "str", "topic": "str", "badge": "str",
			"leader": "obj", "technician": "obj"}, {"environment": "obj"}, w, errs)
		for ref: Array in [["puzzle", puzzle_ids], ["badge", badge_ids], ["topic", topic_ids]]:
			if g.has(ref[0]) and not (ref[1] as Array).has(g[ref[0]]):
				errs.append("%s > %s: '%s' no existe." % [w, ref[0], str(g[ref[0]])])
		if g.get("environment") is Dictionary:
			for c: Variant in g["environment"].get("conditions", []):
				if c != "interference":
					errs.append("%s > environment: condición desconocida '%s'." % [w, str(c)])
		if g.get("technician") is Dictionary:
			_check_fields(g["technician"], {"name": "nestr", "broken": "arr", "fixed": "arr"}, {}, w + " > technician", errs)
		if g.get("leader") is Dictionary:
			var l: Dictionary = g["leader"]
			_check_fields(l, {"name": "nestr", "team": "arr", "intro": "arr", "win": "arr", "after": "arr"}, {}, w + " > leader", errs)
			if l.get("team") is Array:
				if (l["team"] as Array).is_empty():
					errs.append("%s > leader > team: no puede estar vacío." % w)
				for m: Variant in l["team"]:
					if not (m is Dictionary) or not species_ids.has(m.get("species")) or not is_int(m.get("level")) \
							or int(m["level"]) < 1 or int(m["level"]) > 100:
						errs.append("%s > leader > team: criatura o nivel no válidos: %s." % [w, str(m)])
	return errs


static func validate_puzzle(d: Variant, file: String) -> PackedStringArray:
	var errs := PackedStringArray()
	if not _check_root(d, file, errs):
		return errs
	_check_fields(d, {"id": "str", "network": "str", "used_wires": "arr", "devices": "arr", "runs": "arr",
		"cables": "arr", "spares": "arr", "faults": "arr"}, {"schema": "int"}, file, errs)
	if not errs.is_empty():
		return errs
	var prefix: String = (d["network"] as String).get_slice("/", 1)
	if ip_to_int((d["network"] as String).get_slice("/", 0)) < 0 or not prefix.is_valid_int() or not IPv4.is_valid_prefix(int(prefix)):
		errs.append("%s > network: '%s' no es una red CIDR válida." % [file, d["network"]])
	var ports: Array = []
	var device_ids: Array = []
	for o: Dictionary in _check_ids(d["devices"], file, errs):
		_check_fields(o, {"id": "str", "name": "nestr", "kind": "str", "ports": "arr"}, {"ip": "str"}, file + " > devices", errs)
		if not ["pc", "server", "switch"].has(o.get("kind")):
			errs.append("%s > devices > %s: kind desconocido." % [file, str(o.get("id"))])
		if o.get("kind") != "switch" and ip_to_int(o.get("ip", "")) < 0:
			errs.append("%s > devices > %s: necesita una IP válida." % [file, str(o.get("id"))])
		device_ids.append(o.get("id"))
		if o.get("ports") is Array:
			ports.append_array(o["ports"])
	for r: Variant in d["runs"]:
		if not (r is Array) or (r as Array).size() != 2:
			errs.append("%s > runs: cada tramo une dos puntos." % file)
		else:
			ports.append_array(r)
	for i: int in ports.size():
		if ports.find(ports[i]) != i:
			errs.append("%s: el punto de conexión '%s' está repetido." % [file, str(ports[i])])
	var cable_ids: Array = []
	for o: Dictionary in _check_ids((d["cables"] as Array) + (d["spares"] as Array), file, errs):
		_check_fields(o, {"id": "str", "name": "nestr"}, {"a": "str", "b": "str", "broken": "arr"}, file + " > cables", errs)
		cable_ids.append(o.get("id"))
		for end: String in ["a", "b"]:
			if o.has(end) and not ports.has(o[end]):
				errs.append("%s > cables > %s: el punto '%s' no existe." % [file, str(o.get("id")), str(o[end])])
	if (d["faults"] as Array).is_empty():
		errs.append("%s > faults: hace falta al menos una avería." % file)
	for o: Dictionary in _check_ids(d["faults"], file, errs):
		var w: String = "%s > faults > %s" % [file, str(o.get("id"))]
		_check_fields(o, {"id": "str", "title": "nestr", "intro": "nestr", "changes": "arr", "hints": "arr", "learned": "nestr"},
			{"spares": "bool", "reward_tool": "str"}, w, errs)
		if o.get("hints") is Array and (o["hints"] as Array).is_empty():
			errs.append("%s > hints: hace falta al menos una pista." % w)
		if not (o.get("changes") is Array):
			continue
		for ch: Variant in o["changes"]:
			var ok: bool = ch is Dictionary
			if ok and ch.has("device"):
				ok = device_ids.has(ch["device"]) and ch.get("powered") is bool
			elif ok:
				ok = cable_ids.has(ch.get("cable")) and (ch.get("broken") is Array
					or (["a", "b"].has(ch.get("end")) and ch.has("plug") and (ch["plug"] == null or ports.has(ch["plug"]))))
			if not ok:
				errs.append("%s > changes: cambio no válido: %s." % [w, str(ch)])
	return errs


static func validate_credits(d: Variant) -> PackedStringArray:
	var f: String = "credits.json"
	var errs := PackedStringArray()
	if not _check_root(d, f, errs):
		return errs
	_check_fields(d, {"sections": "arr"}, {"schema": "int"}, f, errs)
	if d["sections"] is Array:
		for s: Variant in d["sections"]:
			if s is Dictionary:
				_check_fields(s, {"title": "nestr", "lines": "arr"}, {}, f, errs)
			else:
				errs.append("%s > sections: cada sección debe ser un objeto." % f)
	return errs
