shader_type canvas_item;
render_mode unshaded;

// Oleaje cercano: crestas que avanzan y rompen al pie del muelle.

uniform vec3 deep = vec3(0.07, 0.12, 0.2);
uniform vec3 shallow = vec3(0.2, 0.3, 0.42);
uniform vec3 foam = vec3(0.62, 0.72, 0.84);
uniform float opacity = 0.85;
uniform float flash = 0.0;

varying vec2 v_pos;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() { v_pos = VERTEX; }

void fragment() {
	vec2 p = floor(v_pos * 1.5) / 1.5;
	float y = UV.y;
	float swell = sin(p.x * 0.021 + TIME * 0.7) * 0.05 + sin(p.x * 0.057 - TIME * 1.1) * 0.03;
	float top = smoothstep(0.08, 0.42, y + swell);
	vec2 q = vec2(p.x * 0.018 + TIME * 0.12, y * 14.0 - TIME * 0.5);
	float n = noise(q) * 0.6 + noise(q * vec2(2.7, 1.9) - TIME * 0.2) * 0.4;
	float crest = smoothstep(0.62, 0.72, n) * (1.0 - smoothstep(0.72, 0.8, n));
	float surf = smoothstep(0.55, 0.75, y) * (1.0 - smoothstep(0.75, 0.9, y));
	vec3 rgb = mix(shallow, deep, smoothstep(0.2, 0.9, y));
	rgb = mix(rgb, foam, crest * (0.35 + surf * 0.6));
	rgb += vec3(0.3, 0.36, 0.5) * flash;
	COLOR = vec4(rgb, top * opacity);
}
