class_name BaseScreen
extends Control
## The player's house: network, Router, devices, team (6) and Server. Reads GameState and
## calls its operations; it contains no network rules.

signal exit_requested
signal practice_requested
signal stats_requested
signal save_menu_requested

const TEAM_SLOTS: int = 6

var _net_box: VBoxContainer
var _router_row: HBoxContainer
var _devices: VBoxContainer
var _team: VBoxContainer
var _storage: VBoxContainer
var _msg: Label
var _fix_panel: PanelContainer
var _fix_title: Label
var _fix_feedback: Label
var _fix_input: IpInput
var _fix_uid: String = ""
var _dirty: bool = false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.08, 0.1, 0.16)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 16)
	add_child(margin)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	margin.add_child(root)
	root.add_child(UiUtil.make_label("Tu casa: la base de red", 28, Color(1.0, 0.85, 0.4)))
	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 12)
	root.add_child(cols)
	# column 1: network + router + devices
	var c1 := VBoxContainer.new()
	c1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c1.size_flags_stretch_ratio = 1.3
	c1.add_theme_constant_override("separation", 8)
	cols.add_child(c1)
	var net_panel: PanelContainer = UiUtil.make_panel()
	_net_box = VBoxContainer.new()
	net_panel.add_child(_net_box)
	c1.add_child(net_panel)
	var dev_panel: PanelContainer = UiUtil.make_panel()
	dev_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var dv := VBoxContainer.new()
	dev_panel.add_child(dv)
	dv.add_child(UiUtil.make_label("Dispositivos (por IP)", 20, Color(0.7, 0.8, 1.0)))
	_router_row = HBoxContainer.new()
	dv.add_child(_router_row)
	var dscroll := ScrollContainer.new()
	dscroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dscroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_devices = VBoxContainer.new()
	_devices.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dscroll.add_child(_devices)
	dv.add_child(dscroll)
	c1.add_child(dev_panel)
	# column 2: team + storage
	var c2 := VBoxContainer.new()
	c2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c2.add_theme_constant_override("separation", 8)
	cols.add_child(c2)
	var team_panel: PanelContainer = UiUtil.make_panel()
	var tv := VBoxContainer.new()
	team_panel.add_child(tv)
	tv.add_child(UiUtil.make_label("Equipo (máx. %d)" % TEAM_SLOTS, 20, Color(0.7, 0.8, 1.0)))
	_team = VBoxContainer.new()
	tv.add_child(_team)
	c2.add_child(team_panel)
	var st_panel: PanelContainer = UiUtil.make_panel()
	st_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var sv := VBoxContainer.new()
	st_panel.add_child(sv)
	sv.add_child(UiUtil.make_label("Servidor", 20, Color(0.7, 0.8, 1.0)))
	var sscroll := ScrollContainer.new()
	sscroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sscroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_storage = VBoxContainer.new()
	_storage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sscroll.add_child(_storage)
	sv.add_child(sscroll)
	c2.add_child(st_panel)
	# bottom bar
	_msg = UiUtil.make_label("", 16, Color(0.95, 0.9, 0.7))
	root.add_child(_msg)
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 12)
	for spec: Array in [["Entrenar (localhost)", practice_requested], ["Estadísticas", stats_requested], ["Guardar / Exportar", save_menu_requested], ["Salir", exit_requested]]:
		var b: Button = UiUtil.make_button(spec[0], 18)
		var sig: Signal = spec[1]
		b.pressed.connect(func() -> void: sig.emit())
		bar.add_child(b)
	root.add_child(bar)
	_build_fix_panel()
	GameState.creature_status_changed.connect(func(_u: Variant) -> void: _queue_refresh())
	GameState.network_changed.connect(func(_n: Variant) -> void: _queue_refresh())
	GameState.network_exit_changed.connect(func(_n: Variant, _e: Variant) -> void: _queue_refresh())
	GameState.team_changed.connect(_queue_refresh)
	GameState.storage_changed.connect(_queue_refresh)
	visibility_changed.connect(func() -> void:
		if visible:
			_msg.text = ""
			_fix_panel.visible = false
			refresh())
	refresh()


func _build_fix_panel() -> void:
	_fix_panel = UiUtil.make_panel(Color(0.14, 0.12, 0.2, 0.99))
	_fix_panel.set_anchors_preset(Control.PRESET_CENTER)
	_fix_panel.offset_left = -320
	_fix_panel.offset_right = 320
	_fix_panel.offset_top = -120
	_fix_panel.offset_bottom = 120
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	_fix_panel.add_child(v)
	_fix_title = UiUtil.make_label("", 20, Color(1.0, 0.85, 0.4))
	v.add_child(_fix_title)
	_fix_input = IpInput.new()
	_fix_input.set_button_text("Cambiar IP")
	_fix_input.submitted.connect(_on_fix_submit)
	v.add_child(_fix_input)
	_fix_feedback = UiUtil.make_label("", 16, Color(0.95, 0.9, 0.7))
	_fix_feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_fix_feedback)
	var cancel: Button = UiUtil.make_button("Cerrar", 16)
	cancel.pressed.connect(func() -> void: _fix_panel.visible = false)
	v.add_child(cancel)
	_fix_panel.visible = false
	add_child(_fix_panel)


func _queue_refresh() -> void:
	if _dirty:
		return
	_dirty = true
	refresh.call_deferred()


func refresh() -> void:
	_dirty = false
	var view: Dictionary = GameState.get_network_view(GameState.active_network_id())
	var has_exit: bool = bool(view.get("has_exit", true))
	_refresh_network(view, has_exit)
	_refresh_devices(view)
	_refresh_team_storage(view, has_exit)


func _clear(c: Node) -> void:
	for ch: Node in c.get_children():
		c.remove_child(ch)
		ch.queue_free()


func _refresh_network(view: Dictionary, has_exit: bool) -> void:
	_clear(_net_box)
	_net_box.add_child(UiUtil.make_label("Red: %s" % view.get("name", ""), 20, Color(0.7, 0.8, 1.0)))
	var cidr: String = str(view.get("cidr", ""))
	_net_box.add_child(UiUtil.make_label("Dirección: %s" % cidr, 18))
	_net_box.add_child(UiUtil.make_label("Máscara: %s  (/%s)" % [view.get("mask", ""), cidr.get_slice("/", 1)], 18))
	_net_box.add_child(UiUtil.make_label("Puerta de enlace: %s" % view.get("gateway", ""), 18))
	var row := HBoxContainer.new()
	var led := Led.new()
	led.state = Led.State.OK if has_exit else Led.State.BLOCKED
	row.add_child(led)
	row.add_child(UiUtil.make_label("Con salida" if has_exit else "Sin salida", 18))
	_net_box.add_child(row)


func _refresh_devices(view: Dictionary) -> void:
	_clear(_router_row)
	var rs: String = str(view.get("router_status", "ok"))
	var rled := Led.new()
	rled.state = Led.State.OK if rs == "ok" else Led.State.WARN
	_router_row.add_child(rled)
	var rt: Label = UiUtil.make_label("Router   %s   %s" % [view.get("gateway", ""), "OK" if rs == "ok" else "conflicto"], 18)
	_router_row.add_child(rt)
	_clear(_devices)
	var all: Dictionary = {}  # uid -> creature dict
	for d: Variant in view.get("devices", []):
		var cd: Dictionary = d
		all[str(cd.get("uid", ""))] = cd
	for uid: String in GameState.team + GameState.storage:
		if not all.has(uid):
			var cr: Dictionary = GameState.get_creature(uid)
			if not cr.is_empty():
				all[uid] = cr
	var ready_list: Array = []
	var blocked_list: Array = []
	for cd: Dictionary in all.values():
		(blocked_list if str(cd.get("status", "ready")) == "blocked" else ready_list).append(cd)
	ready_list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return UiUtil.ip_key(str(a.get("ip", ""))) < UiUtil.ip_key(str(b.get("ip", ""))))
	for cd: Dictionary in ready_list + blocked_list:
		_devices.add_child(_device_row(cd))
	if all.is_empty():
		_devices.add_child(UiUtil.make_label("Aún no hay dispositivos conectados.", 16, Color(0.7, 0.75, 0.85)))


func _creature_icon(species: String) -> TextureRect:
	var t := TextureRect.new()
	t.texture = UiUtil.species_texture(species, "icon")
	t.custom_minimum_size = Vector2(28, 28)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	return t


func _device_row(cd: Dictionary) -> HBoxContainer:
	var blocked: bool = str(cd.get("status", "ready")) == "blocked"
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var led := Led.new()
	led.state = Led.State.BLOCKED if blocked else Led.State.OK
	row.add_child(led)
	row.add_child(_creature_icon(str(cd.get("species", ""))))
	var nm: Label = UiUtil.make_label("%s nv.%d" % [cd.get("name", ""), int(cd.get("level", 1))], 17)
	nm.custom_minimum_size = Vector2(150, 0)
	row.add_child(nm)
	var ip: Label = UiUtil.make_label(str(cd.get("ip", "")), 17, Color(0.6, 0.6, 0.65) if blocked else Color.WHITE)
	ip.custom_minimum_size = Vector2(130, 0)
	row.add_child(ip)
	if blocked:
		var why: Label = UiUtil.make_label("Bloqueada: " + UiUtil.reason_text(str(cd.get("reason", ""))), 16, Color(1.0, 0.5, 0.5))
		why.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(why)
		var fix: Button = UiUtil.make_button("Cambiar IP", 16)
		var uid: String = str(cd.get("uid", ""))
		fix.pressed.connect(func() -> void: _open_fix(uid))
		row.add_child(fix)
	else:
		row.add_child(UiUtil.make_label("Enlace", 16, Color(0.5, 0.9, 0.55)))
	return row


func _refresh_team_storage(view: Dictionary, has_exit: bool) -> void:
	_clear(_team)
	var reason: String = "" if has_exit else "Sin salida: el Router no responde"
	for i: int in range(TEAM_SLOTS):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		if i < GameState.team.size():
			var cd: Dictionary = GameState.get_creature(GameState.team[i])
			row.add_child(_creature_icon(str(cd.get("species", ""))))
			var nm: Label = UiUtil.make_label("%s nv.%d  %s" % [cd.get("name", ""), int(cd.get("level", 1)), cd.get("ip", "")], 17)
			nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(nm)
			var b: Button = UiUtil.make_button("Al Servidor", 15)
			b.disabled = not has_exit
			b.tooltip_text = reason
			var uid: String = GameState.team[i]
			b.pressed.connect(func() -> void: _move(uid, false))
			row.add_child(b)
		else:
			row.add_child(UiUtil.make_label("%d. (hueco libre)" % (i + 1), 17, Color(0.5, 0.55, 0.65)))
		_team.add_child(row)
	_clear(_storage)
	if not has_exit:
		_storage.add_child(UiUtil.make_label(reason, 16, Color(1.0, 0.6, 0.4)))
	var full: bool = GameState.team.size() >= TEAM_SLOTS
	for uid: String in GameState.storage:
		var cd: Dictionary = GameState.get_creature(uid)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		row.add_child(_creature_icon(str(cd.get("species", ""))))
		var nm: Label = UiUtil.make_label("%s nv.%d  %s" % [cd.get("name", ""), int(cd.get("level", 1)), cd.get("ip", "")], 17)
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(nm)
		var b: Button = UiUtil.make_button("Al equipo", 15)
		b.disabled = (not has_exit) or full
		b.tooltip_text = reason if not has_exit else ("Equipo lleno" if full else "")
		b.pressed.connect(func() -> void: _move(uid, true))
		row.add_child(b)
		_storage.add_child(row)
	if GameState.storage.is_empty() and has_exit:
		_storage.add_child(UiUtil.make_label("El Servidor está vacío.", 16, Color(0.7, 0.75, 0.85)))


func _move(uid: String, to_team: bool) -> void:
	var ok: bool = GameState.move_to_team(uid) if to_team else GameState.move_to_storage(uid)
	_msg.text = "" if ok else "No se ha podido mover: la red no tiene salida o el equipo está lleno."


func _open_fix(uid: String) -> void:
	_fix_uid = uid
	var cd: Dictionary = GameState.get_creature(uid)
	_fix_title.text = "%s: elige una IP nueva para la red %s" % [cd.get("name", ""), GameState.get_network_view(GameState.active_network_id()).get("cidr", "")]
	_fix_feedback.text = ""
	_fix_input.clear()
	_fix_panel.visible = true
	_fix_input.focus_field()


func _on_fix_submit(ip_text: String) -> void:
	var res: Dictionary = GameState.reassign_ip(_fix_uid, ip_text)
	_fix_feedback.text = str(res.get("message", ""))
	if str(res.get("result", "")) == "OK":
		_msg.text = str(res.get("message", ""))
		_fix_panel.visible = false
		refresh()
