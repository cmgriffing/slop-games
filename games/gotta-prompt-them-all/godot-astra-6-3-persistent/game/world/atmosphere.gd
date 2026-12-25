extends RefCounted

const TIMES = ["clear", "honey", "mist", "clear", "honey", "neon", "clear", "mist", "neon", "dusk", "neon", "honey"]
# Zenith, horizon, cloud, sky fill, sun, energy, ambient, rim, angle.
const PALETTE = {
	"clear":["1170dc","bfeaff","fff4d6","c0d5ff","ffefd0",2.34,0.73,"ffdaab",49.0],
	"honey":["526ed5","ffbf97","ffe6be","e1ccff","ffce8b",2.45,0.68,"ffc584",31.0],
	"mist":["4e80bd","c6e2f8","f3f7ff","c5d9ff","ffe3c8",1.57,0.83,"bddcf9",40.0],
	"neon":["081442","8d77c4","685ca6","9facff","84bdff",0.76,0.55,"ff70a5",51.0],
	"dusk":["313f89","fa9889","d37c91","b0b6ff","f4ac93",1.1,0.64,"ffc393",38.0],
}
static var clouds: NoiseTexture2D
static var shadow_mat: StandardMaterial3D
static var compatibility := RenderingServer.get_current_rendering_method() == "gl_compatibility"

static func is_night(district: int) -> bool:
	return TIMES[district] in ["neon","dusk"]

static func light(stage: Node3D, camera: Camera3D, district: int, cinematic: bool, high: bool = true, focus: float = 9.5):
	var time = TIMES[district]
	var mood = PALETTE[time]
	var dark = is_night(district)
	var env = Environment.new()
	camera.environment = env
	env.background_mode = Environment.BG_SKY
	var sky = Sky.new()
	var mat = ShaderMaterial.new()
	mat.shader = load("res://game/shaders/sky.gdshader")
	if not clouds:
		clouds = NoiseTexture2D.new()
		clouds.width = 512
		clouds.height = 512
		var noise = FastNoiseLite.new()
		noise.frequency = 0.016
		noise.fractal_octaves = 6
		clouds.noise = noise
		clouds.seamless = true
	mat.set_shader_parameter("wisps",clouds)
	mat.set_shader_parameter("night", 1.0 if dark else 0.0)
	for i in 3:
		mat.set_shader_parameter(["zenith","horizon","cloud"][i],Color(mood[i]))
	sky.sky_material = mat
	sky.radiance_size = Sky.RADIANCE_SIZE_64
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(mood[3])
	env.ambient_light_energy = mood[6]
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 4.4
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.14
	env.adjustment_contrast = 1.055
	env.ssao_enabled = high and not compatibility
	env.ssao_radius = 0.88 if cinematic else 1.28
	env.ssao_intensity = 3.0
	env.ssao_power = 1.48
	env.ssao_light_affect = 0.16
	env.glow_enabled = high
	env.glow_intensity = 0.63 if dark else 0.42
	env.glow_strength = 0.97
	env.glow_bloom = 0.082 if dark else 0.036
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.glow_hdr_threshold = 0.87 if dark else 1.18
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = Color(mood[1])
	env.fog_light_energy = 0.93 if not dark else 0.56
	env.fog_depth_begin = 8.0 if cinematic else 22.0
	env.fog_depth_end = 145.0 if cinematic else 70.0
	env.fog_density = 0.94 if time == "mist" else 0.76
	env.fog_depth_curve = 0.77 if time == "mist" else 1.33
	env.fog_sky_affect = 0.05
	var sun = DirectionalLight3D.new()
	stage.add_child(sun)
	sun.name = "Key"
	sun.rotation_degrees = Vector3(-mood[8], -37 if not cinematic else -26, 0)
	sun.light_color = Color(mood[4])
	sun.light_energy = mood[5]
	sun.shadow_enabled = high or not compatibility
	sun.shadow_bias = 0.022
	sun.shadow_normal_bias = 0.94
	sun.directional_shadow_max_distance = 39.0 if cinematic else 52.0
	sun.directional_shadow_blend_splits = true
	sun.light_angular_distance = 1.82 if high and not compatibility else 0.0
	var rim = DirectionalLight3D.new()
	stage.add_child(rim)
	rim.name = "Bounce"
	rim.rotation_degrees = Vector3(-27,150,0)
	rim.light_color = Color(mood[7])
	rim.light_energy = (1.83 if cinematic else 0.67) * (0.84 if dark else 1.0)
	rim.light_specular = 0.64
	if compatibility:
		# WebGL accumulates light in a narrower range. Keep whites below clipping.
		sun.light_energy *= 0.58 if not dark else 0.8
		rim.light_energy *= 0.55 if cinematic else 0.75
		env.ambient_light_energy *= 0.86
		env.adjustment_saturation = 1.04
		env.adjustment_contrast = 1.02
		env.glow_bloom *= 0.5
		if high and cinematic:compatibility_lens(camera,focus)
	elif high:
		var lens = CameraAttributesPractical.new()
		lens.dof_blur_far_enabled = true
		lens.dof_blur_far_distance = focus if cinematic else 25.2
		lens.dof_blur_far_transition = 14.0 if cinematic else 13.0
		lens.dof_blur_near_enabled = not cinematic
		lens.dof_blur_near_distance = 12.3
		lens.dof_blur_near_transition = 4.8
		lens.dof_blur_amount = 0.072 if cinematic else 0.097
		camera.attributes = lens
	return env

# The Compatibility renderer has no built-in depth of field. A camera-space
# quad shares the real scene depth so the focus can follow a conversation.
static func compatibility_lens(camera: Camera3D, far_start: float) -> ShaderMaterial:
	var mat = ShaderMaterial.new()
	mat.shader = preload("res://game/shaders/lens.gdshader")
	mat.set_shader_parameter("far_focus",far_start)
	mat.render_priority = -124
	var quad = QuadMesh.new()
	quad.size = Vector2(2,2)
	quad.material = mat
	var plane = MeshInstance3D.new()
	plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	plane.mesh = quad
	plane.extra_cull_margin = 5.0
	camera.add_child(plane)
	return mat

static func glow(parent: Node3D, pos: Vector3, tint: Color, size: float, strength: float):
	var lamp = OmniLight3D.new()
	parent.add_child(lamp)
	lamp.position = pos
	lamp.light_color = tint
	lamp.light_energy = strength * (0.74 if compatibility else 1.0)
	lamp.omni_range = size
	lamp.omni_attenuation = 0.92
	return lamp

static func shadow(parent: Node3D, size: Vector2, offset: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	if not shadow_mat:
		var gradient = Gradient.new()
		gradient.colors = PackedColorArray([Color(0.08,0.035,0.16,0.58),Color(0.077,0.047,0.22,0.30),Color(0.08,0.06,0.25,0.0)])
		gradient.offsets = PackedFloat32Array([0.0,0.48,1.0])
		var texture = GradientTexture2D.new()
		texture.gradient = gradient
		texture.width = 96
		texture.height = 96
		texture.fill = GradientTexture2D.FILL_RADIAL
		texture.fill_from = Vector2(0.5,0.5)
		texture.fill_to = Vector2(0.5,1.0)
		shadow_mat = StandardMaterial3D.new()
		shadow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		shadow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		shadow_mat.albedo_texture = texture
	var plane = PlaneMesh.new()
	plane.size = size
	plane.material = shadow_mat
	var instance = MeshInstance3D.new()
	instance.mesh = plane
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)
	instance.position = offset + Vector3(0,0.018,0)
	return instance

