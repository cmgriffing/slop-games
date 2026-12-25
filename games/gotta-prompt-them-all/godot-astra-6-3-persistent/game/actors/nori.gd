extends Node3D
## Paz's very own eighth client. After her side job, Nori also visits Kit's flat.
const Sculpt=preload("res://game/world/sculpt.gd")
const Light=preload("res://game/world/atmosphere.gd")
const RUSSET=Color("ed802e")
const FUR=Color("f39d47")
const WHITE=Color("fff3d7")
const NOSE=Color("251a32")
const RED=Color("ca213a")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
var tail: Node3D
var head: Node3D
var eyes: Node3D
var t=0.0
var friend: Node3D
var visitor=false

func build(host: Node3D, at: Vector3, rotation_y: float, follow: Node3D=null):
	host.add_child(self)
	position=at
	rotation.y=rotation_y
	friend=follow
	Light.shadow(self,Vector2(1.236,0.884))
	var body=Sculpt.new()
	body.ball(Vector3(0,0.318,-0.085),Vector3(0.248,0.281,0.319),RUSSET)
	body.ball(Vector3(0,0.384,0.082),Vector3(0.232,0.289,0.207),FUR)
	body.ball(Vector3(0,0.316,0.174),Vector3(0.172,0.247,0.143),WHITE)
	for d in [-1,1]:
		body.ball(Vector3(d*0.194,0.207,-0.104),Vector3(0.116,0.186,0.196),FUR)
		body.ball(Vector3(d*0.128,0.222,0.175),Vector3(0.077,0.205,0.092),FUR)
		body.ball(Vector3(d*0.128,0.073,0.221),Vector3(0.092,0.074,0.139),WHITE)
		body.ball(Vector3(d*0.219,0.066,-0.01),Vector3(0.104,0.066,0.136),WHITE)
	body.loop(Vector3(0,0.484,0.076),0.221,0.047,RED,Basis(X,PI*0.5),24)
	body.rod(Vector3(0,0.409,0.308),Vector3(0,0.409,0.346),0.057,Color("ffc631"),12)
	body.put(self)
	var brush=Sculpt.new()
	brush.ball(Vector3(0,0,0),Vector3(0.11,0.126,0.156),RUSSET)
	brush.ball(Vector3(0,0.106,-0.099),Vector3(0.109,0.179,0.111),FUR)
	brush.ball(Vector3(0,0.204,-0.078),Vector3(0.112,0.127,0.114),WHITE)
	brush.ball(Vector3(0,0.232,0.006),Vector3(0.093,0.084,0.14),WHITE,Basis(X,0.414))
	tail=brush.put(self)
	tail.position=Vector3(0.062,0.282,-0.381)
	var face=Sculpt.new()
	var gaze=Sculpt.new()
	face.ball(Vector3.ZERO,Vector3(0.337,0.292,0.291),FUR,Basis.IDENTITY,26,18)
	for d in [-1,1]:
		var ear=Vector3(d*0.191,0.138,-0.057)
		var tip=Vector3(d*0.288,0.406,-0.093)
		face.rod(ear,tip,0.151,RUSSET,12,0.029)
		face.ball(tip,Vector3.ONE*0.029,RUSSET)
		face.rod(ear+Z*0.099,tip-Y*0.06+Z*0.047,0.086,Color("8e4033"),12,0.013)
		face.ball(Vector3(d*0.198,-0.092,0.068),Vector3(0.151,0.113,0.141),WHITE)
		face.ball(Vector3(d*0.085,-0.08,0.219),Vector3(0.163,0.131,0.127),WHITE)
		face.ball(Vector3(d*0.162,0.125,0.219),Vector3(0.047,0.028,0.028),WHITE,Basis(Z,-d*0.239))
		gaze.ball(Vector3(d*0.171,0,0.247),Vector3(0.039,0.051,0.036),NOSE)
		gaze.ball(Vector3(d*0.171-0.008,0.014,0.279),Vector3.ONE*0.012,WHITE)
		face.line([Vector3(0,-0.086,0.329),Vector3(d*0.051,-0.115,0.342),Vector3(d*0.101,-0.08,0.345)],0.008,NOSE,7)
	face.ball(Vector3(0,0.045,0.267),Vector3(0.051,0.192,0.047),WHITE)
	face.ball(Vector3(0,-0.056,0.331),Vector3(0.057,0.038,0.041),NOSE)
	face.ball(Vector3(0,-0.152,0.309),Vector3(0.046,0.053,0.024),Color("ff677a"))
	head=face.put(self)
	head.position=Vector3(0,0.728,0.082)
	eyes=gaze.put(head)
	eyes.position=Y*0.044
	return self

func _process(delta):
	t+=delta
	var look=0.0
	visitor=friend and friend.position.distance_to(position)<3.35
	if visitor:
		var toward=friend.position-position
		look=clampf(angle_difference(rotation.y,atan2(toward.x,toward.z)),-0.98,0.98)
	head.rotation.y=lerp_angle(head.rotation.y,look+sin(t*1.878)*0.153,1.0-exp(-delta*5.1))
	head.rotation.x=-0.154+0.065*cos(t*2.768)
	head.rotation.z=0.318*pow(maxf(0.0,sin(t*1.329)),5)
	head.position.y=0.737+0.013*sin(t*3.113)
	tail.rotation.z=-0.569+sin(t*8.743)*(0.84 if visitor else 0.433)
	tail.rotation.y=-0.461+sin(t*8.743)*(1.066 if visitor else 0.516)
	eyes.scale.y=clampf(absf(fmod(t,3.43)-1.917)*14.0,0.041,1.0)
