class_name TownTileset
extends RefCounted
## Builds the town TileSet at runtime from the UNMODIFIED Tuxemon core tilesets
## (assets/tilesets/tuxemon/, CC-BY-SA 4.0). 16x16 tiles; the world node is scaled x3.
## Atlas tiles are created lazily with `ensure()` so only used tiles exist.

const DIR: String = "res://assets/tilesets/tuxemon/"
const CITY: int = 0       # core_city_and_country.png: grass, tall grass, fences
const OUTDOOR: int = 1    # core_outdoor.png: dirt
const NATURE: int = 2     # core_outdoor_nature.png: trees, flowers
const BUILDINGS: int = 3  # core_buildings.png: houses
const SOURCES: Array[String] = [
	DIR + "core_city_and_country.png",
	DIR + "core_outdoor.png",
	DIR + "core_outdoor_nature.png",
	DIR + "core_buildings.png",
]
const TILE: int = 16


static func build() -> TileSet:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(TILE, TILE)
	for i: int in range(SOURCES.size()):
		var atlas := TileSetAtlasSource.new()
		atlas.texture = load(SOURCES[i]) as Texture2D
		atlas.texture_region_size = Vector2i(TILE, TILE)
		ts.add_source(atlas, i)
	return ts


static func ensure(ts: TileSet, source: int, coords: Vector2i) -> void:
	var atlas: TileSetAtlasSource = ts.get_source(source) as TileSetAtlasSource
	if not atlas.has_tile(coords):
		atlas.create_tile(coords)
