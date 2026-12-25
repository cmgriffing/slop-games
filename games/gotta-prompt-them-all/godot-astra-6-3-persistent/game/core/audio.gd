extends Node
## Two music decks overlap across scene changes. A district resumes where Kit left it.
const TRACKS = ["home","hill","market","night","park","bay","duel","race","council","sprint","overtime","marathon","beacon"]
const STREETS = ["hill","market","night","park","bay"]
const NOTES = {
	"move":[880.0],"ok":[659.26,987.77],"back":[659.26,493.88],"step":[93.0],
	"save":[523.25,659.26,783.99,1046.5],"miss":[277.18,207.65,123.47],
	"pulse":[392.0,587.33,783.99,1174.66],"hit":[587.33,880.0],
	"complete":[659.26,783.99,1046.50],"win":[392.0,523.25,659.26,783.99,1046.5,1318.51],
	"loss":[523.25,493.88,392.0,293.66,261.63],
	"tram":[739.98,740.41],"wings":[180.0,171.0,153.0,128.0],
	"keys":[311.0,284.0,388.0,640.0],"shutter":[451.0,931.0],
	"wave":[440.0,554.37,659.26,880.0],"film":[226.0,221.0,224.0,218.0,624.0],
	"page":[240.0,440.0,660.0],
}
const DEPLOY = ["keys","page","pulse","pulse","shutter","wave","film"]
const LEVELS = {"step":-16.5, "ok":-15.0, "move":-20.0, "tram":-15.0,
	"wings":-12.0, "film":-13.0, "keys":-12.0, "shutter":-12.0, "page":-13.0}
var sounds = {}
var decks = []
var cues = []
var music = true
var enabled = true
var deck := 0
var voice := 0
var track := ""
var positions = {}
var fade: Tween

static func battle_theme(job: Dictionary) -> String:
	if job.area==11 and job.boss:return "beacon"
	if not job.rival.is_empty():
		return "marathon" if job.area>=9 else "race"
	if job.boss:return "council"
	if job.area>=7:return "overtime"
	return "sprint" if job.area>=3 else "duel"

func _ready():
	for i in 8:
		var player = AudioStreamPlayer.new()
		add_child(player)
		if i<2:decks.append(player)
		else:cues.append(player)
	for key in NOTES:sounds[key] = _synth(key)

func configure(options: Dictionary, mute: bool):
	enabled = options.sfx and not mute
	music = options.music and not mute
	if not music:
		if fade and fade.is_valid():fade.kill()
		for player in decks:player.stop()
	elif not track.is_empty():set_track(track)
	if not enabled:
		for player in cues:player.stop()

func shutdown():
	enabled=false
	music=false
	if fade and fade.is_valid():fade.kill()
	for player in decks+cues:
		player.stop()
		player.stream=null

func _exit_tree():
	# The editor and command-line runtimes can end a scene without a quit prompt.
	if music or enabled:shutdown()

func set_track(id: String):
	if id==track and decks[deck].playing:return
	if music and track in STREETS and decks[deck].playing:
		positions[track]=decks[deck].get_playback_position()
	track=id
	if not music:return
	var path = "res://assets/audio/"+track+".ogg"
	if not ResourceLoader.exists(path):return
	if fade and fade.is_valid():fade.kill()
	var prev = decks[deck]
	deck = 1-deck
	var player = decks[deck]
	var stream = load(path)
	stream.loop = true
	player.stream = stream
	player.volume_db = -48
	player.play(positions.get(id,0.0))
	fade = create_tween().set_parallel()
	fade.tween_property(prev,"volume_db",-48,0.68)
	fade.tween_property(player,"volume_db",-10.5,0.83).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	fade.chain().tween_callback(prev.stop)

func fx(id: String):
	if not enabled or not sounds.has(id):return
	var player = cues[voice]
	voice = (voice+1)%cues.size()
	player.volume_db = LEVELS.get(id,-10.0)
	player.pitch_scale=0.936+0.027*voice if id=="step" else 1.0
	player.stream = sounds[id]
	player.play()

func _synth(id: String) -> AudioStreamWAV:
	var clip = AudioStreamWAV.new()
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate = 24000
	var seq = NOTES[id]
	var spacing = 0.103 if id in ["win","loss","save"] else 0.061
	if id=="tram":spacing=0.284
	elif id=="wings":spacing=0.145
	elif id=="shutter":spacing=0.112
	var length = 0.081 if id in ["step","move"] else spacing*seq.size()+0.176
	if id=="tram":length=1.332
	var bytes = PackedByteArray()
	bytes.resize(int(length*clip.mix_rate)*2)
	var random = RandomNumberGenerator.new()
	random.seed=34
	var rustle=0.0
	for i in int(bytes.size()/2):
		var t = float(i)/clip.mix_rate
		var val = 0.0
		for j in seq.size():
			var local = t-spacing*j
			if local<0:continue
			var f = TAU*local*seq[j]
			var tone = sin(f+sin(f*2.012)*exp(-local*23.0)*0.37)+0.165*sin(2.0*f)
			if id=="step":tone = 0.41*sin(f)+random.randf_range(-0.61,0.61)
			if id=="miss":tone = sin(f+2.6*sin(f*1.4321))*0.67
			var env = minf(1.0,local*295)*exp(-local*(44 if id in ["move","step"] else 15))
			if id=="tram":
				tone=0.64*sin(f)+0.28*sin(1.499*f)*exp(-local*5)+0.231*sin(2.981*f)*exp(-local*7)
				env=minf(1.0,local*830)*exp(-local*5.8)
			elif id=="wings" or (id=="page" and j==0):
				rustle=lerpf(rustle,random.randf_range(-1,1),0.194)
				tone=rustle*1.437+0.117*sin(f)
				env=minf(1.0,local*32.0)*exp(-local*18.4)
			elif id in ["keys","film","shutter"] and (j<seq.size()-1 or id=="shutter"):
				tone=0.41*sin(f*1.194)+0.28*sin(f*2.088)+random.randf_range(-0.57,0.57)
				env=minf(1.0,local*1192.0)*exp(-local*(68.0 if id=="shutter" else 97.0))
			elif id=="wave":
				tone=sin(f+1.88*sin(f*0.502)*exp(-local*19.0))
			val+=tone*env
		var fade_end=clampf((length-t)*77.0,0,1)
		bytes.encode_s16(i*2,clampi(int(val*11408*fade_end),-32000,32000))
	clip.data=bytes
	return clip

