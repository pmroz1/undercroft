class_name Soundscape
extends Node

const CUES := {
	"step": -20,
	"hit": -7,
	"hurt": -8,
	"parry": -10,
	"block": -13,
	"swing": -12,
	"loot": -15,
	"bell": -13,
	"tell": -12,
}
var music := AudioStreamPlayer.new()
var bank: Dictionary = {}
var voices: Array[AudioStreamPlayer] = []
var channel := 0
var profile: Profile


func _ready() -> void:
	add_child(music)
	for key in CUES:
		bank[key] = load("res://assets/sound/%s.wav" % key)
	for i in 12:
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		voices.append(voice)


func ambience(town: bool) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var track: AudioStreamWAV = load("res://assets/sound/%s.wav" % ("town" if town else "depth"))
	if music.stream == track:
		return
	track.loop_mode = AudioStreamWAV.LOOP_FORWARD
	track.loop_end = roundi(track.get_length() * track.mix_rate)
	music.stream = track
	music.play()


func cue(key: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var voice := voices[channel]
	channel = (channel + 1) % voices.size()
	voice.stream = bank[key]
	voice.pitch_scale = randf_range(.94, 1.055)
	voice.volume_db = CUES[key] + linear_to_db(profile.volume)
	voice.play()


func _process(_delta: float) -> void:
	if profile:
		music.volume_db = -22 + linear_to_db(profile.volume)


func stop_all() -> void:
	music.stop()
	for voice in voices:
		voice.stop()
