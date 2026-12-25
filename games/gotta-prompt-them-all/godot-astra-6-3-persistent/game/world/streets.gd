extends Node3D
## City blocks, footprints, public space and environmental animation.
const Plan = preload("res://game/world/plan.gd")
const Sculpt = preload("res://game/world/sculpt.gd")
const Arch = preload("res://game/world/architecture.gd")
const Props = preload("res://game/world/props.gd")
const Garden = preload("res://game/world/garden.gd")
const Light = preload("res://game/world/atmosphere.gd")
const Cutaway = preload("res://game/world/cutaway.gd")
const Gull = preload("res://game/actors/gull.gd")
const X = Vector3.RIGHT
const Y = Vector3.UP
const Z = Vector3.BACK
const WHITE = Color("f6eace")
const BLUE = Color("274158")
const PAVEMENT = Color("c6bdad")
const ROAD = Color("596276")
const GRASS = Color("86bf59")
const Harbor = preload("res://game/world/landmarks/harbor.gd")
const Civic = preload("res://game/world/landmarks/civic.gd")
const Market = preload("res://game/world/landmarks/market.gd")
const Gardens = preload("res://game/world/landmarks/gardens.gd")
const Nightlife = preload("res://game/world/landmarks/nightlife.gd")
# North frontage, west to east. A slash is a through street, + a planted bed,
# and a dot leaves room for an open square or a district landmark.
const FRONT = [
	["florist","bakery","home","/","cafe","marigold","pizza"],
	["dragon","teahouse","/","noodles","cafe",".","market"],
	[".","ferries","chowder","/","cafe","boats","."],
	["+",".","orchid","/","cafe",".","."],
	[".",".","studio","gallery","cafe","/","tacos"],
	["manga",".","arcade","/","cafe","ramen","discs"],
	["finance","/","crux","crest","cafe","venture","vista"],
	["+",".","radio","+","cafe","/","+"],
	["venue","beat","/","sound","cafe",".","."],
	["iron",".","foundry","/","cafe","hack","pier"],
	["metro","/",".",".","cafe","crest","guild"],
	[".",".","beacon","/","cafe",".","+"],
]
const LOT_X = [-19.93,-13.32,-6.71,0.0,6.71,13.32,19.93]

var area: int
var obstacles: Array[Rect2] = []
var occluders = []
var props = Sculpt.new()
var emissive = Sculpt.new()
var garden = Sculpt.new()
var random = RandomNumberGenerator.new()
var north_road := 0.0
var south_road := 0.0
var boardwalk := false
var park := false
var plaza := false
var night := false
var trolley: Node3D
var gulls=[]
var car_time := 0.0
var bell_ready := true
var flock_delay := 0.0
signal street_sound(cue: String)
var day = 0.0

static func pos(p: Vector2, h: float = 0.0) -> Vector3:
	return Vector3(p.x,h,p.y)

func build(district: int, powered: bool):
	area = district
	random.seed = 5733 + area*45
	night = Light.is_night(area)
	boardwalk = area in [2,11]
	park = area in [3,7]
	plaza = area in [1,4,5,8,9]
	north_road = LOT_X[FRONT[area].find("/")]
	south_road = [0,-6.5,6.5,0,7,0,-7,0,0,-6.5,6.5,0][area]
	_ground()
	_blocks()
	_landmarks()
	_forecourt()
	_gateway(powered)
	_backdrop()
	props.put(self,"satin","StreetFurniture")
	if not emissive.vertices.is_empty():
		emissive.put(self,"light","StreetLamps")
	if not garden.vertices.is_empty():
		garden.put(self,"garden","Grass")
	props = null
	emissive = null
	garden = null
	return self

func _ground():
	var m = Sculpt.new()
	var sidewalk = PAVEMENT
	if night:
		sidewalk = Color("928caa")
	if plaza:
		sidewalk = Color("d79171") if not night else Color("897384")
	if boardwalk:
		sidewalk = Color("d69759")
	if park:
		_meadow()
		return
	var block_width = 51.2 if boardwalk else 74.0
	m.box(Vector3(0,-1.896,0),Vector3(block_width,3.539,35.24),Color("957c6b"))
	for side in [-1,1]:
		m.box(Vector3(side*29.4,-1.14,0),Vector3(9.616,2.052,4.342 if boardwalk else 36.13),BLUE)
	if not boardwalk:
		m.box(Vector3(0,-1.159,-21.095),Vector3(73.83,2.24,10.674),Color("89766f"))
		m.box(Vector3(0,-0.556,22.575),Vector3(73.83,0.951,10.377),sidewalk)
		m.box(Vector3(0,-1.332,26.51),Vector3(73.83,2.608,8.63),Color("806d65"))
	for signum in [-1,1]:
		var main = north_road if signum < 0 else south_road
		for half in [-1,1]:
			var side_x = main + half * 2.04
			var end_x = 25.55 * half
			var width = absf(end_x-side_x)
			var n = ceili(width/1.66)
			var rows = 33 if boardwalk else 10
			var dz = 15.43/rows
			for i in n:
				var dx = width/n
				var x = lerpf(side_x,end_x,(i+0.5)/n)
				for j in rows:
					var z = signum*(2.195+dz*(j+0.5))
					var color = sidewalk.darkened(random.randf_range(0.0,0.067))
					m.box(Vector3(x,-0.099,z),Vector3(dx-0.021,0.198,dz-0.021),color)
			for i in n:
				var x = lerpf(side_x,end_x,(i+0.5)/n)
				var edge = WHITE.darkened(0.14)
				if i in [0,1] and not park:
					edge = Color("d2382e")
				m.box(Vector3(x,-0.046,signum*2.18),Vector3(width/n-0.019,0.104,0.214),edge)
			for j in 12:
				m.box(Vector3(side_x,-0.046,signum*(2.751+j*1.285)),Vector3(0.156,0.109,1.271),WHITE.darkened(0.136))
		m.box(Vector3(main,-0.138,signum*10.097),Vector3(4.115,0.167,15.978),street_color())
		for k in 7:
			var x = main+(k-3)*0.531
			if not park:
				m.box(Vector3(x,-0.048,signum*3.0),Vector3(0.247,0.014,1.058),WHITE)
		for i in 7:
			if park or plaza: break
			m.box(Vector3(main,-0.05,signum*(4.969+i*1.897)),Vector3(0.091,0.012,1.11),Color("fadd77"))
	# Main east-west transit corridor.
	m.box(Vector3(0,-0.144,0),Vector3(66.2,0.191,4.298),street_color())
	for s in [-1,1]:
		if not plaza:
			for j in range(-14,15):
				if absf(j*2.1-(north_road if s<0 else south_road))>2.49:
					m.box(Vector3(2.1*j,-0.043,s*1.746),Vector3(1.31,0.013,0.058),WHITE.darkened(0.127))
			for i in range(7):
				m.box(Vector3(2.923*s,-0.042,(i-3)*0.564),Vector3(1.06,0.012,0.274),WHITE)
		if not plaza:
			m.box(Vector3(0,-0.029,0.774*s),Vector3(66,0.031,0.174),Color("2e3744"))
			m.box(Vector3(0,-0.014,0.78*s),Vector3(66,0.032,0.072),Color("8c9ba2"))
		else:
			for i in 37:
				m.box(Vector3((i-18)*1.211,-0.038,s*1.815),Vector3(0.307,0.012,0.307),Color("dfa976"),0,Basis(Y,0.7854))
	if not park and not plaza:
		trolley = Props.trolley(self,Color("d73d24") if area != 6 else Color("227a87"),7+area)
		trolley.position = Vector3(-34,-0.017,0)
		occluders.append(Cutaway.new(trolley,Y*1.633,Vector3(6.785,3.321,2.871),true))
		var traction = Sculpt.new()
		traction.rod(Vector3(-33,4.735,0),Vector3(33,4.735,0),0.018,BLUE,7)
		occluders.append(Cutaway.new(traction.put(self),Y*4.735,Vector3(66,0.667,0.572)))
	for i in 65:
		var x = random.randf_range(-22,22)
		var p = Vector3(x,-0.035,random.randf_range(-1.992,1.992))
		m.box(p,Vector3(random.randf_range(0.065,0.232),0.013,0.041),street_color().darkened(0.163),0,Basis(Y,random.randf_range(-0.4,0.4)))
	m.put(self,"satin","Paving")

func street_color() -> Color:
	if park: return Color("dcb778")
	if plaza: return Color("b66e51") if not night else Color("584c67")
	return ROAD if not night else Color("414260")

func floor_y(p: Vector2) -> float:
	if park or (boardwalk and p.y < -10.4):return 0.0
	if absf(p.y) < 2.078 or absf(p.x - (north_road if p.y < 0 else south_road)) < 1.98:
		return -0.042
	return 0.0

func _blocks():
	for i in LOT_X.size():
		var x = LOT_X[i]
		var shop = FRONT[area][i]
		if shop in [".","/"]:
			continue
		if shop=="+":
			_grove(Vector2(x,-7.69),Vector2(5.473,3.901),i)
			continue
		var level = 2+int((i+area)%3 == 1)
		if area in [6,10]:
			level += 2
		var item = Arch.new().build(area, i+area-int(i>3),shop,level)
		add_child(item)
		item.position = Vector3(x,0,-5.42)
		block(Vector2(x,-7.476),Vector2(6.437,5.174))
		var high = 1.238+level*2.76
		occluders.append(Cutaway.new(item,Vector3(x,high*0.5,-7.493),Vector3(7.28,high,5.58)))
		# Leave foundations visible during a cutaway so the solid block stays legible.
		props.box(Vector3(x,0.02,-7.546),Vector3(6.372,0.187,4.923),BLUE,0.064)
		props.box(Vector3(x,0.122,-7.546),Vector3(6.046,0.085,4.597),Color("aa836b"))
		for j in 9:
			props.box(Vector3(x,0.164,-9.569+j*0.487),Vector3(5.998,0.029,0.47),Color("d1ab8c"))
	# North edge and the two return streets. Leave the pier horizon open.
	if not boardwalk and not park:
		for j in 9:
			var x = (j-4)*6.61
			if (area==0 and j==4) or (area==9 and j in [1,2,3]):
				continue
			var item = Arch.new().build(area, j+7,"", 2+(j%3)+int(area==6))
			add_child(item)
			item.position = Vector3(x,0,-17.015)
	else:
		Props.fence(props,Vector3(-25,0,-16.71),Vector3(25,0,-16.71),1.14)
		if park:
			for j in 12:
				var p = Vector3(-23+j*4.15,0,-18.28)
				Garden.tree(self,area,p,random.randf_range(0.9,1.44),j)
	for side in [-1,1]:
		Props.fence(props,Vector3(23*side,0,2.11),Vector3(23*side,0,17.25),0.887)
		Props.fence(props,Vector3(23*side,0,-2.11),Vector3(23*side,0,-16.98),0.887)
	Props.fence(props,Vector3(-25,0,16.74),Vector3(25,0,16.74),0.857)

func block(center: Vector2, size: Vector2):
	obstacles.append(Rect2(center-size*0.5,size))

func _tree(point: Vector2, size: float, index: int):
	var leaf = Garden.tree(self,area,pos(point),size,index)
	block(point,Vector2(0.637,0.637))
	occluders.append(Cutaway.new(leaf,pos(point,3.29*size),Vector3(4.27,3.949,4.17)*size))

func _grove(p: Vector2, extent: Vector2, index: int):
	var grass = GRASS if not night else Color("40736b")
	props.box(pos(p,0.042),Vector3(extent.x,0.169,extent.y),WHITE.darkened(0.296),0.073)
	props.box(pos(p,0.132),Vector3(extent.x-0.279,0.097,extent.y-0.279),grass,0.044)
	Garden.grass(garden,random,pos(p,0.169),extent-Vector2.ONE*0.404,roundi(extent.x*extent.y*5.0),area)
	block(p,extent)
	for s in [-1,1]:
		_tree(p+Vector2(extent.x*s*0.248,0.29*s),random.randf_range(0.77,1.079),index+1+s)

func _forecourt():
	for s in [-1,1]:
		# Keep one uninterrupted hiking lane from north to south.
		if s>0 and area in [0,1,3,4,5,6,8,10,11]:
			pass # Landmark square
		elif absf(s*13.52-south_road) > 4.313:
			_grove(Vector2(s*13.52,7.894),Vector2(7.71,3.641),s+3)
		if absf(s*5.72-south_road) > 4.346:
			if s<0 and area in [0,5,6,10]:
				_kiosk(Vector2(s*6.74,8.15))
			else:
				_grove(Vector2(s*5.638,7.873),Vector2(4.354,3.144),s+2)
		if absf(s*6.6-south_road)<1.0:
			Props.pennants(props,Vector3(s*6.4-3.114,3.784,9.17),Vector3(s*6.4+3.114,3.784,9.17),0.677)
			for d in [-1,1]:
				props.rod(Vector3(s*6.4+d*3.114,0,9.17),Vector3(s*6.4+d*3.114,4.053,9.17),0.062,BLUE)
		for x in [10.431,18.387]:
			var p = Vector2(x*s,-2.691)
			if x<11:
				_tree(p,0.749 if area==0 else 0.898,s+4)
			else:
				_lamp(p)
		_lamp(Vector2(s*20.27,3.292))
		var q = Vector2(s*12.427,4.313)
		Props.bench(props,pos(q),PI)
		block(q,Vector2(2.176,0.784))
		Props.hydrant(props,Vector3(15.07*s,0,2.731))
		block(Vector2(15.07*s,2.731),Vector2(0.42,0.39))
		q = Vector2(s*18.716,12.761)
		var canopy = Sculpt.new()
		Props.umbrella(canopy,pos(q),Color("ea6444") if s==1 else Color("269998"))
		occluders.append(Cutaway.new(canopy.put(self),pos(q,1.593),Vector3(3.51,2.67,2.971)))
		block(q,Vector2(2.65,1.452))
		_lamp(Vector2(s*7.94,-13.869))
		Garden.planter(props,Vector3(s*16.781,0,-14.788),3.829,area)
		block(Vector2(s*16.781,-14.788),Vector2(3.867,1.033))
		var front = Vector2(s*8.659,-4.638)
		Garden.planter(props,pos(front),1.917,area)
		block(front,Vector2(1.971,0.928))
	Props.bicycle(props,Vector3(-4.592,0,-4.425),Color("2e938e"))
	block(Vector2(-4.592,-4.425),Vector2(1.832,0.407))
	_lamp(Vector2(-3.977,3.302),true)
	Props.tram_stop(self,props,pos(Plan.TRAM))
	block(Plan.TRAM,Vector2(0.65,0.65))
	if area==0:
		# Tall shop numbers and tram cables frame the residential hill.
		Props.pennants(props,Vector3(-5.746,3.969,-5.17),Vector3(5.746,3.969,-5.17),0.763)
	if plaza:
		for z in [-10.54,-4.652,6.132,14.872]:
			_festival(z)
	if boardwalk:
		Props.bench(props,Vector3(-3.569,0,-15.1))
		block(Vector2(-3.569,-15.1),Vector2(2.142,0.782))
	for i in 173:
		var point = Vector2(random.randf_range(-21.96,21.96),random.randf_range(-15.51,15.51))
		var leaf = Color(Garden.LEAVES[area]).lerp(Color("ffb325"),random.randf())
		props.ball(pos(point,floor_y(point)+0.017),Vector3(0.092,0.015,0.046),leaf,Basis(Y,random.randf()*TAU),5,3)

func _lamp(p: Vector2, signpost: bool = false):
	var pole = Node3D.new()
	add_child(pole)
	pole.position = pos(p)
	var metal = Sculpt.new()
	var lit = Sculpt.new()
	Props.lamp(pole,metal,lit,Vector3.ZERO,night,signpost)
	metal.put(pole)
	lit.put(pole,"light")
	occluders.append(Cutaway.new(pole,pos(p,2.24),Vector3(2.134 if signpost else 1.354,4.46,1.067)))
	block(p,Vector2(0.42,0.42))

func _kiosk(p: Vector2):
	var node = Node3D.new()
	add_child(node)
	node.position = pos(p)
	var m = Sculpt.new()
	m.box(Y*1.17,Vector3(3.115,2.34,1.866),Color("358886"),0.084)
	m.box(Y*2.438,Vector3(3.537,0.26,2.379),BLUE,0.092)
	m.box(Vector3(0,1.412,0.928),Vector3(2.812,1.327,0.16),BLUE)
	m.box(Vector3(0,0.898,0.995),Vector3(3.296,0.18,0.519),WHITE,0.034)
	for i in 9:
		m.box(Vector3((i-4)*0.368,2.036,1.109),Vector3(0.369,0.129,0.722),WHITE if i%2 else Color("ea5727"),0.023,Basis(X,0.344))
	for i in 7:
		m.box(Vector3((i-3)*0.377,1.177,1.027),Vector3(0.329,0.481,0.173),Color(Arch.SIDING[i]),0.017)
	Arch.lettering(node,"DAILY",Vector3(0,2.48,1.205),2.12,WHITE,0.244)
	m.put(node)
	occluders.append(Cutaway.new(node,pos(p,1.373),Vector3(4.301,2.777,2.74)))
	block(p,Vector2(3.186,2.337))


func _festival(z: float):
	var p = Vector3(-9.32,4.672,z)
	var q = Vector3(9.32,4.672,z)
	if area in [1,5,8]:
		for i in 17:
			var at = p.lerp(q,i/16.0)
			at.y -= sin(i*PI/16.0)*0.77
			Arch.lantern(props,emissive,at-Y*0.77)
			if i>0:
				var prev = p.lerp(q,(i-1)/16.0)
				prev.y -= sin((i-1)*PI/16.0)*0.77
				props.rod(prev,at,0.021,BLUE,6)
	else:
		Props.pennants(props,p,q,0.866)
	for side in [-1,1]:
		props.rod(Vector3(side*9.32,0,z),Vector3(side*9.32,4.757,z),0.045,BLUE)
		block(Vector2(side*9.32,z),Vector2(0.22,0.22))

func _gateway(powered: bool):
	Props.terminal(self,props,emissive,pos(Plan.SWITCH),powered)
	block(Plan.SWITCH,Vector2(1.764,0.932))
	for s in [-1,1]:
		var base = Vector3(s*21.59,0,0)
		for i in 3:
			var q = base-X*s*(0.572*i)
			for side in [-1,1]:
				emissive.beam(q-Z*side*0.651-Y*0.016,q+X*s*0.358-Y*0.016,0.086,Color("ffcd63"),0.083)
		for d in [-1,1]:
			var point = base+Z*d*2.54
			props.box(point+Y*0.346,Vector3(0.448,0.714,0.448),BLUE,0.071)
			emissive.box(point+Y*0.611,Vector3(0.466,0.124,0.466),Color("ffce5d"),0.043)

func _backdrop():
	var bay = preload("res://game/world/bay.gd").new()
	add_child(bay)
	bay.build(area,false)
	for s in [-1,1]:
		for j in 6:
			var x = s*(27.723+random.randf_range(-0.41,0.98))
			var z = -16.67+j*6.58
			if absf(z)<5: continue
			if boardwalk:
				var p = Vector3(x,-1.431,z)
				props.rod(p,p+Y*1.829,0.378,Color("936145"))
				props.rod(p+Y*1.807,p+Y*2.026,0.409,WHITE)
			elif park:
				Garden.tree(self,area,Vector3(x,0,z),1.398,j)
			else:
				var h = random.randf_range(6.31,13.5)
				props.box(Vector3(x,h*0.5-0.15,z),Vector3(5.193,h,6.437),Color(Arch.SIDING[j]))
				for i in int(h*0.475):
					props.box(Vector3(x-s*2.594,1.6+i*1.952,z),Vector3(0.147,0.111,6.453),WHITE)
					for k in 3:
						props.box(Vector3(x-s*2.6,0.69+i*1.952,z+(k-1)*1.862),Vector3(0.091,1.173,0.986),BLUE)

func reveal(camera: Vector3, hero: Vector3, other: Vector3, delta: float):
	for entry in occluders:
		entry.apply(camera,hero,other,delta)

func traffic(delta: float, player: Vector2):
	day += delta
	flock_delay=maxf(0.0,flock_delay-delta)
	for bird in gulls:
		var rested=bird.flight==0
		bird.coast(delta,player)
		if rested and bird.flight>0 and flock_delay==0:
			street_sound.emit("wings")
			flock_delay=3.6
	if trolley:
		# The cable car waits at a crossing for Kit.
		var ahead = player.x-trolley.position.x
		if car_time<1.0:bell_ready=true
		if bell_ready and ahead>3.4 and ahead<=8.4 and absf(player.y)<6.7:
			street_sound.emit("tram")
			bell_ready=false
		var waiting = absf(player.y)<1.656 and ahead>3.42 and ahead<4.56
		if not waiting:car_time = fmod(car_time+delta,32.0)
		trolley.position.x = clampf(-33.0+(car_time-7.25)*6.6,-33,33)


# Keep the geometry, collision box and camera cutaway anchored to the same point.
func _feature(source, kind: String, p: Vector2, width: float, depth: float, height: float, size: float = 1.0):
	var item = source.new().build(kind)
	add_child(item)
	item.position = pos(p)
	item.scale = Vector3.ONE * size
	if width>0.0:
		block(p,Vector2(width,depth)*size)
		if height>1.4:
			occluders.append(Cutaway.new(item,pos(p,height*size*0.5),Vector3(width+0.83,height,depth+0.295)*size))
	return item

func _landmarks():
	var square = Vector2(13.52,7.99)
	match area:
		0:
			_feature(Civic,"clock",Vector2(0,-18.766),0,0,0)
			_feature(Gardens,"fountain",square,3.89,3.89,2.26)
		1:
			var gateway = _feature(Market,"gateway",Vector2(north_road,-6.58),0,0,0)
			for side in [-1,1]:
				block(Vector2(north_road+side*2.315,-6.58),Vector2(0.87,0.92))
			occluders.append(Cutaway.new(gateway,Vector3(north_road,5.184,-6.58),Vector3(6.752,3.514,2.03)))
			_feature(Market,"dim_sum",Vector2(13.32,-6.816),4.12,2.09,3.31)
			_feature(Market,"dim_sum",square,4.12,2.09,3.31)
		2:
			_feature(Harbor,"ferry",Vector2(5.666,-20.247),0,0,0)
			_feature(Harbor,"jetty",Vector2(-8.635,-17.465),0,0,0)
			_feature(Harbor,"jetty",Vector2(14.892,-17.465),0,0,0)
			_foredeck()
		3:
			_feature(Gardens,"pond",Vector2(-13.548,-7.743),7.36,3.84,0)
			_feature(Gardens,"conservatory",Vector2(16.479,-7.686),9.571,4.311,5.04)
			_feature(Gardens,"fountain",square,3.91,3.91,2.26)
		4:
			_feature(Market,"mural",Vector2(-16.521,-6.788),12.16,1.754,4.91)
			_feature(Market,"dim_sum",square,4.12,2.09,3.31)
		5:
			_feature(Nightlife,"arcade",Vector2(-13.32,-6.852),5.61,2.24,3.472)
			_feature(Nightlife,"arcade",square,5.61,2.24,3.472)
		6:
			_feature(Gardens,"orrery",square,3.683,3.683,4.04)
		7:
			_feature(Civic,"radio",Vector2(-13.43,-7.815),4.43,4.113,15.184)
		8:
			_feature(Nightlife,"stage",Vector2(16.4,-7.597),10.167,3.736,5.031)
			_feature(Nightlife,"arcade",square,5.61,2.24,3.472,0.8)
		9:
			_feature(Harbor,"crane",Vector2(-16.312,-19.72),0,0,0)
			_feature(Harbor,"containers",Vector2(-13.062,-7.269),6.96,2.484,5.18)
		10:
			_feature(Civic,"city_hall",Vector2(-3.364,-7.333),12.652,5.246,12.998)
			_feature(Gardens,"fountain",square,3.91,3.91,2.26)
		11:
			_feature(Harbor,"lighthouse",Vector2(-13.55,-7.847),4.29,4.11,10.423)
			_feature(Gardens,"pond",Vector2(13.941,-7.828),7.36,3.84,0,0.824)
			_feature(Harbor,"jetty",Vector2(7,-17.465),0,0,0)
			_feature(Gardens,"orrery",square,3.69,3.69,4.016)
			_foredeck()

func _foredeck():
	# Transition from the road to a timber landing at the edge of the bay.
	for i in 17:
		var p = Vector3(north_road,-0.038,-10.622-0.409*i)
		props.box(p,Vector3(4.068,0.071,0.397),Color("ce9358").darkened(0.054*(i%3)))
	for x in [-2.584,2.584,12.413,-11.238]:
		var p = Vector3(x,0,-15.822)
		props.rod(p,p+Y*0.543,0.172,BLUE)
		props.rod(p+Y*0.499,p+Y*0.675,0.23,Color("c9a579"))
		var gull=Gull.new().build(gulls.size(),p+Y*0.677)
		add_child(gull)
		gulls.append(gull)
		block(Vector2(x,-15.822),Vector2(0.457,0.457))
	var base = Vector3(0,0.013,-13.518)
	props.loop(base,1.511,0.037,BLUE,Basis(X,PI/2),40)
	for i in 8:
		var d = Z.rotated(Y,PI*i/4)
		var n = d.cross(Y)
		var tip = base+d*(1.25 if i%2==0 else 0.877)
		props.triangle(base,base+0.287*n,tip,WHITE)
		props.triangle(base,tip,base-0.287*n,BLUE)

func _meadow():
	var field = PlaneMesh.new()
	field.size = Vector2(68,52)
	var material = ShaderMaterial.new()
	material.shader = preload("res://game/shaders/lawn.gdshader")
	material.set_shader_parameter("north",north_road)
	material.set_shader_parameter("south",south_road)
	material.set_shader_parameter("lawn",Color("7bb952") if area==3 else Color("568b64"))
	material.set_shader_parameter("path",Color("d8b57a") if area==3 else Color("b69c7d"))
	field.material = material
	var mesh = MeshInstance3D.new()
	mesh.mesh = field
	add_child(mesh)
	props.box(Vector3(0,-1.572,0),Vector3(68,3.122,52),Color("655946"))
	for i in 34:
		var x = random.randf_range(-21.0,21.0)
		var z = (-1.0 if i%2 else 1.0)*random.randf_range(2.387,10.544)
		if absf(x-(north_road if z<0 else south_road))>2.467:
			var p = Vector3(x,0.0,z)
			Garden.grass(garden,random,p,Vector2(1.675,1.031),random.randi_range(11,24),area)
	for i in 39:
		var x = random.randf_range(-21.657,21.621)
		var z = -0.57*sin(x*0.43)+(1 if i%2 else -1)*random.randf_range(1.651,1.995)
		var r = random.randf_range(0.051,0.154)
		props.ball(Vector3(x,0.011,z),Vector3(1.289,0.413,1.0)*r,Color("9b9274"),Basis(Y,x),6,4)
	for i in 8:
		garden.ball(Vector3(-30+i*8.6,0,-24.321),Vector3(6.153,random.randf_range(2.2,5.273),6.175),
			Color("508650") if i%2==1 else Color("3b7c52"),Basis.IDENTITY,12,6)
