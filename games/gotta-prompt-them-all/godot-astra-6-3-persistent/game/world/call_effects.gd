extends Node3D
## Two little work surfaces appear on either side of a developing call.
## They describe direction as well as medium. A photo-to-song brief shows both.
const Sculpt = preload("res://game/world/sculpt.gd")
const C = preload("res://game/core/catalog.gd")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const INK=Color("132349")
const SLATE=Color("304881")
const ICE=Color("f4ffff")
const MINT=Color("43ffdc")
const GOLD=Color("ffbf25")
const PINK=Color("ff5596")
const VIOLET=Color("9741fc")
const BLUE=Color("3876fa")
const CYAN=Color("27cdf5")

static var cache={}
var leaves=[]
var movement=true

func build(animated: bool):
	movement=animated
	for d in [-1,1]:
		var frame=MeshInstance3D.new()
		frame.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(frame)
		var moving=MeshInstance3D.new()
		moving.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		frame.add_child(moving)
		leaves.append({"direction":d,"frame":frame,"detail":moving,"art":""})
	return self

static func media(kind: String) -> Array:
	var rule=C.SPECIALTIES[kind]
	match kind:
		"c":return ["prompt","code"]
		"k":return ["page","lens"]
		"d":return ["swatches","vector"]
	return ["prompt" if rule[0]=="text" else rule[0],"page" if rule[1]=="text" else rule[1]]

func set_brief(kind: String):
	var layout=media(kind)
	for i in 2:
		var leaf=leaves[i]
		var key=layout[i]
		leaf.art=key
		if not key in cache:_make(key)
		leaf.frame.mesh=cache[key][0]
		leaf.detail.mesh=cache[key][1]

func advance(p: float, failed: bool):
	for leaf in leaves:
		var d=leaf.direction
		var item=leaf.frame
		var moving=leaf.detail
		var start=0.024 if d<0 else 0.116
		var opened=smoothstep(start,0.203+start,p)
		var close=smoothstep(0.39,0.521,p) if d<0 else smoothstep(0.535,0.755,p)
		var scale_factor=opened*(1.0-close)
		item.visible=scale_factor>0.01
		if not item.visible:continue
		var rise=sin(clampf((p-start)*2.147,0.0,1.0)*PI)
		var reach=1.403
		var spin=0.0
		if movement:
			reach-=0.591*(1.0-opened)+(0.822 if d<0 else -0.325)*close
			spin=(1.0-opened)*0.964
			if d==1 and failed:spin-=close*3.9
		item.scale=Vector3.ONE*scale_factor
		item.position=Vector3(reach*d,1.127+0.202*rise if movement else 1.332,-0.296)
		if movement and d==1:item.position.y+=close*(-0.97 if failed else 0.482)
		item.rotation=Vector3(-0.085,-d*(0.125+spin),d*(-0.152+0.146*rise-spin*0.81))
		var t=p if movement else 0.319
		moving.transform=Transform3D.IDENTITY
		match leaf.art:
			"prompt","page":moving.position.x=0.372*(fposmod(t*3.278,1.0)-0.5)
			"code":moving.scale=Vector3.ONE*(0.864+0.124*sin(t*28.0))
			"audio":moving.scale.y=0.594+0.42*absf(sin(t*22.0+0.76*d))
			"lens":moving.position=Vector3(0.147*sin(t*17.0),0.072*cos(t*23.0),0)
			"swatches":moving.rotation.z=0.182*sin(t*15.4)
			"vector":moving.position=Vector3(0.105*cos(t*14.0),0.08*sin(t*11.252),0)
			"image":moving.position.y=sin(t*12.9+0.17*d)*0.216
			"video":moving.rotation.y=sin(t*14.0)*0.452

static func _make(art):
	var board=Sculpt.new()
	var detail=Sculpt.new()
	var rim=GOLD if art in ["audio","video","lens","swatches"] else MINT
	board.box(Vector3.ZERO,Vector3(0.95,0.668,0.093),INK,0.046)
	board.box(Z*0.051,Vector3(0.927,0.653,0.039),rim,0.018)
	board.box(Z*0.071,Vector3(0.894,0.615,0.033),INK,0.016)
	match art:
		"video","image":
			_landscape(board)
			if art=="video":
				for i in 7:
					for s in [-1,1]:
						board.box(Vector3((i-3)*0.121,s*0.267,0.097),Vector3(0.066,0.034,0.013),ICE)
				detail.rod(Z*0.155,Z*0.186,0.163,INK,28)
				detail.triangle(Vector3(-0.048,-0.089,0.19),Vector3(0.098,0,0.19),Vector3(-0.048,0.089,0.19),ICE)
			else:
				detail.box(Z*0.163,Vector3(0.857,0.021,0.018),ICE)
				for i in [-1,1]:
					for j in [-1,1]:
						var end=Vector3(i*0.384,j*0.199,0.145)
						board.line([end-X*i*0.072,end,end-Y*j*0.071],0.012,ICE)
		"prompt","page":
			for j in 3:
				board.rod(Vector3(-0.35+j*0.077,0.225,0.09),Vector3(-0.35+j*0.077,0.225,0.106),0.025,[PINK,GOLD,MINT][j],10)
			for i in 3:
				var left=-0.372+float(i==1)*0.117
				for j in 3:
					var w=[0.118,0.237,0.17][(j+i)%3]
					board.box(Vector3(left+w*0.5,0.104-i*0.111,0.098),Vector3(w,0.047,0.017),[MINT,ICE,PINK][(i+j)%3],0.008)
					left+=w+0.034
			detail.box(Vector3(0,-0.211,0.113),Vector3(0.115,0.032,0.022),GOLD)
		"code":
			for d in [-1,1]:
				detail.line([Vector3(d*0.208,-0.144,0.133),Vector3(d*0.358,0,0.133),Vector3(d*0.208,0.144,0.133)],0.038,MINT,10)
			detail.beam(Vector3(-0.083,-0.205,0.143),Vector3(0.083,0.205,0.143),0.065,GOLD,0.051)
		"audio":
			for i in 13:
				var h=[0.089,0.174,0.328,0.139,0.211,0.35,0.496,0.279,0.141,0.45,0.291,0.169,0.074][i]
				var x=(i-6)*0.063
				var tone=MINT.lerp(PINK,i/12.0)
				board.box(Vector3(x,0,0.098),Vector3(0.04,0.051,0.018),tone,0.008)
				detail.box(Vector3(x,0,0.117),Vector3(0.043,h,0.025),tone,0.011)
		"lens":
			for i in 4:
				board.box(Vector3(-0.07*(i%2),0.178-i*0.116,0.098),Vector3(0.68-(i%2)*0.144,0.045,0.015),SLATE)
			var p=Vector3(-0.049,0.037,0.129)
			detail.loop(p,0.156,0.027,MINT,Basis.IDENTITY,26)
			detail.beam(p+Vector3(0.108,-0.108,0),p+Vector3(0.264,-0.264,0),0.07,GOLD,0.041)
			detail.line([p+Vector3(-0.092,0.008,0),p+Vector3(-0.081,0.059,0),p+Vector3(-0.038,0.09,0)],0.011,ICE)
		"swatches":
			var hinge=Vector3(0,-0.203,0.104)
			for i in 5:
				var rot=Basis(Z,(i-2)*0.445)
				var axis=rot*Y
				var pos=hinge+axis*0.211+Z*i*0.023
				detail.box(pos,Vector3(0.152,0.477,0.027),[PINK,GOLD,VIOLET,BLUE,MINT][i],0.012,rot)
				detail.box(pos+axis*0.18+Z*0.014,Vector3(0.107,0.043,0.018),ICE,0,rot)
			detail.rod(hinge+Z*0.109,hinge+Z*0.126,0.032,INK)
		"vector":
			for i in [-1,1]:
				for j in [-1,1]:
					board.box(Vector3(i*0.266,j*0.161,0.114),Vector3.ONE*0.073,GOLD)
				board.box(Vector3(i*0.266,0,0.104),Vector3(0.017,0.319,0.019),ICE)
				board.box(Vector3(0,i*0.161,0.104),Vector3(0.543,0.017,0.019),ICE)
			detail.triangle(Vector3(-0.074,0.133,0.169),Vector3(-0.011,-0.129,0.169),Vector3(0.152,0.028,0.169),PINK)
			detail.beam(Vector3(0,0.073,0.169),Vector3(0.16,-0.129,0.169),0.052,PINK,0.031)
	cache[art]=[board.mesh("flat"),detail.mesh("flat")]

static func _landscape(board):
	board.box(Z*0.095,Vector3(0.817,0.448,0.026),CYAN,0.012)
	board.rod(Vector3(0.191,0.072,0.111),Vector3(0.191,0.072,0.116),0.092,GOLD,20)
	for j in 2:
		var left=Vector3(-0.4+j*0.233,-0.216,0.121+j*0.012)
		board.triangle(left,left+X*0.561,left+Vector3(0.26,0.361-0.12*j,0),[BLUE,VIOLET][j])
