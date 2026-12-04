class_name CaptureDialog
extends CanvasLayer
## Capture dialog for a wild creature. Shows the capture network and an IP field.
## All rules live in GameState.attempt_capture; this only presents the result.

signal closed(outcome: String)  # "connected", "blocked", "left", "fled"

var _species: String = ""
var _level: int = 1
var _done: bool = false
var _creature_rect: TextureRect
var _name_label: Label
var _led: Led
var _status: Label
var _net_label: Label
var _exit_label: Label
var _feedback: Label
var _ip: IpInput
var _leave: Button
var _continue: Button
var _outcome: String = "left"


func _ready() -> void:
	layer = 15
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var panel: PanelContainer = UiUtil.make_panel()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.custom_minimum_size = Vector2(820, 420)
	panel.offset_left = -410
	panel.offset_right = 410
	panel.offset_top = -230
	panel.offset_bottom = 230
	add_child(panel)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 24)
	panel.add_child(h)
	# left: creature
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(230, 0)
	h.add_child(left)
	_creature_rect = TextureRect.new()
	_creature_rect.custom_minimum_size = Vector2(192, 192)  # 64 px sprite x3
	_creature_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_creature_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	left.add_child(_creature_rect)
	_name_label = UiUtil.make_label("", 20)
	_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	left.add_child(_name_label)
	var led_row := HBoxContainer.new()
	led_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_led = Led.new()
	led_row.add_child(_led)
	_status = UiUtil.make_label("Sin enlace", 16)
	led_row.add_child(_status)
	left.add_child(led_row)
	# right: network + input
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 10)
	h.add_child(right)
	right.add_child(UiUtil.make_label("Una criatura salvaje no tiene red.", 20, Color(1.0, 0.85, 0.4)))
	_net_label = UiUtil.make_label("", 18)
	right.add_child(_net_label)
	_exit_label = UiUtil.make_label("", 16)
	right.add_child(_exit_label)
	right.add_child(UiUtil.make_label("Escribe la IP que le asignas:", 16))
	_ip = IpInput.new()
	_ip.submitted.connect(_on_submit)
	right.add_child(_ip)
	_feedback = UiUtil.make_label("", 18, Color(0.95, 0.9, 0.7))
	_feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_feedback.custom_minimum_size = Vector2(0, 70)
	right.add_child(_feedback)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 12)
	_leave = UiUtil.make_button("Dejarla", 18)
	_leave.pressed.connect(_on_leave)
	buttons.add_child(_leave)
	_continue = UiUtil.make_button("Continuar", 18)
	_continue.pressed.connect(_finish)
	_continue.visible = false
	buttons.add_child(_continue)
	right.add_child(buttons)
	visible = false


func open(species_id: String, level: int) -> void:
	_species = species_id
	_level = level
	_done = false
	_outcome = "left"
	GameState.start_encounter(species_id, level)
	var view: Dictionary = GameState.get_network_view(GameState.active_network_id())
	_creature_rect.texture = UiUtil.species_texture(species_id, "front")
	_name_label.text = "%s  (nv. %d)\nTipo: %s" % [UiUtil.species_name(species_id), level, UiUtil.type_names(species_id)]
	_led.state = Led.State.OFF
	_status.text = "Sin enlace"
	_net_label.text = "Red: %s\nMáscara: %s (%s)\nPuerta de enlace: %s" % [
		view.get("cidr", ""), view.get("mask", ""), str(view.get("cidr", "")).get_slice("/", 1).insert(0, "/"), view.get("gateway", "")]
	var has_exit: bool = bool(view.get("has_exit", true))
	_exit_label.text = "Salida: conectada al Router" if has_exit else "Sin salida: se quedará en la base"
	var can: Dictionary = GameState.can_capture_now()
	_feedback.text = ""
	_ip.clear()
	_ip.set_enabled(bool(can.get("ok", true)))
	if not bool(can.get("ok", true)):
		_feedback.text = str(can.get("reason", ""))
	_continue.visible = false
	_leave.visible = true
	visible = true
	_ip.focus_field()


func _on_submit(ip_text: String) -> void:
	if _done or not visible:
		return
	var res: Dictionary = GameState.attempt_capture(_species, _level, ip_text)
	var result: String = str(res.get("result", ""))
	_feedback.text = str(res.get("message", ""))
	match result:
		"OK":
			_led.state = Led.State.OK
			_status.text = "Conectada: " + ip_text.strip_edges()
			_end("connected")
		"IP_CONFLICT", "GATEWAY_CONFLICT":
			_led.state = Led.State.BLOCKED
			_status.text = "Bloqueada"
			_end("blocked")
		"NO_SPACE", "NOT_ALLOWED":
			_led.state = Led.State.OFF
			_status.text = "Sin enlace"
			_ip.set_enabled(false)
		_:
			_led.state = Led.State.OFF
			_status.text = "Sin enlace"
			_blink()
	if bool(res.get("fled", false)):
		_status.text = "Se ha ido"
		_end("fled")


func _blink() -> void:
	var tw: Tween = create_tween()
	tw.tween_property(_led, "modulate:a", 0.2, 0.1)
	tw.tween_property(_led, "modulate:a", 1.0, 0.1)
	tw.tween_property(_led, "modulate:a", 0.2, 0.1)
	tw.tween_property(_led, "modulate:a", 1.0, 0.1)


func _end(outcome: String) -> void:
	_done = true
	_outcome = outcome
	_ip.set_enabled(false)
	_leave.visible = false
	_continue.visible = true
	_continue.grab_focus()


func _on_leave() -> void:
	_outcome = "left"
	_finish()


func _finish() -> void:
	visible = false
	GameState.end_encounter()
	closed.emit(_outcome)
