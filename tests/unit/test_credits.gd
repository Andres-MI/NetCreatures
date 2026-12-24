extends GutTest


func test_every_tuxemon_sprite_in_use_is_credited() -> void:
	var all: String = JSON.stringify(DataLoader.credits)
	for c: Dictionary in DataLoader.creatures.values():
		assert_string_contains(all, c["name"])
	for who: String in ["Jugador", "Profesor", "Vera", "técnico", "Vecina", "Vecino", "Core Set Pieces", "Core Indoor Floors"]:
		assert_string_contains(all, who)


func test_screen_shows_assets_and_engine() -> void:
	var screen := CreditsScreen.new()
	add_child_autofree(screen)
	var text: String = (screen.find_children("*", "RichTextLabel", true, false)[0] as RichTextLabel).get_parsed_text()
	assert_string_contains(text, "Kurt Stine")
	assert_string_contains(text, "Godot Engine contributors")
