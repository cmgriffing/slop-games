extends "res://game/world/landmarks/exhibit.gd"

func _gateway():
	const TILE = Color("117368")
	for s in [-1,1]:
		var point = X*2.315*s
		m.box(point+Y*0.42,Vector3(0.866,0.858,0.91),IRON,0.103)
		m.rod(point+Y*0.581,point+Y*4.943,0.265,RED,14)
		for h in [0.846,3.679,4.259]:
			gloss.rod(point+Y*h,point+Y*(h+0.127),0.309,BRASS,16)
		m.beam(point+Y*3.651,point+Y*4.558-X*s*0.975,0.196,TILE)
		for dx in [0.327,1.112]:
			Arch.lantern(m,led,point+Vector3(-s*dx,3.726,0.283))
	m.box(Y*4.692,Vector3(5.928,0.748,0.591),RED,0.062)
	for i in 17:
		m.box(Vector3((i-8)*0.335,4.688,0.303),Vector3(0.178,0.437,0.064),BRASS,0.024)
	m.box(Vector3(0,4.635,0.414),Vector3(3.811,0.872,0.202),BRASS,0.093)
	m.box(Vector3(0,4.635,0.517),Vector3(3.639,0.751,0.097),INK,0.061)
	Arch.lettering(self,"LANTERN ROW",Vector3(0,4.635,0.579),3.293,GOLD,0.398)
	for level in 2:
		var y = 5.156+level*0.713
		var width = 3.151-level*0.605
		for i in 26:
			var a = (i-13)/13.0
			var b = (i-12)/13.0
			for d in [-1,1]:
				var p = Vector3(a*width,y+0.51*pow(a,6),d*0.915)
				var q = Vector3(b*width,y+0.51*pow(b,6),d*0.915)
				var u = Vector3(0.864*p.x,y+0.657+0.2*pow(a,6),0)
				var v = Vector3(0.864*q.x,y+0.657+0.2*pow(b,6),0)
				if d==1:m.panel(p,q,v,u,TILE)
				else:m.panel(q,p,u,v,TILE)
				m.rod(p,u,0.072,TILE.lightened(0.118),7)
				m.rod(p,q,0.074,BRASS,7)
		for d in [-1,1]:
			gloss.ball(Vector3(d*width,y+0.5,0.901),Vector3.ONE*0.123,BRASS)
	gloss.ball(Y*6.62,Vector3.ONE*0.233,BRASS)

func _dim_sum():
	m.box(Y*0.822,Vector3(4.03,1.032,1.856),RED,0.082)
	for s in [-1,1]:
		for d in [-1,1]:
			m.box(Vector3(s*1.858,1.693,d*0.694),Vector3(0.132,2.793,0.132),OAK)
			var center = Vector3(s*1.52,0.449,d*0.94)
			m.loop(center,0.416,0.053,INK)
			for j in 5:
				var dir = X.rotated(Z,j*PI/5)
				m.rod(center-dir*0.411,center+dir*0.411,0.031,OAK,6)
		Arch.lantern(m,led,Vector3(s*1.786,2.368,0.998))
	m.box(Y*1.323,Vector3(4.282,0.134,2.193),LIMESTONE,0.046)
	for i in 3:
		var center = X*((i-1)*1.016)+Z*0.334
		for j in i+1:
			var y = 1.366+j*0.233
			m.rod(center+Y*y,center+Y*(y+0.222),0.467,BRASS,18)
			m.loop(center+Y*(y+0.185),0.469,0.032,LIMESTONE,GROUND,18)
		for k in 6:
			var p = center+Y*(1.631+i*0.233)+Z.rotated(Y,k*TAU/6)*0.265
			m.ball(p,Vector3(0.138,0.132,0.144),IVORY)
			m.rod(p,p+0.164*Y,0.15,IVORY,10,0.053)
	for i in 13:
		m.box(Vector3((i-6)*0.359,3.129,0),Vector3(0.364,0.198,2.276),RED if i%2==0 else IVORY,0.033,Basis(X,0.138))
	m.box(Vector3(0,2.768,1.214),Vector3(2.73,0.573,0.088),INK,0.04)
	Arch.lettering(self,"BAO",Vector3(0,2.788,1.27),2.43,IVORY,0.448)

func _mural():
	# A bas-relief sunset over the bay. The angles follow the bridge in the distance.
	var blue = Color("31528e")
	m.box(Vector3(0,2.397,0),Vector3(12.205,4.858,0.49),blue,0.09)
	m.box(Vector3(0,4.802,0),Vector3(12.228,0.17,0.585),Color("71486c"))
	const LAYERS = ["fb6747","fca628","ffdf62"]
	for i in 3:
		var p = Vector3(1.448,2.385,0.261+i*0.023)
		m.rod(p-Z*0.023,p,2.21-i*0.411,Color(LAYERS[i]),48)
	for q in [Vector3(-4.07,3.44,0.324),Vector3(4.44,4.041,0.318),Vector3(-1.83,4.276,0.322)]:
		for j in 4:
			m.ball(q+X*(j-1.5)*0.446,Vector3(0.567,0.368 if j==1 else 0.211,0.039),IVORY,Basis.IDENTITY,12,6)
	for side in [-1,1]:
		var anchor = Vector3(-1.406+side*1.367,0.648,0.398)
		m.box(anchor+Y*1.44,Vector3(0.277,2.88,0.063),RED)
		for i in 12:
			var x = i*0.268
			var p = Vector3(-1.406+side*x,2.039+0.996*(1.0-absf(x-1.36)/1.36)**2,0.417)
			m.rod(p,p+Y*(1.646-p.y),0.022,Color("ff9470"),5)
			if i==11:continue
			var b = x+0.268
			var q = Vector3(-1.406+side*b,2.039+0.996*(1.0-absf(b-1.36)/1.36)**2,0.417)
			m.rod(p,q,0.067,RED,7)
	m.box(Vector3(-1.46,1.696,0.409),Vector3(6.642,0.225,0.058),RED)
	for j in 3:
		for i in 26:
			var x = (i-13)*0.46
			var h = 1.292+0.325*sin(x*1.431+j*1.93)-j*0.369
			var k = 1.292+0.325*sin((x+0.46)*1.431+j*1.93)-j*0.369
			var p = Vector3(x,0.041,0.459+0.047*j)
			m.panel(p,p+X*0.462,p+X*0.462+Y*k,p+Y*h,[Color("2355ad"),LAGOON,Color("48cfbf")][j])
			m.rod(p+Y*h,p+X*0.461+Y*k,0.023,IVORY,5)
	for i in 3:
		var p = Vector3(3.396+0.582*i,2.729+0.678*sin(i*2.02),0.422)
		m.line([p-X*0.276+Y*0.123,p,p+X*0.255+Y*0.124],0.042,INK,7)
	for i in 7:
		var p = Vector3(3.586+0.327*i,0,0.86+(i%2)*0.365)
		m.rod(p,p+Y*0.438,0.148,[IVORY,RED,SEA,BRASS][i%4],12)
		m.rod(p+Y*0.406,p+Y*0.486,0.15,IRON,12)
