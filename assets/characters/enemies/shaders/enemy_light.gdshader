shader_type canvas_item;

// Legibilidad de enemigos lejos de ALIA: compensa parte del oscurecimiento ambiental,
// añade un borde de luz moderado y limita la luz cercana para no sobreexponer.

uniform vec3 scene_ambient = vec3(1.0);
uniform vec3 min_ambient = vec3(0.92, 0.88, 0.95);
uniform float light_gain = 0.3;
uniform vec4 rim_color : source_color = vec4(0.72, 0.8, 1.0, 0.6);
uniform float rim_texels = 5.0;
uniform float lod_bias = -0.4;
uniform float sharpen = 0.35;

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec4 c = texture(TEXTURE, UV, lod_bias);
	if (c.a > 0.9) {
		vec4 soft = texture(TEXTURE, UV, lod_bias + 1.5);
		if (soft.a > 0.9) {
			c.rgb = clamp(c.rgb + clamp((c.rgb - soft.rgb) * sharpen, vec3(-0.07), vec3(0.07)), vec3(0.0), vec3(1.0));
		}
	}
	vec2 o = TEXTURE_PIXEL_SIZE * rim_texels;
	float top = texture(TEXTURE, UV - vec2(0.0, o.y), lod_bias + 0.5).a;
	float side = min(texture(TEXTURE, UV + vec2(o.x, -o.y * 0.5), lod_bias + 0.5).a,
		texture(TEXTURE, UV - vec2(o.x, o.y * 0.5), lod_bias + 0.5).a);
	float rim = clamp(1.0 - min(top, mix(1.0, side, 0.7)), 0.0, 1.0) * rim_color.a;
	// Levanta levemente las sombras del propio dibujo.
	vec3 lifted = pow(c.rgb, vec3(0.9));
	vec3 rgb = mix(lifted, max(c.rgb, rim_color.rgb * 0.85), rim);
	vec3 ambient = clamp(scene_ambient, vec3(0.25), vec3(1.0));
	vec3 gain = max(min_ambient / ambient, vec3(1.0));
	COLOR = vec4(rgb * gain, c.a) * tint;
}

void light() {
	LIGHT = vec4(LIGHT_COLOR.rgb * COLOR.rgb * LIGHT_ENERGY * light_gain, LIGHT_COLOR.a);
}
