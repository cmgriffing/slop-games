extends RefCounted
## Rotate four-bit wire masks until every connection leads back to the relay.
const DIR = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
var n: int
var source: int
var solution: Array[int] = []
var tiles: Array[int] = []
var connected = {}
var turns := 0
var help := 0

func _init(area: int):
	n = 3 + area/3
	source = (n/2)*n
	var random = RandomNumberGenerator.new()
	random.seed = area*449 + 31265
	solution.resize(n*n)
	solution.fill(0)
	# A randomized spanning tree has a solution and no loose ends.
	var visited = {source:true}
	var edge = [source]
	while not edge.is_empty():
		var current = edge[random.randi_range(0,edge.size()-1)]
		var choices = []
		for i in 4:
			var next = neighbor(current,i)
			if next>=0 and not visited.has(next):choices.append(i)
		if choices.is_empty():
			edge.erase(current)
			continue
		var direction = choices[random.randi_range(0,choices.size()-1)]
		var target = neighbor(current,direction)
		solution[current] |= 1<<direction
		solution[target] |= 1<<((direction+2)%4)
		visited[target]=true
		edge.append(target)
	for item in solution:
		var mask = item
		for i in random.randi_range(0,3):mask = rotate(mask)
		tiles.append(mask)
	recalculate()
	if solved():
		tiles[0]=rotate(tiles[0])
		recalculate()

static func rotate(mask: int) -> int:
	return ((mask<<1)&15)|(mask>>3)

func neighbor(cell: int, direction: int) -> int:
	var p = Vector2i(cell%n,cell/n)+DIR[direction]
	if p.x<0 or p.y<0 or p.x>=n or p.y>=n:return -1
	return p.y*n+p.x

func recalculate():
	connected = {source:true}
	var queue = [source]
	while not queue.is_empty():
		var i = queue.pop_back()
		for d in 4:
			if tiles[i] & (1<<d) == 0:continue
			var j = neighbor(i,d)
			if j<0 or j in connected:continue
			if tiles[j] & (1<<((d+2)%4)):
				connected[j]=true
				queue.append(j)

func turn(i: int):
	tiles[i]=rotate(tiles[i])
	turns+=1
	recalculate()

func solved() -> bool:
	return connected.size()==n*n

func hint() -> int:
	for i in tiles.size():
		if tiles[i]!=solution[i]:
			tiles[i]=solution[i]
			turns+=1
			help+=1
			recalculate()
			return i
	return source

