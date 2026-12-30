shader_type canvas_item;

// Movimiento secundario provisional por regiones. Cada región (cabello, alas, faldones)
// se desplaza según una máscara de peso continua, sin cortes ni huecos.
// Piernas, espada y piezas rígidas quedan fijas. Unidades: texels de la pose.

uniform sampler2D body_tex : filter_linear_mipmap, repeat_disable;
uniform sampler2D mask_tex : filter_linear, repeat_disable;
uniform vec2 size = vec2(166.0, 282.0);
uniform float pad = 32.0;
uniform float lod_bias = -0.35;

uniform vec2 head_at = vec2(124.0, 50.0);
uniform vec2 wing_at = vec2(92.0, 92.0);
uniform vec2 hip_at = vec2(118.0, 160.0);

uniform vec2 hair_root = vec2(0.0);
uniform vec2 hair_mid = vec2(0.0);
uniform vec2 hair_tip = vec2(0.0);
uniform vec2 cloth = vec2(0.0);
uniform vec2 wing = vec2(0.0);
uniform vec2 torso = vec2(0.0);
uniform vec2 head = vec2(0.0);
uniform float wing_angle = 0.0;
uniform float wing_spread = 0.0;
uniform float flutter = 0.0;
uniform float clock = 0.0;
uniform float light_gain = 0.5;
// Región del pecho por pose: centro y radios exteriores.
uniform vec4 chest_region = vec4(140.0, 92.0, 22.0, 24.0);
uniform float chest_core = 0.4;
uniform vec2 chest = vec2(0.0);
uniform float sharpen = 0.0;

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

vec2 rotate2(vec2 v, float a) {
	float c = cos(a);
	float s = sin(a);
	return vec2(c * v.x - s * v.y, s * v.x + c * v.y);
}

void fragment() {
	vec2 p = UV * (size + pad * 2.0) - pad;
	vec3 m = texture(mask_tex, UV).rgb;

	// Torso: sube desde la cadera. Las piernas no se mueven.
	float t = smoothstep(0.0, 70.0, hip_at.y - p.y);
	vec2 d = torso * t;
	float h = 1.0 - smoothstep(14.0, 46.0, distance(p, head_at));
	d += head * h;

	// Cabello en tres tramos.
	vec2 hair = m.r < 0.5 ? mix(hair_root * 0.6, hair_mid, m.r * 2.0) : mix(hair_mid, hair_tip, m.r * 2.0 - 1.0);
	d += hair * m.r;

	vec2 rel = p - wing_at;
	vec2 moved = rotate2(rel, wing_angle) * (1.0 + wing_spread);
	float feather = sin(clock * 7.0 + p.x * 0.09 + p.y * 0.05) * flutter;
	d += (moved - rel + wing + vec2(0.0, feather)) * m.g;

	float wave = sin(clock * 5.0 - p.y * 0.07) * flutter;
	d += (cloth + vec2(wave, 0.0)) * m.b;

	// Pecho: solo dentro de su elipse. Fuera de ella el peso es exactamente cero.
	float cr = length((p - d - chest_region.xy) / max(chest_region.zw, vec2(1.0)));
	if (cr < 1.0) {
		d += chest * (1.0 - smoothstep(chest_core, 1.0, cr));
	}

	vec2 q = (p - d) / size;
	vec2 uv = clamp(q, vec2(0.0), vec2(1.0));
	vec4 c = texture(body_tex, uv, lod_bias);
	if (sharpen > 0.0 && c.a > 0.9) {
		// Realce suave del detalle interior, sin halos en la silueta.
		vec4 soft = texture(body_tex, uv, lod_bias + 1.5);
		if (soft.a > 0.9) {
			c.rgb = clamp(c.rgb + clamp((c.rgb - soft.rgb) * sharpen, vec3(-0.08), vec3(0.08)), vec3(0.0), vec3(1.0));
		}
	}
	vec2 inside = step(vec2(0.0), q) * step(q, vec2(1.0));
	c.a *= inside.x * inside.y;
	COLOR = vec4(c.rgb, c.a) * tint;
}

void light() {
	// La luz que acompaña a ALIA quemaba rostro y cabello.
	LIGHT = vec4(LIGHT_COLOR.rgb * COLOR.rgb * LIGHT_ENERGY * light_gain, LIGHT_COLOR.a);
}
