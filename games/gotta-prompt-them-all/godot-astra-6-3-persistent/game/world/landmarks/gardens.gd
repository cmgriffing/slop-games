extends "res://game/world/landmarks/exhibit.gd"

func _fountain():
	for row in [[0.0,0.142,2.08],[0.137,0.27,1.928],[0.251,0.458,1.896],[0.46,0.55,1.994]]:
		m.rod(Y*row[0],Y*row[1],row[2],LIMESTONE,36)
	gloss.rod(Y*0.538,Y*0.579,1.794,SEA,36)
	gloss.loop(Y*0.579,1.794,0.043,IVORY,GROUND,36)
	m.lathe(Vector3.ZERO,[
		Vector3(0.688,0.491,0.688),Vector3(0.688,0.864,0.688),
		Vector3(0.362,1.051,0.362),Vector3(0.358,1.39,0.358),
		Vector3(0.547,1.596,0.547),Vector3(0.777,1.76,0.777),
		Vector3(0.777,1.91,0.777)],LIMESTONE,24)
	gloss.rod(Y*1.891,Y*1.955,0.766,SEA,24)
	gloss.loop(Y*1.882,0.789,0.07,IVORY,GROUND)
	gloss.ball(Y*2.04,Vector3.ONE*0.266,BRASS)
	for i in 8:
		var d = Z.rotated(Y,TAU*i/8)
		for j in 11:
			var u = j/11.0
			var v = (j+1)/11.0
			var a = Y*(2.02-1.51*u*u+0.45*u*(1.0-u))+d*(0.18+1.29*u)
			var b = Y*(2.02-1.51*v*v+0.45*v*(1.0-v))+d*(0.18+1.29*v)
			gloss.rod(a,b,0.049,Color("74dfea"),8)
		gloss.loop(d*1.448+Y*0.587,0.154,0.021,IVORY,GROUND,12)
		for j in 3:
			var droplet = Sculpt.new()
			droplet.ball(Vector3.ZERO,Vector3(0.071,0.084,0.069),IVORY,Basis.IDENTITY,7,4)
			jets.append([droplet.put(self,"light"),d])
	for i in 20:
		var b = Basis(Y,i*TAU/20)
		m.box(b.z*1.893+Y*0.376,Vector3(0.187,0.179,0.04),LAGOON,0.016,b*Basis(Z,PI/4.0))

func _pond():
	var rng = RandomNumberGenerator.new()
	rng.seed=617
	m.ball(Vector3.ZERO,Vector3(3.621,0.195,1.875),Color("73a939"),Basis.IDENTITY,34,8)
	gloss.ball(Y*0.135,Vector3(3.4,0.134,1.657),LAGOON,Basis.IDENTITY,48,12)
	for i in 31:
		var a = i*TAU/31
		var p = Vector3(cos(a)*3.431,0.109,sin(a)*1.608)
		var size = rng.randf_range(0.303,0.637)
		var d = Vector3(cos(a),0,sin(a))
		m.ball(p,Vector3(size,0.648*size,size*0.716),IRON.lerp(LIMESTONE,rng.randf()),Basis(Y,a),8,4)
		if i%4>0:continue
		for j in 5:
			var q = p-d*0.204+Vector3(rng.randf_range(-0.211,0.277),0,rng.randf_range(-0.188,0.214))
			var h = rng.randf_range(0.489,0.958)
			m.rod(q,q+Y*h,0.027,Color("8fb431"),6)
			m.rod(q+Y*h,q+Y*(h+0.246),0.054,OAK,6)
	for i in 11:
		var a = i*2.398
		var p = Vector3(cos(a)*2.65,0.27,sin(a)*1.032)
		gloss.rod(p-Y*0.043,p,rng.randf_range(0.207,0.372),Color("91ce4d"),13)
		if i%2==0:Garden.flower(m,p+Y*0.052,MAGENTA,a)
	for i in 4:
		var center = Vector3(-1.004+i*0.765,0.285,0.418*sin(i*2.271))
		m.ball(center,Vector3(0.243,0.034,0.089),RED if i%2==0 else BRASS,Basis(Y,i),10,5)
		m.ball(center,Vector3(0.091,0.046,0.067),IVORY,Basis(Y,i),7,4)

func _conservatory():
	var post = Color("14746e")
	m.box(Y*0.264,Vector3(9.414,0.524,4.071),LIMESTONE,0.079)
	m.box(Y*0.437,Vector3(9.539,0.173,4.18),IVORY,0.049)
	for i in 11:
		var x = (i-5)*0.914
		m.rod(Vector3(x,0.33,1.89),Vector3(x,2.994,1.89),0.077,post,8)
		m.rod(Vector3(x,0.33,-1.89),Vector3(x,2.994,-1.89),0.071,post,8)
		if i!=5:
			for j in 2:
				var pot = Vector3(x*0.9,0.487,-1.025+j*1.851)
				m.rod(pot,pot+Y*0.504,0.229,OAK,9,0.353)
				for k in 8:
					var angle = k*2.399+i
					var dir = Vector3(cos(angle),0,sin(angle))
					var tip = pot+Y*(0.937+0.19*(k%4)+0.619*sin(i+0.86))+dir*0.457
					m.rod(pot+Y*0.413,tip,0.026,LAGOON,5)
					m.ball(tip,Vector3(0.124,0.43,0.062),Color("2d9254").lerp(Color("a7df43"),k/9.0),Basis(Y,-angle)*Basis(Z,-0.76),7,4)
				if i%2==0:Garden.flower(m,pot+Y*1.743,MAGENTA,x)
		for j in 14:
			var a = j*PI/14
			var b = (j+1)*PI/14
			var p = Vector3(x,2.96+sin(a)*1.886,cos(a)*1.895)
			var q = Vector3(x,2.96+sin(b)*1.886,cos(b)*1.895)
			m.rod(p,q,0.061,IVORY,6)
			if i<10:pane.panel(p,p+X*0.914,q+X*0.914,q,Color("8debd7"))
			if i in [0,10]:pane.triangle(Vector3(x,2.96,0),p,q,Color("8debd7"))
	for side in [-1,1]:
		pane.box(Vector3(0,1.719,1.886*side),Vector3(9.13,2.476,0.049),Color("9be8df"))
		pane.box(Vector3(4.579*side,1.719,0),Vector3(0.047,2.476,3.77),Color("9be8df"))
		for h in [1.826,2.938]:
			m.box(Vector3(0,h,1.892*side),Vector3(9.291,0.116,0.133),post)
		m.box(Vector3(side*0.45,1.466,2.084),Vector3(0.888,2.79,0.149),post,0.038)
		gloss.box(Vector3(side*0.45,1.972,2.149),Vector3(0.717,1.446,0.095),LAGOON,0.027)
		gloss.ball(Vector3(side*0.174,1.096,2.24),Vector3.ONE*0.083,BRASS)
	m.box(Vector3(0,3.077,1.997),Vector3(4.179,0.76,0.29),post,0.11)
	Arch.lettering(self,"CYPRESS",Vector3(0,3.081,2.154),3.746,IVORY,0.48)
	m.rod(Vector3(-4.571,4.829,0),Vector3(4.57,4.829,0),0.075,post)
	for side in [-1,1]:
		gloss.ball(Vector3(side*4.571,4.822,0),Vector3.ONE*0.168,BRASS)

func _orrery():
	m.rod(Vector3.ZERO,0.26*Y,1.806,INK,24)
	m.rod(Y*0.243,Y*0.528,1.624,IRON,24,1.303)
	led.loop(Y*0.398,1.466,0.034,AQUA,GROUND,32)
	m.rod(Y*0.456,Y*1.784,0.377,IRON,16,0.156)
	gloss.ball(Y*2.318,Vector3.ONE*0.652,BRASS,Basis.IDENTITY,24,16)
	for i in 3:
		var disk = Sculpt.new()
		var r = 1.082+0.273*i
		var basis = Basis(Y,i*1.18)*Basis(X,0.386+i*0.25)
		disk.loop(Vector3.ZERO,r,0.057,IVORY if i==1 else BRASS,basis,40)
		disk.ball(basis.x*r,Vector3.ONE*0.162,LAGOON if i!=2 else RED)
		spin(disk,Y*2.321,Y,0.279+i*0.42,"gloss")
