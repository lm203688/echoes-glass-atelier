extends Node
# Procedural glass-chime palette and ambient atelier pad.

const RATE := 11025
var sound_on := true
var last_played := ""
var _streams: Dictionary = {}
var _players: Array = []
var _next := 0
var _music: AudioStreamPlayer

func _ready() -> void:
	_build()
	_music = AudioStreamPlayer.new()
	_music.name = "AtelierPad"
	_music.stream = _streams.get("music")
	_music.volume_db = -27.0
	add_child(_music)
	for i in range(7):
		var p := AudioStreamPlayer.new()
		p.name = "GlassSfx%d" % i
		add_child(p)
		_players.append(p)
	_sync_music()

func _exit_tree() -> void:
	if _music != null:
		_music.stop()
		_music.stream = null
	for p in _players:
		p.stop()
		p.stream = null
	_streams.clear()

func has_sfx(sid: String) -> bool:
	return _streams.has(sid)

func has_music() -> bool:
	return _streams.has("music")

func stream_size(sid: String) -> int:
	if not _streams.has(sid):
		return 0
	return (_streams[sid] as AudioStreamWAV).data.size()

func set_enabled(on: bool) -> void:
	sound_on = on
	if not sound_on:
		for p in _players:
			if p.playing:
				p.stop()
		if _music != null:
			_music.stop()
	else:
		_sync_music()

func _sync_music() -> void:
	if _music == null or _music.stream == null:
		return
	if sound_on:
		if not _music.playing:
			_music.play()
	else:
		_music.stop()

func play(sid: String, pitch: float = 1.0, vol_db: float = -6.0) -> void:
	if not sound_on or not _streams.has(sid):
		return
	last_played = sid
	var player: AudioStreamPlayer = null
	for p in _players:
		if not p.playing:
			player = p
			break
	if player == null:
		player = _players[_next % _players.size()]
		_next += 1
	player.stream = _streams[sid]
	player.pitch_scale = clampf(pitch, 0.65, 1.55)
	player.volume_db = vol_db
	player.play()

func _buf(dur: float) -> PackedFloat32Array:
	var a := PackedFloat32Array()
	a.resize(int(ceil(dur * float(RATE))))
	a.fill(0.0)
	return a

func _add(buf: PackedFloat32Array, start_t: float, dur: float, freq: float, amp: float, wave: String = "glass", decay: float = 0.0, attack: float = 0.004, release: float = 0.03) -> void:
	var s0 := int(round(start_t * float(RATE)))
	var n := int(round(dur * float(RATE)))
	var total := buf.size()
	for i in range(n):
		var idx := s0 + i
		if idx < 0 or idx >= total:
			continue
		var t := float(i) / float(RATE)
		var env := 1.0
		if attack > 0.0 and t < attack:
			env *= t / attack
		var rem := dur - t
		if release > 0.0 and rem < release:
			env *= maxf(0.0, rem / release)
		if decay > 0.0:
			env *= exp(-t * decay)
		var ph := TAU * freq * t
		var v := 0.0
		match wave:
			"glass":
				v = sin(ph) + 0.42 * sin(ph * 2.76) * exp(-t * 8.0) + 0.18 * sin(ph * 5.4) * exp(-t * 13.0)
			"bell":
				v = sin(ph) + 0.5 * sin(ph * 2.0) * exp(-t * 5.0) + 0.25 * sin(ph * 3.01) * exp(-t * 7.0)
			"warm":
				v = sin(ph) + 0.25 * sin(ph * 0.5) + 0.12 * sin(ph * 2.0)
			"pluck":
				v = sin(ph) + 0.36 * sin(ph * 2.0) * exp(-t * 10.0)
			_:
				v = sin(ph)
		buf[idx] += v * amp * env

func _noise(buf: PackedFloat32Array, start_t: float, dur: float, amp: float, decay: float = 30.0, seed_v: int = 3) -> void:
	var s0 := int(round(start_t * float(RATE)))
	var n := int(round(dur * float(RATE)))
	var total := buf.size()
	var state := seed_v
	for i in range(n):
		var idx := s0 + i
		if idx < 0 or idx >= total:
			continue
		state = (state * 1103515245 + 12345) & 0x7fffffff
		var t := float(i) / float(RATE)
		var nz := float((state >> 15) & 0x7fff) / 16384.0 - 1.0
		buf[idx] += nz * amp * exp(-t * decay)

func _wav(buf: PackedFloat32Array, loop: bool = false) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(buf.size() * 2)
	for i in range(buf.size()):
		var v := clampf(buf[i], -0.95, 0.95)
		bytes.encode_s16(i * 2, int(round(v * 32767.0)))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = bytes
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = buf.size()
	return w

func _build() -> void:
	# Button tap
	var b := _buf(0.11)
	_add(b, 0.0, 0.08, 720.0, 0.22, "glass", 34.0)
	_noise(b, 0.0, 0.025, 0.03, 90.0, 4)
	_streams["click"] = _wav(b)
	# Mirror turn: crisp glass tick with tiny pitch drop
	b = _buf(0.20)
	_noise(b, 0.0, 0.035, 0.08, 70.0, 9)
	_add(b, 0.0, 0.16, 1040.0, 0.26, "glass", 24.0)
	_add(b, 0.015, 0.14, 1560.0, 0.12, "bell", 20.0)
	_streams["rotate"] = _wav(b)
	# Prism turn: shimmering triad
	b = _buf(0.38)
	for i in range(3):
		_add(b, float(i) * 0.035, 0.28, [880.0, 1108.73, 1318.51][i], 0.18, "glass", 13.0)
	_streams["prism"] = _wav(b)
	# Lantern wakes
	b = _buf(0.60)
	for i in range(3):
		_add(b, float(i) * 0.055, 0.42, [659.25, 880.0, 1318.51][i], 0.20, "bell", 9.0)
	_noise(b, 0.0, 0.10, 0.03, 35.0, 2)
	_streams["lantern"] = _wav(b)
	# Level solved bloom
	b = _buf(1.50)
	var chord := [293.66, 440.0, 587.33, 739.99, 880.0, 1174.66]
	for i in range(chord.size()):
		_add(b, float(i) * 0.075, 1.05, float(chord[i]), 0.19, "pluck", 4.2)
	for f in [146.83, 220.0, 293.66]:
		_add(b, 0.0, 1.35, float(f), 0.10, "warm", 1.8, 0.03)
	_add(b, 0.55, 0.75, 1760.0, 0.09, "bell", 5.0)
	_streams["solve"] = _wav(b)
	# Star pop
	b = _buf(0.42)
	_add(b, 0.0, 0.32, 1174.66, 0.18, "bell", 10.0)
	_add(b, 0.04, 0.30, 1760.0, 0.10, "glass", 12.0)
	_streams["star"] = _wav(b)
	# Denied
	b = _buf(0.20)
	_add(b, 0.0, 0.12, 240.0, 0.20, "pluck", 22.0)
	_add(b, 0.07, 0.11, 210.0, 0.16, "pluck", 22.0)
	_streams["deny"] = _wav(b)
	# Hint sparkle
	b = _buf(0.32)
	_add(b, 0.0, 0.22, 987.77, 0.16, "glass", 14.0)
	_add(b, 0.05, 0.22, 1318.51, 0.12, "glass", 13.0)
	_streams["hint"] = _wav(b)
	# Ending bloom chord
	b = _buf(3.2)
	for i in range(7):
		_add(b, float(i) * 0.14, 2.2, [261.63, 329.63, 392.0, 523.25, 659.25, 783.99, 1046.5][i], 0.16, "pluck", 2.2)
	for f in [130.81, 196.0, 261.63, 329.63]:
		_add(b, 0.0, 2.9, float(f), 0.09, "warm", 1.0, 0.05)
	_add(b, 1.15, 1.4, 1568.0, 0.08, "bell", 2.6)
	_streams["ending"] = _wav(b)
	# Ambient atelier pad loop — D Dorian, 12.8 s
	var total := 12.8
	b = _buf(total)
	var bass := [[0.0, 73.42, 3.2], [3.2, 98.0, 3.2], [6.4, 110.0, 3.2], [9.6, 87.31, 3.2]]
	for n in bass:
		_add(b, float(n[0]), float(n[2]), float(n[1]), 0.085, "warm", 0.0, 0.8, 0.9)
		_add(b, float(n[0]), float(n[2]), float(n[1]) * 2.0, 0.045, "warm", 0.0, 0.9, 0.9)
	var shimmer := [[0.3, 293.66], [1.1, 440.0], [2.2, 587.33], [3.6, 392.0], [4.7, 523.25], [5.8, 440.0], [6.9, 369.99], [8.1, 587.33], [9.4, 493.88], [10.6, 440.0], [11.7, 293.66]]
	for m in shimmer:
		_add(b, float(m[0]), 2.0, float(m[1]), 0.055, "glass", 1.5, 0.15, 0.5)
	_streams["music"] = _wav(b, true)
