shader_type canvas_item;

uniform float wave_speed : hint_range(0.0, 4.0) = 1.1;
uniform float wave_amp : hint_range(0.0, 0.08) = 0.018;
uniform vec4 foam_color : source_color = vec4(0.55, 0.68, 0.72, 0.55);

void fragment() {
	vec2 uv = UV;
	uv.x += sin(uv.y * 28.0 + TIME * wave_speed * 2.4) * wave_amp;
	uv.y += sin(uv.x * 18.0 + TIME * wave_speed) * wave_amp * 0.45;
	vec4 tex = texture(TEXTURE, uv);
	float crest = step(0.82, fract(uv.x * 9.0 + TIME * wave_speed * 0.35 + sin(uv.y * 12.0)));
	tex.rgb = mix(tex.rgb, foam_color.rgb, crest * foam_color.a * 0.35);
	COLOR = tex;
}
