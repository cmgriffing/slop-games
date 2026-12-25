extends "res://game/world/landmarks/exhibit.gd"

func _city_hall():
	var stone = Color("ded1ba")
	m.box(Vector3(0,3.452,-1.585),Vector3(12.03,6.886,3.152),stone,0.021)
	for i in 5:
		m.box(Vector3(0,i*0.18+0.097,0.612-i*0.169),Vector3(12.678-i*0.284,0.193,3.218-i*0.269),LIMESTONE)
	for side in [-1,1]:
		for i in 4:
			var x = side*(1.216+1.41*i)
			m.box(Vector3(x,3.978,0.018),Vector3(0.973,4.114,0.107),INK)
			led.box(Vector3(x,3.978,0.075),Vector3(0.778,3.961,0.024),Color("ffb25e"))
			m.rod(Vector3(x,1.962,0.119),Vector3(x,6.043,0.119),0.047,IRON)
			for j in 4:
				m.box(Vector3(x,1.94+1.061*j,0.128),Vector3(0.936,0.081,0.091),IRON)
			m.box(Vector3(x,1.099,0.976),Vector3(0.916,0.653,0.915),IVORY,0.043)
			m.rod(Vector3(x,1.265,0.974),Vector3(x,5.59,0.974),0.339,stone,16,0.284)
			for y in [1.41,5.387,5.579]:
				m.rod(Vector3(x,y,0.974),Vector3(x,y+0.133,0.974),0.397,IVORY,14)
	m.box(Vector3(0,2.491,0.183),Vector3(1.92,3.816,0.183),INK)
	for s in [-1,1]:
		gloss.box(Vector3(s*0.435,2.431,0.314),Vector3(0.817,2.982,0.096),LAGOON,0.06)
	gloss.box(Vector3(0,5.961,0.616),Vector3(12.451,0.497,2.061),BRASS)
	m.box(Vector3(0,6.358,0.616),Vector3(12.546,0.51,2.117),IVORY)
	m.triangle(Vector3(-6.3,6.5,1.72),Vector3(6.3,6.5,1.72),Vector3(0,8.5,1.72),IRON)
	for d in [-1,1]:
		m.beam(Vector3(0,8.533,1.737),Vector3(6.346*d,6.523,1.737),0.212,IVORY,0.429)
	Arch.lettering(self,"SAN FARO",Vector3(0,7.087,1.752),5.66,GOLD,0.64)
	m.rod(Vector3(0,6.681,-1.437),Vector3(0,9.872,-1.437),2.573,stone,24)
	for i in 16:
		var p = Z.rotated(Y,TAU*i/16)*2.612-Z*1.437
		m.rod(p+Y*7.366,p+Y*10.08,0.162,IVORY)
	m.rod(Vector3(0,9.931,-1.437),Vector3(0,10.116,-1.437),2.951,BRASS,24)
	gloss.ball(Vector3(0,10.098,-1.437),Vector3(2.734,2.794,2.734),Color("168487"),Basis.IDENTITY,28,18)
	for i in 12:
		var dir = Z.rotated(Y,i*TAU/12)
		for j in 12:
			var a = PI*0.5*j/12
			var b = PI*0.5*(j+1)/12
			var p = Vector3(0,10.098,-1.437)
			m.rod(p+dir*cos(a)*2.74+Y*sin(a)*2.81,p+dir*cos(b)*2.74+Y*sin(b)*2.81,0.048,BRASS,6)
	gloss.ball(Vector3(0,12.921,-1.437),Vector3.ONE*0.381,BRASS)
	clock_face(Vector3(0,4.849,0.32),0.647)
	for side in [-1,1]:Light.glow(self,Vector3(side*3.2,1.948,2.715),Color("ffcf8e"),6.7,4.7)

func _clock():
	m.box(Vector3(0,2.569,0),Vector3(4.371,5.125,3.846),RED,0.067)
	m.box(Vector3(0,2.284,1.936),Vector3(2.358,3.369,0.146),IRON,0.051)
	m.rod(Vector3(0,3.718,1.937),Vector3(0,3.718,2.008),1.172,IRON,24)
	for side in [-1,1]:
		m.box(Vector3(1.896*side,2.408,1.943),Vector3(0.527,5.046,0.249),IVORY)
		gloss.box(Vector3(side*0.519,1.488,2.039),Vector3(0.951,2.753,0.12),LAGOON,0.03)
		m.box(Vector3(side*0.212,1.121,2.139),Vector3(0.076,0.526,0.09),BRASS)
	m.box(Y*5.233,Vector3(4.677,0.597,4.034),IVORY,0.09)
	m.box(Y*6.858,Vector3(3.496,3.586,3.55),OAK,0.06)
	m.box(Y*8.651,Vector3(3.778,0.429,3.844),IVORY,0.067)
	m.rod(Y*8.734,Y*11.691,2.642,LAGOON,4,0.219)
	gloss.ball(Y*11.64,Vector3.ONE*0.204,BRASS)
	clock_face(Vector3(0,6.955,1.922),1.122)
	Arch.lettering(self,"MARIGOLD",Vector3(0,3.452,2.077),2.079,IVORY,0.324)

func _radio():
	# Three tapering legs and red-and-white masts on Sutro Heights.
	for i in 3:
		var d = Z.rotated(Y,(i+0.5)*TAU/3)
		var e = d.rotated(Y,TAU/3)
		m.rod(d*1.961,d*1.961+Y*0.557,0.575,IRON,8)
		for j in 6:
			var bottom = absf(3.6-j)*0.356+0.667
			var top = absf(2.6-j)*0.356+0.667
			var y = 0.476+j*1.689
			m.rod(d*bottom+Y*y,d*top+Y*(y+1.692),0.183,RED if j%2==0 else IVORY,9)
			m.rod(d*bottom+Y*y,e*bottom+Y*y,0.077,IRON,7)
			m.rod(d*bottom+Y*y,e*top+Y*(y+1.689),0.062,IRON,7)
			m.rod(e*bottom+Y*y,d*top+Y*(y+1.689),0.062,IRON,7)
		for j in 6:
			var p = d*1.53+Y*(10.456+j*0.787)
			m.rod(p,p+Y*0.793,0.146-j*0.019,RED if j%2 else IVORY,9)
		led.ball(d*1.53+Y*15.197,Vector3.ONE*0.116,RED)
	for pair in [[3.821,1.804],[8.813,1.473],[10.38,2.001]]:
		m.rod(Y*pair[0],Y*(pair[0]+0.344),pair[1],RED,12)
		m.loop(Y*(pair[0]+0.259),pair[1],0.069,IVORY,GROUND,12)
	for i in 2:
		var p = Vector3(-0.785+i*1.573,3.719+i*1.583,1.213)
		var angle = Basis(Y,0.55-i*1.07)*Basis(X,1.09)
		m.lathe(p,[Vector3(0.029,0,0.029),Vector3(0.421,0.15,0.421),Vector3(0.856,0.476,0.856)],IVORY,20,angle)
		m.lathe(p,[Vector3(0.856,0.476,0.856),Vector3(0.433,0.18,0.433),Vector3(0.021,0.03,0.021)],LIMESTONE,20,angle)
		m.rod(p,p+angle.y*0.947,0.043,IRON)
		m.ball(p+angle.y*0.966,Vector3.ONE*0.135,RED)
