shader_type canvas_item;
render_mode blend_mix;

// Draws the supplied building silhouettes (black PNGs) as a solid tinted body.
// The alpha channel carries the top/width variety; the RGB is replaced so the
// pink background buildings stay flat silhouettes instead of black blocks.
uniform vec4 tint : source_color = vec4(1.0);

void fragment() {
	float alpha = texture(TEXTURE, UV).a;
	COLOR = vec4(tint.rgb, alpha * tint.a);
}
