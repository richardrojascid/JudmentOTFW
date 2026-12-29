shader_type canvas_item;

uniform float haze_strength : hint_range(0.0, 1.0) = 0.12;
uniform vec4 haze_color : source_color = vec4(0.16, 0.12, 0.18, 1.0);

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float factor = haze_strength * smoothstep(0.15, 0.95, UV.y);
	tex.rgb = mix(tex.rgb, haze_color.rgb, factor);
	COLOR = tex;
}
