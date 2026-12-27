shader_type canvas_item;

uniform vec4 base_color : source_color = vec4(0.016, 0.035, 0.082, 1.0);
uniform vec4 glow_color : source_color = vec4(0.14, 0.52, 1.0, 1.0);
uniform vec4 grid_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec2 design_size = vec2(1920.0, 1080.0);
uniform float grid_step = 60.0;
uniform float grid_width = 1.1;
uniform float grid_alpha = 0.085;
uniform float glow_radius = 0.88;
uniform float glow_strength = 0.24;

void fragment() {
	vec2 px = UV * design_size;
	vec2 cell = abs(fract(px / grid_step) - 0.5) * grid_step;
	float line = 1.0 - smoothstep(0.0, grid_width, min(cell.x, cell.y));

	vec2 c = UV - vec2(0.5, 0.5);
	float d = length(c * vec2(1.0, 1.12));
	float glow = smoothstep(glow_radius, 0.0, d);

	vec3 col = base_color.rgb;
	col += glow_color.rgb * glow * glow_strength;
	col = mix(col, grid_color.rgb, line * grid_alpha * (0.30 + glow * 1.25));

	float vignette = 1.0 - smoothstep(0.30, 0.92, length(c * vec2(1.0, 1.18)));
	col *= mix(0.66, 1.0, vignette);

	COLOR = vec4(col, 1.0);
}
