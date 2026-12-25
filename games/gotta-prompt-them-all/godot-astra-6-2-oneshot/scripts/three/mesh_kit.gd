extends Node3D
## Shared modeling primitives. Static scenery is instanced in batches by shape and finish.
const TYPEFACE = preload("res://assets/fonts/BarlowSemiCondensed-Bold.ttf")
static var shapes: Dictionary = {}
static var finishes: Dictionary = {}
var batches: Dictionary = {}
var solid: Array[Rect2] = []

func shape(kind: String) -> PrimitiveMesh:
	if not shapes.has(kind):
		var mesh: PrimitiveMesh
		match kind:
			"round", "leaf":
				var sphere = SphereMesh.new()
				sphere.radial_segments = 10 if kind == "leaf" else 20
				sphere.rings = 4 if kind == "leaf" else 10
				mesh = sphere
			"column", "octagon", "cone":
				var cylinder = CylinderMesh.new()
				cylinder.height = 1
				cylinder.radial_segments = 8 if kind == "octagon" else 24
				if kind == "cone": cylinder.top_radius = 0
				mesh = cylinder
			"gable":
				mesh = PrismMesh.new()
			_:
				mesh = BoxMesh.new()
		shapes[kind] = mesh
	return shapes[kind]

func finish(color: String) -> StandardMaterial3D:
	if not finishes.has(color):
		var material = StandardMaterial3D.new()
		material.albedo_color = Color(color)
		material.roughness = .85
		finishes[color] = material
	return finishes[color]

func part(parent: Node3D, kind: String, p: Vector3, dimensions: Vector3, color: String, angles := Vector3.ZERO):
	var xf = Transform3D(Basis.from_euler(angles).scaled_local(dimensions),p)
	if parent == self:
		var key = kind + "/" + color
		if not batches.has(key): batches[key] = []
		batches[key].append(xf)
	else:
		var piece = MeshInstance3D.new()
		piece.mesh = shape(kind)
		piece.material_override = finish(color)
		parent.add_child(piece)
		piece.transform = xf

func block(p: Vector3, s: Vector3, col: String, rot := Vector3.ZERO):
	part(self,"box",p,s,col,rot)

func tube(p: Vector3, s: Vector3, col: String):
	part(self,"column",p,s,col)

func ball(p: Vector3, s: Vector3, col: String):
	part(self,"round",p,s,col)

func beam(a: Vector3, b: Vector3, radius: float, color: String):
	var offset = b-a
	var orientation = Basis(Quaternion(Vector3.UP,offset.normalized()))
	part(self,"column",(a+b)*.5,Vector3(radius,offset.length(),radius),color,orientation.get_euler())

func bake():
	for key: String in batches:
		var transforms: Array = batches[key]
		var details = key.split("/")
		var instances = MultiMesh.new()
		instances.transform_format = MultiMesh.TRANSFORM_3D
		instances.mesh = shape(details[0])
		instances.instance_count = transforms.size()
		for i in transforms.size():
			instances.set_instance_transform(i,transforms[i])
		var node = MultiMeshInstance3D.new()
		node.multimesh = instances
		node.material_override = finish(details[1])
		add_child(node)
	batches.clear()

func obstacle(p: Vector3, dimensions: Vector3, blocks_walk := true):
	var body = StaticBody3D.new()
	var collision = CollisionShape3D.new()
	var volume = BoxShape3D.new()
	volume.size = dimensions
	collision.shape = volume
	add_child(body)
	body.position = p
	body.add_child(collision)
	if blocks_walk:
		solid.append(Rect2(p.x-dimensions.x/2,p.z-dimensions.z/2,dimensions.x,dimensions.z))

func lettering(words: String, p: Vector3, height: float, color: String, billboard := false) -> Label3D:
	var sign_text = Label3D.new()
	sign_text.text = words
	sign_text.font = TYPEFACE
	sign_text.font_size = 64
	sign_text.pixel_size = height / 64
	sign_text.modulate = Color(color)
	sign_text.outline_size = 0
	sign_text.double_sided = false
	if billboard: sign_text.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(sign_text)
	sign_text.position = p
	return sign_text

func daylight(sky_color := Color("#69a9c5"), horizon := Color("#d7e5df")):
	var sky_shader = ProceduralSkyMaterial.new()
	sky_shader.sky_top_color = sky_color
	sky_shader.sky_horizon_color = horizon
	sky_shader.sky_curve = .25
	sky_shader.ground_horizon_color = horizon
	sky_shader.ground_bottom_color = sky_color
	sky_shader.sun_angle_max = 0
	var sky = Sky.new()
	sky.sky_material = sky_shader
	var env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#e0e7ee")
	env.ambient_light_energy = .47
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	var atmosphere = WorldEnvironment.new()
	atmosphere.environment = env
	add_child(atmosphere)
	var sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-49,-32,0)
	sun.light_color = Color("#fff0d5")
	sun.light_energy = .29
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 85
	sun.shadow_bias = .035
	add_child(sun)
