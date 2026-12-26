extends Node

const North = preload("res://themes/prairie.gd")
const Jiangnan = preload("res://themes/jiangnan.gd")
const Collection = preload("res://themes/collection.gd")

# Canal Lullaby is a finished stereo mix. Other tracks have two layers.
# Environmental sound always keeps its own loop and volume.
const PRAIRIE_SCORES := ["auto","day","night","home"]
const BOARD_PAGES := ["play","hint","notes","combinations","teaching","snapshots","snapshot_detail","snapshot_confirm"]
const NORTH_BOARD_GAIN := 0.5
const SCORES := ["auto","day","night","whisper"]
var h
var layers: Array[AudioStreamPlayer] = []
var sample_score := ""
var lakeside := AudioStreamPlayer.new()
var track := ""
var arrangement := ""
var ambient_track := ""
var ambient_level := 0.0
var playing_sample := false
var resume_at := 0.0
var resume_track := ""
var muted := false
var dim := 0.0
var level := 0.0
var background := false
var next_clock_check := 0.0

func _exit_tree() -> void:
	for channel in layers: release_stream(channel)
	release_stream(lakeside)

func setup(host) -> void:
	h = host
	for i in 2:
		var channel := AudioStreamPlayer.new()
		add_child(channel)
		layers.append(channel)
	add_child(lakeside)

func release_stream(channel: AudioStreamPlayer) -> void:
	channel.stream_paused = false
	channel.stop()
	channel.stream = null

func load_loop(id: String) -> AudioStreamOggVorbis:
	var stream := load("res://music/"+id+".ogg") as AudioStreamOggVorbis
	if stream: stream.loop = true
	return stream

func start_loop(channel: AudioStreamPlayer,stream: AudioStreamOggVorbis,pos: float) -> void:
	release_stream(channel)
	channel.stream = stream
	channel.volume_db = -80
	channel.play(fposmod(pos,stream.get_length()))
	channel.stream_paused = background

func track_for(k: String) -> String:
	return k if k in Collection.IDS else "cafe"

func selection() -> String:
	if h.skins.id=="north":
		var choice: String = h.data.get("north_score","auto")
		return choice if choice in PRAIRIE_SCORES else "auto"
	return south_selection()

func south_selection() -> String:
	var song: String = h.data.get("south_score","auto")
	return song if song in SCORES else "auto"

func prairie_ambience(month: int,pos:=0.0) -> void:
	if track!="north" or not h.data.north_ambience: return
	var name_ := "north_wind"
	if month in [3,4,6,8,11]: name_ = "north_water"
	elif month==12: name_ = "north_fire"
	change_ambience(name_,pos)

func change_ambience(id: String,pos: float) -> void:
	if id==ambient_track: return
	var ambience := load_loop(id)
	if not ambience: return
	start_loop(lakeside,ambience,pos)
	ambient_level = 0.0
	ambient_track = id

func change(k: String,pos:=0.0,seek:=false) -> void:
	track = track_for(k)
	var score := track
	if track=="south":
		var visit := Jiangnan.gallery(h) if playing_sample and h.page=="peek" else Jiangnan.context(h)
		match sample_score if sample_score else south_selection():
			"whisper": score = "south_whisper"
			"night": score = "south_night"
			"day": score = "south"
			_: score = "south_night" if visit.night else "south"
		if h.data.get("ambience",false):
			change_ambience("south_rain" if visit.rain else "south_water",pos)
	if track=="north":
		var state := North.gallery(h) if playing_sample and h.page=="peek" else North.context(h)
		var choice := sample_score if sample_score else (selection() if h.skins.id=="north" else "auto")
		if choice=="home": score = "north_home"
		elif choice=="night" or (choice=="auto" and state.night): score = "north_night"
		prairie_ambience(state.scene,pos)
	if (not h.data.music and not sample_score) or (score==arrangement and not seek): return
	# Load all resources before starting any player to avoid drift on mobile.
	var finished := score in ["south_whisper","north_home","north_night"]
	var backing := load_loop(score if finished else score+"_chords")
	var tune := null if finished else load_loop(score+"_melody")
	if not backing or (not finished and not tune): return
	arrangement = score
	level = 0.0
	start_loop(layers[0],backing,pos)
	if tune: start_loop(layers[1],tune,pos)
	else: release_stream(layers[1])

func audition(k: String,tail:=false,song: String="") -> void:
	if not h.data.music and not song: return
	if not playing_sample:
		resume_track = track
		resume_at = layers[0].get_playback_position()
	playing_sample = true
	sample_score = song
	change(k,156.0 if tail else (22.0 if song=="whisper" else 0.0),true)

func restore() -> void:
	if not playing_sample: return
	playing_sample = false
	sample_score = ""
	if not h.data.music:
		for channel in layers: release_stream(channel)
		arrangement = ""
	change(h.skins.id,resume_at if resume_track==h.skins.id else 0.0,true)

func keep_preview() -> void:
	# The user chose the song already on the speakers. Keep its playhead.
	if not h.data.music:
		restore()
		return
	playing_sample = false
	sample_score = ""

func scene(where: String) -> void:
	if where not in ["try_skin","peek","preview_end","gallery","songbook"]: restore()
	if where in ["pause","reset","options"]: muted = true
	if where in ["home","settings","play","win","hub","dev"]: muted = false
	if where not in ["win","preview_end"]: dim = 0.0
	if not playing_sample: change(h.skins.id)
	next_clock_check = 30.0

func suspend(value: bool) -> void:
	background = value
	if value:
		level = 0
		ambient_level = 0
		for ch in layers: ch.stream_paused = true
		lakeside.stream_paused = true
	else:
		next_clock_check = 0.0

func mix(channel: AudioStreamPlayer, gain: float) -> void:
	if not channel.stream: return
	channel.volume_db = linear_to_db(maxf(0.0001,gain))
	channel.stream_paused = gain==0

func _process(delta: float) -> void:
	if not h or background or not h.skins: return
	if track in ["south","north"] and h.page=="home" and not playing_sample:
		next_clock_check -= delta
		if next_clock_check<=0:
			change(track)
			next_clock_check = 30.0
	dim = maxf(0,dim-delta)
	var quiet := muted and not playing_sample
	var volume: float = 0.0 if quiet or (not h.data.music and not sample_score) else h.data.music_volume
	if dim>0: volume *= 0.22
	level = move_toward(level,volume,delta*(3.0 if dim>0 else 1.25))
	for channel in layers: mix(channel,level)
	if not ambient_track: return
	var water := 0.0
	if not quiet and track=="north" and h.data.north_ambience:
		water = h.data.north_volume
		if h.page in BOARD_PAGES: water *= NORTH_BOARD_GAIN
		if dim>0: water *= 0.22
	if not quiet and track=="south" and h.data.get("ambience",false):
		water = h.data.get("ambient_volume",0.4)
		if dim>0: water *= 0.22
	ambient_level = move_toward(ambient_level,water,delta*1.1)
	mix(lakeside,ambient_level)
	if (track not in ["south","north"] or not ambient_track.begins_with(track+"_")) and ambient_level==0:
		release_stream(lakeside)
		ambient_track = ""
