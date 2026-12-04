class_name UiUtil
extends RefCounted
## Small static helpers shared by UI scripts (textures, labels, text).

const REASON_TEXT: Dictionary = {
	"ip_conflict": "IP duplicada",
	"gateway_conflict": "Usa la IP del Router",
}


static func species_texture(species_id: String, kind: String = "front") -> Texture2D:
	var path: String = DataLoader.get_sprite_path(species_id, kind)
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	return load(path) as Texture2D


static func species_name(species_id: String) -> String:
	return str(DataLoader.get_creature(species_id).get("name", species_id))


static func type_names(species_id: String) -> String:
	var names: PackedStringArray = []
	for t: Variant in DataLoader.get_creature(species_id).get("types", []):
		names.append(str(DataLoader.types.get(str(t), {}).get("name_es", t)))
	return ", ".join(names)


static func reason_text(reason: String) -> String:
	return str(REASON_TEXT.get(reason, reason))


## Sort key for dotted IPv4 text (invalid text sorts last).
static func ip_key(ip: String) -> int:
	var parts: PackedStringArray = ip.split(".")
	if parts.size() != 4:
		return 1 << 40
	var v: int = 0
	for p: String in parts:
		v = v * 256 + int(p)
	return v


static func make_label(text: String, size: int = 16, color: Color = Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


static func make_button(text: String, size: int = 16) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", size)
	b.custom_minimum_size = Vector2(0, 34)
	return b


static func make_panel(color: Color = Color(0.1, 0.12, 0.18, 0.96)) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(8)
	sb.set_border_width_all(2)
	sb.border_color = Color(0.35, 0.42, 0.6)
	sb.set_content_margin_all(12)
	p.add_theme_stylebox_override("panel", sb)
	return p
