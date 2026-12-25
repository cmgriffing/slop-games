extends SubViewport
## An isolated, transparent turntable. Suspend rendering outside previews.
const Seal = preload("res://game/world/seal.gd")
const Chip = preload("res://game/world/model_chip.gd")
var coin
var animated := true
var age := 0.0
var model := ""

func _ready():
	size=Vector2i(600,600)
	transparent_bg=true
	own_world_3d=true
	msaa_3d=Viewport.MSAA_4X
	render_target_update_mode=SubViewport.UPDATE_DISABLED
	var lens=Camera3D.new()
	add_child(lens)
	lens.position.z=5.406
	lens.fov=24.69
	var env=Environment.new()
	lens.environment=env
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("fff1cd")
	env.ambient_light_energy=0.862
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.tonemap_white=3.8
	for i in 3:
		var key=DirectionalLight3D.new()
		key.rotation_degrees=[Vector3(-32,-27,0),Vector3(-15,39,0),Vector3(36,164,0)][i]
		key.light_color=[Color("ffdd9f"),Color("c3e8ff"),Color("fff7cc")][i]
		key.light_energy=[3.419,1.407,2.106][i]
		add_child(key)
	set_process(false)

func display(area: int, moving: bool):
	model=""
	_display(Seal.new().build(area) if area>=0 else null,moving)

func show_model(id: String, moving: bool):
	model=id
	_display(Chip.new().build(id),moving)

func _display(item, moving: bool):
	if coin:coin.queue_free()
	coin=item
	age=0.0
	animated=moving
	if not coin:
		render_target_update_mode=SubViewport.UPDATE_DISABLED
		set_process(false)
		return
	add_child(coin)
	_process(0)
	render_target_update_mode=SubViewport.UPDATE_ALWAYS if moving else SubViewport.UPDATE_ONCE
	set_process(moving)

func _process(delta):
	age+=delta
	var enter=pow(maxf(0.0,1.0-age*1.87),3) if animated else 0.0
	coin.rotation=Vector3(-0.116+0.134*sin(age*2.282),0.32*cos(age*1.762)+enter*PI*1.74,-enter*0.16)
	coin.scale=Vector3.ONE*(1.0-enter*0.35)
	if model!="":
		coin.rotation.z=0.128-0.21*enter
		coin.scale*=0.931
