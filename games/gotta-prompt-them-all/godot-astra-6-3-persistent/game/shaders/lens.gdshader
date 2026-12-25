shader_type spatial;
// Compatibility uses OpenGL depth coordinates. Only the opaque scene is
// sampled, leaving HUD elements and the active model's effects sharp.
render_mode unshaded, fog_disabled, cull_disabled, depth_draw_never, depth_test_disabled;
uniform sampler2D scene : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D distance_map : hint_depth_texture, repeat_disable, filter_nearest;
uniform float far_focus = 9.6;
uniform float near_focus = 0.0;

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
	float z = textureLod(distance_map, SCREEN_UV, 0.0).r;
	vec3 ndc = vec3(SCREEN_UV, z) * 2.0 - 1.0;
	vec4 view = INV_PROJECTION_MATRIX * vec4(ndc, 1.0);
	float distance_z = -view.z / view.w;
	float far_blur = smoothstep(far_focus, far_focus + 9.0, distance_z);
	float near_blur = 1.0 - smoothstep(near_focus - 5.0, near_focus, distance_z);
	vec2 p = SCREEN_UV * 2.0 - 1.0;
	float edge = dot(p,p);
	float strength = max(far_blur, near_blur);
	vec3 focused = textureLod(scene, SCREEN_UV, 0.0).rgb;
	if (strength > 0.025) {
		// Golden-angle disk. A fixed number of samples avoids extra full-screen passes.
		vec2 radius = strength * vec2(VIEWPORT_SIZE.y / VIEWPORT_SIZE.x, 1.0) * 0.0047;
		focused *= 0.16;
		for (int i = 0; i < 12; i++) {
			float angle = float(i) * 2.39996;
			vec2 offset = vec2(cos(angle), sin(angle)) * sqrt((float(i) + 1.0) / 12.0);
			focused += textureLod(scene, SCREEN_UV + radius * offset, 0.0).rgb * 0.07;
		}
	}
	ALBEDO = focused * (1.0 - 0.063*edge);
}
