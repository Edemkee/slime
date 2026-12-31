shader_type canvas_item;
// Candlelight challenge: only the surroundings of the slime are lit.
uniform vec2 at = vec2(0.5);
uniform float aspect = 1.78;
uniform float radius = 0.2;
void fragment() {
	vec2 d = (UV - at) * vec2(aspect, 1.0);
	float f = radius * (1.0 + 0.04 * sin(TIME * 9.0) + 0.03 * sin(TIME * 23.0));
	COLOR = vec4(0.03, 0.02, 0.08, smoothstep(f * 0.55, f * 1.35, length(d)) * 0.965);
}
