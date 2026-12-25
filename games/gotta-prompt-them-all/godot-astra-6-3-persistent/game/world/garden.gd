extends RefCounted
## Stylized mature crowns, ground cover and the small festival gardens.
const Sculpt = preload("res://game/world/sculpt.gd")
const BARK = Color("713f34")
const LIMB = Color("935436")
const GREEN = Color("50a952")
const X = Vector3.RIGHT
const Y = Vector3.UP
const Z = Vector3.BACK
const LEAVES = ["59af4d","ef7731","46806d","73bb44","dc497b","8259b8","64aa65","497956","c03c79","c47633","9274ca","ffa820"]
const PETALS = ["fee6a0","ff6e62","b9e2ff","fff9d8","ffacde","ffa3e9","f9df51","a8d7c1","66fcec","ffc44c","f6808f","fff2b4"]
static var trees = {}

static func tree(parent: Node3D, area: int, p: Vector3, size: float, variant: int = 0) -> Node3D:
	var key = "%d.%d" % [area, variant%3]
	if not trees.has(key):
		if area==7 or (area==3 and variant%3==0):
			trees[key] = _evergreen(variant%3)
		elif area in [2,6] or (area==11 and variant%3==1):
			trees[key] = _palm(variant%3)
	if not trees.has(key):
		var m = Sculpt.new()
		var rng = RandomNumberGenerator.new()
		rng.seed = area * 171 + variant%3*3529
		var main = Color(LEAVES[area])
		if variant%3 == 2 and area in [0,3,4,6,11]:
			main = Color("efac24") if area!=3 else Color("eb728b")
		m.rod(Vector3.ZERO, Vector3(0.077,1.899,0.007),0.201,BARK,9,0.132)
		m.rod(Vector3(0.077,1.85,0.007), Vector3(-0.092,3.3,0.073), 0.148,LIMB,8,0.051)
		for i in 6:
			var angle = i*1.047
			var dir = Vector3(cos(angle),0,sin(angle))
			m.rod(Y*0.43, dir*0.435,0.135,BARK,6,0.063)
			var height = 1.52 + 0.125*i
			m.rod(Vector3(0.041,height,0),dir*0.891 + Y*(height+0.682),0.105,BARK,8,0.073)
			m.rod(dir*0.868 + Y*(height+0.662),dir*1.163 + Y*(height+1.631),0.08,LIMB,7,0.041)
			var center = dir*1.012 + Y*(height+1.357)
			_crown(m,rng,center,1.0,main,area)
		_crown(m,rng,Vector3(0.031,4.131,-0.122),1.264,main.lightened(0.04),area)
		trees[key] = m.mesh("garden")
	var instance = MeshInstance3D.new()
	instance.mesh = trees[key]
	parent.add_child(instance)
	instance.position = p
	instance.scale = Vector3.ONE * size
	instance.rotation.y = variant*4.68
	return instance

static func _crown(m, rng, p: Vector3, r: float, color: Color, area: int):
	var shade = color.darkened(0.18)
	m.ball(p,Vector3(1.0,0.829,0.946)*r,shade, Basis.IDENTITY,10,6)
	for i in 23:
		var h = rng.randf_range(-0.8,1.0)
		var theta = i * 2.399963
		var radius = sqrt(1.0 - h*h)
		var dir = Vector3(cos(theta)*radius,h*0.933,sin(theta)*radius)
		var center = p + dir * r * 0.821
		var tint = shade.lerp(color,clampf(h+0.7,0.0,1.0)).lightened(rng.randf_range(0,0.113))
		if h > 0.45:
			tint = tint.lerp(Color(PETALS[area]),h*0.14)
		m.ball(center,Vector3(0.442,0.371,0.451)*r,tint,Basis.IDENTITY,7,5)
		for k in 4:
			var d = dir + Vector3(rng.randf_range(-0.688,0.688),rng.randf_range(-0.641,0.641),rng.randf_range(-0.681,0.681))
			var base = center + d*0.283*r
			var edge = Vector3(0.117*r,0,0).rotated(Y,rng.randf_range(0,TAU))
			m.triangle(base-edge,base+d*r*0.166,base+edge,tint.lightened(0.19))

static func _evergreen(variant: int):
	var m=Sculpt.new()
	var leaf = [Color("247354"),Color("296757"),Color("418563")][variant]
	m.rod(Vector3.ZERO,Y*5.436,0.203,BARK,9,0.056)
	for j in 5:
		var h=1.414+j*0.737
		var r=1.42-j*0.205
		var color=leaf.lightened(0.055*j)
		m.rod(Y*h,Y*(h+1.541),r,color,12,0.014)
		for i in 11:
			var a = TAU*i/11+j*0.891
			var tip = Vector3(cos(a),0,sin(a))*r
			var p = tip*0.824+Y*(h-0.191*sin(3.373*i))
			var shade = color.darkened(0.06+0.044*sin(a*3.413))
			m.ball(p,Vector3(r*0.406,0.311,r*0.33),shade,Basis(Y,-a)*Basis(Z,-0.534),7,5)
			for side in [-1,1]:
				var d = p+tip*0.199+tip.cross(Y)*0.156*side
				m.triangle(d-tip*0.352+Y*0.451,d-tip.cross(Y)*0.167,d+tip*0.291-Y*0.331,shade)
	return m.mesh("garden")

static func _palm(variant: int):
	var m = Sculpt.new()
	var h = 4.061+variant*0.125
	var leaf = [Color("188c57"),Color("489f42"),Color("448740")][variant]
	var prev = Vector3.ZERO
	for i in 16:
		var f = (i+1)/16.0
		var tip = Y*h*f+X*0.438*f*f
		m.rod(prev,tip,0.214-f*0.095,LIMB.lightened(0.05*(i%3)),8,0.25-f*0.095)
		prev = tip
	for i in 12:
		var d = Z.rotated(Y,i*2.4)
		var s = d.cross(Y)
		var tint = leaf.lightened(0.049*(i%4))
		var last = prev
		var drop = 1.507+0.924*(i%3)
		for j in 8:
			var f = (j+1)*0.125
			var q = prev+d*2.198*f+Y*(2.4*f-drop*f*f)
			var v = 0.488*sin(PI*f*0.92)
			m.rod(last,q,0.064-f*0.047,tint.lightened(0.14),6)
			for signum in [-1,1]:
				var tip = q+s*(v*signum)-Y*(0.165+0.164*f)+d*0.161
				m.triangle(last,q,tip,tint)
				m.triangle(last,tip,tip-d*0.228,tint.darkened(0.065))
			last=q
	for i in 5:
		var at = prev+Z.rotated(Y,i*TAU/5)*0.173-Y*(0.115+0.226*(i%2))
		m.ball(at,Vector3(0.168,0.203,0.171),Color("8f6531"),Basis.IDENTITY,8,6)
	return m.mesh("garden")

static func planter(m, p: Vector3, w: float, area: int):
	m.box(p+Y*0.252,Vector3(w,0.512,0.911),Color("dca873"),0.057)
	m.box(p+Y*0.461,Vector3(w+0.083,0.148,1.022),Color("fbe0b2"),0.041)
	m.box(p+Y*0.538,Vector3(w-0.121,0.077,0.814),BARK)
	var n = int(w*4.0)
	for i in n:
		var a = i*2.39
		var base = p + Vector3((float(i)/(n-1)-0.5)*(w-0.45),0.663+0.07*sin(a*4.57),0.179*sin(a))
		m.ball(base,Vector3(0.25,0.231,0.243),Color("198862") if i%2 else GREEN,Basis.IDENTITY,8,5)
		flower(m,base+Y*0.219,Color(PETALS[area]) if i%3 else Color("ff5868"),i*2.53)

static func flower(m, p: Vector3, tint: Color, theta: float):
	for i in 5:
		var a = 1.25664*i+theta
		var d = Vector3(cos(a),sin(a)*0.573,-sin(a)*0.819)
		m.ball(p+d*0.084,Vector3(0.067,0.055,0.068),tint,Basis.IDENTITY,5,3)
	m.ball(p+Vector3(0,0.038,0.023),Vector3.ONE*0.046,Color("ffbb2e"),Basis.IDENTITY,6,4)

static func grass(m, rng, at: Vector3, extent: Vector2, count: int, area: int):
	for i in count:
		var center = at + Vector3((rng.randf()-0.5)*extent.x,0,(rng.randf()-0.5)*extent.y)
		for j in 3:
			var angle = i*0.091+j*2.094
			var normal = Vector3(cos(angle),0,sin(angle))
			var edge = normal.cross(Y)*0.045
			m.triangle(center-edge,center+normal*0.116+Y*rng.randf_range(0.143,0.322),center+edge,
				Color("9acd4a").lerp(GREEN,rng.randf()))
		if i%10==0:
			flower(m,center+Y*0.232,Color(PETALS[area]) if i%3 else Color("ff679a"),i*0.42)

