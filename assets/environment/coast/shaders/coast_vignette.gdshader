shader_type canvas_item;
render_mode unshaded;

uniform vec4 shade : source_color = vec4(0.02, 0.03, 0.07, 0.55);

void fragment() {
	vec2 d = (UV - vec2(0.5, 0.55)) * vec2(1.0, 1.15);
	COLOR = vec4(shade.rgb, shade.a * smoothstep(0.38, 0.85, length(d)));
}
