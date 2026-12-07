shader_type canvas_item;
render_mode blend_mix;

// The window facade is a single ColorRect. Everything is drawn from UV space,
// so the same shader can dress a 60px tower or a 300px tower without textures.

uniform vec2 facade_size = vec2(100.0, 300.0);
uniform vec2 cell_size = vec2(9.0, 8.0);
uniform vec2 cell_margin = vec2(1.55, 1.55);
uniform float lit_ratio : hint_range(0.0, 1.0) = 0.4;
uniform float base_alpha : hint_range(0.0, 1.0) = 0.9;
uniform float seed = 0.0;
uniform vec4 window_color : source_color = vec4(0.953, 0.604, 0.749, 1.0);
uniform vec4 hot_color : source_color = vec4(1.0, 0.894, 0.933, 1.0);

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 px = UV * facade_size;
	vec2 grid = px / cell_size;
	vec2 cell = floor(grid);
	vec2 local = (grid - cell) * cell_size;

	// A small lit rectangle inside each grid cell. The rest stays transparent.
	float inside = step(cell_margin.x, local.x)
		* step(local.x, cell_size.x - cell_margin.x)
		* step(cell_margin.y, local.y)
		* step(local.y, cell_size.y - cell_margin.y);

	// Low-frequency blocks make whole patches of windows catch the light,
	// instead of every cell flickering independently.
	vec2 block = floor(cell / vec2(4.0, 3.0));
	float block_roll = hash21(block + vec2(seed * 0.37, seed * 0.11));
	float column_roll = hash21(vec2(cell.x, floor(seed)));
	float cell_roll = hash21(cell + vec2(seed * 1.31, seed * 0.71));
	float chance = clamp(lit_ratio + (block_roll - 0.5) * 0.55 + (column_roll - 0.5) * 0.12, 0.02, 0.98);
	float lit = step(1.0 - chance, cell_roll);

	// Brightness is mostly decided per block, so nearby windows form
	// coherent patches of glass instead of television static.
	float block_tier = hash21(block + vec2(seed + 8.17, seed + 3.31));
	float cell_tier = hash21(cell + vec2(seed + 15.21, seed + 7.43));
	float tier = clamp(block_tier * 0.84 + cell_tier * 0.16, 0.0, 1.0);
	float lit_alpha = 0.1;
	lit_alpha = mix(lit_alpha, 0.28, step(0.28, tier));
	lit_alpha = mix(lit_alpha, 0.6, step(0.58, tier));
	lit_alpha = mix(lit_alpha, 0.9, step(0.86, tier));

	// Fully transparent windows break up the facade even more.
	float visibility = step(0.055, hash21(cell + vec2(seed + 91.0, seed + 63.0)));

	// Unlit glass gets only a whisper of tint, so most of the silhouette is
	// allowed to stay black.
	float alpha = inside * visibility * max(lit * lit_alpha * base_alpha, 0.03);

	// Vertical bays alternate between brighter and quieter sections.
	float bay = hash21(vec2(floor(cell.x / 4.0), seed + 2.0));
	alpha *= 1.0 - 0.15 * step(0.82, bay);

	vec3 color = mix(window_color.rgb * 0.32, window_color.rgb, lit);
	color = mix(color, hot_color.rgb, step(0.92, tier) * lit);

	COLOR = vec4(color, alpha);
}
