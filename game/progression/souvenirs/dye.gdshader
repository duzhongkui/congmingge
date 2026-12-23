shader_type canvas_item;

// Tint the celadon areas, keeping the pulp, red silk, and gilding intact.
uniform vec3 dye : source_color;

void fragment() {
	vec3 original = COLOR.rgb;
	float celadon = smoothstep(0.03, 0.22, max(original.g, original.b) - original.r);
	float value = dot(original, vec3(0.26, 0.61, 0.13));
	vec3 tint = mix(vec3(0.0), dye, min(value * 2.0, 1.0));
	tint = mix(tint, vec3(1.0), max(0.0, value * 2.0 - 1.0));
	COLOR.rgb = mix(original, tint, celadon * 0.88);
}
