class_name SaveMenu
extends CanvasLayer
## Export / import of the save. Export: file download (web) + NC1 code. Import: file or pasted
## code, validated by SaveManager.import_text; summary + confirmation before replacing anything.

signal closed
signal imported  # the import was confirmed and GameState replaced

var _tabs: TabContainer
var _code: TextEdit
var _export_msg: Label
var _paste: TextEdit
var _import_msg: Label
var _summary: Label
var _confirm: Button
var _js_callback: JavaScriptObject
var _file_dialog: FileDialog


func _ready() -> void:
	layer = 30
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.75)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var panel: PanelContainer = UiUtil.make_panel()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -440
	panel.offset_right = 440
	panel.offset_top = -300
	panel.offset_bottom = 300
	add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	panel.add_child(v)
	v.add_child(UiUtil.make_label("Guardar / Exportar", 26, Color(1.0, 0.85, 0.4)))
	_tabs = TabContainer.new()
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_tabs)
	_build_export_tab()
	_build_import_tab()
	var close: Button = UiUtil.make_button("Cerrar", 18)
	close.pressed.connect(close_menu)
	v.add_child(close)
	visible = false
	SaveManager.import_failed.connect(_on_import_failed)
	SaveManager.import_ready.connect(_on_import_ready)
	SaveManager.saved.connect(func() -> void:
		if visible:
			_export_msg.text = "Partida guardada en este navegador.")


func _build_export_tab() -> void:
	var t := VBoxContainer.new()
	t.name = "Exportar"
	t.add_theme_constant_override("separation", 8)
	_tabs.add_child(t)
	t.add_child(UiUtil.make_label("Descarga tu partida como archivo o copia el código para guardarlo donde quieras.", 16))
	var save: Button = UiUtil.make_button("Guardar ahora", 17)
	save.pressed.connect(func() -> void: SaveManager.save_now())
	t.add_child(save)
	var dl: Button = UiUtil.make_button("Descargar archivo", 17)
	dl.pressed.connect(_on_download)
	t.add_child(dl)
	_code = TextEdit.new()
	_code.editable = false
	_code.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_code.size_flags_vertical = Control.SIZE_EXPAND_FILL
	t.add_child(_code)
	var copy: Button = UiUtil.make_button("Copiar código", 17)
	copy.pressed.connect(_on_copy)
	t.add_child(copy)
	_export_msg = UiUtil.make_label("", 16, Color(0.6, 0.9, 0.6))
	t.add_child(_export_msg)


func _build_import_tab() -> void:
	var t := VBoxContainer.new()
	t.name = "Importar"
	t.add_theme_constant_override("separation", 8)
	_tabs.add_child(t)
	t.add_child(UiUtil.make_label("Elige un archivo de partida o pega un código NC1:...", 16))
	var pick: Button = UiUtil.make_button("Elegir archivo", 17)
	pick.pressed.connect(_on_pick_file)
	t.add_child(pick)
	_paste = TextEdit.new()
	_paste.placeholder_text = "Pega aquí el código NC1:..."
	_paste.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_paste.size_flags_vertical = Control.SIZE_EXPAND_FILL
	t.add_child(_paste)
	var imp: Button = UiUtil.make_button("Importar", 17)
	imp.pressed.connect(func() -> void: _try_import(_paste.text))
	t.add_child(imp)
	_import_msg = UiUtil.make_label("", 16, Color(1.0, 0.6, 0.5))
	_import_msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.add_child(_import_msg)
	_summary = UiUtil.make_label("", 18)
	t.add_child(_summary)
	_confirm = UiUtil.make_button("Confirmar: reemplazar mi partida actual", 17)
	_confirm.visible = false
	_confirm.pressed.connect(_on_confirm)
	t.add_child(_confirm)


## tab: 0 export, 1 import
func open_menu(tab: int = 0) -> void:
	_tabs.current_tab = tab
	_import_msg.text = ""
	_summary.text = ""
	_confirm.visible = false
	_export_msg.text = ""
	_code.text = SaveManager.export_code()
	visible = true


func close_menu() -> void:
	visible = false
	closed.emit()


func _on_download() -> void:
	var text: String = SaveManager.export_json()
	var date: String = Time.get_date_string_from_system()
	var pname: String = GameState.player_name.to_lower().validate_filename()
	if pname.is_empty():
		pname = "jugador"
	var fname: String = "netcreatures_%s_%s.json" % [pname, date]
	if OS.has_feature("web"):
		JavaScriptBridge.download_buffer(text.to_utf8_buffer(), fname, "application/json")
		_export_msg.text = "Archivo descargado: " + fname
	else:
		DirAccess.make_dir_recursive_absolute("user://exports")
		var f: FileAccess = FileAccess.open("user://exports/" + fname, FileAccess.WRITE)
		if f == null:
			_export_msg.text = "No se ha podido escribir el archivo."
			return
		f.store_string(text)
		_export_msg.text = "Archivo guardado en " + ProjectSettings.globalize_path("user://exports/" + fname)


func _on_copy() -> void:
	DisplayServer.clipboard_set(_code.text)
	if OS.has_feature("web"):
		JavaScriptBridge.get_interface("window").set("ncClip", _code.text)
		JavaScriptBridge.eval("navigator.clipboard && navigator.clipboard.writeText(window.ncClip)")
	_export_msg.text = "Código copiado."


func _on_pick_file() -> void:
	if OS.has_feature("web"):
		_js_callback = JavaScriptBridge.create_callback(_on_js_file_text)
		JavaScriptBridge.get_interface("window").set("ncOnText", _js_callback)
		JavaScriptBridge.eval("(function(){var i=document.createElement('input');i.type='file';i.accept='.json,.txt,.nc1';i.onchange=function(){var f=i.files[0];if(!f)return;var r=new FileReader();r.onload=function(){window.ncOnText(r.result);};r.readAsText(f);};i.click();})();")
		return
	if _file_dialog == null:
		_file_dialog = FileDialog.new()
		_file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
		_file_dialog.access = FileDialog.ACCESS_FILESYSTEM
		_file_dialog.filters = PackedStringArray(["*.json,*.txt ; Partida"])
		_file_dialog.size = Vector2i(700, 450)
		_file_dialog.file_selected.connect(func(p: String) -> void: _try_import(FileAccess.get_file_as_string(p)))
		add_child(_file_dialog)
	_file_dialog.popup_centered()


func _on_js_file_text(args: Array) -> void:
	if args.size() > 0:
		_paste.text = str(args[0]).substr(0, 4000)
		_try_import(str(args[0]))


func _try_import(text: String) -> void:
	_import_msg.text = ""
	_summary.text = ""
	_confirm.visible = false
	var res: Dictionary = SaveManager.import_text(text.strip_edges())
	if not bool(res.get("ok", false)):
		_on_import_failed(str(res.get("reason", "")))
	else:
		_on_import_ready(res.get("summary", {}))


func _on_import_failed(reason: String) -> void:
	_import_msg.text = "No se ha podido importar la partida (%s). Tu partida actual no se ha tocado." % reason
	_summary.text = ""
	_confirm.visible = false


func _on_import_ready(summary: Variant) -> void:
	var s: Dictionary = summary if summary is Dictionary else {}
	_import_msg.text = ""
	_summary.text = "Partida encontrada: %s\nInsignias: %s   Criaturas: %s" % [
		s.get("player_name", s.get("name", "?")), s.get("badges", 0), s.get("creatures", s.get("creature_count", 0))]
	_confirm.visible = true


func _on_confirm() -> void:
	if SaveManager.confirm_import():
		_confirm.visible = false
		_summary.text = "Partida importada."
		visible = false
		imported.emit()
	else:
		_import_msg.text = "No se ha podido aplicar la importación."
