shader_type canvas_item;

// Sampled in world pixels, one texel per pixel. tile_px is the picture's
// width. Every rectangle that uses this material stays on the same grid,
// so a path made of several pieces reads as one surface. One quad per rectangle.
uniform sampler2D pattern : repeat_enable, filter_nearest, source_color;
uniform float tile_px = 64.0;

varying vec2 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 texel = floor(world_pos);
	vec2 uv = (mod(texel, tile_px) + 0.5) / tile_px;
	COLOR = texture(pattern, uv);
}
