extends Node3D
## Small, visitable dioramas for the two kinds of checkpoint.
const Person = preload("res://game/actors/person.gd")
const Drone = preload("res://game/actors/pip.gd")
const Arch = preload("res://game/world/architecture.gd")
const Garden = preload("res://game/world/garden.gd")
const Props = preload("res://game/world/props.gd")
const Sculpt = preload("res://game/world/sculpt.gd")
const Bay = preload("res://game/world/bay.gd")
const Light = preload("res://game/world/atmosphere.gd")
const C = preload("res://game/core/catalog.gd")
const X = Vector3.RIGHT
const Y = Vector3.UP
const Z = Vector3.BACK
const TEAL = Color("047779")
const DARK = Color("20344c")
const WOOD = Color("be7242")
const MAPLE = Color("e1a360")
const PINK = Color("eb6772")
const AQUA = Color("4dfadd")
const MINT = Color("76cebb")
const OAT = Color("fff2cf")
const GOLD = Color("ffc552")
var m = Sculpt.new()
var glow = Sculpt.new()
var camera: Camera3D
var motion: bool
var t := 0.0
var steam: Node3D
var cup_at: Vector3

func setup(s: Dictionary, home: bool, high: bool, animated: bool):
	motion=animated
	camera=Camera3D.new()
	add_child(camera)
	camera.current=true
	camera.fov=37.6
	camera.far=175
	var env=Light.light(self,camera,s.area,true,high,11.416)
	env.fog_depth_begin=16.0
	env.ambient_light_color=Color("ffebcf") if home else Color("c5f8ff")
	env.ambient_light_energy=0.739 if home else 0.895
	if Light.compatibility:env.ambient_light_energy*=0.81
	if home:env.glow_intensity=0.257
	var bay = Bay.new()
	add_child(bay)
	bay.build(s.area,true)
	bay.position.y=-0.776
	_shell(home)
	if home:_flat(s)
	else:_shop(s)
	_lights(home)
	_plant(Vector3(4.78,0,-0.236),1.113)
	var kit=Person.new().build("Kit")
	add_child(kit)
	kit.position=Vector3(2.056,0.018,0.78) if home else Vector3(2.381,0.018,1.023)
	kit.rotation.y=0.294 if home else -0.657
	kit.head_turn = -0.2 if home else 0.27
	Light.shadow(kit,Vector2(1.49,1.056))
	kit.act("wave")
	if home and "0.8" in s.done:
		preload("res://game/actors/nori.gd").new().build(self,Vector3(3.061,0.039,1.449),-0.608,kit)
	var pip=Drone.new()
	add_child(pip)
	pip.position=Vector3(3.204,1.789,1.026) if home else Vector3(3.481,1.718,0.831)
	pip.scale*=0.864
	pip.rotation.y=-0.52
	m.put(self,"satin","Interior")
	glow.put(self,"light","AccentLights")
	m=null
	glow=null
	_camera()

func _shell(home: bool):
	var wall = Color("f5c393") if home else Color("216565")
	var panel = OAT if home else MINT
	# A real opening reveals the same bay and time of day as the street.
	for x in [-4.741,7.141]:
		m.box(Vector3(x,2.93,-3.286),Vector3(7.657 if x<0 else 6.372,6.419,0.282),wall)
	for y in [0.69,5.337]:
		m.box(Vector3(1.486,y,-3.267),Vector3(5.218,1.706,0.264),wall)
	for x in [-0.878,0.716,2.309,3.903]:
		m.box(Vector3(x,3.009,-3.153),Vector3(0.111,3.078,0.207),panel,0.027)
	for y in [1.53,3.675,4.512]:
		m.box(Vector3(1.484,y,-3.127),Vector3(4.91,0.127,0.187),panel)
	m.box(Vector3(1.489,1.49,-3.041),Vector3(5.176,0.119,0.49),WOOD,0.041)
	m.box(Vector3(6.251,3.163,1.48),Vector3(0.288,6.418,9.492),wall)
	for i in 24:
		var p = Vector3(0,-0.064,-3.11+i*0.412)
		m.box(p,Vector3(18,0.12,0.407),WOOD.lightened((i%3)*0.043))
		for j in 3:
			m.box(p+Vector3(-4+j*3.311+1.198*(i%3),0.059,0),Vector3(0.014,0.009,0.389),DARK)
	m.box(Vector3(0,0.211,-3.064),Vector3(16.384,0.426,0.15),DARK)
	m.box(Vector3(6.02,0.234,1.31),Vector3(0.15,0.473,8.945),DARK)
	if home:
		for i in 3:
			m.rod(Vector3(2.56,0.001+0.012*i,0.731),Vector3(2.56,0.009+0.012*i,0.731),2.46-0.09*i,[DARK,OAT,TEAL][i],48)
		for i in 32:
			var angle=i*TAU/32
			var p = Vector3(2.56,0.038,0.731)+Z.rotated(Y,angle)*2.093
			m.box(p,Vector3(0.149,0.008,0.149),OAT,0,Basis(Y,angle+0.786))

func _flat(s: Dictionary):
	# Graduation certificate, moving box and program on the desk.
	var diploma=Vector3(4.332,3.074,-3.018)
	m.box(diploma,Vector3(1.52,1.139,0.179),DARK,0.047)
	m.box(diploma+Z*0.104,Vector3(1.364,1.006,0.036),OAT)
	Arch.lettering(self,"KIT VALE",diploma+Vector3(0,0.239,0.134),1.019,DARK,0.151)
	for i in 3:
		m.box(diploma+Vector3(0,0.069-0.091*i,0.128),Vector3(0.833-(i%2)*0.118,0.019,0.021),WOOD)
	m.rod(diploma+Vector3(0,-0.29,0.131),diploma+Vector3(0,-0.29,0.158),0.114,GOLD,14)
	m.box(Vector3(1.125,0.936,-1.649),Vector3(4.729,0.172,1.689),MAPLE,0.057)
	m.box(Vector3(1.125,0.861,-1.649),Vector3(4.672,0.092,1.636),WOOD)
	for side in [-1,1]:
		m.box(Vector3(1.122+side*1.97,0.458,-1.643),Vector3(0.323,0.891,1.397),DARK)
	_screen(Vector3(0.589,1.026,-1.815),s.party[0])
	_mug(Vector3(2.935,1.025,-1.155),PINK)
	_plant(Vector3(3.158,1.025,-2.064),0.643)
	for i in 3:
		m.box(Vector3(1.971,1.057+i*0.088,-1.478),Vector3(0.777,0.083,0.467),[DARK,OAT,TEAL][i],0.012,Basis(Y,i*0.116))
	for h in [0.471,1.347,2.144]:
		m.box(Vector3(4.878,h,-2.53),Vector3(2.045,0.113,0.929),WOOD,0.046)
		if h<2.0:_books(Vector3(4.498,h+0.057,-2.468),8)
	for x in [3.916,5.826]:
		m.box(Vector3(x,1.056,-2.53),Vector3(0.112,2.212,0.896),DARK)
	_crate(Vector3(3.841,0.021,-0.63))
	var end=Vector3(-1.276,3.68,-2.859)
	for i in 12:
		var p = Vector3(-0.833+i*0.41,3.703-sin(i/11.0*PI)*0.419,-2.815)
		m.rod(end,p,0.017,DARK,6)
		var tint=GOLD if i<s.seals.size() else OAT
		glow.ball(p-Y*0.099,Vector3.ONE*(0.11 if i<s.seals.size() else 0.059),tint)
		m.rod(p,p-Y*0.068,0.021,WOOD)
		end=p

func _books(p: Vector3, count: int):
	for i in count:
		var q=p+X*((i-count*0.5+0.5)*0.145)
		var h=0.442+0.142*sin(i*3.675)
		m.box(q+Y*h*0.5,Vector3(0.138,h,0.437),[PINK,DARK,TEAL,GOLD,OAT][i%5],0.018)
		m.box(q+Y*0.087+Z*0.223,Vector3(0.119,0.036,0.022),OAT)

func _crate(p: Vector3):
	m.box(p+Y*0.312,Vector3(0.914,0.634,0.835),MAPLE,0.031)
	m.box(p+Y*0.634,Vector3(0.181,0.025,0.862),OAT)
	m.box(p+Vector3(0.118,0.309,0.43),Vector3(0.489,0.225,0.019),OAT)
	Arch.lettering(self,"KIT",p+Vector3(0.111,0.316,0.447),0.398,DARK,0.128)

func _shop(s: Dictionary):
	var counter = Vector3(2.27,0.573,-0.717)
	m.box(counter,Vector3(7.33,1.161,1.272),TEAL,0.118)
	m.box(counter+Y*0.573,Vector3(7.569,0.156,1.557),MAPLE,0.064)
	glow.box(counter+Vector3(0,0.422,0.637),Vector3(7.145,0.066,0.037),AQUA)
	m.box(counter+Vector3(0,-0.498,0.566),Vector3(7.348,0.176,0.195),DARK,0.048)
	for i in 21:
		m.box(counter+Vector3((i-10)*0.338,-0.022,0.641),Vector3(0.104,0.697,0.068),MINT)
	var clerk=Person.new().build("Lou","Barista")
	add_child(clerk)
	clerk.scale*=1.012
	clerk.position=Vector3(1.546,0.478,-1.695)
	clerk.rotation.y=0.264
	clerk.act("wave")
	_screen(Vector3(0.441,1.227,-0.612),s.party[-1],true)
	_mug(Vector3(3.488,1.227,-0.281),OAT)
	m.box(Vector3(2.743,3.491,-2.934),Vector3(3.857,1.394,0.167),DARK,0.158)
	Arch.lettering(self,"INTERNET",Vector3(2.749,3.746,-2.815),3.343,AQUA,0.477)
	Arch.lettering(self,"C A F É",Vector3(2.746,3.21,-2.808),2.849,OAT,0.418)
	for h in [0.772,1.435,2.203]:
		m.box(Vector3(4.83,h,-2.427),Vector3(2.15,0.113,0.976),MAPLE)
		for i in 3:
			var p=Vector3(4.119+0.686*i,h+0.066,-2.484)
			m.rod(p,p+Y*0.452,0.223,[OAT,WOOD,DARK][i],12)
			m.rod(p+Y*0.44,p+Y*0.505,0.236,GOLD,12)
	# Espresso machine and grinder.
	m.box(Vector3(4.778,1.702,-0.677),Vector3(1.312,0.942,0.861),DARK,0.121)
	m.box(Vector3(4.778,1.989,-0.47),Vector3(1.41,0.414,0.665),PINK,0.142)
	for i in 2:
		var p = Vector3(4.446+i*0.627,1.76,-0.172)
		m.rod(p,p-Y*0.113,0.145,WOOD,14)
		m.rod(p,p+Z*0.382,0.052,DARK,8)
		glow.ball(p+Y*0.197+Z*0.076,Vector3.ONE*0.059,AQUA if i==0 else GOLD)

func _screen(p: Vector3, id: String, compact: bool = false):
	var surface=Node3D.new()
	add_child(surface)
	surface.position=p
	if compact:surface.scale=Vector3.ONE*0.805
	var frame=Sculpt.new()
	var display=Sculpt.new()
	_terminal(surface,frame,display,id)
	frame.put(surface)
	display.put(surface,"light")

func _terminal(surface: Node3D,m,glow,id: String):
	var p=Vector3.ZERO
	m.box(p+Y*0.034,Vector3(0.735,0.065,0.474),DARK,0.031)
	m.box(p+Y*0.314,Vector3(0.102,0.627,0.131),DARK)
	var center=p+Y*0.834
	m.box(center,Vector3(1.567,1.037,0.119),DARK,0.058)
	glow.box(center+Z*0.063,Vector3(1.448,0.902,0.021),Color("192e54"),0.012)
	var badge=center+Vector3(-0.404,0.074,0.089)
	glow.rod(badge,badge+0.017*Z,0.241,OAT,28)
	var sprite=Sprite3D.new()
	surface.add_child(sprite)
	sprite.position=badge+0.028*Z
	sprite.texture=C.logo(C.MODELS[id].provider)
	sprite.pixel_size=0.306/sprite.texture.get_width()
	for i in 6:
		var a=center+Vector3(-0.041,0.316-i*0.096,0.083)
		var w=0.394+sin(i*1.422)*0.173
		glow.box(a+X*w*0.5,Vector3(w,0.042,0.016),[AQUA,GOLD,PINK][i%3])
	Arch.lettering(surface,"ONLINE",center+Vector3(-0.391,-0.291,0.09),0.48,AQUA,0.095)
	for j in 3:
		for i in 12:
			var key=p+Vector3((i-5.5)*0.091,0.041,0.386+j*0.094)
			m.box(key,Vector3(0.085,0.08,0.087),OAT if i!=11 else PINK,0.012)

func _plant(p: Vector3, scale_factor: float):
	var pot = p+Y*0.496*scale_factor
	m.rod(p,pot,0.237*scale_factor,PINK,12,0.336*scale_factor)
	m.rod(pot-0.171*scale_factor*Y,pot,0.354*scale_factor,OAT,12)
	for i in 13:
		var dir = Z.rotated(Y,i*2.399)
		var top=pot+(dir*0.515+Y*(0.455+0.369*sin(1.686*i)))*scale_factor
		m.rod(pot,top,0.021*scale_factor,TEAL,5)
		var basis=Basis(Y,i*2.399)*Basis(X,0.734)
		m.ball(top,Vector3(0.154,0.336,0.104)*scale_factor,TEAL.lerp(Color("9fc751"),(i%4)/5.0),basis,8,5)

func _mug(p: Vector3, tint: Color):
	m.rod(p,p+0.28*Y,0.136,tint,18,0.194)
	m.rod(p+0.28*Y,p+0.288*Y,0.17,Color("6d392d"),18)
	m.loop(p+Vector3(0.169,0.152,0),0.096,0.028,tint)
	steam=Node3D.new()
	add_child(steam)
	cup_at=p+0.318*Y
	for i in 3:
		var vapor=Sculpt.new()
		vapor.ball(Vector3.ZERO,Vector3(0.057,0.108,0.049),OAT)
		var bubble = vapor.put(steam,"glass")
		if Light.compatibility:
			bubble.material_override = Sculpt.finish("glass").duplicate()

func _lights(home: bool):
	for x in [-0.312,5.474]:
		var p=Vector3(x,3.91,-1.705)
		m.rod(p,p+Y*3.0,0.026,DARK)
		m.rod(p,p+Y*0.357,0.422,TEAL if home else GOLD,18,0.16)
		glow.ball(p,Vector3(0.251,0.122,0.252),Color("ffdf97"))
		Light.glow(self,p-Y*0.335,Color("ffc790"),5.72,1.389 if home else 2.04)
	Light.glow(self,Vector3(2.87,3.19,3.679),Color("fff1d7"),6.933,1.109 if home else 1.426)

func _camera():
	camera.position=Vector3(0.941+0.219*sin(t*0.441),3.379,7.572)
	camera.look_at(Vector3(0.019,1.418,0.129))

func _process(delta):
	if not camera:return
	if motion:t+=delta
	_camera()
	for i in 3:
		var f = fposmod(t*0.617+i/3.0,1)
		var bubble = steam.get_child(i)
		bubble.position=cup_at+Vector3(0.07*sin(t*3.263+i),f*0.573,0)
		bubble.scale=Vector3.ONE*maxf(0.01,sin(f*PI))
		if Light.compatibility:
			bubble.material_override.albedo_color.a=0.37*(0.42-0.41*f)
		else:
			bubble.transparency=0.58+0.41*f
