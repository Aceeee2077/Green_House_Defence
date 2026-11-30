extends Node

var streams: Dictionary = {}
var music := AudioStreamPlayer.new()
var voices: Array[AudioStreamPlayer] = []
var cursor := 0
var current := ""
var limiter: Dictionary = {}

func _ready() -> void:
	add_child(music)
	for id in ["menu", "field", "frost", "plant", "collect", "fire", "hit", "death", "blast", "flag", "boost", "win", "loss", "ui", "link", "shatter"]:
		var sound: AudioStreamWAV = load("res://assets/audio/" + id + ".wav")
		if id in ["menu", "field", "frost"]:
			sound.loop_mode = AudioStreamWAV.LOOP_FORWARD
			sound.loop_end = sound.data.size() / 2
		streams[id] = sound
	for _slot in range(12):
		var player := AudioStreamPlayer.new()
		add_child(player)
		voices.append(player)

func volume(music_gain: float, sound_gain: float) -> void:
	music.volume_db = linear_to_db(maxf(music_gain, 0.0001)) - 4.0
	for player in voices:
		player.volume_db = linear_to_db(maxf(sound_gain, 0.0001)) - 5.0

func play_music(id: String) -> void:
	if current == id:
		return
	current = id
	if DisplayServer.get_name() == "headless":
		return
	music.stream = streams[id]
	music.play()

func play(id: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var time := Time.get_ticks_msec()
	if time - int(limiter.get(id, -1000)) < (95 if id in ["fire", "hit"] else 34):
		return
	limiter[id] = time
	var player := voices[cursor]
	cursor = (cursor + 1) % voices.size()
	player.stream = streams[id]
	player.play()

func stop_all() -> void:
	music.stop()
	for player in voices:
		player.stop()

func _exit_tree() -> void:
	stop_all()
