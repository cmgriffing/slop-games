extends RefCounted
## Positions on the XZ plane. The rules, map and renderer share the same landmarks.
const HOME = Vector2(-6.75, -4.20)
const CAFE = Vector2(7.25, -4.20)
const SWITCH = Vector2(13.8, 11.75)
const TRAM = Vector2(3.5, 3.75)
const EAST = Vector2(21.5, 0)
const WEST = Vector2(-21.5, 0)
const SPAWN = Vector2(-6.75, -2.4)
const INTERACT = 2.25
const LIMIT = Vector2(22.0, 15.8)

# Positions in chapter script order. The eighth character hosts the council trial.
const JOBS = [
	# Juniper Hill
	[Vector2(-2.4,-2.8),Vector2(8.6,2.7),Vector2(-14,-3.4),Vector2(-14,11.75),Vector2(-3,-12.3),
	 Vector2(15,-3.0),Vector2(1.4,12.5),Vector2(12.8,-12.2),Vector2(-17.5,3.7),Vector2(-15.4,-12.1)],
	# Lantern Row. Two food carts and a gate over the lane.
	[Vector2(12.71,-4.05),Vector2(-17,3.7),Vector2(-13.4,-3.18),Vector2(-16.1,-12.83),Vector2(0.3,-3.27),
	 Vector2(3.7,12.57),Vector2(-3.5,-12.22),Vector2(-6.71,-3.52),Vector2(12.32,5.76),Vector2(-11.69,12.85)],
	# Ferry Landing. Ticket hall, boatyard and return pier.
	[Vector2(-13.16,-3.57),Vector2(-5.68,4.18),Vector2(15.8,-3.03),Vector2(5.77,-13.68),Vector2(18.31,6.35),
	 Vector2(-15.44,-12.98),Vector2(-9.96,12.38),Vector2(0,-13.51),Vector2(-18.65,5.51),Vector2(4.45,12.5)],
	# Cypress Park. Seed beds, water garden and conservatory.
	[Vector2(11.81,-3.3),Vector2(9.84,5.68),Vector2(-12.92,-4.28),Vector2(-1.1,10.53),Vector2(-6.27,-3.09),
	 Vector2(-15.04,12.8),Vector2(7.71,-12.12),Vector2(16.55,-4.08),Vector2(-3.31,-12.16),Vector2(-10.11,4.7)],
	# Mission Color. Film studio, mural wall, gallery and film society.
	[Vector2(-7.38,-3.17),Vector2(-16.54,-4.1),Vector2(17.64,4.52),Vector2(0.15,10.67),Vector2(9.4,-12.46),
	 Vector2(-13.51,2.85),Vector2(-9.93,-13.244),Vector2(0.7,-3.54),Vector2(13.31,5.75),Vector2(-12.41,12.47)],
	# Wave Arcade. Two cabinet banks host a tournament.
	[Vector2(-13.73,-3.55),Vector2(12.62,5.57),Vector2(17.66,8.54),Vector2(-1.46,11.09),Vector2(-19.51,-3.83),
	 Vector2(19.25,-12.3),Vector2(-5.71,-2.65),Vector2(10.1,11.55),Vector2(-14.93,-13.3),Vector2(-14.68,4.15)],
	# Glass Market. Corporate offices face the public kinetic sculpture.
	[Vector2(-2.4,-2.84),Vector2(8.67,3.54),Vector2(-18.03,4.67),Vector2(-0.7,-12.52),Vector2(10.89,6.36),
	 Vector2(-16.45,-13.6),Vector2(12.83,-3.33),Vector2(0.28,12.45),Vector2(14.83,-12.86),Vector2(-13.07,12.24)],
	# Sutro Heights. A radio mast and lookout in the woods.
	[Vector2(-13.49,-4.24),Vector2(8.96,-12.6),Vector2(-6.93,-3.43),Vector2(-18.35,-11.47),Vector2(13.61,3.17),
	 Vector2(-0.54,12.8),Vector2(-8.14,3.56),Vector2(-10.43,-12.08),Vector2(18.88,8.06),Vector2(-16.3,12.79)],
	# Afterlight. Record store, editing suite and outdoor stage.
	[Vector2(-2.4,-2.85),Vector2(-14.14,-3.24),Vector2(-20.37,-3.37),Vector2(19.89,-12.51),Vector2(-14.58,4.97),
	 Vector2(7.9,11.5),Vector2(-11.42,12.09),Vector2(15.76,-4.18),Vector2(-4.94,-12.27),Vector2(10.46,5.04)],
	# Foundry Yard. The crane and stacked containers overlook a hackathon.
	[Vector2(-12,-4.42),Vector2(7.63,3.13),Vector2(-6.77,5.49),Vector2(-15.26,12.26),Vector2(-3.63,-11.82),
	 Vector2(11.43,-12.48),Vector2(3.29,13.19),Vector2(13.27,-3.42),Vector2(-19.37,-3.47),Vector2(-13.69,-13.12)],
	# Meridian Plaza. Council members gather outside the hall.
	[Vector2(-6.75,-3.26),Vector2(16.76,5.15),Vector2(19.67,-11.25),Vector2(13.56,-3.69),Vector2(-2.75,3.96),
	 Vector2(-16.02,12.23),Vector2(-14.96,-12.6),Vector2(-2.63,-3.33),Vector2(-17.32,4.94),Vector2(5.32,11.49)],
	# Beacon Point. Return to the dock, the lighthouse and the beacon.
	[Vector2(-5.99,-3.16),Vector2(5.69,-13.63),Vector2(14.82,-4.47),Vector2(-10.24,4.42),Vector2(-15.91,-11.94),
	 Vector2(14.88,4.88),Vector2(-2.87,12.31),Vector2(-13.56,-4.19),Vector2(17.17,8.64),Vector2(17.74,-12.05)],
]
const POSTCARDS = [
	[Vector2(19.8,-11.8),Vector2(-20.0,14.79),Vector2(9.4,14.65)],
	[Vector2(20.11,9.48),Vector2(-6.77,14.39),Vector2(11.24,-13.1)],
	[Vector2(-9.48,-14.92),Vector2(19.32,-5.76),Vector2(-3.28,11.41)],
	[Vector2(-18.57,-11.51),Vector2(10.17,14.91),Vector2(21.12,5.09)],
	[Vector2(-21.17,10.21),Vector2(-5.42,-11.14),Vector2(10.29,8.21)],
	[Vector2(-19.21,6.93),Vector2(-6.29,11.73),Vector2(6.66,-14.69)],
	[Vector2(-5.13,-12.4),Vector2(20.31,9.43),Vector2(11.79,-11.56)],
	[Vector2(20.96,-11.89),Vector2(-10.27,13.46),Vector2(-19.73,6.07)],
	[Vector2(-20.46,10.76),Vector2(18.36,8.04),Vector2(11.08,-14.81)],
	[Vector2(19.27,6.91),Vector2(-10.25,11.45),Vector2(5.11,-13.19)],
	[Vector2(-19.48,-11.93),Vector2(21.5,6.73),Vector2(-8.74,14.85)],
	[Vector2(11.9,-12.38),Vector2(-6.37,-14.76),Vector2(-18.87,7.11)],
]

static func site_at(area: int, pos: Vector2) -> String:
	if area == 0 and pos.distance_to(HOME) <= INTERACT:
		return "home"
	if pos.distance_to(CAFE) <= INTERACT:
		return "cafe"
	return ""

static func job_pos(area: int, slot: int) -> Vector2:
	return JOBS[area][slot]

static func card_pos(area: int, i: int) -> Vector2:
	return POSTCARDS[area][i]
