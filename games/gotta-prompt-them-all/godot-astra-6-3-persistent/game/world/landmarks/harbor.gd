extends "res://game/world/landmarks/exhibit.gd"

func _ferry():
	# Twin-screw harbor commuter, tied up just off the north promenade.
	floats = true
	const BLUE = Color("176488")
	m.lathe(Vector3.ZERO,[
		Vector3(5.761,-0.49,1.341),Vector3(6.53,0.172,1.636),
		Vector3(6.92,0.954,1.925),Vector3(6.923,1.063,1.93)],BLUE,44)
	m.lathe(Vector3.ZERO,[Vector3(6.59,0.234,1.674),Vector3(6.728,0.431,1.76)],RED,44)
	m.rod(Y*1.028,Y*1.135,1.91,IVORY,32)
	m.box(Y*1.12,Vector3(10.841,0.139,3.504),IVORY,0.062)
	for side in [-1,1]:
		m.ball(Vector3(5.02*side,1.079,0),Vector3(1.898,0.083,1.319),IVORY,Basis.IDENTITY,20,6)
		m.box(Vector3(0,1.101,1.793*side),Vector3(9.7,0.108,0.121),INK)
		for i in 6:
			var x = (i-2.5)*1.57
			var p = Vector3(x,0.808,1.853*side)
			p.z*=sqrt(1.0-x*x/48.0)
			m.rod(p+Y*0.361,p-Y*0.323,0.084,IVORY,8)
			m.loop(p+Z*0.05*side,0.246,0.099,INK,Basis.IDENTITY,16)
	for deck in 2:
		var w = 9.5-deck*2.9
		var x = deck*1.091
		var y = 1.894+deck*1.602
		m.box(Vector3(x,y,0),Vector3(w,1.585,2.805-deck*0.58),IVORY,0.195)
		m.box(Vector3(x,y+0.745,0),Vector3(w+0.712,0.187,3.219-deck*0.561),RED,0.073)
		for side in [-1,1]:
			for i in 10-deck*3:
				var pos = Vector3(x+(i-4.5+deck*1.5)*0.922,y+0.107,side*(1.401-deck*0.29))
				gloss.box(pos,Vector3(0.79,0.756,0.119),BLUE,0.055)
				m.box(pos+Vector3(-0.21,0.21,0.066*side),Vector3(0.112,0.242,0.013),SEA,0,Basis(Z,-0.49))
		m.box(Vector3(x+w*0.5,y+0.087,0),Vector3(0.126,0.735,2.34-deck*0.51),BLUE)
		for side in [-1,1]:
			var p = Vector3(x+side*(w*0.5-0.42),y,1.374-deck*0.282)
			lifesaver(p+Z*0.219)
	for i in 28:
		var p = Vector3((i-13.5)*0.378,2.728,1.564)
		m.rod(p,p+Y*0.772,0.021,IVORY,6)
	for h in [3.087,3.487]:
		m.rod(Vector3(-5.11,h,1.566),Vector3(5.11,h,1.566),0.036,IVORY,8)
	m.box(Vector3(0.328,3.136,1.626),Vector3(4.318,0.751,0.125),BLUE,0.058)
	Arch.lettering(self,"SAN FARO",Vector3(0.328,3.139,1.701),3.887,IVORY,0.436)
	for x in [-3.632,-2.638]:
		m.rod(Vector3(x,2.592,0),Vector3(x-0.247,4.715,0),0.434,BRASS,16,0.35)
		m.rod(Vector3(x-0.194,4.282,0),Vector3(x-0.249,4.819,0),0.377,INK,16)
		m.rod(Vector3(x-0.133,3.75,0),Vector3(x-0.166,4.038,0),0.399,RED,16)
	m.rod(Vector3(2.991,4.031,0),Vector3(2.991,5.971,0),0.071,IVORY)
	m.box(Vector3(2.517,5.604,0),Vector3(0.914,0.558,0.042),BLUE)
	m.box(Vector3(2.517,5.615,0.023),Vector3(0.883,0.17,0.026),IVORY)
	led.ball(Vector3(2.991,6.029,0),Vector3.ONE*0.12,RED)
	for x in [-4.911,4.911]:
		m.rod(Vector3(x,0.948,1.8),Vector3(x*1.13,1.542,3.815),0.039,LIMESTONE,8)

func _jetty():
	for i in 6:
		var p = Vector3((i-2.5)*1.289,0,0)
		m.rod(p-Y*2.91,p+Y*0.764,0.311,OAK,10)
		m.rod(p+Y*0.639,p+Y*0.861,0.335,IVORY,12)
		for j in 2:
			m.loop(p+Y*(0.369+0.13*j),0.313,0.049,LIMESTONE,GROUND,12)
		if i%2==1:
			m.loop(p-Y*0.211+Z*0.266,0.423,0.14,INK)
		if i==3:lifesaver(p+Y*0.52+Z*0.344)

func _lighthouse():
	for i in 14:
		var p = Vector3(cos(i*2.399)*1.42,0,sin(i*2.399)*1.35)
		m.ball(p,Vector3(0.754,0.633,0.737)*(0.76+(i%3)*0.16),IRON.lightened((i%4)*0.071),Basis(Y,i),7,4)
	for i in 5:
		var y = 0.087+i*1.272
		m.rod(Y*y,Y*(y+1.277),1.659-i*0.133,RED if i%2==1 else IVORY,24,1.526-i*0.133)
	for i in 3:
		var p = Vector3(0,1.999+i*1.752,1.562-i*0.18)
		dial(p,0.302,INK,BRASS)
		m.rod(p-X*0.299+Z*0.047,p+X*0.299+Z*0.047,0.027,IVORY)
	m.rod(Y*6.34,Y*6.7,1.15,IRON,24,1.594)
	m.rod(Y*6.704,Y*6.91,1.621,INK,32)
	m.rod(Y*6.908,Y*8.61,0.96,IRON,20)
	for i in 14:
		var d = Z.rotated(Y,i*TAU/14)
		led.box(d*0.986+Y*7.757,Vector3(0.387,1.395,0.055),Color("ffda78"),0,Basis(Y,i*TAU/14))
		m.rod(d*1.538+Y*6.889,d*1.538+Y*7.69,0.032,IRON)
	for y in [7.349,7.703]:
		m.loop(Y*y,1.536,0.037,INK,GROUND,28)
	m.rod(Y*8.5,Y*9.779,1.439,RED,24,0.12)
	m.rod(Y*9.631,Y*10.303,0.085,INK)
	gloss.ball(Y*10.231,Vector3.ONE*0.181,BRASS)
	var lamp=Node3D.new()
	add_child(lamp)
	lamp.position=Y*7.897
	spinners.append([lamp,Y,0.63])
	var light=SpotLight3D.new()
	lamp.add_child(light)
	light.position = -1.09*Z
	light.rotation.x = -0.479
	light.spot_range=21.2
	light.spot_angle=14.3
	light.light_energy=11.9
	light.light_color=Color("ffde9b")
	var beam=Sculpt.new()
	beam.rod(-Z*1.006,-Z*11.65-Y*4.507,0.268,Color("ffdc83"),20,1.82)
	var ray=beam.put(lamp,"glass")
	var material = Sculpt.finish("glass").duplicate()
	material.albedo_color=Color(1,1,1,0.065)
	material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	ray.material_override=material

func _containers():
	for i in 3:
		var pos = Vector3(-0.967 if i==1 else 0.0,0.858+1.72*i,0)
		var tint = [RED,LAGOON,Color("e59336")][i]
		m.box(pos,Vector3(5.73,1.688,2.383),tint,0.062)
		for j in 23:
			m.box(pos+Vector3((j-11)*0.24,0,1.181),Vector3(0.126,1.512,0.132),tint.darkened(0.06),0.018)
		for side in [-1,1]:
			m.box(pos+Y*0.789*side,Vector3(5.872,0.134,2.471),tint.darkened(0.139))
			for d in [-1,1]:
				var p = pos+Vector3(2.857*side,0,0.583*d)
				m.box(p,Vector3(0.082,1.466,1.122),tint.darkened(0.249))
				m.rod(p-Y*0.748+X*0.071*side,p+Y*0.748+X*0.071*side,0.051,IRON)
		Arch.lettering(self,["YARD   09","HACK","SF   /   24"][i],pos+Z*1.265,3.7,IVORY,0.699)

func _crane():
	const PAINT = Color("ec7c29")
	for side in [-1,1]:
		for d in [-1,1]:
			var p = Vector3(1.265*side,0,1.265*d)
			m.box(p+Y*0.46,Vector3(1.174,1.274,1.174),IRON)
			m.beam(p,p+Y*12.94,0.265,PAINT)
		for i in 6:
			var a = Vector3(-1.265,i*2.041,side*1.265)
			m.beam(a,a+X*2.53+Y*2.041,0.162,PAINT)
			m.beam(a+X*2.53,a+Y*2.041,0.161,PAINT)
			m.beam(a,a+X*2.53,0.126,PAINT)
	m.box(Vector3(3.2,12.612,0),Vector3(17.6,0.42,2.842),PAINT)
	m.box(Vector3(3.2,13.414,0),Vector3(17.72,0.195,2.721),PAINT)
	for side in [-1,1]:
		for i in 18:
			var p = Vector3(-5.53+i*0.978,12.719,1.236*side)
			m.beam(p,p+Vector3(0.978,0.67,0),0.14,PAINT)
		m.beam(Vector3(0,12.8,1.162*side),Vector3(0,16.441,0),0.2,PAINT)
		m.rod(Vector3(0,16.44,0),Vector3(11.917 if side==1 else -5.6,13.4,0),0.052,IRON)
	m.box(Vector3(-4.73,11.597,0),Vector3(1.856,1.73,2.726),INK)
	m.box(Vector3(1.973,11.558,0),Vector3(1.962,1.967,2.528),BRASS,0.106)
	gloss.box(Vector3(1.973,11.739,0.319),Vector3(1.753,1.162,2.111),INK,0.11)
	for d in [-1,1]:
		m.rod(Vector3(9.164+d*0.65,12.66,0),Vector3(9.164+d*0.65,5.07,0),0.048,INK)
	m.box(Vector3(9.164,5.032,0),Vector3(2.949,0.575,1.245),BRASS)
	for i in 6:
		m.box(Vector3(7.971+i*0.48,5.035,0.652),Vector3(0.197,0.577,0.061),INK,0,Basis(Z,-0.337))
	led.ball(Vector3(0,16.45,0),Vector3.ONE*0.22,RED)
