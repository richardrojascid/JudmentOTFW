shader_type canvas_item;
render_mode unshaded;

// Panorámica: funde los bordes de cada tramo, mueve el oleaje y tiñe por sector.

uniform vec4 crop = vec4(0.0, 0.0, 1.0, 1.0);
uniform float fade_left = 0.0;
uniform float fade_right = 0.0;
uniform float horizon = 0.71;
uniform float waves = 1.0;
uniform vec3 tint = vec3(1.0);
uniform float saturation = 1.0;
uniform vec3 haze_color = vec3(0.36, 0.45, 0.58);
uniform float haze = 0.0;
uniform float flash = 0.0;
uniform float mirror = 0.0;
uniform float lower_shade = 0.0;

void fragment() {
	vec2 local = (UV - crop.xy) / crop.zw;
	vec2 uv = UV;
	if (mirror > 0.5) {
		uv.x = crop.x + (1.0 - local.x) * crop.z;
	}
	float sea = smoothstep(horizon, horizon + 0.04, uv.y) * waves;
	// Solo el agua azulada se desplaza; las rocas quedan quietas.
	vec3 probe = texture(TEXTURE, uv, 2.0).rgb;
	float water = sea * smoothstep(0.02, 0.12, probe.b - probe.r);
	float depth = clamp((uv.y - horizon) / (1.0 - horizon), 0.0, 1.0);
	uv.x += sin(uv.y * 160.0 + TIME * 1.6) * 0.0022 * water * (0.4 + depth);
	uv.y += sin(uv.x * 40.0 + TIME * 1.1) * 0.0016 * water * depth;
	vec3 rgb = texture(TEXTURE, uv).rgb;
	float glint = smoothstep(0.45, 0.8, rgb.b) * (0.5 + 0.5 * sin(TIME * 2.3 + uv.x * 90.0 + uv.y * 200.0));
	rgb += vec3(0.10, 0.13, 0.16) * glint * water;
	float lum = dot(rgb, vec3(0.299, 0.587, 0.114));
	rgb = mix(vec3(lum), rgb, saturation) * tint;
	rgb = mix(rgb, haze_color, haze);
	rgb *= 1.0 - lower_shade * smoothstep(0.35, 0.85, uv.y);
	rgb += vec3(0.45, 0.55, 0.8) * flash * (1.0 - smoothstep(0.0, 0.6, uv.y)) * (0.3 + lum);
	float a = 1.0;
	float wobble = sin(uv.y * 23.0) * 0.25 + sin(uv.y * 61.0) * 0.1;
	if (fade_left > 0.0) {
		a *= smoothstep(0.0, fade_left, local.x + wobble * fade_left * smoothstep(0.0, fade_left * 0.5, local.x));
	}
	if (fade_right > 0.0) {
		float r = 1.0 - local.x;
		a *= smoothstep(0.0, fade_right, r + wobble * fade_right * smoothstep(0.0, fade_right * 0.5, r));
	}
	COLOR = vec4(rgb, a);
}
