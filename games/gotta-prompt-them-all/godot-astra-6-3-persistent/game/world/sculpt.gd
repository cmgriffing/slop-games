extends RefCounted
## A small colored-mesh workshop. Parts that move together share one draw call.
## The local axes are X right, Y up, Z toward the audience.
var vertices := PackedVector3Array()
var normals := PackedVector3Array()
var colors := PackedColorArray()
var indices := PackedInt32Array()
var transform := Transform3D.IDENTITY
static var finishes := {}

static func finish(style: String = "satin") -> StandardMaterial3D:
	if finishes.has(style):
		return finishes[style]
	var mat = StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.74
	mat.metallic_specular = 0.28
	match style:
		"gloss":
			mat.roughness = 0.24
			mat.metallic_specular = 0.58
			mat.metallic = 0.18
		"glass":
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.albedo_color = Color(1, 1, 1, 0.37)
			mat.roughness = 0.15
			mat.metallic_specular = 0.68
			mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		"metal":
			mat.roughness = 0.34
			mat.metallic = 0.64
		"light":
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.emission_enabled = true
			mat.emission = Color(0.16, 0.16, 0.16)
			mat.emission_energy_multiplier = 1.5
		"flat":
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		"garden":
			mat.cull_mode = BaseMaterial3D.CULL_DISABLED
			mat.backlight_enabled = true
			mat.backlight = Color(0.16, 0.22, 0.08)
	finishes[style] = mat
	return mat

func mesh(style: String = "satin") -> ArrayMesh:
	var resource = ArrayMesh.new()
	if vertices.is_empty():
		return resource
	var data = []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = vertices
	data[Mesh.ARRAY_NORMAL] = normals
	data[Mesh.ARRAY_COLOR] = colors
	data[Mesh.ARRAY_INDEX] = indices
	resource.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
	resource.surface_set_material(0, finish(style))
	return resource

func put(parent: Node3D, style: String = "satin", title: String = "Detail") -> MeshInstance3D:
	var obj = MeshInstance3D.new()
	obj.name = title
	obj.mesh = mesh(style)
	if style in ["light", "flat", "glass"]:
		obj.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(obj)
	return obj

func vertex(point: Vector3, normal: Vector3, color: Color):
	vertices.append(transform * point)
	normals.append(transform.basis * normal)
	colors.append(color)

func quad(a: int, b: int, c: int, d: int):
	indices.append(a)
	indices.append(c)
	indices.append(b)
	indices.append(a)
	indices.append(d)
	indices.append(c)

func triangle(a: Vector3, b: Vector3, c: Vector3, color: Color):
	var normal = (b - a).cross(c - a).normalized()
	var start = vertices.size()
	vertex(a, normal, color)
	vertex(b, normal, color)
	vertex(c, normal, color)
	indices.append(start)
	indices.append(start + 2)
	indices.append(start + 1)

func panel(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color):
	var normal = (b - a).cross(c - a).normalized()
	var start = vertices.size()
	vertex(a, normal, color)
	vertex(b, normal, color)
	vertex(c, normal, color)
	vertex(d, normal, color)
	quad(start, start + 1, start + 2, start + 3)

func box(center: Vector3, size: Vector3, color: Color, bevel: float = 0.0, rot: Basis = Basis.IDENTITY):
	var h = size * 0.5
	var r = minf(bevel, minf(h.x, minf(h.y, h.z)) * 0.98)
	var inner = h - Vector3.ONE * r
	var steps = 4 if r > 0.0 else 2
	for axis in 3:
		var u = (axis + 1) % 3
		var v = (axis + 2) % 3
		for signum in [-1.0, 1.0]:
			var n = Vector3.ZERO
			n[axis] = signum
			var start = vertices.size()
			var point = n * h
			for row in steps:
				point[v] = (-inner[v] if row == 1 else inner[v]) if steps == 4 and row in [1, 2] else (-h[v] if row == 0 else h[v])
				for col in steps:
					point[u] = signum * ((-inner[u] if col == 1 else inner[u]) if steps == 4 and col in [1, 2] else (-h[u] if col == 0 else h[u]))
					if r > 0.0:
						var core = point.clamp(-inner, inner)
						var normal = (point - core).normalized()
						vertex(center + rot * (core + normal * r), rot * normal, color)
					else:
						vertex(center + rot * point, rot * n, color)
					if row and col:
						var k = start + row * steps + col
						quad(k - steps - 1, k - steps, k, k - 1)

func ball(center: Vector3, radii: Vector3, color: Color, rot: Basis = Basis.IDENTITY, sides: int = 14, rows: int = 9):
	var start = vertices.size()
	for j in rows + 1:
		var angle = PI * (float(j) / rows - 0.5)
		var y = sin(angle)
		var radius = cos(angle)
		for i in sides:
			var a = TAU * i / sides
			var n = Vector3(sin(a) * radius, y, cos(a) * radius)
			vertex(center + rot * (n * radii), rot * (n / radii).normalized(), color)
			if j > 0:
				var k = start + j * sides + i
				var l = start + j * sides + (i + 1) % sides
				quad(k - sides, l - sides, l, k)

func lathe(center: Vector3, rings: Array, color: Color, sides: int = 16, rot: Basis = Basis.IDENTITY):
	# A ring is Vector3(horizontal radius, height, depth radius).
	var start = vertices.size()
	for j in rings.size():
		var profile: Vector3 = rings[j]
		var tangent: Vector3 = rings[mini(j + 1, rings.size() - 1)] - rings[maxi(j - 1, 0)]
		for i in sides:
			var a = TAU * i / sides
			var sin_a = sin(a)
			var cos_a = cos(a)
			var normal = Vector3(sin_a * tangent.y * profile.z,
				-profile.x * tangent.z * cos_a * cos_a - profile.z * tangent.x * sin_a * sin_a,
				cos_a * tangent.y * profile.x).normalized()
			vertex(center + rot * Vector3(sin_a * profile.x, profile.y, cos_a * profile.z), rot * normal, color)
			if j:
				var k = start + j * sides + i
				var l = start + j * sides + (i + 1) % sides
				quad(k - sides, l - sides, l, k)

static func orient_y(direction: Vector3) -> Basis:
	var n = direction.normalized()
	var z = (Vector3.RIGHT if absf(n.z) > 0.98 else Vector3.BACK).slide(n).normalized()
	return Basis(n.cross(z), n, z)

func rod(a: Vector3, b: Vector3, r: float, color: Color, sides: int = 10, top: float = -1.0):
	if a.is_equal_approx(b):
		return
	var up = (b - a).normalized()
	var basis = orient_y(up)
	var other = top if top >= 0 else r
	var slope = (r - other) / (b - a).length()
	var start = vertices.size()
	for i in sides:
		var angle = TAU * i / sides
		var axis = basis.x * sin(angle) + basis.z * cos(angle)
		var normal = (axis + up * slope).normalized()
		vertex(a + axis * r, normal, color)
		vertex(b + axis * other, normal, color)
		vertex(a + axis * r, -up, color)
		vertex(b + axis * other, up, color)
	for i in sides:
		var k = start + i * 4
		var l = start + ((i + 1) % sides) * 4
		quad(k, l, l + 1, k + 1)
		if i > 0 and i < sides - 1:
			indices.append(start + 2)
			indices.append(k + 2)
			indices.append(l + 2)
			indices.append(start + 3)
			indices.append(l + 3)
			indices.append(k + 3)

func beam(a: Vector3, b: Vector3, width: float, color: Color, depth: float = 0, bevel: float = 0):
	box((a + b) * 0.5, Vector3(width, a.distance_to(b), depth if depth > 0 else width), color, bevel, orient_y(b - a))

func line(points: Array, radius: float, color: Color, sides: int = 6):
	for i in range(1, points.size()):
		rod(points[i - 1], points[i], radius, color, sides)
		if i < points.size() - 1:
			ball(points[i], Vector3.ONE * radius, color, Basis.IDENTITY, sides, 4)

func loop(center: Vector3, radius: float, thickness: float, color: Color, rot: Basis = Basis.IDENTITY, sides: int = 24, tube: int = 6):
	# A torus in the XY plane, used for glasses, wheels and the relay halo.
	var start = vertices.size()
	for i in sides:
		var tangent = rot * Vector3(cos(i * TAU / sides), sin(i * TAU / sides), 0)
		for j in tube:
			var angle = j * TAU / tube
			var n = tangent * cos(angle) + rot.z * sin(angle)
			vertex(center + radius * tangent + thickness * n, n, color)
	for i in sides:
		var a = start + i * tube
		var b = start + ((i + 1) % sides) * tube
		for j in tube:
			var k = (j + 1) % tube
			quad(a + j, b + j, b + k, a + k)

