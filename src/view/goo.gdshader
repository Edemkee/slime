shader_type canvas_item;
// Turns a flat white silhouette into a glossy lump of jelly. The blurred silhouette is read as height,
// its slope as the surface normal. Works for any outline, so the goo may stretch, tear over the rim and splat.
uniform sampler2D mask : filter_linear, repeat_disable;
uniform sampler2D soft : filter_linear, repeat_disable;   // the same silhouette, blurred
uniform vec2 px;            // one mask pixel in uv
uniform vec4 body : source_color = vec4(0.36, 0.89, 0.49, 1.0);
uniform vec4 deep : source_color = vec4(0.07, 0.48, 0.36, 1.0);
uniform float frost = 0.0;
uniform float time_s = 0.0;
uniform vec4 region;        // uv rect of this sprite inside the mask

float m(vec2 uv) { return texture(mask, uv).r; }

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void fragment() {
	vec2 uv = region.xy + UV * region.zw;
	float base = m(uv);
	float h = 0.0;
	vec2 g = vec2(0.0);
	for (int i = 0; i < 30; i++) {
		float r = sqrt((float(i) + 0.5) / 30.0);
		float a = float(i) * 2.39996;
		vec2 d = vec2(cos(a), sin(a)) * r;
		float s = texture(soft, uv + d * px * 34.0).r;
		h += s;
		g += d * s;
	}
	h /= 30.0;
	g /= 30.0;
	float height = smoothstep(0.42, 1.0, h);
	vec3 n = normalize(vec3(-g * 3.4, 0.35 + height));
	vec3 light = normalize(vec3(-0.45, -0.75, 0.6));
	float dif = clamp(dot(n, light), 0.0, 1.0);
	vec3 col = mix(deep.rgb, body.rgb, 0.35 + 0.75 * dif);
	// light travels through and brightens the side away from the lamp
	float through = clamp(dot(n, normalize(vec3(0.35, 0.8, 0.35))), 0.0, 1.0);
	col += body.rgb * through * 0.45;
	// tiny bubbles inside
	vec2 cell = uv / px / 52.0 + vec2(0.0, time_s * 0.25);
	vec2 id = floor(cell);
	vec2 f = fract(cell) - 0.5 - (vec2(hash(id), hash(id + 7.3)) - 0.5) * 0.6;
	float rad = 0.06 + 0.10 * hash(id + 3.1);
	float bub = smoothstep(rad, rad - 0.05, length(f)) * step(0.6, hash(id + 1.7)) * height;
	col += bub * 0.13;
	// gloss
	float spec = pow(clamp(dot(reflect(-light, n), vec3(0.0, 0.0, 1.0)), 0.0, 1.0), 26.0);
	col += vec3(1.0) * smoothstep(0.25, 0.6, spec) * 0.85;
	float rim = pow(1.0 - clamp(n.z, 0.0, 1.0), 2.5);
	col += vec3(0.75, 0.9, 1.0) * rim * 0.22;
	col = mix(col, vec3(0.75, 0.93, 1.0) * (0.55 + 0.6 * dif) + spec, frost * 0.7);
	// soft edge: the silhouette itself is not antialiased
	float e = base;
	for (int i = 0; i < 12; i++) {
		float t = float(i) * 2.39996;
		e += m(uv + vec2(cos(t), sin(t)) * px * (i < 6 ? 0.8 : 1.6));
	}
	float a = smoothstep(0.32, 0.72, e / 13.0);
	COLOR = vec4(col, a * 0.97);
}
