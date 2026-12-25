extends RefCounted
## Occupations read in the silhouette first, then in small details at conversational distance.
const GOLD=Color("ffbd24")
const CREAM=Color("fff9df")
const NAVY=Color("19234b")
const MINT=Color("5ee8d0")
const CHERRY=Color("dc3543")
const BRONZE=Color("843814")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK

static func dress(actor, role: String):
	var name=actor.nick
	if name in ["Captain Jo","Ora"]:
		actor.hat="captain"
		actor.jacket=NAVY
		actor.accent=GOLD
		actor.style="crop"
		actor.outfit=0
		if name=="Ora":actor.hair=Color("c9bca0")
	elif name in ["Em","An","Lenny","Hugo","Ollie","Yui","Sable"]:
		actor.hat="sun"
		actor.style="crop" if name in ["An","Hugo","Ollie"] else "bob"
		actor.jacket=Color("2a7848") if name in ["An","Lenny","Hugo"] else Color("ed7d42")
		actor.accent=Color("ffdd8e")
	elif name in ["Milo","Elio","Zed","Alba","Moss","Tess","Wick","Paloma"]:
		actor.hat="beret"
		actor.style="crop" if name in ["Milo","Elio","Zed"] else "bob"
		actor.apron=name in ["Milo","Elio","Moss"]
	elif role in ["Dock mechanic","Station engineer","Cabinet maker","Floor marshal","Hardware developer","Lighting artist"]:
		actor.hat="hard"
		actor.style="crop"
		actor.jacket=Color("2467aa")
		actor.accent=GOLD
	elif name in ["June","Auntie Min","Vic"]:
		actor.hat="chef"
		actor.apron=true
	elif name=="Mira":
		actor.style="sweep"
		actor.hat=""
		actor.jacket=Color("ed6984")
		actor.accent=Color("fff0bd")
		actor.outfit=1
	elif name=="Arden":
		actor.jacket=Color("10437d")
		actor.accent=GOLD
		actor.hat=""
		actor.glasses=true
		actor.outfit=1
	elif name in ["Noor","Les","Fia","Mina","Char","Bo","Tali"]:
		actor.outfit=1
	if role in ["Research director","Seed librarian","Retired skipper","Former operator","Retired operator"]:
		actor.glasses=true
	if name in ["Old Tom","Pearl","Madam Po"]:
		actor.hair=Color("c5b3a6")
		actor.glasses=true

static func tuck(m, start: int):
	# Leave bangs visible below the brim and tuck the rest inside the crown.
	for i in range(start,m.vertices.size()):
		var p=m.vertices[i]
		if p.y<0.105:continue
		var v=Vector2(p.x,p.z+0.043)
		var radius=lerpf(0.739,0.466,smoothstep(0.105,0.239,p.y))
		v=v.limit_length(radius)
		m.vertices[i]=Vector3(v.x,minf(p.y,0.465),v.y-0.043)

static func head(m, actor):
	match actor.hat:
		"sun":
			var straw=Color("e29736")
			m.ball(Vector3(0,0.26,-0.026),Vector3(0.741,0.052,0.694),straw)
			m.rod(Vector3(0,0.239,-0.038),Vector3(0,0.601,-0.046),0.561,Color("ffbe62"),30,0.437)
			m.rod(Vector3(0,0.298,-0.036),Vector3(0,0.393,-0.044),0.551,BRONZE,30,0.52)
			m.ball(Vector3(0,0.591,-0.046),Vector3(0.444,0.062,0.447),Color("ffca71"))
			for j in 5:
				var angle=j*TAU/5
				m.ball(Vector3(-0.311+0.072*sin(angle),0.348+0.074*cos(angle),0.428),Vector3(0.042,0.068,0.053),CREAM,Basis(Z,-angle))
			m.ball(Vector3(-0.311,0.345,0.467),Vector3.ONE*0.059,GOLD)
		"captain":
			m.rod(Vector3(0,0.251,-0.057),Vector3(0,0.418,-0.054),0.559,NAVY,28,0.536)
			m.ball(Vector3(0,0.278,0.328),Vector3(0.447,0.05,0.421),NAVY)
			m.rod(Vector3(0,0.33,-0.055),Vector3(0,0.369,-0.055),0.561,GOLD,28,0.553)
			m.rod(Vector3(0,0.387,-0.053),Vector3(0,0.531,-0.053),0.548,CREAM,28,0.613)
			m.ball(Vector3(0,0.531,-0.053),Vector3(0.615,0.132,0.615),CREAM)
			m.rod(Vector3(0,0.445,0.435),Vector3(0,0.445,0.573),0.114,NAVY,20)
			m.loop(Vector3(0,0.445,0.576),0.097,0.012,GOLD)
			m.box(Vector3(0,0.446,0.58),Vector3(0.021,0.138,0.012),GOLD)
			m.box(Vector3(0,0.478,0.58),Vector3(0.089,0.019,0.015),GOLD)
			m.line([Vector3(-0.062,0.42,0.582),Vector3(0,0.393,0.581),Vector3(0.062,0.42,0.582)],0.012,GOLD)
		"beret":
			var tone=Color("a92a59") if actor.nick in ["Tess","Zed","Paloma"] else CHERRY
			m.rod(Vector3(0,0.246,-0.072),Vector3(0,0.345,-0.072),0.532,tone.darkened(0.34),28)
			m.ball(Vector3(-0.054,0.443,-0.067),Vector3(0.59,0.286,0.563),tone,Basis(Z,0.203),28)
			m.rod(Vector3(-0.085,0.687,-0.064),Vector3(-0.142,0.787,-0.061),0.036,tone)
			m.ball(Vector3(0.285,0.431,0.401),Vector3(0.069,0.069,0.032),GOLD)
		"hard":
			m.ball(Vector3(0,0.285,-0.06),Vector3(0.561,0.416,0.546),GOLD)
			m.rod(Vector3(0,0.258,-0.022),Vector3(0,0.333,-0.022),0.596,GOLD,28,0.56)
			m.ball(Vector3(0,0.291,0.312),Vector3(0.526,0.033,0.401),GOLD)
			for i in [-1,0,1]:
				m.ball(Vector3(i*0.199,0.425,-0.055),Vector3(0.073,0.32-absf(i)*0.039,0.519-absf(i)*0.039),Color("ffcf3b"))
			m.box(Vector3(0,0.445,0.464),Vector3(0.217,0.117,0.041),NAVY,0.018)
			m.box(Vector3(0,0.45,0.49),Vector3(0.15,0.045,0.009),MINT)
	if actor.nick=="Mira":
		for i in 2:
			m.box(Vector3(-0.387,0.174-0.081*i,0.351),Vector3(0.193,0.042,0.063),GOLD,0.021,Basis(Y,-0.584)*Basis(Z,-0.298))
	if actor.nick in ["Nia","Old Tom","Fenn","Rook","Etta","Bex","Uma","Ari","Dion","Mae","Jae","Winter"]:
		m.rod(Vector3(0.477,-0.063,0.072),Vector3(0.591,-0.063,0.072),0.133,NAVY,16)
		m.rod(Vector3(0.583,-0.063,0.072),Vector3(0.6,-0.063,0.072),0.082,MINT,16)
		m.line([Vector3(0.559,-0.049,0.106),Vector3(0.475,-0.173,0.273),Vector3(0.204,-0.208,0.443)],0.019,NAVY)
		m.ball(Vector3(0.182,-0.207,0.443),Vector3(0.076,0.051,0.049),Color("2b2a42"))

static func torso(m,actor,role):
	var name=actor.nick
	if name in ["Noor","Les","Mina","Bo","Paloma"]:
		for side in [-1,1]:
			m.line([Vector3(0,1.085,-0.16),Vector3(side*0.204,1.086,0.036),Vector3(side*0.169,0.997,0.181),Vector3(side*0.132,0.756,0.268)],0.019,NAVY)
		m.box(Vector3(0,0.722,0.271),Vector3(0.392,0.25,0.159),NAVY,0.034)
		m.box(Vector3(0,0.826,0.268),Vector3(0.405,0.061,0.164),CREAM,0.012)
		m.box(Vector3(-0.036,0.865,0.286),Vector3(0.166,0.056,0.138),NAVY,0.012)
		m.rod(Vector3(-0.038,0.729,0.317),Vector3(-0.038,0.729,0.397),0.114,Color("cad4d6"),18)
		m.rod(Vector3(-0.038,0.729,0.396),Vector3(-0.038,0.729,0.423),0.087,NAVY,18)
		m.ball(Vector3(-0.04,0.728,0.421),Vector3(0.066,0.066,0.026),Color("17589c"))
		m.ball(Vector3(-0.068,0.753,0.446),Vector3.ONE*0.019,CREAM)
		m.ball(Vector3(0.136,0.755,0.352),Vector3.ONE*0.023,CHERRY)
	elif actor.hat=="beret" and actor.apron:
		for i in 3:
			var p=Vector3(-0.084+i*0.078,0.641,0.241)
			m.rod(p,p+0.091*Y,0.02,[CHERRY,GOLD,MINT][i],8)
			m.rod(p+0.091*Y,p+0.132*Y,0.02,BRONZE,8,0.005)
	elif actor.hat=="hard":
		for s in [-1,1]:
			m.beam(Vector3(s*0.188,1.062,0.114),Vector3(s*0.172,0.527,0.201),0.067,GOLD,0.028)
			m.beam(Vector3(s*0.189,0.826,0.176),Vector3(s*0.171,0.765,0.188),0.066,CREAM,0.031)
	elif name in ["Ivo","Mira","Arden","Pia","Felix","Dana","Faye","Maribel","Ellis","Adaeze","Esther","Nash","Devon","Kira","Ren"] or "developer" in role.to_lower():
		var color=MINT if name=="Ivo" and not role.begins_with("Crest") else (GOLD if name=="Arden" else Color("8e5bea"))
		for d in [-1,1]:
			m.line([Vector3(d*0.199,1.082,0.037),Vector3(d*0.163,1.007,0.205),Vector3(0,0.763,0.272)],0.017,color)
		m.box(Vector3(0,0.687,0.267),Vector3(0.213,0.162,0.029),CREAM,0.013)
		m.box(Vector3(0,0.75,0.285),Vector3(0.214,0.047,0.012),color)
		m.box(Vector3(-0.051,0.666,0.287),Vector3(0.063,0.069,0.015),NAVY,0.007)
		for j in 2:
			m.box(Vector3(0.033,0.654+j*0.035,0.287),Vector3(0.073,0.014,0.014),color)
	elif name=="Teo":
		m.box(Vector3(0,0.838,-0.324),Vector3(0.689,0.666,0.436),Color("dd542e"),0.057)
		m.box(Vector3(0,1.099,-0.324),Vector3(0.709,0.178,0.458),Color("ff7957"),0.058)
		for s in [-1,1]:
			m.line([Vector3(s*0.176,0.606,0.163),Vector3(s*0.193,0.952,0.176),Vector3(s*0.196,1.093,0.019),Vector3(s*0.196,1.099,-0.306)],0.034,NAVY)
