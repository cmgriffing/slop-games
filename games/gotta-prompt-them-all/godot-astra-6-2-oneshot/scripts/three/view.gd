extends TextureRect
var viewport_3d: SubViewport
var camera: Camera3D

func create_view(resolution: Vector2i):
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_SCALE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	viewport_3d = SubViewport.new()
	viewport_3d.size = resolution
	viewport_3d.own_world_3d = true
	viewport_3d.transparent_bg = false
	viewport_3d.msaa_3d = Viewport.MSAA_2X
	viewport_3d.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(viewport_3d)
	texture = viewport_3d.get_texture()
	camera = Camera3D.new()
	camera.near = .10
	camera.far = 170
	viewport_3d.add_child(camera)
	camera.current = true
