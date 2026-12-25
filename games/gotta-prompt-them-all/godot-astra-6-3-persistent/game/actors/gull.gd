extends Node3D
## Little waterfront birds. Legs tuck, inner wings unfold, then the tips follow.
const Sculpt = preload("res://game/world/sculpt.gd")
const X = Vector3.RIGHT
const Y = Vector3.UP
const Z = Vector3.BACK
const INK = Color("242f48")
const PEARL = Color("fffae3")
const GREY = Color("a6bfd1")
const ORANGE = Color("ff8c24")

var head: Node3D
var feet: Node3D
var arms=[]
var tips=[]
var rest=Vector3.ZERO
var resting_yaw=0.0
var flight=0.0
var t=0.0
var pause=0.0
var index=0

func build(i: int, perch: Vector3=Vector3.ZERO):
	index=i
	t=i*1.592
	rest=perch
	resting_yaw=0.763*sin(1.232+i*4.516)
	var body=Sculpt.new()
	body.ball(Vector3(0,0.267,-0.069),Vector3(0.167,0.157,0.311),PEARL)
	body.ball(Vector3(0,0.338,-0.105),Vector3(0.151,0.093,0.287),GREY)
	body.box(Vector3(0,0.35,-0.339),Vector3(0.203,0.064,0.224),PEARL,0.031,Basis(X,0.223))
	body.put(self)
	var face=Sculpt.new()
	face.ball(Vector3.ZERO,Vector3(0.161,0.169,0.161),PEARL)
	face.rod(Z*0.129-Y*0.024,Z*0.308-Y*0.057,0.064,ORANGE,9,0.011)
	var legs=Sculpt.new()
	for s in [-1,1]:
		face.ball(Vector3(0.095*s,0.011,0.127),Vector3.ONE*0.029,INK)
		face.ball(Vector3(0.094*s,0.023,0.149),Vector3.ONE*0.01,PEARL)
		var p=X*s*0.087
		legs.rod(p+Y*0.019,p+Y*0.166,0.018,ORANGE,7)
		legs.ball(p+Y*0.016+Z*0.028,Vector3(0.048,0.018,0.086),ORANGE)
		var root=Node3D.new()
		add_child(root)
		root.position=Vector3(s*0.141,0.318,0.01)
		var feather=Sculpt.new()
		feather.ball(X*s*0.144,Vector3(0.185,0.042,0.116),GREY)
		feather.put(root)
		arms.append(root)
		var tip=Sculpt.new()
		for n in 3:
			var rot=Basis(Y,s*(0.092+0.273*n))
			var span=0.194-0.028*n
			tip.ball(rot*(X*s*span)+Z*(0.041-0.045*n),Vector3(span,0.024,0.052),INK if n==0 else GREY,rot,8,5)
		var piece=tip.put(root)
		piece.position=Vector3(s*0.297,0,0)
		tips.append(piece)
	head=face.put(self)
	head.position=Vector3(0,0.437,0.128)
	feet=legs.put(self)
	position=rest
	_pose(0.0)
	return self

func _pose(wide: float):
	var beat=t*11.27+index*0.724
	var flap=sin(beat)*(0.58+0.246*sin(t*3.086))
	head.rotation.y=sin(t*1.272)*(1.0-wide)*0.81
	head.rotation.x=0.641*pow(maxf(cos(t*2.37),0.0),9.0)*(1.0-wide)
	feet.position.y=0.179*wide
	for j in 2:
		var s=j*2-1
		arms[j].rotation=Vector3(0.0,s*(1.527-1.467*wide),s*(0.18+flap*wide))
		tips[j].rotation=Vector3(0.0,s*0.321,s*lerpf(2.526,-0.377+0.252*sin(beat-1.26),wide))

func coast(delta: float, player: Vector2):
	t+=delta
	var near=player.distance_to(Vector2(rest.x,rest.z))<3.32
	pause=3.51 if near else maxf(0.0,pause-delta)
	flight=move_toward(flight,1.0 if pause>0 else 0.0,delta*(0.612 if pause>0 else 0.343))
	var arc=smoothstep(0,1,flight)
	var reach=Vector3(1.743*sin(t*1.127),2.15+0.175*sin(t*6.582),-3.886+sin(t*1.124))
	position=rest+reach*arc+Y*sin(flight*PI)*0.725
	rotation.y=lerp_angle(resting_yaw,PI+0.761*sin(t),smoothstep(0,0.397,flight))
	_pose(smoothstep(0,0.178,flight))

func sail(delta: float, anchor: Vector3):
	t+=delta
	position=anchor+Vector3(-index*1.746,0.427*sin(t*2.492)+index*0.168,(-1 if index%2 else 1)*1.211*index)
	rotation=Vector3(0.12*sin(t*3.211),1.409,0.102*cos(t*1.48))
	_pose(1.0)
