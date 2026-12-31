shader_type canvas_item;
render_mode unshaded;
// Softens the hard silhouette so the jelly shader reads a smooth height from it.
uniform sampler2D mask : filter_linear, repeat_disable;
uniform vec2 px;
uniform float radius = 13.0;
void fragment() {
	float s = texture(mask, UV).r;
	float w = 1.0;
	for (int i = 0; i < 28; i++) {
		float r = sqrt((float(i) + 0.5) / 28.0);
		float a = float(i) * 2.39996;
		float k = 1.0 - 0.6 * r;
		s += texture(mask, UV + vec2(cos(a), sin(a)) * r * px * radius).r * k;
		w += k;
	}
	COLOR = vec4(vec3(s / w), 1.0);
}
