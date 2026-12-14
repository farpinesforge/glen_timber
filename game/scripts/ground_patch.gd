extends RefCounted

## The two Pixel Tales cells the fixture already proved.
##
## Grass is column 4, row 0 of Blob tiles/ground/ground textures.png.
## Stone brick is column 1, row 3. The patch is eight grass cells by
## three, then a row of eight stone cells. Each stone polygon is one
## full cell. The meadow grass and dirt fills stay shader rectangles.


const GRASS := Vector2i(0, 0)
const STONE := Vector2i(1, 0)
const GRASS_SIZE := Vector2i(8, 3)
const STONE_COUNT := 8


static func lay(map: TileMapLayer) -> void:
	map.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	map.clear()
	for y in GRASS_SIZE.y:
		for x in GRASS_SIZE.x:
			map.set_cell(Vector2i(x, y), 0, GRASS)
	for x in STONE_COUNT:
		map.set_cell(Vector2i(x, GRASS_SIZE.y), 0, STONE)


static func cell_rect(map: TileMapLayer, cell: Vector2i) -> Rect2:
	var center := map.to_global(map.map_to_local(cell))
	var size := Vector2(map.tile_set.tile_size)
	return Rect2(center - size * 0.5, size)
