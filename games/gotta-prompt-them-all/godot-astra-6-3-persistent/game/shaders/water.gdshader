shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform vec3 deep_water : source_color = vec3(0.03, 0.44, 0.70);
uniform vec3 shallow_water : source_color = vec3(0.04, 0.84, 0.87);
uniform vec3 sunlight : source_color = vec3(1.0, 0.97, 0.80);
varying vec3 surface;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(317.54, 154.17))) * 4375.157);
}
float field(vec2 p) {
	vec2 base = floor(p);
	vec2 f = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	return mix(mix(hash(base), hash(base + vec2(1,0)), f.x),
		mix(hash(base + vec2(0,1)),hash(base + vec2(1,1)), f.x), f.y);
}
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += 0.094 * sin(w.x * 0.5 + w.z * 0.71 - TIME * 1.3)
		+ 0.072 * sin(w.x * 0.93 - w.z * 0.3 + TIME * 1.1);
	surface = w;
}
void fragment() {
	vec2 p = surface.xz;
	float a = field(p * vec2(0.57, 1.8) + vec2(0.18, -0.19) * TIME);
	float b = field(p * vec2(0.47, 1.1) + vec2(-0.24, 0.22) * TIME);
	float c = field(p * vec2(1.2, 5.5) + vec2(0.25, -0.62) * TIME);
	float ripple = (a + b) * 0.5;
	vec3 tint = mix(deep_water, shallow_water, smoothstep(0.07, 0.88, ripple));
	float glint = smoothstep(0.733, 0.775, c * 0.49 + ripple * 0.51);
	ALBEDO = tint;
	EMISSION = tint * 0.48 + sunlight * glint * 1.95;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	// Keep the reflected sunlight distinct from the blue of the bay in WebGL.
	ALBEDO *= 0.87;
	EMISSION *= 0.52;
#endif
	NORMAL = normalize(NORMAL + vec3(0.17 * (a - 0.5), 0.12 * (b - 0.5), 0.0));
	ROUGHNESS = 0.39;
	SPECULAR = 0.24;
}
