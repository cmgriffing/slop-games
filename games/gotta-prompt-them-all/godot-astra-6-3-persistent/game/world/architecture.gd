extends RefCounted
## Modular street façades. Local origin is the front door on the pavement.
const Sculpt = preload("res://game/world/sculpt.gd")
const Light = preload("res://game/world/atmosphere.gd")
const INK = Color("23314b")
const CREAM = Color("ffefd0")
const BRASS = Color("ffbd51")
const TEAL = Color("007f87")
const MINT = Color("5affe4")
const X = Vector3.RIGHT
const Y = Vector3.UP
const Z = Vector3.BACK
const SIDING = ["eea44c","da6857","83bec2","f7c877","785e98","82be99","7893b6","e6919d","42a592","da735a","dba75c","5081a4"]
const SIGN_FONT = preload("res://assets/fonts/DelaGothicOne.ttf")
var m = Sculpt.new()
var g = Sculpt.new()
var model = Node3D.new()
var tint: Color
var trim: Color
var dark: Color
var glass: Color
var roof: Color
var neon: bool
var night: bool
var area: int
var kind: String
var variant: int

static func lettering(parent: Node3D, phrase: String, pos: Vector3, width: float, color: Color = CREAM, height: float = 0.4, rot: Vector3 = Vector3.ZERO) -> Label3D:
	var title = Label3D.new()
	parent.add_child(title)
	title.position = pos
	title.rotation = rot
	title.font = SIGN_FONT
	title.font_size = 64
	title.outline_size = 0
	var length = SIGN_FONT.get_string_size(phrase,HORIZONTAL_ALIGNMENT_LEFT,-1,64).x
	title.pixel_size = minf(width / maxf(1,length), height / 61.0)
	title.text = phrase
	title.modulate = color
	title.shaded = false
	title.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return title

func build(district: int, index: int, shop: String = "", floors: int = 2) -> Node3D:
	area = district
	kind = shop
	variant = index
	night = Light.is_night(area)
	neon = area in [5,8,9,10]
	tint = Color(SIDING[posmod(index*5+area*3,SIDING.size())])
	if area == 1:
		tint = Color(["c4372b","e29848","6aa48c","965368"][index%4])
	if area in [6,10]:
		tint = Color(["5483a6","377590","777c9f","7185ab"][index%4])
	if neon:
		tint = tint.darkened(0.33)
	if shop == "home":
		tint = Color("f5a931")
	elif shop == "cafe":
		tint = Color("38b7b0")
	trim = CREAM if not neon else Color("888ab5")
	roof = Color(["41516a","9a3830","215366","6c3a54"][index%4])
	dark = tint.darkened(0.45).lerp(INK,0.54)
	glass = Color("fdad5f") if night else Color("345b76")
	var height = 3.42 + (floors-1) * 2.76
	m.box(Vector3(0,height*0.5-0.1,-2.31),Vector3(6.43,height+0.2,4.62),tint,0.032)
	m.box(Vector3(0,0.229,-2.301),Vector3(6.52,0.54,4.74),dark)
	# Street level. Pilasters frame the two display windows.
	for side in [-1,1]:
		m.box(Vector3(side*3.05,height*0.5,0.044),Vector3(0.27,height,0.217),trim)
		for i in 3:
			m.box(Vector3(side*3.04,0.275+i*0.264,0.1),Vector3(0.346,0.23,0.227),trim.darkened(0.14))
		for j in 3:
			m.box(Vector3(side*3.214,0.32,-0.27-j*1.87),Vector3(0.18,0.65,0.382),trim.darkened(0.22))
	_door()
	if shop == "home" or shop == "":
		_home()
	else:
		_storefront()
	_cornice(3.41)
	for level in range(1,floors):
		var y = 3.41 + (level-1)*2.76
		if area in [6,10] or (neon and index%2==1):
			_office(y,level)
		else:
			_upper(y,level)
		_cornice(y+2.76)
	_roofline(height)
	if area == 1:
		for s in [-1,1]:
			lantern(m,g,Vector3(2.6*s,2.33,0.89))
	m.put(model, "satin", "Architecture")
	if not g.vertices.is_empty():
		g.put(model, "light", "Neon")
	model.name = "Shop" if shop != "home" else "Home"
	if night or kind == "cafe":
		Light.glow(model,Vector3(0,2.3,1.28), MINT if kind == "cafe" else Color("ffad53"), 4.5, 1.06 if night else 0.34)
	return model

func _cornice(y: float):
	m.box(Vector3(0,y-0.083,-2.294), Vector3(6.503,0.201,4.876), dark)
	m.box(Vector3(0,y+0.032,-2.28), Vector3(6.574,0.129,5.028), trim)
	m.box(Vector3(0,y+0.123,-2.28), Vector3(6.525,0.06,4.913), trim.darkened(0.18))

func _door():
	var stain = Color("c7402b") if kind == "home" else dark
	if kind == "cafe":
		stain = TEAL
	m.box(Vector3(0,1.323,0.045),Vector3(1.74,2.646,0.18),trim)
	m.box(Vector3(0,1.298,0.123),Vector3(1.446,2.596,0.14),INK)
	m.box(Vector3(0,1.282,0.196),Vector3(1.265,2.564,0.096),stain)
	m.box(Vector3(0,1.72,0.249),Vector3(1.015,1.206,0.052),stain.lightened(0.23))
	m.box(Vector3(0,1.725,0.278),Vector3(0.911,1.078,0.029),glass)
	m.box(Vector3(0,1.879,0.311),Vector3(1.004,0.049,0.041),stain)
	m.box(Vector3(0,1.72,0.311),Vector3(0.044,1.133,0.041),stain)
	for s in [-1,1]:
		m.box(Vector3(s*0.269,0.56,0.25),Vector3(0.473,0.766,0.049),stain.darkened(0.24))
		m.box(Vector3(s*0.269,0.56,0.268),Vector3(0.39,0.682,0.052),stain)
	m.ball(Vector3(0.495,1.039,0.301),Vector3.ONE*0.076,BRASS)
	m.box(Vector3(0,0.06,0.38),Vector3(1.963,0.15,0.9),trim.darkened(0.35),0.032)
	m.box(Vector3(0,0.143,0.56),Vector3(1.26,0.022,0.45),roof)

func _home():
	for side in [-1,1]:
		_window(Vector3(side*1.902,1.638,0.083),1.68,1.736)
		_flowers(Vector3(side*1.902,0.695,0.276),1.764)
		m.box(Vector3(0.867*side,2.237,0.164),Vector3(0.18,0.49,0.206),INK)
		m.box(Vector3(0.867*side,2.288,0.343),Vector3(0.254,0.404,0.248),INK,0.048)
		g.box(Vector3(0.867*side,2.288,0.391),Vector3(0.271,0.286,0.247),Color("ffce72"),0.031)
	if kind == "home":
		m.box(Vector3(0,2.919,0.199),Vector3(2.143,0.724,0.306),INK,0.083)
		lettering(model,"HOME",Vector3(0,2.922,0.361),1.632,Color("ffe4a1"),0.415)
		m.box(Vector3(-1.006,1.141,0.47),Vector3(0.427,0.373,0.349),Color("d94226"),0.072)
		m.box(Vector3(-1.006,1.193,0.651),Vector3(0.315,0.054,0.04),INK)
		m.rod(Vector3(-1.006,0,0.468),Vector3(-1.006,1.091,0.468),0.062,INK)
		_awning(2.07,Color("d8412c"),2.618,0.693)
	else:
		m.box(Vector3(0,2.799,0.174),Vector3(2.1,0.14,0.411),trim)

func _window(p: Vector3, w: float, h: float):
	m.box(p,Vector3(w+0.152,h+0.13,0.144),trim)
	m.box(p+Z*0.071,Vector3(w,h,0.085),dark)
	m.box(p+Z*0.116,Vector3(w-0.098,h-0.1,0.028),glass)
	# Sky reflection and the warm edge of a curtain.
	m.box(p+Y*(h*0.227)+Z*0.137,Vector3(w-0.129,h*0.433,0.022),glass.lightened(0.18))
	m.box(p+X*(w*0.343)+Z*0.139,Vector3(w*0.146,h-0.145,0.025),glass.lightened(0.30))
	m.box(p+Z*0.168,Vector3(0.064,h,0.064),trim)
	m.box(p+Z*0.168+Y*(h*0.031),Vector3(w,0.072,0.064),trim)
	m.box(p-Y*(h*0.5+0.044)+Z*0.102,Vector3(w+0.27,0.111,0.321),trim)
	if night and variant % 3:
		g.box(p+Y*(h*0.218)+Z*0.149,Vector3(w-0.143,h*0.334,0.012),Color("ffac51"))

func _flowers(p: Vector3, width: float):
	m.box(p,Vector3(width,0.267,0.432),dark,0.034)
	m.box(p+Y*0.106,Vector3(width+0.055,0.081,0.474),trim)
	for i in 7:
		var q = p + Vector3(width*(i-3)/7.5,0.224,0.062)
		m.ball(q,Vector3(0.214,0.165,0.184),Color("208062") if i%2 else Color("439e58"),Basis.IDENTITY,7,5)
		m.ball(q+Z*0.126+Y*(0.082*sin(i*1.52)),Vector3.ONE*0.095,Color(["fffbd4","ff5a86","ffb325"][i%3]),Basis.IDENTITY,7,5)

func _awning(width: float, base: Color, y: float = 2.726, extent: float = 1.02):
	var stripes = 13 if width>3 else 5
	var span = width/stripes
	for i in stripes:
		var x = (i - (stripes-1)*0.5)*span
		var color = base if i%2==0 else CREAM
		m.box(Vector3(x,y,extent*0.48+0.125),Vector3(span+0.002,0.097,extent+0.18),color,0,Basis(X,0.347))
		m.box(Vector3(x,y-0.286,extent+0.155),Vector3(span,0.227,0.097),color,0.028)
		m.ball(Vector3(x,y-0.374,extent+0.161),Vector3(span*0.5,0.086,0.054),color,Basis.IDENTITY,10,5)

func _storefront():
	var sign_color = TEAL if kind == "cafe" else dark
	for side in [-1,1]:
		var x = side * 1.903
		m.box(Vector3(x,1.434,0.039),Vector3(2.009,1.972,0.211),trim)
		m.box(Vector3(x,1.438,0.147),Vector3(1.84,1.833,0.071),glass.darkened(0.26))
		for i in 3:
			var shelf = Vector3(x,0.587+i*0.52,0.273)
			m.box(shelf,Vector3(1.797,0.065,0.213),dark)
			for j in 5:
				var q = shelf+Vector3((j-2)*0.305,0.155,0)
				var color = Color(["c66b43","fad677","79b19c","eb5456","f7c490"][posmod(i*5+j*7+variant,5)])
				if kind == "bakery":
					m.ball(q,Vector3(0.193,0.13,0.16),Color("f8b151"),Basis( Y,0.6),8,5)
				else:
					m.rod(q-Y*0.118,q+Y*(0.128+j%2*0.077),0.091,color,7,0.111)
			m.box(Vector3(x+0.458*(i-1),1.412,0.372),Vector3(0.062,1.862,0.068),sign_color)
		m.box(Vector3(x,0.353,0.226),Vector3(2.005,0.342,0.28),sign_color)
	m.box(Vector3(0,3.079,0.171),Vector3(5.839,0.774,0.37),sign_color,0.061)
	var text_color = MINT if kind == "cafe" else CREAM
	lettering(model,"INTERNET CAFÉ" if kind=="cafe" else kind.to_upper(),Vector3(0,3.092,0.369),5.31,text_color,0.51)
	_awning(5.762,TEAL if kind=="cafe" else (roof if not neon else Color("b4376a")),2.527)
	if kind == "cafe":
		_cup()
	elif neon:
		g.box(Vector3(2.768,3.945,0.518), Vector3(0.873,3.3,0.729),Color("ff538d"),0.107)
		m.box(Vector3(2.768,3.945,0.631),Vector3(0.714,3.147,0.659),INK,0.083)
		lettering(model,"★\n24\nH",Vector3(2.768,3.944,0.987),0.572,Color("ff82d2"),0.74)
		g.box(Vector3(0,3.492,0.269),Vector3(6.366,0.066,0.17),Color("ff5b87"))

func _cup():
	var center = Vector3(0,4.813,0.691)
	m.rod(center-Z*0.561,center+Z*0.086,1.275,INK,36)
	g.loop(center+Z*0.073,1.172,0.065,MINT,Basis.IDENTITY,40)
	g.rod(center-Y*0.577+Z*0.166,center+Y*0.125+Z*0.166,0.379,CREAM,20,0.518)
	g.loop(center+Vector3(0.478,-0.135,0.179),0.229,0.066,CREAM)
	g.rod(center+Vector3(-0.559,-0.648,0.226),center+Vector3(0.577,-0.648,0.226),0.051,MINT)
	for i in 2:
		var last = Vector3.ZERO
		for j in 9:
			var a = (j-4)*0.28
			var p = center + Z*0.216 + Y*0.18 + Vector3(sin(a),cos(a),0)*(0.345+i*0.278)
			if j: g.rod(last,p,0.059,MINT,8)
			last = p
	g.box(Vector3(0,0.044,1.071),Vector3(1.772,0.044,0.149),MINT)


func _upper(y: float, level: int):
	for row in 10:
		m.box(Vector3(0,y+0.251+row*0.249,0.012),Vector3(6.172,0.03,0.055),tint.darkened(0.114))
	var bay = (variant+level)%3==1 and kind!="cafe"
	if bay:
		m.box(Vector3(0,y+1.372,0.226),Vector3(2.221,2.721,0.714),tint)
		for s in [-1,1]:
			m.box(Vector3(s*1.309,y+1.37,0.265),Vector3(0.874,2.689,0.122),trim,0.018,Basis(Y,s*0.76))
			m.box(Vector3(s*1.39,y+1.433,0.313),Vector3(0.62,1.864,0.119),glass,0.01,Basis(Y,s*0.76))
			m.box(Vector3(s*1.401,y+1.43,0.348),Vector3(0.688,0.082,0.141),trim,0,Basis(Y,s*0.76))
		m.box(Vector3(0,y+2.61,0.592),Vector3(2.457,0.184,0.396),trim)
		m.box(Vector3(0,y+0.181,0.513),Vector3(2.327,0.185,0.434),trim)
	if kind != "cafe" or level > 1:
		_window(Vector3(0,y+1.43,0.649 if bay else 0.087),1.844 if bay else 1.427,1.83)
	for side in [-1,1]:
		var x = side * (2.341 if bay else 1.975)
		_window(Vector3(x,y+1.431,0.081),1.04 if bay else 1.194,1.827)
		if not bay and variant % 3 == 0:
			_flowers(Vector3(x, y+0.427,0.29),1.468)
		if not bay and variant % 3 == 1:
			for s in [-1,1]:
				m.box(Vector3(x+s*0.835,y+1.428,0.152),Vector3(0.28,1.963,0.105),dark)
				for k in 5:
					m.box(Vector3(x+s*0.835,y+0.694+k*0.37,0.229),Vector3(0.229,0.057,0.067),dark.lightened(0.11))
		for i in 2:
			m.box(Vector3(side*3.223,y+1.27,-1.004-i*2.179),Vector3(0.074,1.49,1.177),trim)
			m.box(Vector3(side*3.257,y+1.27,-1.004-i*2.179),Vector3(0.045,1.373,1.05),glass)
		m.box(Vector3(side*2.93,y+2.428,0.161),Vector3(0.197,0.197,0.074),dark,0,Basis(Z,PI/4))

func _office(y: float, level: int):
	m.box(Vector3(0,y+1.388,0.048),Vector3(5.977,2.436,0.17),Color("35567c"))
	for j in 7:
		var x = (j-3)*0.827
		var material = g if night and (j*13+variant*5+level*11)%6 < 2 else m
		material.box(Vector3(x,y+1.552,0.142),Vector3(0.768,1.563,0.082),glass.lightened(0.2 if (j+level)%3==0 else 0.083))
		m.box(Vector3(x+0.399,y+1.411,0.171),Vector3(0.068,2.454,0.118),INK)
		m.box(Vector3(x,y+2.059,0.228),Vector3(0.807,0.071,0.05),tint)
	if night:
		g.box(Vector3(0,y+0.172,0.251),Vector3(6.373,0.086,0.133),Color("5df9ff") if level%2 else Color("fa6688"))

func _roofline(y: float):
	m.box(Vector3(0,y+0.182,-2.289),Vector3(6.517,0.279,4.964),roof)
	m.box(Vector3(0,y+0.338,-2.302),Vector3(6.274,0.064,4.72),roof.darkened(0.24))
	if (variant%3==0 or kind=="home") and area not in [6,10]:
		var bend = 1.515 if area != 1 else 0.822
		for z in [0.133,-4.622]:
			m.triangle(Vector3(-3.15,y+0.21,z),Vector3(3.15,y+0.21,z),Vector3(0,y+bend+0.218,z),tint)
		for s in [-1,1]:
			m.box(Vector3(s*1.632,y+0.285+bend*0.5,-2.218),Vector3(sqrt(3.285*3.285+bend*bend)+0.164,0.217,5.241),roof,0.028,Basis(Z,-s*atan2(bend,3.285)))
			m.beam(Vector3(0,y+bend+0.303,0.428),Vector3(s*3.315,y+0.255,0.428),0.148,trim)
		m.rod(Vector3(0,y+0.749,0.154),Vector3(0,y+0.749,0.226),0.277,glass,20)
		m.loop(Vector3(0,y+0.749,0.227),0.293,0.055,trim)
		m.box(Vector3(1.84,y+1.267,-2.773),Vector3(0.646,2.3,0.699),Color("ac584a"))
		m.box(Vector3(1.84,y+2.384,-2.773),Vector3(0.771,0.207,0.818),trim)
	else:
		m.box(Vector3(1.5,y+0.71,-2.72),Vector3(1.794,0.681,1.341),trim.darkened(0.13))
		for s in [-1,1]:
			m.rod(Vector3(1.5+s*0.415,y+1.017,-2.743),Vector3(1.5+s*0.415,y+1.1,-2.743),0.333,INK,12)
		m.rod(Vector3(-1.971,y,-2.24),Vector3(-1.971,y+2.8,-2.24),0.044,INK)
		for i in 4:
			m.rod(Vector3(-2.49,y+1.844+0.21*i,-2.21),Vector3(-1.52,y+1.844+0.21*i,-2.21),0.039,INK)
	for j in 15:
		m.box(Vector3((j-7)*0.41,y-0.18,0.169),Vector3(0.174,0.238,0.223),trim)
	if area == 1:
		m.box(Vector3(0,y+0.289,0.379),Vector3(6.465,0.156,0.387),Color("1b5b53"))
		for s in [-1,1]:
			m.line([Vector3(s*2.77,y+0.314,0.393),Vector3(s*3.14,y+0.474,0.396),Vector3(s*3.271,y+0.771,0.396)],0.1,Color("1b5b53"))
			m.ball(Vector3(s*3.276,y+0.821,0.396),Vector3.ONE*0.126,BRASS)

static func lantern(frame, lights, p: Vector3):
	frame.rod(p+Y*0.76,p+Y*0.33,0.018,INK,6)
	lights.ball(p,Vector3(0.266,0.351,0.266),Color("ff4022"),Basis.IDENTITY,12,8)
	for s in [-1,1]:
		frame.rod(p+Y*(s*0.308),p+Y*(s*0.381),0.157,INK)
		frame.loop(p+Y*(s*0.17),0.239,0.012,BRASS,Basis(X,PI/2),12,4)
	frame.rod(p-Y*0.376,p-Y*0.542,0.038,BRASS,6)

