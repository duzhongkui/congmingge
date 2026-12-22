extends Node

# Both stems start on the same audio clock and pause together.
var h
var layers: Array[AudioStreamPlayer] = []
var track := ""
var playing_sample := false
var resume_at := 0.0
var muted := false
var in_round := false
var dim := 0.0
var level := 0.0
var lead := 1.0
var background := false

func _exit_tree() -> void:
	for channel in layers:
		channel.stream_paused = false
		channel.stop()
		channel.stream = null

func setup(host) -> void:
	h = host
	for i in 2:
		var channel := AudioStreamPlayer.new()
		add_child(channel)
		layers.append(channel)

func track_for(k: String) -> String:
	if k in ["orbit","galaxy","night"]: return "orbit"
	if k in ["handheld","chalk"]: return "handheld"
	return "cafe"

func change(k: String,pos:=0.0,seek:=false) -> void:
	var next := track_for(k)
	if next==track and not seek: return
	track = next
	level = 0
	for i in 2:
		var channel := layers[i]
		var stream := load("res://music/"+track+["_chords","_melody"][i]+".ogg") as AudioStreamOggVorbis
		if not stream: continue
		stream.loop = true
		channel.stream_paused = false
		channel.stop()
		channel.stream = stream
		channel.volume_db = -80
		channel.play(pos)

func audition(k: String,tail:=false) -> void:
	if not h.data.music: return
	if not playing_sample: resume_at = layers[0].get_playback_position()
	playing_sample = true
	change(k,156.0 if tail else 0.0,true)

func restore() -> void:
	if not playing_sample: return
	playing_sample = false
	change(h.skins.id,resume_at,true)

func scene(where: String) -> void:
	if where not in ["try_skin","peek","preview_end","gallery"]: restore()
	if where in ["pause","reset","options"]: muted = true
	if where in ["home","settings","play","win","hub","dev"]: muted = false
	in_round = where in ["play","hint","combinations","notes","report"]
	if not playing_sample and h.data.music: change(h.skins.id)

func suspend(value: bool) -> void:
	background = value
	if value:
		level = 0
		for ch in layers: ch.stream_paused = true

func _process(delta: float) -> void:
	if not h or background or not h.skins: return
	dim = maxf(0,dim-delta)
	var quiet: bool = not h.data.music or (muted and not playing_sample)
	var volume: float = 0 if quiet else h.data.music_volume
	if dim>0: volume *= 0.22
	if in_round and not playing_sample: volume *= 0.56
	level = move_toward(level,volume,delta*(3.0 if dim>0 else 1.25))
	lead = move_toward(lead,0.19 if in_round and not playing_sample else 1.0,delta*1.7)
	for i in 2:
		var channel := layers[i]
		channel.volume_db = linear_to_db(maxf(0.0001,level*(lead if i else 1.0)))
		channel.stream_paused = level==0
