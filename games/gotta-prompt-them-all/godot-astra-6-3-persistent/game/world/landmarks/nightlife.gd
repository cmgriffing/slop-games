extends "res://game/world/landmarks/exhibit.gd"

func _arcade():
	for i in 3:
		var p = Vector3((i-1)*1.879,0,0)
		var light = [AQUA,MAGENTA,GOLD][i]
		var coat = [Color("047bb3"),Color("9b3087"),RED][i]
		m.box(p+Y*1.55,Vector3(1.806,3.079,1.687),coat,0.076)
		m.box(p+Y*2.306+Z*0.755,Vector3(1.644,1.271,0.312),INK,0.043)
		gloss.box(p+Y*2.275+Z*0.901,Vector3(1.439,1.034,0.073),Color("153756"),0.035)
		m.box(p+Y*1.459+Z*0.817,Vector3(1.746,0.356,0.901),IRON,0.093)
		m.box(p+Y*3.125,Vector3(1.813,0.681,2.143),coat,0.096)
		m.box(p+Y*3.087+Z*1.024,Vector3(1.662,0.5,0.172),INK,0.046)
		Arch.lettering(self,["RALLY","PIP","WAVE"][i],p+Y*3.115+Z*1.132,1.443,light,0.348)
		for side in [-1,1]:
			led.box(p+Vector3(side*0.851,1.71,0.864),Vector3(0.041,3.11,0.151),light,0.011)
			led.rod(p+Vector3(0.316+0.137*side,1.613,1.06),p+Vector3(0.316+0.137*side,1.691,1.06),0.096,RED if side==1 else GOLD)
		m.rod(p+Vector3(-0.379,1.594,1.082),p+Vector3(-0.417,1.89,1.051),0.044,INK)
		gloss.ball(p+Vector3(-0.417,1.89,1.051),Vector3.ONE*0.105,RED)
		led.box(p+Vector3(0,1.405,1.27),Vector3(1.658,0.042,0.04),light)
		m.box(p+Vector3(0,0.716,0.878),Vector3(0.51,0.724,0.132),INK,0.07)
		led.box(p+Vector3(0,0.879,0.944),Vector3(0.067,0.158,0.032),RED)
		var art = [
			["...##....","..####...","#..##...#",".######..","##.##.##.","#..##..#."],
			["....#....",".#######.","##.....##","#..#.#..#","##.....##","..#####.."],
			[".........","......###",".....#..#",".#..#..#.","#..#..#..","..#..#..."]][i]
		for j in art.size():
			for k in art[j].length():
				if art[j][k]=="#":
					led.box(p+Vector3((k-4)*0.107,2.594-j*0.11,0.949),Vector3(0.107,0.109,0.032),light)
	Light.glow(self,Vector3(0,2.182,2.771),MAGENTA,5.26,1.544)

func _stage():
	m.box(Y*0.328,Vector3(10.146,0.696,3.609),INK,0.143)
	m.box(Y*2.485-Z*1.317,Vector3(9.741,4.522,0.562),IRON,0.083)
	m.box(Y*2.62-Z*0.885,Vector3(9.31,4.165,0.341),INK,0.076)
	for s in [-1,1]:
		for i in 2:
			var p = Vector3(s*(3.461+i*0.941),1.586-i*0.13,0.68)
			m.box(p,Vector3(1.048,1.851,1.476),IRON,0.095)
			for j in 2:
				var q = p+Z*0.782+Y*(j-0.5)*0.759
				dial(q,0.349,INK,IRON)
				gloss.ball(q+0.025*Z,Vector3(0.113,0.112,0.046),IRON)
				led.loop(q,0.316,0.013,AQUA if i==0 else MAGENTA)
		led.box(Vector3(4.93*s,2.591,-1.078),Vector3(0.162,5.018,0.134),AQUA)
		led.box(Vector3(0,0.326+0.113*s,1.803),Vector3(9.861,0.038,0.03),MAGENTA)
		Light.glow(self,Vector3(3.047*s,3.53,1.597),AQUA if s==1 else MAGENTA,5.96,3.85)
	for i in 31:
		var bar = Sculpt.new()
		var glow = MAGENTA.lerp(AQUA,(sin(i*0.438)+1.0)/2.0)
		bar.box(Y*1.387,Vector3(0.183,2.781,0.075),glow,0.028)
		var part = bar.put(self,"light")
		part.position=Vector3((i-15)*0.283,0.838,-0.579)
		pulses.append(part)
	var record = Sculpt.new()
	record.rod(-0.066*Z,Z*0.082,1.135,INK,40)
	for i in 6:record.loop(Z*0.082,0.522+i*0.112,0.017,IRON if i!=5 else MAGENTA)
	record.rod(Z*0.082,Z*0.126,0.432,AQUA,20)
	record.rod(Z*0.125,Z*0.16,0.087,INK,12)
	record.box(Vector3(0,0.261,0.14),Vector3(0.233,0.075,0.04),INK)
	spin(record,Vector3(0,2.427,-0.29),Z,1.259,"gloss")
	Arch.lettering(self,"AFTERLIGHT",Vector3(0,4.136,-0.41),7.484,MAGENTA,0.643)
	m.rod(Vector3(-1.482,0.586,0.863),Vector3(-1.482,2.347,0.863),0.048,IVORY)
	m.rod(Vector3(-1.463,2.347,0.823),Vector3(-1.711,2.428,0.651),0.092,IRON)
	m.ball(Vector3(-1.687,2.422,0.681),Vector3.ONE*0.133,INK)
