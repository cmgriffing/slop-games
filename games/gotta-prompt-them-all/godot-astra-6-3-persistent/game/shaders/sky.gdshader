shader_type sky;
uniform vec3 zenith : source_color = vec3(0.07, 0.38, 0.94);
uniform vec3 horizon : source_color = vec3(1.0, 0.94, 0.8);
uniform vec3 cloud : source_color = vec3(1.0, 0.97, 0.92);
uniform float night = 0.0;
uniform sampler2D wisps : repeat_enable, filter_linear_mipmap;
void sky() {
	vec3 dir = EYEDIR;
	float h = max(0.0, dir.y);
	vec3 base = mix(horizon, zenith, smoothstep(-0.05, 0.67, pow(h, 0.69)));
	vec2 p = dir.xz / (h + 0.12) * 0.12;
	vec2 drift = vec2(TIME * 0.0016, TIME * 0.0002);
	float a = texture(wisps, p + drift).r;
	float b = texture(wisps, p * 2.86 + drift * 1.23).r;
	float n = a * 0.68 + b * 0.32;
	float vapor = smoothstep(0.445,0.66,n) * smoothstep(0.015,0.12,h);
	float disc = max(0.0, dot(normalize(vec3(-0.46,0.22,-0.9)), dir));
	vec3 glow = mix(vec3(1.0,0.68,0.3), vec3(0.45,0.8,1.0),night);
	COLOR = mix(base, cloud * (1.0 + 0.44*smoothstep(0.59,0.73,n)), vapor)
		+ glow * (0.45 * pow(disc,16.0) + pow(disc,96.0) + 3.0*smoothstep(0.9984,0.9988,disc));
}
