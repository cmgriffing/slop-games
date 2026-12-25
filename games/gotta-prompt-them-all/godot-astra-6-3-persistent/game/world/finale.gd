extends Node3D
## A group portrait at Beacon Point. Every district's vote lights one lamp.
const Person = preload("res://game/actors/person.gd")
const Drone = preload("res://game/actors/pip.gd")
const Sculpt = preload("res://game/world/sculpt.gd")
const Bay = preload("res://game/world/bay.gd")
const Light = preload("res://game/world/atmosphere.gd")
const Props = preload("res://game/world/props.gd")
const X = Vector3.RIGHT
const Y = Vector3.UP
const Z = Vector3.BACK
const GOLD = Color("ffd054")
const TEAL = Color("41ffd2")
const ROSE = Color("ff6896")
const SKY = Color("60deff")
const WOOD = Color("cd834e")
const RAIL = Color("292d56")
const WHITE = Color("fff0ce")
const CAST = ["Ina","June","Kit","Ivo","Mira"]
const WIDTH = 42
const COUNT = 6

var camera: Camera3D
var motion = true
var t = 0.0
var cast = []
var flares: MultiMesh
var bulbs = []
var next_wave = 0.3
var phase = 0
var light

func setup(s: Dictionary, high: bool, animated: bool):
	motion=animated
	camera=Camera3D.new()
	add_child(camera)
	camera.current=true
	camera.fov=39.25
	camera.far=190
	var env=Light.light(self,camera,10,true,high,18.0)
	env.fog_depth_begin=19
	env.fog_density=0.39
	env.glow_intensity=0.746
	if camera.attributes:
		camera.attributes.dof_blur_amount=0.025
	var bay = Bay.new()
	add_child(bay)
	bay.build(10,true)
	_stage(s.seals)
	_group()
	_bursts()
	light=Light.glow(self,Vector3(0,3.24,2.866),Color("ffc375"),8.46,1.679)
	Light.glow(self,Vector3(-3.2,2.345,1.75),Color("ffaaa4"),6.14,1.211)
	Light.glow(self,Vector3(3.16,2.893,1.32),Color("97f1ff"),6.48,1.184)
	_process(0)

func _stage(votes: Array):
	var m=Sculpt.new()
	var bulbs_mesh=Sculpt.new()
	for i in 18:
		m.box(Vector3(0,-0.119,0.446*i-4.428),Vector3(23,0.231,0.443),WOOD.lightened((i%4)*0.037),0.017)
	Props.fence(m,Vector3(-11,0,-3.316),Vector3(11,0,-3.316),0.862,RAIL)
	for side in [-1,1]:
		var end = Vector3(6.443*side,4.932,-3.115)
		m.rod(end-Y*5.064,end,0.074,RAIL)
		m.rod(end,end+Y*0.157,0.114,GOLD)
		Props.pennants(m,end,Vector3(9.331*side,4.317,0.729),1.02)
		Props.lamp(self,m,bulbs_mesh,Vector3(5.561*side,0,-2.611),true)
		for i in 2:
			var start=Vector3(5.35*side,0.23,-2.924+i*0.656)
			m.box(start,Vector3(1.218,0.46,0.58),RAIL,0.081)
			for j in 6:
				var p=start+Vector3((j-2.5)*0.214,0.309+0.126*cos(j),0.037)
				m.rod(p-Y*0.19,p+Y*0.112,0.034,TEAL,6)
				m.ball(p+Y*0.105,Vector3.ONE*0.134,[GOLD,ROSE,WHITE][j%3])
	# Twelve inset lamps, from Juniper Hill at the left to Beacon on the right.
	var bar=Vector3(0,0.174,1.277)
	m.box(bar,Vector3(8.222,0.344,0.263),RAIL,0.079)
	m.box(bar+Y*0.182,Vector3(8.286,0.054,0.323),WOOD,0.022)
	for i in 12:
		var p=bar+X*((i-5.5)*0.653)+Z*0.151
		m.rod(p,p+Z*0.042,0.133,WHITE,18)
		var jewel=Sculpt.new()
		jewel.rod(-Z*0.026,Z*0.039,0.111,TEAL if votes[i]==0 else GOLD,24)
		var b=jewel.put(self,"light")
		b.position=p+Z*0.061
		bulbs.append(b)
	m.put(self)
	bulbs_mesh.put(self,"light")

func _group():
	for i in CAST.size():
		var friend=Person.new().build(CAST[i],"Baker" if i==1 else "")
		add_child(friend)
		friend.position=Vector3((i-2)*1.627,0.011,0.308-0.255*absi(i-2))
		friend.rotation.y=(2-i)*0.222
		friend.head_turn=(i-2)*0.123
		if i!=2:friend.scale*=0.941
		Light.shadow(friend,Vector2(1.467,1.069))
		cast.append(friend)
	var pip=Drone.new()
	add_child(pip)
	pip.position=Vector3(0.815,2.542,0.031)
	pip.scale*=0.754
	pip.rotation.y=-0.186

func _bursts():
	var fleck=Sculpt.new()
	fleck.box(Vector3.ZERO,Vector3(0.093,0.25,0.08),Color.WHITE)
	var emitter=MultiMeshInstance3D.new()
	add_child(emitter)
	flares=MultiMesh.new()
	flares.transform_format=MultiMesh.TRANSFORM_3D
	flares.use_colors=true
	flares.mesh=fleck.mesh("light")
	flares.instance_count=WIDTH*COUNT
	emitter.multimesh=flares
	emitter.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in COUNT:
		for j in WIDTH:
			var color = [TEAL,GOLD,ROSE,SKY,GOLD,ROSE][i]
			flares.set_instance_color(i*WIDTH+j,WHITE if j%6==0 else color)

func _scatter():
	for i in COUNT:
		var progress=fposmod(t*0.307+0.461*i+0.124,1.0)
		var center=Vector3(-9.27+i*3.522,4.98+1.06*sin(i*3.827),-13.51-i%2*4.764)
		var size=0.035+sin(PI*pow(progress,0.661))*1.661
		for j in WIDTH:
			var k=i*WIDTH+j
			var angle=j*TAU/WIDTH+0.616*i
			var aim=Vector3(-sin(angle),cos(angle),sin(k*0.619))
			var position=center+aim*sqrt(progress)*(1.251+0.473*(j%4))-Y*(2.76*progress*progress)
			var angle_z=angle+sin(angle)*progress*progress*0.926
			var basis=Basis(Z,angle_z).scaled(Vector3.ONE*size)
			flares.set_instance_transform(k,Transform3D(basis,position))

func _process(delta):
	if not camera or (not motion and delta>0):return
	t+=delta
	next_wave-=delta
	if next_wave<=0:
		var act_index=[2,1,3,4,0,2][phase%6]
		cast[act_index].act("win" if phase%3==0 else "wave")
		phase+=1
		next_wave=1.811
	for i in 12:
		var offset=fposmod(t*4.911-i+18,18)
		bulbs[i].scale=Vector3.ONE*(0.989-0.446*maxf(0.0,1.0-offset))
	camera.position=Vector3(sin(t*0.318)*0.311,1.387,8.514+0.114*cos(t*0.492))
	camera.look_at(Vector3(0,0.414,0.014))
	_scatter()
	light.light_energy=2.223+0.159*sin(t*2.261)
