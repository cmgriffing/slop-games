extends RefCounted
## Two generations, an integrity digest and type-preserving, object-free Variant data.
## Nothing writes to these files during travel, menus, combat or on exit.
const Plan = preload("res://game/world/plan.gd")
const Story = preload("res://game/core/campaign.gd")
const C = preload("res://game/core/catalog.gd")
const VERSION = "MARIGOLD1"
var path: String
var recovered := false

func _init(slot_path: String = "user://marigold.sav"):
	path = slot_path

func restore() -> Dictionary:
	var run = _read(path)
	recovered = false
	if run.is_empty():
		run = _read(path + ".bak")
		recovered = not run.is_empty()
	return run

func save(s: Dictionary, position: Vector2) -> bool:
	if not s.get("area") is int:return false
	var site = Plan.site_at(s.area, position)
	if site.is_empty():
		return false
	var data = s.duplicate(true)
	data.site = site
	if not _valid(data):
		return false
	var pending = path + ".new"
	var file = FileAccess.open(pending, FileAccess.WRITE)
	if not file:
		return false
	var bytes = var_to_bytes(data)
	file.store_line(VERSION)
	file.store_line(_checksum(bytes))
	file.store_buffer(bytes)
	file.close()
	if _read(pending).is_empty():
		return false
	if not _read(path).is_empty():
		if DirAccess.rename_absolute(path, path + ".bak") != OK:
			return false
	if DirAccess.rename_absolute(pending, path) != OK:
		return false
	s.site = site
	return true

static func _checksum(bytes: PackedByteArray) -> String:
	var hash_context = HashingContext.new()
	hash_context.start(HashingContext.HASH_SHA256)
	hash_context.update(bytes)
	return hash_context.finish().hex_encode()

static func _read(file_path: String) -> Dictionary:
	if not FileAccess.file_exists(file_path):
		return {}
	var file = FileAccess.open(file_path, FileAccess.READ)
	if not file or file.get_length() > 1048576 or file.get_line() != VERSION:
		return {}
	var expected = file.get_line()
	var bytes = file.get_buffer(file.get_length() - file.get_position())
	if bytes.size() < 4 or _checksum(bytes) != expected:
		return {}
	var run = bytes_to_var(bytes)
	if run is Dictionary and _valid(run):
		return run
	return {}

static func _valid_id(key: Variant, last_area: int, limit: int) -> bool:
	if not key is String or key.count(".")!=1:return false
	var area = key.get_slice(".",0)
	var slot = key.get_slice(".",1)
	if not area.is_valid_int() or not slot.is_valid_int():return false
	var a = int(area)
	var n = int(slot)
	return a>=0 and a<=last_area and n>=0 and n<limit and key==Story.id(a,n)

static func _valid(s: Dictionary) -> bool:
	if not s.has_all(["cash", "site", "area", "owned", "party", "skills", "plans", "practice",
		"rep", "done", "seals", "switches", "postcards", "visited", "lost", "jobs",
		"total_billed", "seconds", "couriers", "perks", "stars"]):
		return false
	if s.site not in ["home", "cafe"] or (s.site == "home" and s.area != 0):
		return false
	for key in ["party","seals","owned","switches","postcards","visited","skills"]:
		if not s[key] is Array:return false
	for key in ["plans","practice","perks","done"]:
		if not s[key] is Dictionary:return false
	for key in ["cash","rep","area","jobs","total_billed","couriers","lost","stars"]:
		if not s[key] is int or s[key]<0:return false
	if not s.seconds is float or not is_finite(s.seconds) or s.seconds<0.0:return false
	var parcel=s.get("parcel",-1)
	if not parcel is int or parcel < -1 or parcel>=Story.PER_DISTRICT:return false
	if s.area < 0 or s.area >= Story.CHAPTERS.size() or s.area > s.seals.size() or s.cash <= 0:
		return false
	if s.party.is_empty() or s.party.size() > C.PARTY_SIZE or s.seals.size() > Story.CHAPTERS.size():
		return false
	for value in s.seals:
		if not value is int or value not in [0,1]:return false
	var unlocked = mini(s.seals.size(),Story.FINAL)
	for areas in [s.visited,s.switches]:
		if areas.size()>unlocked+1:return false
		for area in areas:
			if not area is int or area<0 or area>unlocked or areas.count(area)!=1:return false
	if s.postcards.size()>(unlocked+1)*3 or s.done.size()>(unlocked+1)*Story.PER_DISTRICT:return false
	for stamp in s.postcards:
		if not _valid_id(stamp,unlocked,3) or s.postcards.count(stamp)!=1:return false
	for key in ["focus","cache","tempo"]:
		if not s.perks.get(key) is int or s.perks[key]<0 or s.perks[key]>5:return false
	for model in s.practice:
		if model not in s.owned or not s.practice[model] is int or s.practice[model]<0:return false
	for key in s.done:
		if not _valid_id(key,unlocked,Story.PER_DISTRICT) or not s.done[key] is int or s.done[key]<1:return false
	for model in s.owned:
		if not C.MODELS.has(model) or s.owned.count(model)!=1:
			return false
	for model in s.party:
		if model not in s.owned or s.party.count(model)!=1:
			return false
	for skill in s.skills:
		if skill not in C.SKILLS or skill=="none" or s.skills.count(skill)!=1:
			return false
	for provider in s.plans:
		if provider not in C.PROVIDERS or not s.plans[provider] is int or s.plans[provider] < 0 or s.plans[provider] >= C.PLANS.size():
			return false
	return true

