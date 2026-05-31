shader_type canvas_item;

uniform vec4 glow_color : source_color = vec4(0.12, 0.72, 1.0, 1.0);
uniform float glow_strength = 0.72;
uniform float glow_alpha = 0.09;
uniform float glow_radius = 0.80;
uniform float cut_size = 0.036;
uniform vec2 glow_center = vec2(0.5, 0.25);


float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}


float value_noise(vec2 uv) {
	vec2 cell = floor(uv);
	vec2 f = fract(uv);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(cell);
	float b = hash21(cell + vec2(1.0, 0.0));
	float c = hash21(cell + vec2(0.0, 1.0));
	float d = hash21(cell + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}


float cut_corner_mask(vec2 uv) {
	float cut = cut_size;
	if (uv.x + uv.y < cut) {
		return 0.0;
	}
	if ((1.0 - uv.x) + uv.y < cut) {
		return 0.0;
	}
	if (uv.x + (1.0 - uv.y) < cut) {
		return 0.0;
	}
	if ((1.0 - uv.x) + (1.0 - uv.y) < cut) {
		return 0.0;
	}
	return 1.0;
}


void fragment() {
	float panel_mask = cut_corner_mask(UV);
	vec2 delta = UV - glow_center;
	delta.x *= 0.74;
	float distance_to_center = length(delta);
	float radial = 1.0 - smoothstep(0.0, glow_radius, distance_to_center);
	float soft_field = 1.0 - smoothstep(glow_radius * 0.36, glow_radius, distance_to_center);
	float noise_a = value_noise(UV * 12.0);
	float noise_b = value_noise(UV * 24.0 + vec2(7.1, 2.4));
	float texture_field = mix(noise_a, noise_b, 0.42);
	float energy = radial * mix(0.62, 1.22, texture_field) + soft_field * 0.28;
	energy = clamp(energy, 0.0, 1.0) * panel_mask;
	COLOR = vec4(glow_color.rgb * glow_strength, energy * glow_alpha);
}
