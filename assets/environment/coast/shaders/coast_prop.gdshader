shader_type canvas_item;
render_mode unshaded;

// Piezas de la Costa: limpia el velo de alfa del atlas, aplica bruma por profundidad
// y recibe la luz cálida de los faroles cercanos.

uniform vec4 region = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec3 tint = vec3(1.0);
uniform vec3 haze_color = vec3(0.36, 0.45, 0.58);
uniform float haze = 0.0;
uniform float saturation = 1.0;
uniform float contrast = 1.0;
uniform float base_fog = 0.0;
uniform float base_fade = 0.0;
uniform vec3 rim_color = vec3(0.6, 0.75, 1.0);
uniform float rim = 0.0;
uniform float rim_texels = 6.0;
uniform float sway = 0.0;
uniform float flash = 0.0;
uniform float sharpen = 0.3;
uniform float lod_bias = -0.35;
uniform float light_gain = 0.0;
uniform float depth_shade = 0.0;
uniform int light_count = 0;
uniform vec4 lights[8];
uniform vec3 light_color = vec3(1.0, 0.62, 0.3);

varying vec4 v_tint;
varying vec2 v_world;

void vertex() {
	v_tint = COLOR;
	if (sway > 0.0) {
		float down = clamp((UV.y - region.y) / region.w, 0.0, 1.0);
		VERTEX.x += sin(TIME * 1.7 + down * 3.0 + MODEL_MATRIX[3].x * 0.02) * sway * down * down;
	}
	v_world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec4 c = texture(TEXTURE, UV, lod_bias);
	float a = smoothstep(0.12, 0.85, c.a);
	vec3 rgb = c.rgb;
	if (sharpen > 0.0 && c.a > 0.9) {
		vec4 soft = texture(TEXTURE, UV, lod_bias + 1.6);
		if (soft.a > 0.8) {
			rgb = clamp(rgb + clamp((rgb - soft.rgb) * sharpen, vec3(-0.06), vec3(0.06)), 0.0, 1.0);
		}
	}
	float v = clamp((UV.y - region.y) / region.w, 0.0, 1.0);
	float lum = dot(rgb, vec3(0.299, 0.587, 0.114));
	rgb = mix(vec3(lum), rgb, saturation);
	rgb = max((rgb - 0.3) * contrast + 0.3, 0.0);
	vec3 base = rgb;
	rgb *= tint;
	rgb *= 1.0 - depth_shade * smoothstep(322.0, 322.0 + 44.0, v_world.y);
	if (rim > 0.0) {
		float up = texture(TEXTURE, UV - vec2(0.0, TEXTURE_PIXEL_SIZE.y * rim_texels), lod_bias + 1.0).a;
		rgb += rim_color * rim * clamp(1.0 - up, 0.0, 1.0);
	}
	for (int i = 0; i < light_count; i++) {
		float d = distance(v_world, lights[i].xy) / lights[i].z;
		float k = clamp(1.0 - d, 0.0, 1.0);
		rgb += (base * 1.5 + 0.03) * light_color * k * k * lights[i].w * light_gain;
	}
	float fog = clamp(haze + base_fog * smoothstep(0.45, 1.0, v), 0.0, 1.0);
	rgb = mix(rgb, haze_color, fog);
	rgb += vec3(0.5, 0.6, 0.85) * flash * (0.25 + lum);
	if (base_fade > 0.0) {
		a *= 1.0 - smoothstep(1.0 - base_fade, 1.0, v);
	}
	COLOR = vec4(rgb, a) * v_tint;
}
