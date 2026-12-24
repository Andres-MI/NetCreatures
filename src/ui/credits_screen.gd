class_name CreditsScreen
extends CanvasLayer
## Credits: assets (data/credits.json, built with tools/build_credits.py) and the engine licences.


func _ready() -> void:
	layer = 25
	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.07, 0.14)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 60
	v.offset_right = -60
	v.offset_top = 20
	v.offset_bottom = -20
	v.add_theme_constant_override("separation", 10)
	add_child(v)
	v.add_child(UiUtil.make_label("Créditos", 30, Color(1.0, 0.85, 0.4)))
	var text := RichTextLabel.new()
	text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	text.focus_mode = Control.FOCUS_ALL  # arrow keys scroll it
	text.selection_enabled = true
	text.add_theme_font_size_override("normal_font_size", 16)
	v.add_child(text)
	_fill(text)
	var close: Button = UiUtil.make_button("Volver", 20)
	close.pressed.connect(queue_free)
	v.add_child(close)
	text.grab_focus()


func _fill(text: RichTextLabel) -> void:
	for s: Dictionary in DataLoader.credits:
		_add_section(text, s["title"], "\n".join(PackedStringArray(s["lines"])))
	_add_section(text, "Motor del juego", "Hecho con Godot Engine (https://godotengine.org).\n\n" + Engine.get_license_text())
	var parts: PackedStringArray = []
	for c: Dictionary in Engine.get_copyright_info():
		for p: Dictionary in c["parts"]:
			parts.append("%s: %s. Licencia: %s" % [c["name"], "; ".join(PackedStringArray(p["copyright"])), p["license"]])
	_add_section(text, "Componentes de Godot Engine", "\n".join(parts))
	var licences: PackedStringArray = []
	var info: Dictionary = Engine.get_license_info()
	for id: String in info:
		licences.append("%s\n\n%s" % [id, info[id]])
	_add_section(text, "Textos de esas licencias", "\n\n".join(licences))


func _add_section(text: RichTextLabel, title: String, body: String) -> void:
	text.push_font_size(22)
	text.push_color(Color(0.7, 0.8, 1.0))
	text.add_text(title + "\n")
	text.pop()
	text.pop()
	text.add_text(body + "\n\n")
