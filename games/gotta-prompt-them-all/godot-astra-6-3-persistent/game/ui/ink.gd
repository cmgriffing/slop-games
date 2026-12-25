extends Control
## Shared drawing, typography and navigation in a 1600 x 900 design frame.
const C = preload("res://game/core/catalog.gd")
const Story = preload("res://game/core/campaign.gd")
const Career = preload("res://game/core/career.gd")
const Plan = preload("res://game/world/plan.gd")
const DISPLAY = preload("res://assets/fonts/DelaGothicOne.ttf")
const TEXT = preload("res://assets/fonts/Outfit.ttf")
const MONO = preload("res://assets/fonts/JetBrainsMono.ttf")
const BOT = preload("res://assets/icons/pip.svg")
const SCREEN = Rect2(0,0,1600,900)
const INK = Color("111b34")
const EDGE = Color("0b122a")
const PAPER = Color("fff9e9")
const WHITE = Color("fffefd")
const FOG = Color("b7c6dd")
const SOFT = Color("7391b6")
const DARK = Color("384563")
const MID = Color("263655")
const AQUA = Color("62e9d1")
const GOLD = Color("ffca39")
const RED = Color("ff7667")
const CORAL = Color("fa5141")
const PINK = Color("ff9ecb")
const SKY = Color("87caff")
const MINT = Color("92efa5")
const VEIL = Color(0.026,0.048,0.131,0.68)
const LEFT = HORIZONTAL_ALIGNMENT_LEFT
const CENTER = HORIZONTAL_ALIGNMENT_CENTER
const RIGHT = HORIZONTAL_ALIGNMENT_RIGHT
const BODY = 0
const BOLD = 1
const HEAVY = 2
const HEAD = 3
const CODE = 4

var fonts = []
var boxes := {}
var actions := []
var selection := ""
var hover := ""
var mouse := Vector2(-1,-1)
var time := 0.0
var layout_errors := {}
static var check_pairs := false
var text_runs := []
var widths := {}
var line_breaks := {}
var cursor_time = 0.0
var g
var _lines := PackedStringArray()
var _focused := PackedStringArray()
var _focus_rect := Rect2()

func _draw():
	if not g:return
	text_runs.clear()
	actions.clear()
	if g.browser:
		_lines.clear()
		_focused.clear()
		_focus_rect = Rect2()
	_paint()
	# Announce an incoming screen once the curtain has lifted and it accepts input.
	if g.browser and not g.crossing and g.input_delay <= 0.0:
		g.browser.describe(g.mode,_lines,_focused)

func _paint():
	pass

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for weight in [485,685,840]:
		var font = FontVariation.new()
		font.base_font = TEXT
		font.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("weight"):weight}
		fonts.append(font)
	fonts += [DISPLAY,MONO]

func rect(x, y, w, h) -> Rect2:
	return Rect2(x,y,w,h)

func fade(color: Color, alpha: float) -> Color:
	return Color(color,alpha)

func box(bounds: Rect2, color: Color, radius: int = 0, border: Color = Color.TRANSPARENT, width: int = 0, shade: int = 0):
	if bounds.size.x<=0 or bounds.size.y<=0:
		return
	if not (radius or width or shade):
		draw_rect(bounds,color)
		return
	var key = [color,radius,border,width,shade]
	if not boxes.has(key):
		if boxes.size()>480:
			boxes.clear()
		var style = StyleBoxFlat.new()
		style.bg_color = color
		style.set_corner_radius_all(radius)
		style.border_color = border
		style.set_border_width_all(width)
		style.corner_detail = 10
		if shade>0:
			style.shadow_color = Color(0.028,0.051,0.132,0.28)
			style.shadow_size = shade
			style.shadow_offset = Vector2(0,shade*0.34)
		boxes[key] = style
	draw_style_box(boxes[key],bounds)

func panel(bounds: Rect2, light: bool = false, radius: int = 22):
	box(bounds, PAPER if light else fade(INK,0.974), radius, fade(WHITE,0.18), 2, 12)

func rule(a: Vector2, b: Vector2, color: Color = DARK, width: float = 2):
	draw_line(a,b,color,width,true)

func width_of(value: String, pts: int, face: int = BOLD) -> float:
	var key=[value,pts,face]
	if not widths.has(key):
		if widths.size()>3072:widths.clear()
		widths[key]=fonts[face].get_string_size(value,LEFT,-1,pts).x
	return widths[key]

func _check_collision(text: String, bounds: Rect2, w: float, pts: int, align: int):
	# Check the actual aligned line, excluding leading and unused space in its cell.
	var x=bounds.position.x
	if align==RIGHT:x=bounds.end.x-w
	elif align==CENTER:x=bounds.get_center().x-w*0.5
	var glyphs=rect(x,bounds.get_center().y-pts*0.45,w,pts*0.9)
	for prior in text_runs:
		if glyphs.intersects(prior[0]):
			_check(prior[1]+" overlaps "+text,glyphs,true)
	text_runs.append([glyphs,text])

func _check(value: String, r: Rect2, overflow: bool = false):
	if overflow or r.position.x < -1 or r.position.y < -1 or r.end.x>1601 or r.end.y>901:
		if not layout_errors.has(value):
			layout_errors[value] = r
			if OS.is_debug_build():
				push_warning("Text outside layout  " + value + "  " + str(r))

func label(value, r: Rect2, size_px: int = 24, color: Color = PAPER, face: int = BOLD, align: int = LEFT, minimum: int = 15):
	var text = str(value)
	if text.is_empty():
		return
	if g.browser:
		_lines.append(text)
		if _focus_rect.has_point(r.get_center()):_focused.append(text)
	var font: Font = fonts[face]
	var pts = size_px
	var w = width_of(text,pts,face)
	if w > r.size.x:
		pts = maxi(minimum,floori(pts * r.size.x / w))
		w = width_of(text,pts,face)
		while w>r.size.x and pts>minimum:
			pts -= 1
			w = width_of(text,pts,face)
	_check(text,r,w>r.size.x+1)
	if check_pairs:_check_collision(text,r,w,pts,align)
	var y = r.get_center().y+0.5*(font.get_ascent(pts)-font.get_descent(pts))
	draw_string(font,Vector2(r.position.x,roundf(y)),text,align,r.size.x,pts,color)

func wrap_lines(text: String, pts: int, face: int, width: float) -> PackedStringArray:
	var key=[text,pts,face,width]
	if line_breaks.has(key):return line_breaks[key]
	var lines = PackedStringArray()
	for part in text.split("\n"):
		var fragment = ""
		for word in part.split(" ",false):
			var new_text = fragment + (" " if fragment!="" else "") + word
			if not fragment.is_empty() and width_of(new_text,pts,face)>width-1:
				lines.append(fragment)
				fragment = word
			else:
				fragment = new_text
		lines.append(fragment)
	if line_breaks.size()>384:line_breaks.clear()
	line_breaks[key]=lines
	return lines

func prose(text: String, r: Rect2, pts: int = 24, color: Color = PAPER, face: int = BODY, align: int = LEFT, minimum: int = 18) -> float:
	var lines = wrap_lines(text,pts,face,r.size.x)
	var line_height = ceilf(pts*1.3)
	while line_height*lines.size()>r.size.y and pts>minimum:
		pts -= 1
		lines = wrap_lines(text,pts,face,r.size.x)
		line_height = ceilf(pts*1.3)
	_check(text,r,line_height*lines.size()>r.size.y+1)
	var offset = 0.0
	for line in lines:
		if offset+line_height>r.size.y+1:
			break
		label(line,rect(r.position.x,r.position.y+offset,r.size.x,line_height),pts,color,face,align)
		offset += line_height
	return offset

func meter(r: Rect2, ratio: float, color: Color = AQUA, base: Color = DARK):
	var radius = roundi(r.size.y/2)
	box(r,base,radius)
	if ratio>0:
		box(Rect2(r.position,Vector2(r.size.x*clampf(ratio,0.0,1.0),r.size.y)),color,radius)

func tag(text: String, bounds: Rect2, color: Color = GOLD, face: Color = INK, pts: int = 17):
	box(bounds,color,roundi(bounds.size.y/2))
	label(text,bounds.grow_individual(-9,0,-9,0),pts,face,HEAVY,CENTER)

func keycap(key: String, pos: Vector2, w: float = 35, dark: bool = false):
	var base = INK if dark else PAPER
	box(rect(pos.x,pos.y+2,w,31),base.darkened(0.4),7)
	box(rect(pos.x,pos.y,w,30),base,7)
	label(key,rect(pos.x+3,pos.y,w-6,29),17,PAPER if dark else INK,HEAVY,CENTER)

func brand(provider: String, p: Vector2, diameter: float):
	draw_circle(p,diameter*0.5,WHITE,true,-1.0,true)
	var extent = Vector2.ONE*diameter*0.666
	draw_texture_rect(C.logo(provider),Rect2(p-extent*0.5,extent),false)

func target(id: String, r: Rect2, enabled: bool = true, tab: bool = true) -> bool:
	if enabled:
		actions.append({"id":id, "bounds":r, "tab":tab})
		if selection.is_empty() and tab:
			selection = id
	var hot = enabled and (hover == id or (hover == "" and selection == id))
	if hot and g.browser:_focus_rect = r
	return hot

func button(id: String, text: String, bounds: Rect2, primary: bool = false, enabled: bool = true, symbol: String = "", active: bool = false):
	var hot = target(id,bounds,enabled)
	var background = GOLD if hot else (PAPER if primary else MID)
	var color = INK if primary or hot else PAPER
	if active and not hot:
		background = AQUA
		color = INK
	if not enabled:
		background = fade(MID,0.78)
		color = SOFT
	box(bounds,background,14,fade(WHITE,0.16 if enabled else 0.045),2)
	var content = bounds.grow_individual(-13,0,-13,0)
	if symbol != "":
		icon(symbol,Vector2(bounds.position.x+29,bounds.get_center().y),26,color)
		content.position.x += 35
		content.size.x -= 35
	label(text,content,23,color,HEAVY,CENTER)

func at(p: Vector2) -> String:
	for i in range(actions.size()-1,-1,-1):
		if actions[i].bounds.has_point(p):
			return actions[i].id
	return ""

func navigate(direction: Vector2):
	hover = ""
	var current = null
	var first = ""
	for a in actions:
		if not a.tab: continue
		if first == "": first = a.id
		if a.id == selection:
			current = a.bounds.get_center()
	if current == null:
		selection = first
		return
	var best = INF
	var nearest = ""
	var edge = ""
	var wrap_score = INF
	for a in actions:
		if not a.tab or a.id == selection:continue
		var d: Vector2 = a.bounds.get_center() - current
		var along = d.dot(direction)
		var across = absf(d.cross(direction))
		if along>1.0:
			var value = along+across*3.45+across*across/maxf(along,1.0)
			if value<best:
				best = value
				nearest = a.id
		elif along < -1.0 and across*5.0+along < wrap_score:
			wrap_score = across*5.0+along
			edge = a.id
	if nearest != "":
		selection = nearest
	elif edge != "":
		selection = edge

func chosen() -> String:
	if hover!="":
		for a in actions:
			if a.tab and a.id==hover:return hover
	for a in actions:
		if a.id == selection:return selection
	for a in actions:
		if a.tab:return a.id
	return ""


func _poly(coords: Array, tint: Color, weight: float, close: bool = false):
	var points = PackedVector2Array()
	for i in range(0,coords.size(),2):
		points.append(Vector2(coords[i],coords[i+1]))
	if close: points.append(points[0])
	draw_polyline(points,tint,weight,true)
	if not close:
		draw_circle(points[0],weight/2,tint,true,-1,true)
		draw_circle(points[-1],weight/2,tint,true,-1,true)

func icon(kind: String, p: Vector2, side: float, color: Color = PAPER, angle: float = 0.0):
	draw_set_transform(p,angle,Vector2.ONE*(side/24.0))
	var c = color
	var wt = 2.18
	match kind:
		"play":draw_colored_polygon(PackedVector2Array([Vector2(-6,-9),Vector2(9,0),Vector2(-6,9)]),c)
		"right":_poly([-3,-7,4,0,-3,7],c,2.9)
		"left":_poly([3,-7,-4,0,3,7],c,2.9)
		"close":
			_poly([-7,-7,7,7],c,2.6)
			_poly([-7,7,7,-7],c,2.6)
		"check":_poly([-8,0,-2,6,9,-6],c,2.84)
		"ban":
			draw_circle(Vector2.ZERO,9,c,false,wt,true)
			_poly([-6,-6,6,6],c,wt)
		"wired":
			draw_circle(Vector2(-6,5),3,c,false,wt,true)
			draw_circle(Vector2(6,-5),3,c,false,wt,true)
			_poly([-3,5,2,5,5,2,5,-1],c,wt)
			_poly([-6,1,-6,-5,-2,-5],c,wt)
		"save":
			_poly([-9,-9,4,-9,9,-4,9,9,-9,9],c,wt,true)
			_poly([-5,-9,-5,-3,4,-3,4,-9],c,wt)
			_poly([-5,8,-5,2,5,2,5,8],c,wt)
		"home":
			_poly([-10,-1,0,-10,10,-1],c,wt)
			_poly([-7,-3,-7,8,-2,8,-2,2,2,2,2,8,7,8,7,-3],c,wt)
		"cafe":
			_poly([-9,0,5,0,4,6,1,8,-5,8,-8,6,-9,0],c,wt)
			_poly([5,1,9,1,9,4,5,5],c,wt)
			for radius in [5,9]:draw_arc(Vector2(-2,0),radius,3.98,5.45,14,c,wt,true)
		"marker":
			draw_arc(Vector2(0,-3),7,2.4,6.95,28,c,wt,true)
			_poly([-5.1,1.8,0,10,5.52,1.31],c,wt)
			draw_circle(Vector2(0,-3),2.7,c,true,-1,true)
		"bag":
			_poly([-8,-5,8,-5,9,9,-9,9,-8,-5],c,wt)
			draw_arc(Vector2(0,-4),4,PI,TAU,14,c,wt,true)
			_poly([-3,1,3,1],c,wt)
		"team":
			_poly([-10,-4,0,-10,10,-4,0,2],c,wt,true)
			_poly([-9,1,0,6,9,1],c,wt)
			_poly([-9,6,0,11,9,6],c,wt)
		"star","spark":
			var points = PackedVector2Array()
			var n = 4 if kind=="spark" else 5
			for i in n*2:
				points.append(Vector2.UP.rotated(i*PI/n)*(11 if i%2==0 else (4.9 if n==5 else 3.74)))
			draw_colored_polygon(points,c)
		"map":
			_poly([-10,-6,-3,-9,4,-6,10,-9,10,6,4,9,-3,6,-10,9],c,wt,true)
			_poly([-3,-8,-3,6],c,wt)
			_poly([4,-6,4,8],c,wt)
		"wallet":
			_poly([-8,-6,8,-6,8,8,-9,8,-9,-6,-1,-10,3,-10,5,-7],c,wt)
			_poly([9,4,2,4,2,-2,9,-2],c,wt,true)
		"settings":
			draw_circle(Vector2.ZERO,7.1,c,false,2.4,true)
			draw_circle(Vector2.ZERO,2.5,c,false,1.67,true)
			for i in 8:
				draw_line(Vector2.UP.rotated(i*PI/4.0)*7.5,Vector2.UP.rotated(i*PI/4.0)*10.4,c,3.3,true)
		"clock":
			draw_circle(Vector2.ZERO,9,c,false,wt,true)
			_poly([0,-5,0,0,4,2],c,wt)
		"ticket":
			_poly([-10,-7,10,-7,10,-3,7,0,10,3,10,7,-10,7,-10,3,-7,0,-10,-3],c,wt,true)
			for i in 3:draw_circle(Vector2(2,i*4-4),1.2,c)
		"lock":
			_poly([-7,-1,7,-1,7,9,-7,9],c,wt,true)
			draw_arc(Vector2(0,-3),5,PI*0.92,TAU+0.25,18,c,wt,true)
			draw_circle(Vector2(0,4),1.68,c,true,-1,true)
		"book":
			_poly([-8,-9,8,-9,8,9,-8,9],c,wt,true)
			_poly([-3,-8,-3,8],c,wt)
			_poly([1,-4,5,-4],c,wt)
		"speech":
			_poly([-9,-7,9,-7,9,5,-1,5,-7,10,-6,5,-9,5],c,wt,true)
			for i in 3:draw_circle(Vector2(i*4-4,-1),1.15,c,true,-1,true)
		"bolt":
			draw_colored_polygon(PackedVector2Array([Vector2(1,-11),Vector2(-8,2),Vector2(-1,2),Vector2(-3,11),Vector2(9,-3),Vector2(2,-3),Vector2(4,-11)]),c)
		"image":
			_poly([-9,-8,9,-8,9,8,-9,8],c,wt,true)
			draw_circle(Vector2(-3,-3),2.06,c,true,-1,true)
			_poly([-8,6,0,0,4,3,8,-1],c,wt)
		"audio":
			for i in 5:
				var h = [2,6,9,4,2][i]
				_poly([i*4-8,-h,i*4-8,h],c,wt)
		"video":
			_poly([-9,-6,3,-6,3,6,-9,6],c,wt,true)
			_poly([3,0,9,-5,9,5,3,1],c,wt)
		"code":
			_poly([-5,-5,-10,0,-5,5],c,wt)
			_poly([5,-5,10,0,5,5],c,wt)
			_poly([-2,8,2,-8],c,wt)
		"flag":
			_poly([-7,10,-7,-9,0,-9,1,-6,8,-6,8,3,0,3,-1,0,-7,0],c,wt)
		"exit":
			_poly([-1,-9,-8,-9,-8,9,-1,9],c,wt)
			_poly([-2,0,10,0],c,wt)
			_poly([5,-5,10,0,5,5],c,wt)
		"pause":
			_poly([-3,-7,-3,7],c,3)
			_poly([3,-7,3,7],c,3)
		_:
			draw_circle(Vector2.ZERO,9,c,false,wt,true)
			_poly([0,-4,0,0],c,wt)
			draw_circle(Vector2(0,4),1.16,c,true,-1,true)
	draw_set_transform(Vector2.ZERO)
