extends "res://game/ui/ink.gd"

const Board = preload("res://game/core/switchboard.gd")
var board
var cursor = 0

func open(area: int):
	board = Board.new(area)
	cursor = board.source
	g.show_mode("junction")

func _paint():
	if not board:return
	box(SCREEN,VEIL)
	panel(rect(109,63,1382,774))
	var n = board.n
	var size_px = 641.0/n
	label("MARIGOLD   /   %02d" % (g.career.s.area+1),rect(181,133,465,46),24,GOLD,CODE)
	label("Route the signal",rect(180,198,519,78),42,PAPER,HEAVY)
	prose("Rotate the tiles until the gold source powers the whole board. A wire only works if both ends connect.",rect(182,301,466,167),28,PAPER)
	var count = board.connected.size()
	label("%d of %d online" % [count,n*n],rect(182,483,453,46),28,AQUA,HEAVY)
	meter(rect(182,549,445,14),float(count)/(n*n))
	label("D-pad to select    /    A to turn" if g.gamepad else "Arrows to select    /    E to turn",rect(181,579,456,43),22,FOG)
	label("Y for a hint    /    B to leave" if g.gamepad else "H for a hint    /    Esc to leave",rect(181,617,453,43),21,FOG)
	button("hint","Align one",rect(182,697,210,65),false,true,"spark")
	button("back","Leave",rect(409,697,206,65))
	for i in n*n:
		var tile = rect(774+(i%n)*size_px,129+(i/n)*size_px,size_px,size_px)
		var hot = target("tile/"+str(i),tile,true,false)
		var live = board.connected.has(i)
		var fill = Color("19414d") if live else MID
		var frame = GOLD if hot or (hover=="" and i==cursor) else DARK
		box(tile.grow(-3),fill,14,frame,4 if frame==GOLD else 1)
		var wire = AQUA if live else SOFT
		var p = tile.get_center()
		var width = clampf(size_px*0.077,9,13)
		for d in 4:
			if board.tiles[i] & (1<<d):
				rule(p,p+Vector2(Board.DIR[d])*size_px*0.5,wire,width)
		draw_circle(p,width*1.18,wire,true,-1,true)
		draw_circle(p,width*0.56,INK,true,-1,true)
		if i==board.source:
			draw_circle(p,26,GOLD,true,-1,true)
			icon("bolt",p,32,INK)

func move(v: Vector2):
	hover = ""
	var n=board.n
	cursor = posmod(cursor%n+int(v.x),n)+n*posmod(cursor/n+int(v.y),n)

func activate():
	choose("tile/"+str(cursor))

func choose(id: String):
	if id=="back":
		g.show_mode("walk")
		return
	if id=="hint":
		cursor=board.hint()
	elif id.begins_with("tile/"):
		cursor=int(id.get_slice("/",1))
		board.turn(cursor)
	else:return
	g.audio.fx("move")
	if board.solved():
		var s = g.career.s
		if s.area not in s.switches:
			s.switches.append(s.area)
		g.audio.fx("save")
		var at = g.city.player
		g.city.queue_free()
		g._create_city(at)
		g.notice("Relay online","%d connections restored in %d moves. The %s line is ready for its council test." % [board.n*board.n,board.turns,Story.CHAPTERS[s.area].name],func():g.show_mode("walk"),"wired")
