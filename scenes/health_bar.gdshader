shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform float health_fraction : hint_range(0.0, 1.0) = 1.0;
uniform vec4 fill_color : source_color = vec4(0.88, 0.26, 0.25, 1.0);

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
	vec2 inside = (UV - vec2(0.025, 0.19)) / vec2(0.95, 0.62);
	vec3 color = vec3(0.028, 0.037, 0.042);
	if (inside.x >= 0.0 && inside.x <= health_fraction && inside.y >= 0.0 && inside.y <= 1.0) {
		color = fill_color.rgb;
	}
	ALBEDO = color;
	ALPHA = 1.0;
}
