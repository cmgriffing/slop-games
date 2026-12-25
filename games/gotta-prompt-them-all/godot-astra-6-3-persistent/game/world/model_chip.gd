extends Node3D
## A numbered cartridge with a ceramic provider tile and raised circuit traces.
const Sculpt = preload("res://game/world/sculpt.gd")
const Arch = preload("res://game/world/architecture.gd")
const C = preload("res://game/core/catalog.gd")
const INK = Color("101d38")
const CREAM = Color("fff7e6")
const BRASS = Color("ce771d")
const GOLD = Color("ffcc54")
const SHELLS = {
	"openai":"00aa97","anthropic":"ff794e","google":"3074e6","mistralai":"fd481e",
	"meta-llama":"26a2cc","deepseek":"3152d2","qwen":"945be7"
}
const Z = Vector3.BACK
const Y = Vector3.UP
const X = Vector3.RIGHT

func build(id: String):
	var model = C.MODELS[id]
	var number = C.MODELS.keys().find(id)+1
	var color = Color(SHELLS[model.provider])
	var plated = Sculpt.new()
	var case = Sculpt.new()
	var light = Sculpt.new()
	var ceramic = Sculpt.new()
	var rim = GOLD if model.district>=6 else Color("d4eeff")
	case.box(Vector3.ZERO,Vector3(1.698,1.734,0.24),INK,0.088)
	plated.box(Z*0.033,Vector3(1.668,1.708,0.23),rim,0.08)
	case.box(Z*0.061,Vector3(1.612,1.652,0.233),color,0.078)
	case.box(Z*0.122+Y*0.055,Vector3(1.427,1.296,0.147),color.darkened(0.55),0.068)
	# A small run of pins for each edge and insulated sockets on the back.
	for i in 12:
		var k=(i-5.5)*0.123
		for d in [-1,1]:
			plated.box(Vector3(k,d*0.876,0),Vector3(0.072,0.187,0.125),BRASS,0.019)
			plated.box(Vector3(k,d*0.914,0.012),Vector3(0.075,0.097,0.123),GOLD,0.015)
			plated.box(Vector3(d*0.854,k,0),Vector3(0.198,0.072,0.115),BRASS,0.022)
			plated.box(Vector3(d*0.904,k,0.008),Vector3(0.099,0.074,0.114),GOLD,0.011)
			plated.rod(Vector3(k,d*0.691,-0.119),Vector3(k,d*0.691,-0.147),0.033,GOLD,10)
	case.box(-Z*0.131,Vector3(1.142,1.142,0.058),color.darkened(0.51),0.027)
	for i in 7:
		for j in 7:
			var dot=Vector3((i-3)*0.145,(j-3)*0.145,-0.159)
			plated.rod(dot,dot-Z*0.016,0.034,BRASS,10)
	for d in [-1,1]:
		for e in [-1,1]:
			var p=Vector3(d*0.704,e*0.723,0.186)
			plated.rod(p-Z*0.026,p+Z*0.004,0.042,INK)
			plated.rod(p,p+Z*0.012,0.033,rim)
			case.box(p+Z*0.013,Vector3(0.044,0.012,0.009),INK,0,Basis(Z,d*0.67))
		for i in 7:
			var y=0.053+(i-3)*0.148
			var tip=Vector3(d*(0.612 if i%2==0 else 0.561),y,0.201)
			var knee=Vector3(d*0.51,y,0.201)
			plated.rod(tip,knee,0.012,GOLD,8)
			plated.rod(knee,Vector3(d*0.343,0.053+(i-3)*0.094,0.201),0.012,GOLD,8)
			light.rod(tip,tip+Z*0.009,0.027,CREAM if number & (1<<(i%5)) else color.lightened(0.21),12)
	var origin=Y*0.054+Z*0.197
	plated.rod(origin,origin+Z*0.045,0.528,BRASS,64)
	plated.loop(origin+Z*0.042,0.491,0.038,rim,Basis.IDENTITY,64)
	ceramic.rod(origin+Z*0.034,origin+Z*0.064,0.461,Color.WHITE,64)
	var badge=Sprite3D.new()
	badge.texture=C.logo(model.provider)
	badge.pixel_size=0.636/badge.texture.get_width()
	badge.position=origin+Z*0.069
	badge.double_sided=false
	add_child(badge)
	case.box(-Y*0.697+Z*0.186,Vector3(1.156,0.14,0.054),INK,0.024)
	Arch.lettering(self,"SF   /   %02d"%number,Vector3(0,-0.694,0.217),0.473,CREAM,0.094)
	for d in [-1,1]:
		for i in 3:
			light.box(Vector3((0.331+i*0.079)*d,-0.696,0.215),Vector3(0.041,0.061,0.01),GOLD if model.district>=i*4 else color)
	case.put(self,"gloss")
	plated.put(self,"metal")
	light.put(self,"light")
	ceramic.put(self,"flat")
	return self
