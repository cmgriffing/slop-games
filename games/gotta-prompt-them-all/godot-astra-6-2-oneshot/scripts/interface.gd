extends Control
const BG=Color("#10171e")
const PANEL=Color("#19232c")
const INNER=Color("#212e38")
const EDGE=Color("#35434e")
const WHITE=Color("#eff4ee")
const MUTED=Color("#afbdc5")
const MINT=Color("#9ce8c3")
const GOLD=Color("#ffca73")
const CORAL=Color("#ff9789")
const FACE=preload("res://assets/fonts/DM-Sans.ttf")
const BOLD=preload("res://assets/fonts/BarlowSemiCondensed-Bold.ttf")
const MONO=preload("res://assets/fonts/IBMPlexMono-Medium.ttf")

func style(bg:Color,border:Color=Color.TRANSPARENT,radius:int=8) -> StyleBoxFlat:
	var panel_style=StyleBoxFlat.new()
	panel_style.bg_color=bg
	panel_style.border_color=border
	panel_style.set_border_width_all(1 if border.a else 0)
	panel_style.set_corner_radius_all(radius)
	return panel_style

func put(node:Control,parent:Control,r:Rect2):
	parent.add_child(node)
	node.position=r.position
	node.size=r.size
	return node

func box(parent:Control,r:Rect2,bg:Color,border=Color.TRANSPARENT,radius=8) -> Panel:
	var p=Panel.new()
	p.mouse_filter=Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel",style(bg,border,radius))
	put(p,parent,r)
	return p

func label(parent:Control,r:Rect2,words:String,sz:int=18,color:Color=WHITE,font:Font=FACE,align:int=HORIZONTAL_ALIGNMENT_LEFT,wrap_text=false) -> Label:
	var l=Label.new()
	l.text=words
	l.add_theme_font_override("font",font)
	l.add_theme_font_size_override("font_size",sz)
	l.add_theme_color_override("font_color",color)
	l.horizontal_alignment=align
	l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	l.clip_text=true
	if wrap_text: l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	put(l,parent,r)
	return l

func pic(parent:Control,r:Rect2,path:String,tint:Color=Color.WHITE) -> TextureRect:
	var img=TextureRect.new()
	img.texture=load(path)
	img.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	img.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	img.mouse_filter=Control.MOUSE_FILTER_IGNORE
	img.modulate=tint
	put(img,parent,r)
	return img

func icon(parent:Control,r:Rect2,name_:String,tint:Color=MUTED) -> TextureRect:
	return pic(parent,r,"res://assets/ui/"+name_+".svg",tint)

func button(parent:Control,r:Rect2,words:String,action:Callable,primary=false,disabled=false) -> Button:
	var b=Button.new()
	b.text=words
	b.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	b.add_theme_font_override("font",FACE)
	b.add_theme_font_size_override("font_size",17)
	for state in ["normal","hover","pressed","disabled"]:
		var fill:Color=MINT if primary else INNER
		if state=="hover": fill=fill.lightened(.12)
		if state=="pressed": fill=fill.darkened(.10)
		if state=="disabled": fill=PANEL
		b.add_theme_stylebox_override(state,style(fill,EDGE if not primary else fill,6))
		b.add_theme_color_override("font_color" if state=="normal" else "font_"+state+"_color",MUTED.darkened(.18) if state=="disabled" else (BG if primary else WHITE))
	var focus=style(Color.TRANSPARENT,GOLD,6)
	focus.set_border_width_all(2)
	b.add_theme_stylebox_override("focus",focus)
	b.disabled=disabled
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	if action.is_valid(): b.pressed.connect(action)
	put(b,parent,r)
	return b

func clear(parent:Node):
	for item in parent.get_children():
		parent.remove_child(item)
		item.queue_free()

func badge(parent:Control,r:Rect2,words:String,tint:Color):
	var p=box(parent,r,Color(tint,.10),Color(tint,.35),4)
	label(p,Rect2(Vector2.ZERO,r.size),words,13,tint,MONO,HORIZONTAL_ALIGNMENT_CENTER)
