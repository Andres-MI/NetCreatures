class_name TownTileset
extends RefCounted
## Builds the town TileSet at runtime from the UNMODIFIED CreativaStudio PNGs
## (assets/tilesets/extracted/) plus our own tall-grass tile. 48x48 tiles.

const DIR: String = "res://assets/tilesets/extracted/"
const GRASS_TALL: String = "res://assets/art/placeholder/grass_tall.png"

## name -> [source_path, atlas coords]. Sources are created in the order of SOURCES.
const SOURCES: Array[String] = [
	DIR + "CGS_Urban_A2.png",
	DIR + "CGS_Rural_A5.png",
	DIR + "CGS_RuralB.png",
	DIR + "CGS_RuralCSpr.png",
	GRASS_TALL,
]
const TILES: Dictionary = {
	"grass": [0, Vector2i(0, 0)],
	"street": [1, Vector2i(4, 8)],
	"sidewalk": [1, Vector2i(4, 0)],
	"wall_peach": [1, Vector2i(2, 1)],
	"wall_cream": [1, Vector2i(2, 2)],
	"wall_green": [1, Vector2i(2, 3)],
	"roof_red": [1, Vector2i(3, 11)],
	"roof_blue": [1, Vector2i(3, 12)],
	"roof_yellow": [1, Vector2i(3, 13)],
	"window": [2, Vector2i(3, 6)],
	"mailbox": [2, Vector2i(0, 15)],
	"lamp_top": [2, Vector2i(3, 14)],
	"lamp_bottom": [2, Vector2i(3, 15)],
	"tree_top": [3, Vector2i(5, 2)],
	"tree_trunk": [3, Vector2i(5, 3)],
	"tree2_top": [3, Vector2i(7, 2)],
	"tree2_trunk": [3, Vector2i(7, 3)],
	"bush": [3, Vector2i(3, 1)],
	"grass_tall": [4, Vector2i(0, 0)],
}


static func build() -> Dictionary:
	## Returns {tileset: TileSet, tiles: {name: [source_id, coords]}}
	var ts := TileSet.new()
	ts.tile_size = Vector2i(48, 48)
	var used: Dictionary = {}
	for tname: String in TILES:
		var spec: Array = TILES[tname]
		var src_idx: int = spec[0]
		if not used.has(src_idx):
			used[src_idx] = {}
		used[src_idx][spec[1]] = true
	for i: int in range(SOURCES.size()):
		var tex: Texture2D = load(SOURCES[i]) as Texture2D
		var atlas := TileSetAtlasSource.new()
		atlas.texture = tex
		atlas.texture_region_size = Vector2i(48, 48)
		for coords: Vector2i in used.get(i, {}):
			atlas.create_tile(coords)
		ts.add_source(atlas, i)
	return {"tileset": ts, "tiles": TILES}
