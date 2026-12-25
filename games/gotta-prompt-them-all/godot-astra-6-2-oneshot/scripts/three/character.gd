extends "res://scripts/three/mesh_kit.gd"
## A poseable miniature. Arms and legs pivot at their joints.
var figure = Node3D.new()
var arms: Array[Node3D] = []
var legs: Array[Node3D] = []
var clock = 0.0
var walking_weight = 0.0

func joint(parent: Node3D, at: Vector3) -> Node3D:
	var pivot = Node3D.new()
	parent.add_child(pivot)
	pivot.position = at
	return pivot

func build(style: int):
	add_child(figure)
	var skin: String = ["cc8c63","aa6544","945938","db9c75"][style]
	var coat: String = ["24aa9a","c94e34","a383c4","436bb8"][style]
	var hair: String = ["282833","4a3030","30272e","94482f"][style]
	for side: int in [-1,1]:
		var leg = joint(figure,Vector3(side*.196,.81,0))
		legs.append(leg)
		part(leg,"round",Vector3(0,-.27,0),Vector3(.32,.69,.35),"323947")
		part(leg,"round",Vector3(0,-.65,.075),Vector3(.37,.22,.49),"fff1cf")
		part(leg,"box",Vector3(0,-.71,.07),Vector3(.32,.06,.40),"d6bea4")
		var arm = joint(figure,Vector3(side*.40,1.36,0))
		arms.append(arm)
		part(arm,"round",Vector3(side*.04,-.20,0),Vector3(.27,.47,.32),coat)
		part(arm,"round",Vector3(side*.05,-.43,.04),Vector3(.22,.25,.23),skin)
	part(figure,"round",Vector3(0,1.13,0),Vector3(.89,.99,.59),coat)
	part(figure,"round",Vector3(0,1.24,.253),Vector3(.36,.62,.1),"fff3d5")
	part(figure,"round",Vector3(0,1.84,.01),Vector3(.92,.88,.79),skin)
	part(figure,"round",Vector3(0,2.08,-.045),Vector3(.98,.54,.83),hair)
	for i in 6:
		var a = i*.91
		part(figure,"round",Vector3(cos(a)*.32,2.18+.08*sin(a*2),sin(a)*.23),Vector3(.36,.33,.34),hair)
	for side: int in [-1,1]:
		part(figure,"round",Vector3(side*.445,1.85,.012),Vector3(.15,.23,.17),skin)
		part(figure,"round",Vector3(side*.167,1.89,.38),Vector3(.085,.113,.044),"24252e")
		part(figure,"round",Vector3(side*.16-.014,1.92,.405),Vector3(.025,.03,.014),"fff7df")
	part(figure,"round",Vector3(0,1.785,.402),Vector3(.134,.142,.13),skin)
	part(figure,"round",Vector3(.035,1.68,.351),Vector3(.115,.033,.027),"855454")
	match style:
		0:
			# Orange technical backpack, two straps and round frames.
			part(figure,"round",Vector3(0,1.18,-.34),Vector3(.69,.83,.42),"e57038")
			part(figure,"box",Vector3(0,1.05,-.54),Vector3(.46,.26,.07),"f7a553")
			for side: int in [-1,1]:
				part(figure,"round",Vector3(side*.28,1.23,.21),Vector3(.085,.61,.11),"db793e")
				var frame = MeshInstance3D.new()
				var rim = TorusMesh.new()
				rim.inner_radius = .132
				rim.outer_radius = .166
				rim.rings = 18
				rim.ring_segments = 6
				frame.mesh = rim
				frame.material_override = finish("33313b")
				figure.add_child(frame)
				frame.rotation.x = PI/2
				frame.position = Vector3(side*.176,1.885,.406)
			part(figure,"box",Vector3(0,1.90,.418),Vector3(.08,.027,.027),"33313b")
		1:
			part(figure,"round",Vector3(.21,2.34,-.18),Vector3(.44,.47,.43),hair)
			part(figure,"box",Vector3(0,1.02,.279),Vector3(.54,.69,.075),"e6aa52")
			part(figure,"box",Vector3(0,.96,.326),Vector3(.3,.15,.028),"bf793f")
		2:
			part(figure,"round",Vector3(0,2.19,-.16),Vector3(1.03,.75,.82),hair)
			for side: int in [-1,1]:
				part(figure,"round",Vector3(side*.44,1.73,.04),Vector3(.073,.119,.071),"ffc453")
			part(figure,"box",Vector3(.21,1.30,.263),Vector3(.16,.18,.045),"ecedd5")
		3:
			part(figure,"round",Vector3(0,2.19,-.04),Vector3(1.02,.62,.9),"ed813a")
			part(figure,"column",Vector3(0,2.12,-.03),Vector3(1.03,.14,.93),"bd542d")
			part(figure,"round",Vector3(0,2.48,-.03),Vector3(.20,.19,.20),"f6b262")

func pose(dt: float, moving := false, working := false):
	clock += dt
	walking_weight = move_toward(walking_weight,1.0 if moving else 0.0,dt*7)
	var stride = sin(clock*10)*walking_weight
	figure.position.y = absf(stride)*.072 + .012*sin(clock*2.4)
	for i in 2:
		var swing = stride if i == 0 else -stride
		legs[i].rotation.x = swing*.58
		arms[i].rotation.x = -.23 + swing*-.51
		if working: arms[i].rotation.x = -1.08+.16*sin(clock*10+i*2)
