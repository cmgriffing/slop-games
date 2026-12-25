extends Node3D
## The seven prerequisite contracts correspond to seven brass sockets on the dais.
const Story = preload("res://game/core/campaign.gd")
const Seal = preload("res://game/world/seal.gd")
const Sculpt = preload("res://game/world/sculpt.gd")
const X = Vector3.RIGHT
const Y = Vector3.UP
const Z = Vector3.BACK
const GOLD = Color("ffcf4d")
const MINT = Color("3affdb")
const INK = Color("20263d")
const FACE_UP = Basis(X,-PI/2)

var lamps=[]
var ring
var earned
var active=false
var ready_count=0

func build(s: Dictionary):
	var m=Sculpt.new()
	m.rod(Y*0.007,Y*0.022,1.236,INK,48)
	m.rod(Y*0.021,Y*0.028,1.191,Color(Seal.ENAMEL[s.area]).darkened(0.548),48)
	m.loop(Y*0.024,1.185,0.032,GOLD,FACE_UP,56)
	m.loop(Y*0.03,0.676,0.018,GOLD,FACE_UP,48)
	for i in 7:
		var a=(i-3)*TAU/7.0
		var p=Z.rotated(Y,a)*0.92
		m.rod(p+Y*0.024,p+Y*0.038,0.166,GOLD,18)
		m.rod(p+Y*0.038,p+Y*0.041,0.135,INK,18)
		var glow=Sculpt.new()
		glow.rod(p+Y*0.04,p+Y*0.056,0.116,GOLD,18)
		glow.ball(p+Y*0.058,Vector3(0.067,0.009,0.067),Color("fffad7"),Basis.IDENTITY,9,4)
		lamps.append(glow.put(self,"light"))
	m.put(self)
	var gold=Sculpt.new()
	var finished=Sculpt.new()
	for i in 32:
		var rot=Basis(Y,i*TAU/32)
		var p=rot*Z*1.312+Y*0.074
		gold.box(p,Vector3(0.067,0.031,0.138),GOLD,0.01,rot)
		finished.box(p,Vector3(0.066,0.016,0.066),MINT,0.008,rot*Basis(Y,PI/4))
	ring=gold.put(self,"light")
	earned=finished.put(self,"flat")
	refresh(s)

func refresh(s: Dictionary):
	ready_count=0
	for i in lamps.size():
		lamps[i].visible=s.done.has(Story.id(s.area,i))
		if lamps[i].visible:ready_count+=1
	earned.visible=s.area<s.seals.size()
	active=not earned.visible and ready_count==7 and s.area in s.switches
	ring.visible=active

func tick(delta: float):
	if active:ring.rotation.y+=delta*0.681
