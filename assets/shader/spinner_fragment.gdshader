shader_type canvas_item;

uniform float angle_center = 0.0;
uniform float angle_width = 0.6;
uniform float inner_radius = 0.0;
uniform float outer_radius = 0.52;
uniform float edge_softness = 0.018;
uniform float fade = 1.0;
uniform float crack_seed = 0.0;
uniform float crack_amount = 0.08;

float angle_delta(float a, float b) {
	float d = mod(a - b + 3.14159265, 6.2831853) - 3.14159265;
	return abs(d);
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	vec2 centered = UV - vec2(0.5);
	float radius = length(centered);
	float angle = atan(centered.y, centered.x);
	float fracture = sin(angle * 7.0 + crack_seed) * 0.55;
	fracture += sin(angle * 13.0 - crack_seed * 1.7) * 0.28;
	fracture += sin(radius * 42.0 + angle * 3.0 + crack_seed * 2.3) * 0.17;
	fracture *= crack_amount;
	float radial_fracture = sin(angle * 5.0 + crack_seed * 0.9) * crack_amount;
	float angle_limit = angle_width * 0.5 + fracture;
	float wedge = 1.0 - smoothstep(angle_limit - edge_softness, angle_limit + edge_softness, angle_delta(angle, angle_center));
	float outer_limit = outer_radius + radial_fracture;
	float inner_limit = inner_radius + fracture * 0.45;
	float outer_mask = 1.0 - smoothstep(outer_limit - edge_softness, outer_limit + edge_softness, radius);
	float inner_mask = smoothstep(inner_limit - edge_softness, inner_limit + edge_softness, radius);
	float mask = wedge * outer_mask * inner_mask;
	COLOR = tex * COLOR * vec4(1.0, 1.0, 1.0, mask * fade);
}
