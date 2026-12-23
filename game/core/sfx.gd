extends Node
## Plays every sound. The sounds themselves are made by tools/sounds.py.

## How many versions there are of each sound, and how loud it is.
const SOUNDS := {
	"shot_glock": [4, 0.62], "shot_deagle": [4, 0.85], "shot_shotgun": [4, 0.9], "shot_ak47": [4, 0.66],
	"pump": [1, 0.55], "mag_out": [1, 0.4], "mag_in": [1, 0.5], "rack": [1, 0.5], "shell_in": [3, 0.45], "casing": [3, 0.12], "dry": [1, 0.4], "draw": [1, 0.35],
	"hit": [3, 0.45], "head": [1, 0.6], "kill": [1, 0.6], "hurt": [3, 0.6], "fall": [5, 0.6], "shout": [5, 0.45], "slash": [1, 0.55], "bolt": [1, 0.4],
	"boom": [1, 0.95], "zap": [1, 0.45], "static": [1, 0.45], "dash": [1, 0.5], "jump": [1, 0.25], "land": [1, 0.4], "beat": [1, 0.7],
	"step": [3, 0.2], "splash": [3, 0.28], "swim": [3, 0.4], "helmet_shut": [1, 0.55], "helmet_open": [1, 0.5], "bubble": [3, 0.3], "whale": [1, 0.5],
	"pickup": [1, 0.35], "chip": [1, 0.5], "level": [1, 0.5], "deal": [1, 0.55], "alarm": [1, 0.4], "siren": [1, 0.45], "boss": [1, 0.9], "charge": [1, 0.55],
	"hack": [1, 0.35], "power": [1, 0.5], "place": [1, 0.5], "tick": [1, 0.3], "ui": [1, 0.35], "win": [1, 0.6], "lose": [1, 0.6],
	"lift": [1, 0.6], "chair": [1, 0.5], "arm": [1, 0.5], "board": [1, 0.45],
	"done_chest": [1, 0.75], "done_crate": [1, 0.8], "leap": [1, 0.45], "settle_chip": [1, 0.5], "settle_gun": [1, 0.55], "settle_health": [1, 0.4], "coin": [3, 0.3],
	"done_gun": [1, 0.5], "done_lift": [1, 0.4], "notch": [1, 0.32], "notch_back": [1, 0.34],
	"work_valve": [1, 0.5], "work_terminal": [3, 0.42], "work_seal": [1, 0.5], "work_vault": [1, 0.45], "work_bomb": [1, 0.4], "work_prisoner": [1, 0.42], "work_relay": [1, 0.45],
	"work_idol": [1, 0.55], "work_bench": [1, 0.42], "work_creature": [1, 0.45], "work_camera": [1, 0.4], "work_reactor": [1, 0.5], "work_dock": [1, 0.5], "work_revive": [1, 0.6],
	"done_valve": [1, 0.65], "done_terminal": [1, 0.55], "done_seal": [1, 0.7], "done_vault": [1, 0.8], "done_bomb": [1, 0.55], "done_prisoner": [1, 0.6], "done_relay": [1, 0.7],
	"done_bench": [1, 0.65], "done_creature": [1, 0.55], "done_camera": [1, 0.5], "done_reactor": [1, 0.7], "done_dock": [1, 0.65], "done_revive": [1, 0.6],
	"alarm_start": [1, 0.75], "alarm_stop": [1, 0.55], "alarm_loop": [1, 0.42], "spot": [1, 0.35], "smash": [1, 0.65],
	"black": [1, 0.85], "black_fly": [1, 0.6], "black_crash": [1, 0.9], "power_line": [2, 0.5], "smart": [1, 0.55], "hive": [2, 0.4], "plague": [1, 0.7], "overclock": [1, 0.75], "overclock_end": [1, 0.55], "tesla": [2, 0.5], "echo": [1, 0.45],
	"market_open": [1, 0.7], "market_shut": [1, 0.65], "done_market": [1, 0.65], "buy": [1, 0.6], "chart": [1, 0.35],
	"shot_harpoon": [4, 0.85], "shot_launcher": [4, 0.8], "stick": [2, 0.6], "reel": [1, 0.55], "clink": [2, 0.35],
	"work_cradle": [1, 0.5], "done_cradle": [1, 0.75], "done_core": [1, 0.6], "settle_core": [1, 0.6], "work_hatch": [1, 0.5], "done_hatch": [1, 0.75],
	"change": [1, 0.9], "tide": [1, 0.75], "sweep": [1, 0.6], "anchor": [2, 0.85], "feather": [1, 0.6], "whip": [3, 0.4],
	"weld": [3, 0.32], "plate": [1, 0.5], "mine": [1, 0.42], "eel": [1, 0.6], "eel_bite": [2, 0.6], "hunter": [1, 0.8],
	"bowl_crack": [3, 0.55], "creak": [3, 0.5], "pool": [1, 0.6], "under": [1, 0.75],
	"market": [1, 0.55], "house": [1, 0.55], "tension": [1, 0.5], "engine": [1, 0.5], "music_fight": [1, 0.42], "music_house": [1, 0.42],
}
const LOOPS := ["market", "pool", "under", "house", "tension", "engine", "music_fight", "music_house", "alarm_loop"]
## These start and stop at once. All others fade.
const SUDDEN := ["alarm_loop"]
## Repeats of these are left out when they come too close together.
const APART := {"bowl_crack": 60, "step": 90, "casing": 60, "fall": 60, "shout": 700, "hurt": 160, "bolt": 45, "splash": 110, "swim": 200, "coin": 28, "leap": 60, "settle_chip": 60, "power_line": 400, "hive": 70, "tesla": 300, "plague": 120, "boom": 40, "weld": 100, "plate": 90, "whip": 40, "anchor": 60, "mine": 45, "eel": 500}

var spare: Array[AudioStreamPlayer] = []
var spare_3d: Array[AudioStreamPlayer3D] = []
var loops := {}
var goals := {}
var loaded := {}
var last := {}
var recent := {}
var music_volume := 0.6
var muffle: AudioEffectLowPassFilter
var clear := 20000.0
var silent := DisplayServer.get_name() == "headless"

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	if silent:
		return
	# Everything in the world goes through one filter, which closes under water and when you are nearly dead.
	AudioServer.add_bus()
	AudioServer.set_bus_name(1, "World")
	muffle = AudioEffectLowPassFilter.new()
	muffle.cutoff_hz = clear
	AudioServer.add_bus_effect(1, muffle)
	var limiter := AudioEffectHardLimiter.new()
	limiter.ceiling_db = -0.5
	AudioServer.add_bus_effect(0, limiter)
	for i in 28:
		spare.append(AudioStreamPlayer.new())
		spare[i].bus = "World"
		add_child(spare[i])
	for i in 28:
		var speaker := AudioStreamPlayer3D.new()
		speaker.bus = "World"
		speaker.unit_size = 9
		speaker.max_distance = 75
		spare_3d.append(speaker)
		add_child(speaker)
	for name in LOOPS:
		var stream: AudioStreamWAV = _load(files(name)[0]).duplicate()
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_end = roundi(stream.get_length() * stream.mix_rate)
		var speaker := AudioStreamPlayer.new()
		speaker.stream = stream
		speaker.volume_db = -80
		add_child(speaker)
		loops[name] = speaker
		goals[name] = 0.0
	for name in SOUNDS:
		for file in files(name):
			_load(file)

func files(name: String) -> Array:
	if SOUNDS[name][0] == 1:
		return ["res://sounds/%s.wav" % name]
	return range(1, SOUNDS[name][0] + 1).map(func(i): return "res://sounds/%s_%d.wav" % [name, i])

func _load(file: String) -> AudioStreamWAV:
	if not loaded.has(file):
		loaded[file] = load(file)
	return loaded[file]

## One version of a sound, never the one that was used just before.
func pick(name: String) -> String:
	var from := files(name).filter(func(file): return file != last.get(name, ""))
	if from.is_empty():
		from = files(name)
	last[name] = from[randi() % from.size()]
	return last[name]

func set_volume(volume: float, music := 0.6) -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume, 0.0001)))
	music_volume = music

## Turns a sound that repeats up or down. It fades to that by itself.
func loop(name: String, volume: float) -> void:
	goals[name] = volume

## What to hear at home.
func at_home() -> void:
	for name in LOOPS:
		loop(name, {"house": 1.0, "music_house": 0.8}.get(name, 0.0))
	clear = 20000

## What to hear in the submarine.
func on_the_way() -> void:
	at_home()
	loop("house", 0.5)
	loop("engine", 0.9)

## What to hear on a mission. All from 0 to 1, but danger starts at 1. pool: how near the water is.
func in_market(under_water: bool, danger: float, health: float, fighting: float, pool := 0.0) -> void:
	loop("house", 0)
	loop("music_house", 0)
	loop("engine", 0)
	loop("market", 0.25 if under_water else 0.9)
	loop("pool", 0.0 if under_water else pool)
	loop("under", 1.0 if under_water else 0.0)
	loop("tension", clampf((danger - 1.6) / 3, 0, 0.7))
	loop("music_fight", 0.45 + 0.55 * fighting)
	clear = 520.0 if under_water else lerpf(900, 20000, clampf(health * 3.4, 0, 1))

func _process(delta: float) -> void:
	if silent:
		return
	muffle.cutoff_hz = lerpf(muffle.cutoff_hz, clear, minf(1, 6 * delta))
	for name in loops:
		var speaker: AudioStreamPlayer = loops[name]
		var goal: float = goals[name] * SOUNDS[name][1] * (music_volume if name.begins_with("music") else 1.0)
		var now := move_toward(db_to_linear(speaker.volume_db), goal, delta * (3.0 if name in SUDDEN else 0.35))
		speaker.volume_db = linear_to_db(maxf(now, 0.0001))
		if now > 0.001 and not speaker.playing:
			speaker.play()
		elif now <= 0.001 and speaker.playing:
			speaker.stop()

## pitch: 0 is a little different every time.
func play(name: String, at = null, volume := 1.0, pitch := 0.0) -> void:
	if silent:
		return
	var now := Time.get_ticks_msec()
	if now - recent.get(name, -10000) < APART.get(name, 30):
		return
	recent[name] = now
	var speakers: Array = spare if at == null else spare_3d
	for speaker in speakers:
		if not speaker.playing:
			speaker.stream = _load(pick(name))
			speaker.volume_db = linear_to_db(volume * SOUNDS[name][1])
			speaker.pitch_scale = pitch if pitch > 0 else randf_range(0.95, 1.05)
			if at != null:
				speaker.position = at
			speaker.play()
			return
