class_name PuzzleScreen
extends CanvasLayer
## Diagnosis puzzle of a gym: a diagram of the network, tools and actions.
## What works and what does not is computed by Cabling; this only draws it and sends actions.

signal closed
signal fault_fixed

const COLUMN_X: Dictionary = {"pc": 150.0, "r": 360.0, "p": 640.0, "sw": 900.0, "srv": 1130.0}
const TOP: float = 100.0
const ROW: float = 88.0
const SWITCH_TOP: float = 84.0
const SWITCH_ROW: float = 40.0
const WALL_X: float = 500.0
const TESTER: String = "tool_cable_tester"
const END_NAMES: Dictionary = {"a": "un extremo", "b": "el otro extremo"}

var _gym_id: String = ""
var _puzzle: Dictionary = {}
var _net: Cabling
var _selected: String = ""   # device or cable id
var _hint_step: int = 0
var _solved: bool = false
var _board: Control
var _title: Label
var _panel_title: Label
var _panel_text: Label
var _actions: HFlowContainer
var _ping: IpInput
var _log: Label
var _log_scroll: ScrollContainer
var _hint_button: Button


func _ready() -> void:
	layer = 18
	var bg := ColorRect.new()
	bg.color = Color(0.08, 0.1, 0.16)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	_board = Control.new()
	_board.size = Vector2(1280, 460)
	_board.draw.connect(_draw_board)
	add_child(_board)
	_title = UiUtil.make_label("", 22, Color(1.0, 0.85, 0.4))
	_title.position = Vector2(20, 10)
	add_child(_title)
	_hint_button = UiUtil.make_button("Pedir pista", 16)
	_hint_button.position = Vector2(1060, 8)
	_hint_button.pressed.connect(_give_hint)
	add_child(_hint_button)
	var leave: Button = UiUtil.make_button("Salir", 16)
	leave.position = Vector2(1200, 8)
	leave.pressed.connect(func() -> void:
		visible = false
		closed.emit())
	add_child(leave)
	var left: PanelContainer = UiUtil.make_panel()
	left.position = Vector2(20, 470)
	left.size = Vector2(610, 236)
	add_child(left)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	left.add_child(v)
	_panel_title = UiUtil.make_label("", 19, Color(0.7, 0.8, 1.0))
	v.add_child(_panel_title)
	_panel_text = UiUtil.make_label("", 16)
	_panel_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_panel_text.custom_minimum_size = Vector2(580, 0)
	v.add_child(_panel_text)
	_ping = IpInput.new()
	_ping.set_button_text("Hacer ping")
	_ping.submitted.connect(_do_ping)
	v.add_child(_ping)
	_actions = HFlowContainer.new()
	_actions.add_theme_constant_override("h_separation", 8)
	_actions.add_theme_constant_override("v_separation", 6)
	v.add_child(_actions)
	var right: PanelContainer = UiUtil.make_panel(Color(0.04, 0.05, 0.08))
	right.position = Vector2(645, 470)
	right.size = Vector2(615, 236)
	add_child(right)
	_log_scroll = ScrollContainer.new()
	_log_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(_log_scroll)
	_log = UiUtil.make_label("", 16, Color(0.8, 0.95, 0.85))
	_log.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_log.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_log_scroll.add_child(_log)
	visible = false


func open(gym_id: String) -> void:
	_gym_id = gym_id
	_puzzle = DataLoader.puzzles[DataLoader.gyms[gym_id]["puzzle"]]
	_start_fault()
	visible = true


func _fault() -> Dictionary:
	return _puzzle["faults"][GameState.gym_progress(_gym_id)]


func _start_fault() -> void:
	_net = Cabling.new(_puzzle, GameState.gym_progress(_gym_id))
	_solved = false
	_selected = ""
	_hint_step = 0
	_hint_button.disabled = false
	_title.text = _fault()["title"]
	_log.text = ""
	_say(_fault()["intro"])
	_refresh()


func _say(text: String) -> void:
	_log.text += ("\n\n" if not _log.text.is_empty() else "") + text
	await get_tree().process_frame
	await get_tree().process_frame
	_log_scroll.scroll_vertical = int(_log_scroll.get_v_scroll_bar().max_value)


func _give_hint() -> void:
	var hints: Array = _fault()["hints"]
	_say("Técnico: " + str(hints[mini(_hint_step, hints.size() - 1)]))
	_hint_step += 1


# ---------- board ----------

static func port_pos(port: String) -> Vector2:
	var kind: String = Cabling.kind_of(port)
	var n: int = int(port.trim_prefix(kind))
	if kind == "sw":
		return Vector2(COLUMN_X[kind], SWITCH_TOP + SWITCH_ROW * (n - 1))
	if kind == "srv":
		return Vector2(COLUMN_X[kind], SWITCH_TOP + SWITCH_ROW * 7)
	return Vector2(COLUMN_X[kind], TOP + ROW * (n - 1))


func _cable_points(c: Dictionary) -> Array[Vector2]:
	var a: Vector2 = port_pos(c["last_a"] if str(c["a"]).is_empty() else c["a"])
	var b: Vector2 = port_pos(c["last_b"] if str(c["b"]).is_empty() else c["b"])
	# a loose end hangs away from its port
	var pull: Vector2 = (b - a).normalized() * 45.0
	return [a + pull + Vector2(0, 22) if str(c["a"]).is_empty() else a, b - pull + Vector2(0, 22) if str(c["b"]).is_empty() else b]


func _draw_board() -> void:
	if _net == null:
		return
	var font: Font = ThemeDB.fallback_font
	_board.draw_line(Vector2(WALL_X, 50), Vector2(WALL_X, 415), Color(0.35, 0.3, 0.3), 10.0)
	_board.draw_string(font, Vector2(210, 66), "AULA", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.5, 0.55, 0.7))
	_board.draw_string(font, Vector2(690, 66), "ARMARIO DE RED", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.5, 0.55, 0.7))
	_board.draw_string(font, Vector2(605, 66), "Panel", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.7, 0.75, 0.85))
	_board.draw_string(font, Vector2(325, 66), "Rosetas", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.7, 0.75, 0.85))
	_board.draw_rect(Rect2(COLUMN_X["sw"] - 18, SWITCH_TOP - 20, 110, SWITCH_ROW * 8), Color(0.16, 0.2, 0.3))
	_board.draw_rect(Rect2(COLUMN_X["p"] - 18, TOP - 26, 36, ROW * 3 + 52), Color(0.16, 0.2, 0.3))
	for run: Array in _puzzle["runs"]:
		_board.draw_dashed_line(port_pos(run[0]), port_pos(run[1]), Color(0.5, 0.5, 0.55), 3.0, 8.0)
	for port: String in _net.ports():
		var p: Vector2 = port_pos(port)
		_board.draw_rect(Rect2(p - Vector2(9, 9), Vector2(18, 18)), Color(0.03, 0.03, 0.05))
		_board.draw_rect(Rect2(p - Vector2(9, 9), Vector2(18, 18)), Color(0.6, 0.65, 0.75), false, 2.0)
		var kind: String = Cabling.kind_of(port)
		if kind != "pc" and kind != "srv":
			_board.draw_string(font, p + (Vector2(14, 5) if kind == "sw" else Vector2(-9, -14)), port_name(port).trim_prefix("puerto "), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.85, 0.88, 0.95))
	for c: Dictionary in _net.cables.values():
		if c["box"]:
			continue
		var pts: Array[Vector2] = _cable_points(c)
		if c["id"] == _selected:
			_board.draw_line(pts[0], pts[1], Color(1.0, 0.85, 0.3), 10.0)
		_board.draw_line(pts[0], pts[1], Color(0.3, 0.55, 0.9), 5.0)
		for i: int in 2:
			var loose: bool = str(c[["a", "b"][i]]).is_empty()
			_board.draw_circle(pts[i], 7.0, Color(0.95, 0.55, 0.2) if loose else Color(0.3, 0.55, 0.9))


static func port_name(port: String) -> String:
	var kind: String = Cabling.kind_of(port)
	var n: String = port.trim_prefix(kind)
	return {"pc": "PC-" + n, "r": "R" + n, "p": "P" + n, "sw": "puerto " + n, "srv": "Servidor"}[kind]


func _refresh() -> void:
	for c: Node in _board.get_children():
		_board.remove_child(c)
		c.queue_free()
	for d: Dictionary in _net.devices.values():
		if d["kind"] == "switch":
			var at := Vector2(COLUMN_X["sw"] - 18, SWITCH_TOP - 20)
			_add_led(at + Vector2(118, 0), Led.State.OK if d["powered"] else Led.State.OFF)
			_add_button(str(d["name"]), d["id"], at + Vector2(150, -2), Vector2(90, 32))
			for p: String in d["ports"]:
				_add_led(port_pos(p) + Vector2(42, -14), Led.State.OK if _net.link_up(p) else Led.State.OFF)
			continue
		var port: String = d["ports"][0]
		var pos: Vector2 = port_pos(port)
		var led: Led.State = Led.State.OK if _net.link_up(port) else Led.State.OFF
		var text: String = "%s\n%s" % [d["name"], d["ip"]]
		if d["kind"] == "server":
			_add_button(text, d["id"], pos + Vector2(14, -26), Vector2(125, 50))
			_add_led(pos + Vector2(-14, -40), led)
		else:
			_add_button(text, d["id"], pos + Vector2(-140, -26), Vector2(125, 50))
			_add_led(pos + Vector2(-14, -40), led)
	var box_x: float = 170.0
	if not _net.box_cables().is_empty():
		var l: Label = UiUtil.make_label("Caja de repuestos:", 16, Color(0.7, 0.75, 0.85))
		l.position = Vector2(20, 428)
		_board.add_child(l)
	for c: Dictionary in _net.cables.values():
		if c["box"]:
			_add_button(_cable_label(c), c["id"], Vector2(box_x, 424), Vector2(150, 30))
			box_x += 190.0
		else:
			var pts: Array[Vector2] = _cable_points(c)
			_add_button(c["name"], c["id"], (pts[0] + pts[1]) / 2.0 - Vector2(24, 14), Vector2(48, 28))
	_board.queue_redraw()
	_refresh_panel()


func _cable_label(c: Dictionary) -> String:
	if not c["tested"]:
		return c["name"]
	return "%s (%s)" % [c["name"], "malo" if not _net.is_healthy(c["id"]) else "bueno"]


func _add_led(pos: Vector2, state: Led.State) -> void:
	var led := Led.new()
	led.state = state
	led.position = pos
	led.size = Vector2(28, 28)
	_board.add_child(led)


func _add_button(text: String, id: String, pos: Vector2, min_size: Vector2) -> void:
	var b: Button = UiUtil.make_button(text, 14)
	b.position = pos
	b.custom_minimum_size = min_size
	b.disabled = _solved
	if id == _selected:
		b.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	b.pressed.connect(func() -> void:
		_selected = id
		_refresh())
	_board.add_child(b)


# ---------- actions ----------

func _add_action(text: String, action: Callable) -> Button:
	var b: Button = UiUtil.make_button(text, 15)
	b.pressed.connect(action)
	_actions.add_child(b)
	return b


func _refresh_panel() -> void:
	for c: Node in _actions.get_children():
		_actions.remove_child(c)
		c.queue_free()
	_ping.visible = false
	if _solved:
		_panel_title.text = "¡Avería resuelta!"
		_panel_text.text = "Todos los PC llegan al servidor. " + str(_fault()["learned"])
		_add_action("Continuar", _finish_fault).grab_focus()
		return
	if _selected.is_empty():
		_panel_title.text = "¿Qué quieres mirar?"
		_panel_text.text = "Haz clic en un equipo o en un cable. LED verde con enlace: hay conexión física. LED gris con una X: no la hay."
		return
	if _net.devices.has(_selected):
		_show_device(_net.devices[_selected])
	else:
		_show_cable(_net.cables[_selected])


func _show_device(d: Dictionary) -> void:
	_panel_title.text = d["name"]
	match str(d["kind"]):
		"switch":
			_panel_text.text = "LED de alimentación: %s." % ("encendido" if d["powered"] else "apagado")
			_add_action("Apagar" if d["powered"] else "Encender", func() -> void:
				_net.set_power(d["id"], not d["powered"])
				_after_action("El switch está %s." % ("encendido" if d["powered"] else "apagado")))
		"pc":
			_panel_text.text = "IP %s. LED de enlace: %s.\nEscribe a qué IP quieres hacer ping desde aquí:" % [d["ip"], "encendido" if _net.link_up(d["ports"][0]) else "apagado"]
			_ping.visible = true
			_ping.focus_field()
		_:
			_panel_text.text = "IP %s. LED de enlace: %s. Es el equipo que abre la puerta." % [d["ip"], "encendido" if _net.link_up(d["ports"][0]) else "apagado"]


func _show_cable(c: Dictionary) -> void:
	_panel_title.text = "Cable " + _cable_label(c) if not c["box"] else _cable_label(c)
	if c["box"]:
		_panel_text.text = "Está en la caja. Para ponerlo, elige el cable que quieres sustituir."
	else:
		_panel_text.text = "Extremos: %s y %s." % [_end_text(c["a"]), _end_text(c["b"])]
		for end: String in ["a", "b"]:
			if not str(c[end]).is_empty():
				_add_action("Desconectar de " + port_name(c[end]), func() -> void:
					var from: String = port_name(c[end])
					_net.unplug(c["id"], end)
					_after_action("%s, desconectado de %s." % [c["name"], from]))
			else:
				for port: String in _net.free_ports(c["id"], end):
					_add_action("Conectar a " + port_name(port), func() -> void:
						_net.plug(c["id"], end, port)
						_after_action("%s, conectado a %s." % [c["name"], port_name(port)]))
		for spare: String in _net.box_cables():
			_add_action("Cambiar por " + _cable_label(_net.cables[spare]), _replace.bind(c["id"], spare))
	if GameState.has_tool(TESTER):
		var t: Button = _add_action("Medir con el tester", _test.bind(c["id"]))
		t.disabled = not _net.can_test(c["id"])
		if t.disabled:
			_panel_text.text += " Para medirlo hay que desconectarlo por los dos extremos."


func _end_text(port: String) -> String:
	return "suelto" if port.is_empty() else port_name(port)


func _test(cable_id: String) -> void:
	var wires: Array[bool] = _net.test_cable(cable_id)
	var marks: PackedStringArray = []
	for i: int in wires.size():
		marks.append("%d %s" % [i + 1, "OK" if wires[i] else "NO"])
	_after_action("Tester, %s:\n%s" % [_net.cables[cable_id]["name"], "   ".join(marks)])


func _replace(old_id: String, new_id: String) -> void:
	var needed: bool = _net.replace_cable(old_id, new_id)
	if not needed:
		GameState.record_needless_change(_gym_id)
	_selected = new_id
	_after_action("%s sustituye a %s." % [_net.cables[new_id]["name"], _net.cables[old_id]["name"]])


func _after_action(message: String) -> void:
	_say(message)
	if _net.is_solved():
		_solved = true
		_hint_button.disabled = true
	_refresh()


func _do_ping(ip_text: String) -> void:
	var ip: String = ip_text.strip_edges()
	if ip.is_empty():
		return
	var src: Dictionary = _net.devices[_selected]
	_say("%s> ping %s\n%s" % [src["name"], ip, ping_text(_net.ping(src["id"], ip), ip, src["ip"])])


## Same messages as the Windows command in Spanish.
static func ping_text(result: Cabling.Ping, ip: String, src_ip: String) -> String:
	match result:
		Cabling.Ping.REPLY:
			return "Respuesta desde %s: bytes=32 tiempo<1m TTL=128" % ip
		Cabling.Ping.NO_LINK, Cabling.Ping.OUTSIDE:
			return "PING: error en la transmisión. Error general."
		Cabling.Ping.UNREACHABLE:
			return "Respuesta desde %s: Host de destino inaccesible." % src_ip
		Cabling.Ping.NOT_A_HOST:
			return "(%s es la dirección de red o de broadcast, no un equipo)" % ip
	return "La solicitud de ping no pudo encontrar el host %s. Compruebe el nombre y vuelva a intentarlo." % ip


func _finish_fault() -> void:
	GameState.complete_fault(_gym_id)
	fault_fixed.emit()
	if GameState.gym_network_fixed(_gym_id):
		visible = false
		closed.emit()
	else:
		_start_fault()
