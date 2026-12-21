shader_type canvas_item;

void fragment() {
	vec2 rim = abs(UV * 2.0 - 1.0);
	float strength = smoothstep(0.52, 1.0, min(1.0, length(rim * rim)));
	COLOR.a *= strength * strength;
}
