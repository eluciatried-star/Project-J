shader_type canvas_item;
render_mode blend_mix;

uniform sampler2D window_tex : filter_nearest, repeat_enable;
uniform vec2 window_area_px = vec2(106.0, 106.0);
uniform vec2 texture_px = vec2(3131.0, 393.0);
uniform float window_scale = 0.5;
uniform float source_x = 0.0;
uniform float source_y = 0.0;
uniform bool flip_h = false;
uniform bool flip_v = false;
uniform vec4 tint : source_color = vec4(1.0);

// Optional shaped-building mask. When enabled, the window pattern is clipped
// to the silhouette alpha so stepped tops and slim towers keep their shape.
uniform sampler2D mask_tex : filter_nearest;
uniform bool mask_enabled = false;
uniform float mask_cutoff = 0.3;
// Top fraction of the silhouette kept solid (roof steps, antennas, ledges).
uniform float roof_ratio = 0.0;

void fragment() {
	vec2 uv = UV;
	if (roof_ratio > 0.0 && uv.y < roof_ratio) {
		discard;
	}
	if (mask_enabled && texture(mask_tex, uv).a < mask_cutoff) {
		discard;
	}

	vec2 display_px = uv * window_area_px;
	// The width fills the mask exactly. The height wraps the whole window
	// sheet, so very tall buildings keep gaining window rows indefinitely.
	vec2 source_span = vec2(window_area_px.x / window_scale, texture_px.y);
	vec2 local = mod(display_px / window_scale, source_span);
	float sx = source_x + (flip_h ? source_span.x - local.x : local.x);
	float sy = source_y + (flip_v ? source_span.y - local.y : local.y);
	vec2 src = vec2(mod(sx, texture_px.x), mod(sy, texture_px.y));
	vec4 tex = texture(window_tex, src / texture_px);
	COLOR = tex * tint;
}
