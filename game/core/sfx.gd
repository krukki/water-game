extends Node
## Every sound, made by code when it is first needed.

const RATE := 22050
var made := {}
var spare: Array[AudioStreamPlayer] = []
var spare_3d: Array[AudioStreamPlayer3D] = []
var ambience: AudioStreamPlayer
var tension: AudioStreamPlayer
var recent := {}
var silent := DisplayServer.get_name() == "headless"

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	if silent:
		return
	for i in 14:
		spare.append(AudioStreamPlayer.new())
		add_child(spare[i])
	for i in 22:
		var speaker := AudioStreamPlayer3D.new()
		speaker.unit_size = 9
		speaker.max_distance = 75
		spare_3d.append(speaker)
		add_child(speaker)
	ambience = _loop(_ambience(6.0, 52, 0.5))
	tension = _loop(_ambience(4.0, 78, 0.9))

func set_volume(volume: float) -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume, 0.0001)))

func mood(depth: float, danger: float) -> void:
	if silent:
		return
	ambience.volume_db = linear_to_db(0.16 + 0.1 * depth)
	tension.volume_db = linear_to_db(maxf(0.0001, clampf((danger - 1.6) / 3, 0, 0.22)))

func play(name: String, at = null, volume := 1.0) -> void:
	if silent:
		return
	var now := Time.get_ticks_msec()
	if now - recent.get(name, -1000) < 35:
		return
	recent[name] = now
	var speakers: Array = spare if at == null else spare_3d
	for speaker in speakers:
		if not speaker.playing:
			speaker.stream = _sound(name)
			speaker.volume_db = linear_to_db(volume * 0.6)
			speaker.pitch_scale = randf_range(0.93, 1.07)
			if at != null:
				speaker.position = at
			speaker.play()
			return

func _loop(stream: AudioStreamWAV) -> AudioStreamPlayer:
	var speaker := AudioStreamPlayer.new()
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = stream.data.size() / 2
	speaker.stream = stream
	speaker.volume_db = -60
	add_child(speaker)
	speaker.play()
	return speaker

## Each recipe: length, start pitch, end pitch, how much noise, how sharp the fade is, square or sine.
const RECIPES := {
	"shot": [0.16, 420, 70, 0.75, 7, 1], "shot_heavy": [0.4, 190, 32, 0.85, 6, 1], "bolt": [0.16, 900, 240, 0.1, 6, 1],
	"hit": [0.06, 700, 420, 0.4, 5, 1], "head": [0.12, 1500, 900, 0.1, 5, 0], "hurt": [0.22, 160, 70, 0.5, 5, 1],
	"slash": [0.12, 1200, 300, 0.8, 6, 0], "fall": [0.35, 240, 45, 0.5, 5, 1], "boom": [0.9, 95, 24, 0.85, 5, 0],
	"zap": [0.22, 1800, 200, 0.5, 4, 1], "hack": [0.25, 500, 1500, 0.05, 4, 1], "static": [0.6, 300, 900, 0.9, 3, 1],
	"pickup": [0.14, 660, 990, 0, 4, 1], "chip": [0.4, 440, 1320, 0.02, 3, 1], "level": [0.55, 330, 990, 0, 3, 1],
	"deal": [0.9, 130, 62, 0.12, 2, 1], "alarm": [0.9, 620, 440, 0, 1.2, 1], "boss": [1.6, 70, 34, 0.35, 2, 1],
	"charge": [0.7, 90, 520, 0.1, 0.6, 1], "siren": [1.0, 700, 1050, 0, 1.5, 0], "power": [0.6, 220, 880, 0.2, 3, 1],
	"dash": [0.2, 500, 120, 0.8, 4, 0], "land": [0.12, 120, 50, 0.6, 6, 0], "place": [0.2, 240, 360, 0.3, 5, 1],
	"tick": [0.04, 1000, 800, 0.2, 5, 1], "ui": [0.05, 620, 700, 0, 4, 1], "win": [1.4, 262, 1047, 0, 1.6, 1], "lose": [1.6, 220, 55, 0.1, 1.6, 1],
}

func _sound(name: String) -> AudioStreamWAV:
	if made.has(name):
		return made[name]
	var r: Array = RECIPES[name]
	var count := int(r[0] * RATE)
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase := 0.0
	var noise := 0.0
	for i in count:
		var part := float(i) / count
		var pitch := lerpf(r[1], r[2], sqrt(part))
		if name in ["level", "win", "chip"]:
			pitch = r[1] * [1.0, 1.26, 1.5, 2.0][mini(3, int(part * 4))]
		phase += pitch / RATE
		var tone := sin(phase * TAU)
		if r[5] == 1:
			tone = 0.55 * signf(tone) + 0.3 * tone
		if i % 3 == 0:
			noise = randf_range(-1, 1)
		var wave := lerpf(tone, noise, r[3]) * exp(-r[4] * part) * minf(1, i / 40.0) * minf(1, (count - i) / 200.0)
		data.encode_s16(i * 2, int(clampf(wave, -1, 1) * 24000))
	made[name] = _wrap(data)
	return made[name]

## A deep hum that repeats without a click: every part of it fits a whole number of times.
func _ambience(length: float, pitch: float, beat: float) -> AudioStreamWAV:
	var count := int(length * RATE)
	var data := PackedByteArray()
	data.resize(count * 2)
	var soft := 0.0
	for i in count:
		var time := float(i) / RATE
		var swell := 0.6 + 0.4 * sin(TAU * time * roundf(beat * length) / length)
		var wave := sin(TAU * time * pitch) * 0.5 + sin(TAU * time * pitch * 1.5) * 0.22 * swell + sin(TAU * time * (pitch * 2 + 1.0 / length)) * 0.16
		soft = lerpf(soft, randf_range(-1, 1), 0.02)
		var edge := minf(1, minf(i, count - i) / 2000.0)
		data.encode_s16(i * 2, int(clampf((wave * swell + soft * 1.2 * edge) * 0.6, -1, 1) * 24000))
	return _wrap(data)

func _wrap(data: PackedByteArray) -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = data
	return stream
