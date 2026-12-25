extends Node3D
## One instanced mesh per district. The color and density follow the planting palette.
const Sculpt=preload("res://game/world/sculpt.gd")
const Light=preload("res://game/world/atmosphere.gd")
const PALETTES=[
	["80c752","fedf69",91],["f06428","fecf66",142],["ffffff","ffffff",0],
	["ff8298","fff6fb",253],["eb4069","fff3ac",95],["ff8dd7","80effc",94],
	["60a369","feae6c",60],["b0c667","60876c",113],["ec70fb","ffcb65",164],
	["cf6257","ffcc72",84],["28b5ff","ffe67f",101],["ffb126","ffea55",38],
]
var material
var lamp: OmniLight3D
var t=0.0

func setup(district: int, high: bool):
	var palette=PALETTES[district]
	var night=Light.is_night(district)
	# Soft warm bounce on the speakers, especially under the night-market awnings.
	lamp=Light.glow(self,Vector3.ZERO,Color("ffd8b1"),5.6,1.24 if night else 0.37)
	if palette[2]==0 or not high:return
	var mesh=Sculpt.new()
	if night:
		mesh.ball(Vector3.ZERO,Vector3(0.036,0.042,0.036),Color.WHITE,Basis.IDENTITY,5,4)
	else:
		var a=Vector3(-0.105,0,-0.01)
		var b=Vector3(0.082,0,0.013)
		mesh.triangle(a,Vector3(-0.018,0.036,0.057),b,Color.WHITE)
		mesh.triangle(b,Vector3(-0.014,0.043,-0.053),a,Color.WHITE)
	var nodes=MultiMeshInstance3D.new()
	var data=MultiMesh.new()
	data.transform_format=MultiMesh.TRANSFORM_3D
	data.use_custom_data=true
	data.mesh=mesh.mesh()
	data.instance_count=palette[2]
	var rng=RandomNumberGenerator.new()
	rng.seed=district*883+39103
	for i in data.instance_count:
		var origin=Vector3(rng.randf_range(-24.5,21.5),0,rng.randf_range(-16.35,16.53))
		data.set_instance_transform(i,Transform3D(Basis.IDENTITY,origin))
		data.set_instance_custom_data(i,Color(rng.randf(),rng.randf(),rng.randf(),rng.randf()))
	nodes.multimesh=data
	nodes.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nodes.custom_aabb=AABB(Vector3(-28,-1,-19),Vector3(58,9,40))
	material=ShaderMaterial.new()
	material.shader=preload("res://game/shaders/breeze.gdshader")
	material.set_shader_parameter("tint_a",Color(palette[0]))
	material.set_shader_parameter("tint_b",Color(palette[1]))
	material.set_shader_parameter("fireflies",night)
	nodes.material_override=material
	add_child(nodes)

func step(delta: float, subject: Vector3, view: Transform3D, active: bool):
	if active:t+=delta
	lamp.position=subject+Vector3.UP*1.25+view.basis.z*1.946
	if material:material.set_shader_parameter("clock",t)
