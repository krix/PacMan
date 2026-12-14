extends Node
## Small synthesized sound effects, generated at startup (no audio files).

const RATE := 22050

var _streams := {}
var _players: Array[AudioStreamPlayer] = []
var _chomp_toggle := false

func _ready():
	for i in 8:
		var p := AudioStreamPlayer.new()
		p.volume_db = -10.0
		add_child(p)
		_players.append(p)
	_streams["chomp_a"] = _sweep(520.0, 240.0, 0.08, 0.5, "triangle")
	_streams["chomp_b"] = _sweep(240.0, 520.0, 0.08, 0.5, "triangle")
	_streams["power"] = _sweep(300.0, 1200.0, 0.3, 0.25, "square")
	_streams["eat_ghost"] = _sweep(150.0, 1500.0, 0.35, 0.3, "square")
	_streams["death"] = _death()
	_streams["start"] = _melody([523.25, 659.25, 783.99, 1046.5, 0.0, 783.99, 1046.5, 1318.5, 1318.5], 0.12)
	_streams["level_clear"] = _melody([1046.5, 1318.5, 1568.0, 2093.0, 1568.0, 2093.0], 0.09)
	_streams["extra_life"] = _melody([1318.5, 1568.0, 2093.0, 2637.0], 0.07)

func play(sound: String):
	var stream: AudioStream = _streams.get(sound)
	if stream == null:
		return
	for p in _players:
		if not p.playing:
			p.stream = stream
			p.play()
			return
	_players[0].stream = stream
	_players[0].play()

func chomp():
	play("chomp_a" if _chomp_toggle else "chomp_b")
	_chomp_toggle = not _chomp_toggle

func _wave(phase: float, kind: String) -> float:
	var f := phase - floorf(phase)
	match kind:
		"square":
			return 1.0 if f < 0.5 else -1.0
		"triangle":
			return 4.0 * absf(f - 0.5) - 1.0
	return sin(f * TAU)

func _to_stream(samples: PackedFloat32Array) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.stereo = false
	s.data = data
	return s

func _sweep(f0: float, f1: float, dur: float, vol: float, kind: String) -> AudioStreamWAV:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase := 0.0
	for i in n:
		var t := float(i) / n
		phase += lerpf(f0, f1, t) / RATE
		var env := minf(1.0, (1.0 - t) * 4.0) * minf(1.0, t * 50.0)
		out[i] = _wave(phase, kind) * vol * env
	return _to_stream(out)

func _death() -> AudioStreamWAV:
	var dur := 1.3
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase := 0.0
	for i in n:
		var t := float(i) / n
		var f := lerpf(900.0, 80.0, t) * (1.0 + 0.08 * sin(t * TAU * 14.0))
		phase += f / RATE
		out[i] = _wave(phase, "square") * 0.25 * (1.0 - t)
	return _to_stream(out)

func _melody(notes: Array, note_len: float) -> AudioStreamWAV:
	var per_note := int(note_len * RATE)
	var out := PackedFloat32Array()
	out.resize(per_note * notes.size())
	var phase := 0.0
	for n in notes.size():
		var f: float = notes[n]
		for i in per_note:
			var t := float(i) / per_note
			var v := 0.0
			if f > 0.0:
				phase += f / RATE
				v = _wave(phase, "square") * 0.2 * minf(1.0, (1.0 - t) * 3.0) * minf(1.0, t * 40.0)
			out[n * per_note + i] = v
	return _to_stream(out)
