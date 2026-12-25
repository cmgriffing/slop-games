extends "res://scripts/three/mesh_kit.gd"
const PAINT = ["e7ad85","97bfab","d6a59f","f0cc86","a3b7cd","d89c78"]
const CREAM = "fff0cc"
const GLASS = "416c79"
const WOOD = "935840"
const METAL = "34545a"
const PAVEMENT = "e3cdb0"
const GREEN = "418576"
var random = RandomNumberGenerator.new()

func build(district: int):
	random.seed = 810 + district
	daylight()
	block(Vector3(0,-.54,0),Vector3(190,.92,160),"94b29e")
	obstacle(Vector3(0,-.53,0),Vector3(46,1,34),false)
	match district:
		0: mission()
		1: park()
		2: market()
		3: ferry()
	horizon(district)
	bake()

func window(x: float, y: float, z: float, w: float, h: float, col := CREAM):
	block(Vector3(x,y,z),Vector3(w+.16,h+.16,.17),col)
	block(Vector3(x,y,z+.098),Vector3(w,h,.07),GLASS)
	block(Vector3(x,y+.19*h,z+.143),Vector3(w,.055,.055),col)
	block(Vector3(x,y,z+.14),Vector3(.055,h,.051),col)
	block(Vector3(x,y-h*.52,z+.14),Vector3(w+.25,.13,.32),col)

func house(x: float, front: float, w: float, h: float, color: String, variant: int):
	var depth = 5.2
	var z = front-depth*.5
	block(Vector3(x,h*.5,z),Vector3(w,h,depth),color)
	obstacle(Vector3(x,h*.5,z),Vector3(w,h,depth))
	for i in range(1,ceili(h/.33)):
		block(Vector3(x,i*.33,front+.014),Vector3(w,.032,.041),color)
	for y: float in [.23,h-.18,h,h*.49]:
		block(Vector3(x,y,z),Vector3(w+.16,.14,depth+.16),CREAM)
	part(self,"gable",Vector3(x,h+.66,z),Vector3(w+.40,1.35,depth+.44),"715e65")
	part(self,"gable",Vector3(x,h+.52,front+.18),Vector3(w+.23,1.17,.16),CREAM)
	part(self,"gable",Vector3(x,h+.49,front+.28),Vector3(w-.48,.98,.07),color)
	tube(Vector3(x,h+.50,front+.35),Vector3(.35,.09,.35),CREAM)
	block(Vector3(x+w*.29,h+.86,z-.68),Vector3(.46,1.5,.6),"aa7057")
	block(Vector3(x+w*.29,h+1.60,z-.68),Vector3(.56,.15,.71),CREAM)
	var bay = x-w*.17
	for y: float in [1.24,h*.70]:
		block(Vector3(bay,y,front+.33),Vector3(w*.49,1.72,.72),color)
		window(bay,y+.07,front+.72,w*.35,1.10)
		block(Vector3(bay,y+.89,front+.32),Vector3(w*.54,.19,1.02),CREAM)
		block(Vector3(bay,y-.78,front+.32),Vector3(w*.55,.17,.99),CREAM)
	window(x+w*.30,h*.70,front+.1,.73,1.18)
	block(Vector3(x+w*.31,1.00,front+.20),Vector3(1.05,2.01,.24),CREAM)
	block(Vector3(x+w*.31,.97,front+.344),Vector3(.82,1.82,.09),["397570","a7594c","42637e"][variant%3])
	block(Vector3(x+w*.31,1.30,front+.401),Vector3(.45,.49,.055),GLASS)
	for i in 3:
		block(Vector3(x+w*.31,.10+i*.10,front+.90-i*.21),Vector3(1.44,.20+i*.18,.42),PAVEMENT)
	for side: int in [-1,1]:
		for k in 2:
			block(Vector3(x+side*(w*.5+.04),h*.69,z-1.12+k*2.3),Vector3(.09,1.25,.81),CREAM)
			block(Vector3(x+side*(w*.5+.10),h*.69,z-1.12+k*2.3),Vector3(.05,1.04,.66),GLASS)

func cafe(x: float, front: float, title: String):
	var w=6.5
	var z=front-2.8
	block(Vector3(x,2.88,z),Vector3(w,5.76,5.6),"63b4aa")
	obstacle(Vector3(x,2.88,z),Vector3(w,5.76,5.6))
	for y: float in [.26,3.17,5.55,5.81]:
		block(Vector3(x,y,z),Vector3(w+.28,.16,5.87),CREAM)
	for i in 3:
		window(x-2.12+i*2.12,4.39,front+.05,1.52,1.42)
		window(x-2.12+i*2.12,1.35,front+.05,1.65,1.88,"3d756f")
	block(Vector3(x,.99,front+.20),Vector3(.97,1.98,.11),"306b6a")
	block(Vector3(x,1.31,front+.27),Vector3(.7,.94,.05),"92c8bd")
	for i in 11:
		var stripe: String = CREAM if i%2 else "398d86"
		block(Vector3(x-3.05+i*.61,2.73,front+.58),Vector3(.615,.17,1.34),stripe,Vector3(.13,0,0))
		block(Vector3(x-3.05+i*.61,2.50,front+1.21),Vector3(.615,.27,.12),stripe)
	block(Vector3(x,3.29,front+.18),Vector3(5.88,.69,.21),"305b59")
	lettering(title,Vector3(x,3.32,front+.299),.52,"fff4d9")
	block(Vector3(x+3.31,3.37,front+.10),Vector3(.27,1.35,.22),WOOD)
	block(Vector3(x+3.31,3.95,front+.62),Vector3(.18,.16,1.23),WOOD)
	block(Vector3(x+3.31,3.36,front+1.09),Vector3(.18,.88,.83),"449b91")
	var signpost=lettering("WiFi",Vector3(x+3.42,3.39,front+1.08),.28,CREAM)
	signpost.rotation.y=PI/2
	for i in 2:
		var px=x-2.24+i*4.52
		table(px,front+1.59)
		flowerpot(px-1.05,front+.65)

func table(x: float,z: float):
	tube(Vector3(x,.71,z),Vector3(1.00,.12,1.00),"c89563")
	tube(Vector3(x,.37,z),Vector3(.095,.66,.095),METAL)
	for side: int in [-1,1]:
		var q=x+side*.79
		tube(Vector3(q,.40,z),Vector3(.53,.11,.53),"db9c69")
		tube(Vector3(q,.21,z),Vector3(.10,.42,.10),METAL)

func flowerpot(x: float,z: float):
	part(self,"octagon",Vector3(x,.26,z),Vector3(.60,.52,.60),"b87959")
	part(self,"leaf",Vector3(x,.65,z),Vector3(.82,.65,.7),"668e56")
	for j in 5:
		var a=j*2.37
		ball(Vector3(x+cos(a)*.26,.92+sin(a*3)*.08,z+sin(a)*.2),Vector3(.19,.17,.18),"ec927f")

func tree(x: float,z: float,h: float,pine := false):
	tube(Vector3(x,h*.31,z),Vector3(.30,h*.62,.30),"906e54")
	if pine:
		for i in 3:
			var width=h*(.67-i*.135)
			part(self,"cone",Vector3(x,h*(.48+i*.19),z),Vector3(width,h*.61,width),["488676","52977a","6aa384"][i])
	else:
		for i in 7:
			var a=i*2.40
			var reach=h*.23 if i<6 else 0.0
			var center=Vector3(x+cos(a)*reach,h*(.69+.12*sin(i*1.3))+(h*.18 if i==6 else 0.0),z+sin(a)*reach)
			if i<3:beam(Vector3(x,h*.39,z),center,.16,"906e54")
			part(self,"leaf",center,Vector3(h*.49,h*.50,h*.48),["549775","69a478","87ae78","478b74"][i%4])
	obstacle(Vector3(x,.9,z),Vector3(.45,1.8,.45))

func lamp(x: float,z: float):
	tube(Vector3(x,.15,z),Vector3(.37,.3,.37),METAL)
	tube(Vector3(x,1.75,z),Vector3(.12,3.5,.12),METAL)
	beam(Vector3(x,3.35,z),Vector3(x+.45,3.65,z),.095,METAL)
	tube(Vector3(x+.46,3.56,z),Vector3(.55,.15,.55),METAL)
	ball(Vector3(x+.46,3.45,z),Vector3(.4,.24,.4),"ffdc9c")

func bench(x: float,z: float):
	for i in 3:
		block(Vector3(x,.56,z+i*.13),Vector3(2.0,.10,.11),"b77e51")
	for i in 2:
		block(Vector3(x,.87+i*.22,z-.13),Vector3(2.0,.15,.12),"bb865a")
	for side: int in [-1,1]:
		block(Vector3(x+side*.73,.48,z-.11),Vector3(.11,.98,.11),METAL)
		block(Vector3(x+side*.73,.26,z+.22),Vector3(.11,.52,.11),METAL)
	obstacle(Vector3(x,.46,z+.06),Vector3(2.0,.92,.55))

func road(z: float):
	block(Vector3(0,-.085,z),Vector3(100,.14,5.45),"959797")
	for side: int in [-1,1]:
		block(Vector3(0,-.001,z+side*2.75),Vector3(100,.12,.23),"e9dac3")
	for k in range(-16,17):
		block(Vector3(k*2.5,-.008,z),Vector3(1.03,.022,.08),"edcd8b")
	for x: int in [-16,2,12]:
		for k in 8:
			block(Vector3(x,.006,z-2.04+k*.56),Vector3(1.75,.025,.27),"eee5d0")

func railcar(x: float,z: float):
	var red="aa4f40"
	block(Vector3(x,.56,z),Vector3(4.8,.49,1.53),METAL)
	block(Vector3(x,1.01,z),Vector3(4.68,.58,1.54),red)
	block(Vector3(x,1.34,z),Vector3(4.78,.14,1.59),CREAM)
	for k in 7:
		for side: int in [-1,1]:
			block(Vector3(x-2.16+k*.72,1.85,z+side*.69),Vector3(.105,1.05,.11),"b28553")
	for side: int in [-1,1]:
		block(Vector3(x+side*1.76,1.84,z),Vector3(.78,.83,1.38),"a8c9bc")
		block(Vector3(x+side*1.76,1.85,z+.70),Vector3(.75,.12,.05),CREAM)
		ball(Vector3(x+side*2.36,1.1,z),Vector3(.14,.30,.30),"ffeab7")
	block(Vector3(x,2.41,z),Vector3(5.12,.26,1.95),red)
	block(Vector3(x,2.61,z),Vector3(3.66,.18,1.13),"805746")
	lettering("MUNICIPAL RAILWAY",Vector3(x,1.02,z+.78),.21,"fff0c8")
	obstacle(Vector3(x,1.25,z),Vector3(4.9,2.5,1.58))

func sidewalk_grid():
	# Shallow expansion joints define the plaza tiles in world space.
	for i in range(-19,20):
		block(Vector3(i*1.5,-.019,-2.8),Vector3(.025,.019,13.15),"b8a58c")
	for i in range(-6,3):
		block(Vector3(0,-.019,i*1.50),Vector3(56,.019,.026),"b8a58c")

func hydrant(x: float,z: float):
	tube(Vector3(x,.33,z),Vector3(.36,.66,.36),"bb5c46")
	tube(Vector3(x,.59,z),Vector3(.46,.09,.46),"b25949")
	ball(Vector3(x,.66,z),Vector3(.37,.29,.37),"d47e55")
	beam(Vector3(x-.27,.40,z),Vector3(x+.27,.40,z),.19,"b9684e")

func stop_sign(x: float,z: float):
	tube(Vector3(x,1.39,z),Vector3(.09,2.78,.09),METAL)
	block(Vector3(x,2.52,z),Vector3(.74,.73,.095),"344f51")
	lettering("M",Vector3(x,2.55,z+.059),.53,"ffcb76")

func bakery_details(x: float, front: float):
	for k in 2:
		var center=x-2.12+k*4.24
		block(Vector3(center,.89,front+.23),Vector3(1.55,.095,.22),"956c52")
		for j in 3:
			ball(Vector3(center-.43+j*.41,1.02,front+.22),Vector3(.31,.23,.14),"d99b55" if j%2==0 else "dc9973")
	var sign_x=x+2.96
	block(Vector3(sign_x,.59,front+1.58),Vector3(.80,1.16,.16),"bb8c62",Vector3(-.12,-.21,0))
	block(Vector3(sign_x,.60,front+1.70),Vector3(.66,.91,.06),"324f4c",Vector3(-.12,-.21,0))
	var coffee=lettering("COFFEE",Vector3(sign_x,.77,front+1.748),.16,CREAM)
	coffee.rotation.y=-.21
	for i in 3:block(Vector3(sign_x,.56-i*.093,front+1.76),Vector3(.33-i*.055,.019,.018),"e9d3a4",Vector3(0,-.21,0))
	# A porcelain mug and saucer mark the corner café from across the street.
	tube(Vector3(x+1.02,5.98,front-1.1),Vector3(1.66,.12,1.44),CREAM)
	tube(Vector3(x+1.02,6.37,front-1.1),Vector3(1.14,.75,1.02),CREAM)
	tube(Vector3(x+1.02,6.76,front-1.1),Vector3(.92,.03,.82),"745b4a")
	for i in 9:
		var angle=-PI/2+PI*i/9
		var next_angle=angle+PI/9
		beam(Vector3(x+1.53+.34*cos(angle),6.39+.29*sin(angle),front-1.1),Vector3(x+1.53+.34*cos(next_angle),6.39+.29*sin(next_angle),front-1.1),.105,CREAM)

func foundation():
	block(Vector3(0,-.12,0),Vector3(76,.18,55),PAVEMENT)

func reverse_block(industrial: bool):
	# The opposite side of the street comes into view when the camera orbits.
	var row = get_script().new()
	add_child(row)
	row.rotation.y=PI
	row.position.z=19.8
	for i in 7:
		var x=(i-3)*6.4
		if industrial: row.studio(x,0,6.1,5.2+i%2*2.4,i)
		else: row.house(x,0,5.7,5+i%3*.63,PAINT[(i+2)%6],i)
		if i%2==1: row.tree(x+2.7,2.4,4+i%3*.44)
	row.bake()

func mission():
	foundation()
	reverse_block(false)
	road(6.7)
	for z: float in [5.95,7.45]:block(Vector3(0,.01,z),Vector3(92,.033,.065),"686a68")
	railcar(-8.35,6.7)
	house(-16.9,-9.8,4.8,5.4,PAINT[1],0)
	house(-11.6,-9.8,5.0,6.3,PAINT[0],1)
	house(-6.25,-8.5,5.1,5.7,PAINT[2],2)
	house(-.85,-7.9,4.8,6.1,PAINT[3],0)
	cafe(5.25,-3.15,"PACKET CAFÉ")
	bakery_details(5.25,-3.15)
	sidewalk_grid()
	hydrant(3.1,3.63)
	stop_sign(-6.7,9.48)
	house(11.5,-6.5,5.3,6.8,PAINT[4],1)
	house(17.2,-7.0,5.1,5.9,PAINT[0],2)
	for x: int in [-29,-23,23,29]:
		house(x,-7.0,5.5,5.4+absf(sin(x)),PAINT[absi(x)%6],absi(x))
	for x: int in [-18,-6,7,18]:
		lamp(x,3.65)
	for q: Vector2 in [Vector2(-15,-3),Vector2(-6,-6.2),Vector2(12,-3.8),Vector2(17,10.4),Vector2(-19,11)]:
		tree(q.x,q.y,4.7)
	bench(-10.0,2.35)
	bench(13.9,2.4)
	flowerpot(-4.3,-6.6)
	flowerpot(-.9,-5.7)

func park():
	block(Vector3(0,-.10,0),Vector3(63,.16,48),"9abd85")
	var c=preload("res://scripts/content.gd")
	for pair in c.LINKS[1]:
		var a:Array=c.POINTS[1][pair[0]]
		var b:Array=c.POINTS[1][pair[1]]
		var p=Vector3((a[0]-.5)*42,.004,(a[1]-.6)*30)
		var q=Vector3((b[0]-.5)*42,.004,(b[1]-.6)*30)
		block((p+q)/2,Vector3(2.0,.035,p.distance_to(q)), "e1c8a0",Vector3(0,atan2(q.x-p.x,q.z-p.z),0))
		tube(q,Vector3(2.0,.04,2.0),"e1c8a0")
	for side: int in [-1,1]:
		block(Vector3(4+side*4.2,1.2,-12.5),Vector3(6.6,2.4,3.4),"94cabe")
		for i in 8:
			block(Vector3(4+side*4.2-3+i*.85,1.2,-10.75),Vector3(.11,2.52,.13),CREAM)
			beam(Vector3(4+side*4.2-3+i*.85,2.44,-10.75),Vector3(4+side*4.2-3+i*.85,3.3,-12.5),.09,CREAM)
		part(self,"gable",Vector3(4+side*4.2,2.86,-12.5),Vector3(6.8,1.05,3.6),"b7d9cc",Vector3(0,PI,0))
	tube(Vector3(4,1.52,-12.4),Vector3(4.5,3.04,4.5),"a4cfc3")
	ball(Vector3(4,2.96,-12.4),Vector3(4.72,3.85,4.72),"8dbdb2")
	tube(Vector3(4,4.99,-12.4),Vector3(.56,.54,.56),CREAM)
	for i in 18:
		var a=TAU*i/18
		beam(Vector3(4+2.25*cos(a),.10,-12.4+2.25*sin(a)),Vector3(4+2.25*cos(a),3.24,-12.4+2.25*sin(a)),.09,CREAM)
	obstacle(Vector3(4,1.6,-12.5),Vector3(15,3.2,3.7))
	tube(Vector3(10,.001,3.8),Vector3(7,.06,4.5),"6aaca8")
	for i in 32:
		var a=TAU*i/32
		part(self,"leaf",Vector3(10+3.55*cos(a),.18,3.8+2.31*sin(a)),Vector3(.7,.43,.62),"b7bba0")
	obstacle(Vector3(10,.16,3.8),Vector3(6.8,.32,4.4))
	for i in 60:
		var x=random.randf_range(-19,19)
		var z=random.randf_range(-18,12)
		if z<-13 or z>10.7 or x<-16 or x>18:tree(x,z,random.randf_range(3.6,7.1),i%3==0)
	for origin: Vector2 in [Vector2(-5,1),Vector2(-3,-8),Vector2(14,-8),Vector2(-12,6)]:
		for i in 28:
			var p=Vector3(origin.x+random.randf_range(-2.4,2.4),.23,origin.y+random.randf_range(-.85,.85))
			part(self,"leaf",p,Vector3(.32,.42,.35),"668f68")
			ball(p+Vector3.UP*.23,Vector3(.24,.16,.24),["e18f7b","f6cb72","c595c1"][i%3])
	bench(-5,.5)
	lamp(-11,-.8)

func studio(x: float, z: float, width: float, h: float, idx: int):
	var colors=["b77e69","91b6b8","bc9879"]
	block(Vector3(x,h/2,z-3),Vector3(width,h,6),colors[idx%3])
	obstacle(Vector3(x,h/2,z-3),Vector3(width,h,6))
	for storey in range(ceili(h/2.65)):
		for k in 4:
			window(x-width*.36+k*width*.24,1.47+storey*2.50,z+.06,width*.18,1.72,"536f73")
	block(Vector3(x,h+.08,z-3),Vector3(width+.3,.27,6.3),"52666b")
	block(Vector3(x+width*.18,h+.5,z-3),Vector3(1.5,.85,1.1),"8b9b96")
	for j in 5:
		block(Vector3(x+width*.18-.5+j*.24,h+.95,z-3),Vector3(.10,.06,1),"667a78")

func market():
	foundation()
	reverse_block(true)
	road(5.8)
	cafe(-11.35,1.45,"WiFi COFFEE HOUSE")
	bakery_details(-11.35,1.45)
	sidewalk_grid()
	hydrant(3.8,2.7)
	for i in 6:
		var x=-23+i*8.1
		studio(x,-8.8 if i%2==0 else -10.5,7.6,5.3 if i%3 else 7.9,i)
	block(Vector3(7,3.83,-8.45),Vector3(6.8,.82,.16),METAL)
	lettering("FOUNDRY STUDIOS",Vector3(7,3.85,-8.34),.52,CREAM)
	for x: int in [-16,-6,6,16]:lamp(x,2.48)
	for x: int in [-19,1,15]:tree(x,-6.2,4.2)
	bench(12,2.1)

func ferryboat(x: float,z: float):
	part(self,"round",Vector3(x,.23,z),Vector3(6.8,1.05,2.13),"495f71")
	block(Vector3(x,.78,z),Vector3(5.46,.39,1.80),CREAM)
	block(Vector3(x-.22,1.19,z),Vector3(4.41,.61,1.61),"a6c4c0")
	for i in 6:
		block(Vector3(x-1.97+i*.67,1.24,z+.82),Vector3(.47,.29,.054),GLASS)
	block(Vector3(x-.21,1.55,z),Vector3(4.83,.15,1.85),CREAM)
	block(Vector3(x-.79,1.82,z),Vector3(1.29,.48,1.18),"a7c7c0")
	tube(Vector3(x+.75,1.87,z),Vector3(.38,.63,.39),"ab6856")

func ferry():
	foundation()
	ferryboat(5.8,-16.4)
	ferryboat(19,-21.7)
	sidewalk_grid()
	block(Vector3(0,-.10,-32),Vector3(180,.22,44),"71aaae")
	for i in 64:
		block(Vector3(random.randf_range(-37,37),.025,random.randf_range(-34,-11)),Vector3(random.randf_range(.4,2),.02,.09),"a8ccbf")
	for i in 20:
		var x=-28+i*2.9
		tube(Vector3(x,.48,-9.3),Vector3(.24,.96,.24),METAL)
		if i<19:beam(Vector3(x,.65,-9.3),Vector3(x+2.9,.65,-9.3),.085,METAL)
	studio(-7,-8.0,12.2,4.8,2)
	block(Vector3(-7,6.4,-11.2),Vector3(2.72,4.2,2.72),"e6cfaa")
	for y: float in [5.0,7.5,8.7]:
		block(Vector3(-7,y,-11.2),Vector3(3.05,.21,3.05),CREAM)
	ball(Vector3(-7,8.03,-9.78),Vector3(1.03,1.03,.14),"fff0c8")
	block(Vector3(-7,8.17,-9.68),Vector3(.045,.30,.05),METAL)
	block(Vector3(-6.85,8.03,-9.68),Vector3(.34,.046,.05),METAL)
	part(self,"cone",Vector3(-7,9.65,-11.2),Vector3(3.18,2.2,3.18),"608e85")
	for x: int in [7,11,15]:
		for side: int in [-1,1]:
			for depth: int in [-1,1]:
				tube(Vector3(x+side*1.64,1.38,-7+depth*1.25),Vector3(.10,2.76,.10),WOOD)
		part(self,"gable",Vector3(x,3.08,-7),Vector3(3.68,1.05,3.05),"cf785f")
		block(Vector3(x,.88,-7.4),Vector3(2.82,.20,1.20),CREAM)
	lettering("HACKATHON",Vector3(11,2.68,-5.43),.44,CREAM)
	for x: int in [-17,-3,5,17]:lamp(x,3.6)
	bench(-9,3)
	tree(-16,-4.6,4.3)
	tree(15.8,4.8,4.4)

func horizon(district: int):
	# Distant hills, skyline, suspension bridge and small offshore islands.
	for i in 18:
		var x=-76+i*9.6
		var z=-48-random.randf_range(0,11)
		part(self,"leaf",Vector3(x,-1,z),Vector3(23,random.randf_range(7,16),17),"9cb5a6")
	for i in 26:
		var x=-47+i*3.6
		var h=random.randf_range(4,11) if district!=1 else random.randf_range(2,5)
		if x>12 and x<39:continue
		block(Vector3(x,h/2,-39-random.randf_range(0,5)),Vector3(2.7,h,3.4),["acbcba","a6b8ba","c7c1ae"][i%3])
	for i in 7:
		var cloud_x=-72.0+i*23.1
		var cloud_y=12.5+sin(i*2.1)*2.2
		for j in 4:
			ball(Vector3(cloud_x+j*1.36,cloud_y+sin(j*.9)*.51,-63.0+i%3*2.0),Vector3(4.3,1.3+sin(j)*.63,1.8),"e9e9d8")
	var bridge_z=-35
	var red="b56f5e"
	block(Vector3(28,4.38,bridge_z),Vector3(42,.48,1.35),red)
	for x: int in [17,37]:
		for depth: float in [-.85,.85]:
			block(Vector3(x,5.26,bridge_z+depth),Vector3(.51,10.52,.45),red)
		for y: float in [6.3,8.5,10.48]:
			block(Vector3(x,y,bridge_z),Vector3(.54,.33,2.18),red)
	for i in 40:
		var x=7+i
		var y=5.25+5.1*pow(1-absf(fmod(x-7,20)-10.0)/10.0,2)
		var next=5.25+5.1*pow(1-absf(fmod(x+1-7,20)-10.0)/10.0,2)
		beam(Vector3(x,y,bridge_z+.82),Vector3(x+1,next,bridge_z+.82),.10,red)
		beam(Vector3(x,y,bridge_z+.82),Vector3(x,4.57,bridge_z+.82),.052,red)
