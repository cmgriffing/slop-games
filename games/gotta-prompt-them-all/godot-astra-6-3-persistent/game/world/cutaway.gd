extends RefCounted
## Hide scenery crossing the camera's sightline to either speaker. Use the actual
## camera position so a turn into a conversation doesn't put a tree in the lens.
var node: Node3D
var bounds: AABB
var parts := []
var alpha := 0.0
var moving := false
static var can_fade := RenderingServer.get_current_rendering_method() == "forward_plus"

func _init(obstacle: Node3D, center: Vector3, size: Vector3, dynamic: bool = false):
	node = obstacle
	bounds = AABB(center-size*0.5,size)
	moving = dynamic
	if can_fade:_collect(obstacle)

func _collect(parent: Node):
	if parent is GeometryInstance3D:parts.append(parent)
	for child in parent.get_children():
		_collect(child)

func _blocks(camera: Vector3, subject: Vector3, shape: AABB) -> bool:
	# Test shoulders and feet separately. The lower ray catches low parasols.
	return shape.intersects_segment(camera,subject+Vector3.UP*1.82)!=null or \
		shape.intersects_segment(camera,subject+Vector3.UP*0.65)!=null

func apply(camera: Vector3, hero: Vector3, other: Vector3, delta: float):
	var shape = bounds
	if moving:shape.position+=node.position
	var mask = _blocks(camera,hero,shape) or (other!=hero and _blocks(camera,other,shape))
	var goal = 1.0 if mask else 0.0
	if goal==alpha:return
	if not can_fade:
		alpha = goal
		node.visible = not mask
		return
	alpha=move_toward(alpha,goal,delta*(10.5 if mask else 6.75))
	node.visible = alpha < 1.0
	for part in parts:
		part.transparency = alpha
