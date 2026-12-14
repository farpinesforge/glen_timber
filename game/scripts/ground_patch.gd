extends RefCounted

## The two Pixel Tales cells the fixture already proved.
##
## Grass is column 4, row 0 of Blob tiles/ground/ground textures.png.
## Stone brick is column 1, row 3. Grass has no polygon. Stone is one
## full cell. This is not a terrain brush, and it does not replace the
## grass or dirt fills.


const GRASS := Vector2i(0, 0)
const STONE := Vector2i(1, 0)


static func lay(map: TileMapLayer) -> void:
	map.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for cell in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
		map.set_cell(cell, 0, GRASS)
	map.set_cell(Vector2i(3, 0), 0, STONE)


static func cell_rect(map: TileMapLayer, cell: Vector2i) -> Rect2:
	var center := map.to_global(map.map_to_local(cell))
	var size := Vector2(map.tile_set.tile_size)
	return Rect2(center - size * 0.5, size)
