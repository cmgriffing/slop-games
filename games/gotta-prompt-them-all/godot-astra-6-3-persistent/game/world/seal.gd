extends Node3D
## Cast metal, enamel and raised emblems for the twelve council seals.
const Sculpt=preload("res://game/world/sculpt.gd")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const BRASS=Color("e99723")
const GOLD=Color("ffce50")
const WHITE=Color("fff0be")
const INK=Color("1b2542")
const ENAMEL=["c93e36","a63154","006cac","24834f","d03568","5d44b3",
	"008590","23616a","a52d8c","9f3e28","314889","c84316"]
const TITLES=["The first loaf","Night lantern","The return crossing","Borrowed spring",
	"Color study","One more try","Public orbit","Open frequency",
	"After hours","The handwheel","The people's hall","Harbor light"]

static var medals={}
var area=0
var tint: Color
var metal=Sculpt.new()
var glaze=Sculpt.new()

func build(district: int):
	area=district
	tint=Color(ENAMEL[area])
	if not medals.has(area):
		_cast()
		_emblem()
		medals[area]=[metal.mesh("metal"),glaze.mesh("gloss")]
	for surface in medals[area]:
		var piece=MeshInstance3D.new()
		add_child(piece)
		piece.mesh=surface
	metal=null
	glaze=null
	return self

func _cast():
	metal.rod(-Z*0.115,Z*0.081,1.0,BRASS,64)
	metal.rod(Z*0.073,Z*0.133,0.983,GOLD,64)
	metal.loop(Z*0.115,0.958,0.045,GOLD,Basis.IDENTITY,64)
	metal.loop(Z*0.148,0.789,0.032,WHITE,Basis.IDENTITY,64)
	glaze.rod(Z*0.132,Z*0.157,0.767,tint.darkened(0.32),64)
	glaze.rod(Z*0.154,Z*0.167,0.734,tint,64)
	for j in 48:
		var angle=TAU*j/48
		var basis=Basis(Z,angle)
		var d=basis*Y
		metal.box(d*0.996,Vector3(0.056,0.036,0.136),GOLD,0.014,basis)
		if j%4==0:
			var p=d*0.87+Z*0.137
			glaze.box(p,Vector3(0.069,0.069,0.031),tint,0.012,Basis(Z,PI/4+angle))
		else:
			metal.ball(d*0.87+Z*0.137,Vector3.ONE*0.021,WHITE,Basis.IDENTITY,8,4)
	metal.transform.origin=Z*0.183
	glaze.transform.origin=Z*0.183

func _prism(a: Vector3,b: Vector3,c: Vector3,tint_a: Color):
	metal.triangle(a+Z*0.035,b+Z*0.035,c+Z*0.035,tint_a)
	for side in [[a,b],[b,c],[c,a]]:
		var p=side[0]
		var q=side[1]
		metal.panel(p,q,q+Z*0.035,p+Z*0.035,BRASS)

func _bar(x: float,y: float,w: float,h: float,t: Color=GOLD):
	metal.box(Vector3(x,y,0.019),Vector3(w,h,0.081),t,0.024)

func _emblem():
	match area:
		0: # Scored bread above a wheat wreath.
			metal.ball(Vector3(0,0.048,0.0),Vector3(0.511,0.257,0.111),GOLD,Basis(Z,0.26),30,14)
			for i in [-1,0,1]:
				metal.ball(Vector3(i*0.166,0.108+i*0.044,0.099),Vector3(0.038,0.117,0.023),WHITE,Basis(Z,0.637))
			for i in 9:
				var turn=Basis(Z,(i-4)*0.204)
				metal.ball(turn*(-Y*0.471),Vector3(0.047,0.091,0.036),WHITE,turn*Basis(Z,-0.831 if i<4 else 0.831))
		1:
			metal.ball(Y*0.094,Vector3(0.372,0.397,0.054),GOLD)
			for j in [-1,1]:
				glaze.ball(Vector3(j*0.175,0.09,0.042),Vector3(0.067,0.337,0.041),tint)
			for h in [0.474,-0.311]:_bar(0,h,0.448,0.091,WHITE)
			for j in [-1,0,1]:_bar(j*0.112,-0.488,0.053,0.188)
		2:
			_prism(Vector3(-0.441,-0.177,0),Vector3(-0.054,-0.177,0),Vector3(-0.054,0.568,0),WHITE)
			_prism(Vector3(0.033,-0.177,0),Vector3(0.432,-0.177,0),Vector3(0.033,0.354,0),GOLD)
			_bar(0,-0.29,0.984,0.104)
			_bar(0,-0.383,0.779,0.089,WHITE)
		3:
			metal.beam(Vector3(0,-0.491,0.0),Y*0.154,0.081,WHITE,0.089,0.029)
			for s in [-1,1]:
				var rot=Basis(Z,s*0.827)
				metal.ball(Vector3(s*0.229,0.166+0.122*s,0.0),Vector3(0.309,0.152,0.071),WHITE if s==1 else GOLD,rot)
			_bar(0,-0.442,0.532,0.077)
		4:
			metal.ball(Vector3(0,0.033,0),Vector3(0.563,0.443,0.087),WHITE,Basis(Z,0.434))
			for i in 4:
				var p=Vector3(-0.327+i*0.208,0.228+sin(i-1.62)*0.109,0.083)
				glaze.rod(p,p+Z*0.019,0.081,[Color("1473ad"),Color("00af80"),BRASS,tint][i],16)
			glaze.rod(Vector3(-0.137,-0.131,0),Vector3(-0.137,-0.131,0.097),0.091,tint,20)
			metal.beam(Vector3(0.067,-0.531,0.113),Vector3(0.482,0.097,0.113),0.094,BRASS,0.058,0.029)
		5:
			metal.box(-Y*0.092,Vector3(1.108,0.532,0.101),WHITE,0.127)
			metal.rod(Vector3(0,0,0),Vector3(0,0.347,0),0.043,BRASS)
			metal.ball(Y*0.398,Vector3.ONE*0.138,GOLD)
			for j in 2:
				glaze.box(Vector3(-0.271,-0.092,0.071),Vector3(0.326,0.123,0.074),INK,0.021,Basis(Z,j*PI/2))
				glaze.ball(Vector3(0.206+j*0.171,-0.149+j*0.11,0.073),Vector3.ONE*0.072,tint)
		6:
			metal.ball(Vector3.ZERO,Vector3(0.214,0.214,0.112),WHITE)
			for i in [-1,1]:
				var plane=Basis(Z,i*0.692)*Basis(X,1.174)
				metal.loop(Vector3.ZERO,0.591,0.035,GOLD,plane,48)
				metal.ball(plane*X*0.59*i,Vector3.ONE*0.075,WHITE)
		7:
			for side in [-1,1]:
				metal.beam(Vector3(0,0.207,0),Vector3(side*0.228,-0.48,0),0.075,WHITE)
				for j in 2:
					var r=0.29+j*0.181
					for k in range(-3,3):
						var from=Vector3(cos(0.197*k)*side,sin(0.197*k),0)
						var to=Vector3(cos(0.197*(k+1))*side,sin(0.197*(k+1)),0)
						metal.rod(Y*0.22+from*r,Y*0.22+to*r,0.044,GOLD)
			_bar(0,-0.248,0.271,0.076)
			metal.ball(Y*0.231,Vector3.ONE*0.119,WHITE)
		8:
			for j in 2:
				var p=Vector3(j*0.467-0.328,j*0.132-0.311,0.0)
				metal.ball(p,Vector3(0.174,0.129,0.055),WHITE,Basis(Z,0.347))
				_bar(p.x+0.118,p.y+0.294,0.092,0.608)
			metal.beam(Vector3(-0.24,0.249,0),Vector3(0.304,0.39,0),0.17,GOLD,0.092)
		9:
			metal.loop(Vector3.ZERO,0.334,0.121,WHITE,Basis.IDENTITY,36)
			for j in 8:
				var rot=Basis(Z,j*PI/4)
				metal.box(rot*Y*0.494,Vector3(0.192,0.224,0.07),GOLD,0.029,rot)
		10:
			_prism(Vector3(-0.539,0.23,0),Vector3(0.539,0.23,0),Y*0.542,GOLD)
			for i in [-1,0,1]:_bar(i*0.281,-0.061,0.138,0.487,WHITE)
			_bar(0,-0.397,0.947,0.108)
		11:
			_prism(Vector3(-0.217,-0.456,0),Vector3(0.217,-0.456,0),Y*0.712,WHITE)
			_bar(0,0.159,0.381,0.17)
			_bar(0,0.297,0.452,0.081,WHITE)
			_bar(0,-0.486,0.631,0.091)
			_prism(Vector3(-0.198,0.34,0),Vector3(0.198,0.34,0),Y*0.57,GOLD)
			for side in [-1,1]:
				metal.beam(Vector3(0.314*side,0.124,0),Vector3(0.587*side,0.219,0),0.079,GOLD,0.048,0.019)
				metal.beam(Vector3(0.313*side,0.081,0),Vector3(0.601*side,-0.058,0),0.05,WHITE,0.058,0.012)
