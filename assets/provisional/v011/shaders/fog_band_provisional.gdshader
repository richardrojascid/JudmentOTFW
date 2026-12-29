shader_type canvas_item;

uniform float fog_density : hint_range(0.0, 1.0) = 0.32;
uniform float fog_speed : hint_range(0.0, 2.0) = 0.18;
uniform vec4 fog_color : source_color = vec4(0.28, 0.32, 0.40, 1.0);

void fragment() {
	vec2 uv = UV;
	uv.x += TIME * fog_speed;
	vec4 tex = texture(TEXTURE, uv);
	float band = smoothstep(0.15, 0.85, tex.a);
	COLOR = vec4(fog_color.rgb, band * fog_density * 0.55);
}
