extends Node2D

## Isolated check for two Pixel Tales cells. Not a place in the countryside.
##
## The atlas is two 16×16 cells from
## art/source/pixel_tales/Blob tiles/ground/ground textures.png:
## grass is column 4, row 0; stone brick is column 1, row 3.
## Grass is the walkable replacement. Stone is the solid. The flat dirt
## rectangle named OldPatch is the primitive left beside them.


const GroundPatch = preload("res://scripts/ground_patch.gd")


func _ready() -> void:
	GroundPatch.lay($Tiles)
	if DisplayServer.get_name() == "headless" or OS.get_environment("TILE_PROBE") != "1":
		return
	await _capture()


func cell_rect(cell: Vector2i) -> Rect2:
	return GroundPatch.cell_rect($Tiles, cell)


func _capture() -> void:
	($Player.get_node("Camera2D") as Camera2D).make_current()
	await get_tree().physics_frame
	await get_tree().physics_frame
	await RenderingServer.frame_post_draw
	var before := _viewport_image()
	var grass := cell_rect(Vector2i(0, 0))
	var match := _sample_matches(before)
	var out := OS.get_environment("TILE_PROBE_OUT")
	if out == "":
		out = "user://tile_probe.png"
	before.save_png(out)
	print("TILE_PROBE before ", before.get_width(), "x", before.get_height(), " grass ", grass, " pixel_match ", match)

	var player := $Player as CharacterBody2D
	var stone := cell_rect(Vector2i(3, 0))
	player.position = Vector2(stone.position.x - 10.0, stone.position.y + 8.0)
	InputSource.set_touch_vector(Vector2.RIGHT)
	for _i in 45:
		await get_tree().physics_frame
	var stopped := player.position.x
	for _i in 20:
		await get_tree().physics_frame
	InputSource.set_touch_vector(Vector2.ZERO)
	await RenderingServer.frame_post_draw
	var after := _viewport_image()
	var blocked := out.trim_suffix(".png") + "_blocked.png"
	after.save_png(blocked)
	var feet_right := player.position.x + 6.0
	print("TILE_PROBE stone_left ", stone.position.x, " stopped ", stopped, " later ", player.position.x, " feet_right ", feet_right)
	print("TILE_PROBE saved ", out)
	get_tree().quit(0 if match else 2)


func _viewport_image() -> Image:
	var image := get_viewport().get_texture().get_image()
	if image.get_format() != Image.FORMAT_RGBA8:
		image.convert(Image.FORMAT_RGBA8)
	return image


func _sample_matches(image: Image) -> bool:
	# The window is wider than 640, so a canvas-to-pixel guess lands in the
	# empty margin. Search the frame for the source texels instead.
	var atlas := (load("res://assets/sprites/ground/patch_atlas.png") as Texture2D).get_image()
	var wanted: Array[Vector2i] = [
		Vector2i(0, 0),
		Vector2i(10, 3),
		Vector2i(16, 0),
		Vector2i(20, 0),
	]
	var found: Array[bool] = [false, false, false, false]
	var colors: Array[Vector3i] = []
	for texel in wanted:
		colors.append(_rgb(atlas.get_pixel(texel.x, texel.y)))
	var bytes := image.get_data()
	var i := 0
	while i + 3 < bytes.size():
		var seen := Vector3i(bytes[i], bytes[i + 1], bytes[i + 2])
		for n in colors.size():
			if not found[n] and seen == colors[n]:
				found[n] = true
		if found[0] and found[1] and found[2] and found[3]:
			break
		i += 4
	for n in wanted.size():
		print("TILE_PROBE texel ", wanted[n], " ", colors[n], " found ", found[n])
	return found[0] and found[1] and found[2] and found[3]


func _rgb(color: Color) -> Vector3i:
	return Vector3i(roundi(color.r * 255.0), roundi(color.g * 255.0), roundi(color.b * 255.0))
