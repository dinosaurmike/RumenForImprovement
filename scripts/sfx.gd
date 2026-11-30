## Sound effects, music and the rain loop. An autoload called "Sfx", so any
## script can call Sfx.play("buy"), Sfx.munch() or Sfx.play_music(1).
##
## Effects play on the "SFX" bus and music on the "Music" bus (both created
## by Settings), so each has its own volume slider. All sounds are
## synthesised placeholders; swap in your own files with the same names.
extends Node

const SOUNDS: Dictionary = {
	"munch_1": preload("res://assets/sfx/munch_1.wav"),
	"munch_2": preload("res://assets/sfx/munch_2.wav"),
	"munch_3": preload("res://assets/sfx/munch_3.wav"),
	"payout": preload("res://assets/sfx/payout.wav"),
	"buy": preload("res://assets/sfx/buy.wav"),
	"unlock": preload("res://assets/sfx/unlock.wav"),
	"fanfare": preload("res://assets/sfx/fanfare.wav"),
	"barf": preload("res://assets/sfx/barf.wav"),
	"tip": preload("res://assets/sfx/tip.wav"),
	"thud": preload("res://assets/sfx/thud.wav"),
	"smash": preload("res://assets/sfx/smash.wav"),
	"pet": preload("res://assets/sfx/pet.wav"),
	"whistle": preload("res://assets/sfx/whistle.wav"),
	"place": preload("res://assets/sfx/place.wav"),
}
const TRACKS: Array = [
	preload("res://assets/music/track_0.ogg"),
	preload("res://assets/music/track_1.ogg"),
	preload("res://assets/music/track_2.ogg"),
]
const RAIN: AudioStream = preload("res://assets/sfx/rain.ogg")
## How many effects can play at once.
const VOICES: int = 10

var _players: Array = []
var _next_player: int = 0
var _munch_cooldown: float = 0.0
var _bleat_cooldown: float = 0.0
var _shutting_down: bool = false
var _heave_cooldown: float = 0.0
var _bleat_streams: Array = []
var _plop_streams: Array = []
var _barf_splat_streams: Array = []
var _bleat_bag: Array = []
var _cozy_tracks: Array = []
var _music_a: AudioStreamPlayer
var _music_b: AudioStreamPlayer
var _current_track: int = -1
var _rain: AudioStreamPlayer
var _music_tween: Tween
var _rain_tween: Tween
var intro_silence_sfx: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	tree_exiting.connect(_cleanup)
	for i in VOICES:
		var player := AudioStreamPlayer.new()
		player.bus = "SFX"
		add_child(player)
		_players.append(player)
	_music_a = _make_loop_player("Music")
	_music_b = _make_loop_player("Music")
	_rain = _make_loop_player("SFX")
	_build_varied_voices()
	_cozy_tracks = [
		_make_pastoral_track(0),
		_make_pastoral_track(1),
		_make_pastoral_track(2),
	]
	_set_loop(RAIN)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_PREDELETE:
		AudioServer.set_bus_mute(0, true)
		_cleanup()


func _cleanup() -> void:
	_shutting_down = true
	for b_i in AudioServer.bus_count:
		AudioServer.set_bus_mute(b_i, true)
	if _music_tween != null:
		_music_tween.kill()
		_music_tween = null
	if _rain_tween != null:
		_rain_tween.kill()
		_rain_tween = null
	for player: AudioStreamPlayer in [_music_a, _music_b, _rain] + _players:
		if is_instance_valid(player):
			player.stop()
			player.stream = null


func stop_all_sfx() -> void:
	for player: AudioStreamPlayer in _players:
		if is_instance_valid(player):
			player.stop()
	if is_instance_valid(_rain):
		_rain.stop()


func _process(delta: float) -> void:
	_munch_cooldown -= delta
	_bleat_cooldown -= delta
	_heave_cooldown -= delta


## Plays an effect by name. `pitch_spread` adds a little random pitch so
## repeated sounds don't feel mechanical.
func play(sound: String, volume_db: float = -8.0, pitch_spread: float = 0.04) -> void:
	if not SOUNDS.has(sound) or DisplayServer.get_name() == "headless":
		return
	_play_stream(SOUNDS[sound], volume_db, 1.0 + randf_range(-pitch_spread, pitch_spread))


func _play_stream(stream: AudioStream, volume_db: float, pitch: float) -> void:
	if intro_silence_sfx or stream == null or DisplayServer.get_name() == "headless":
		return
	if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_MINIMIZED:
		return
	var player: AudioStreamPlayer = _players[_next_player]
	_next_player = (_next_player + 1) % _players.size()
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = clampf(pitch, 0.5, 2.0)
	player.play()


## Plays a guttural throat-heave when a goat leans over the trough to start barfing.
func play_barf_heave(is_player: bool) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if _heave_cooldown > 0.0:
		return
	_heave_cooldown = 0.32 if is_player else 0.65
	if SOUNDS.has("barf"):
		_play_stream(SOUNDS["barf"], -2.0 if is_player else -5.0, randf_range(0.84, 1.08))


## Plays a juicy, comical wet barf-splat + trough plop + goat vocalization when cud hits the trough!
func play_barf(is_player: bool, fullness: float) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if not _barf_splat_streams.is_empty():
		var splat: AudioStream = _barf_splat_streams.pick_random()
		var splat_db: float = (0.0 if is_player else -2.5) + fullness * 2.0
		_play_stream(splat, splat_db, randf_range(0.84, 1.10) - fullness * 0.08)
	elif SOUNDS.has("barf"):
		_play_stream(SOUNDS["barf"], -1.0 if is_player else -3.5, randf_range(0.88, 1.10))
	if not _plop_streams.is_empty():
		var plop: AudioStream = _plop_streams.pick_random()
		var plop_db: float = (-1.0 if is_player else -3.5) + fullness * 2.0
		_play_stream(plop, plop_db, randf_range(0.82, 1.12) - fullness * 0.10)
		# Second staggered bubbly splat for extra wet trough impact
		var plop2: AudioStream = _plop_streams.pick_random()
		_play_stream(plop2, plop_db - 2.0, randf_range(1.05, 1.32))
	# Also play a goat bleat / relief vocalization if cooldown allows.
	var chance: float = 0.88 if is_player else 0.60
	if _bleat_cooldown <= 0.0 and randf() <= chance:
		play_bleat(is_player, fullness * 1.6)


## Plays a realistic, quivering goat bleat ("Maaa-aa-aa-ah!").
func play_bleat(is_player: bool = false, volume_offset_db: float = 0.0) -> void:
	if _shutting_down or DisplayServer.get_name() == "headless" or _bleat_streams.is_empty():
		return
	if _bleat_cooldown > 0.0:
		return
	_bleat_cooldown = 0.32 if is_player else 0.65
	if _bleat_bag.is_empty():
		for i in _bleat_streams.size():
			_bleat_bag.append(i)
		_bleat_bag.shuffle()
	var idx: int = int(_bleat_bag.pop_back())
	var bleat_db: float = (0.0 if is_player else -2.5) + volume_offset_db
	_play_stream(_bleat_streams[idx], bleat_db, randf_range(0.92, 1.10))


## A soft munch. Rate-limited, so a big herd sounds like gentle crunching.
func munch() -> void:
	if _munch_cooldown > 0.0:
		return
	_munch_cooldown = randf_range(0.15, 0.3)
	play("munch_%d" % (randi() % 3 + 1), -22.0, 0.15)


## Crossfades to a music track (an index into _cozy_tracks).
func play_music(track: int) -> void:
	if _cozy_tracks.is_empty():
		return
	track = clampi(track, 0, _cozy_tracks.size() - 1)
	if track == _current_track:
		return
	_current_track = track
	if _music_tween != null:
		_music_tween.kill()
	var fading_out: AudioStreamPlayer = _music_a
	var fading_in: AudioStreamPlayer = _music_b
	if not _music_a.playing or _music_a.volume_db < -30.0:
		fading_out = _music_b
		fading_in = _music_a
	fading_in.stream = _cozy_tracks[track]
	fading_in.volume_db = -40.0
	if DisplayServer.get_name() != "headless":
		fading_in.play()
	_music_tween = create_tween().set_parallel(true)
	_music_tween.tween_property(fading_in, "volume_db", -14.0, 2.5)
	_music_tween.tween_property(fading_out, "volume_db", -40.0, 2.5)
	_music_tween.chain().tween_callback(fading_out.stop)


## Fades the rain loop in or out.
func set_rain(on: bool) -> void:
	if _rain_tween != null:
		_rain_tween.kill()
	if on and not _rain.playing:
		_rain.stream = RAIN
		_rain.volume_db = -40.0
		if DisplayServer.get_name() != "headless":
			_rain.play()
	_rain_tween = create_tween()
	_rain_tween.tween_property(_rain, "volume_db", -28.0 if on else -44.0, 3.0)
	if not on:
		_rain_tween.tween_callback(_rain.stop)


func _make_loop_player(bus_name: String) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.bus = bus_name
	add_child(player)
	return player


func _set_loop(stream: AudioStream) -> void:
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true


## Builds 4 soft trough-plop sounds and 8 distinct, warm goat vocalizations
## so barfing never sounds repetitive or harsh.
func _build_varied_voices() -> void:
	_plop_streams = [
		_make_plop_wav(115.0, 220.0, 0.14),
		_make_plop_wav(95.0, 185.0, 0.16),
		_make_plop_wav(135.0, 250.0, 0.13),
		_make_plop_wav(105.0, 200.0, 0.15),
	]
	_barf_splat_streams = [
		_make_barf_splat_wav(92.0, 240.0, 0.34, 19.0),
		_make_barf_splat_wav(108.0, 275.0, 0.30, 23.0),
		_make_barf_splat_wav(84.0, 215.0, 0.38, 17.0),
		_make_barf_splat_wav(118.0, 290.0, 0.32, 25.0),
	]
	# [f0_start, f0_end, f1_hz, duration, vibrato_hz, vibrato_depth, double_pulse]
	var specs: Array = [
		[235.0, 212.0, 780.0, 0.54, 19.5, 0.045, false],  # Classic quivering nanny "Maaa-aa-aa-ah!"
		[188.0, 165.0, 690.0, 0.58, 18.0, 0.042, false],  # Deep baritone billy "Baaa-aa-aa-uh!"
		[262.0, 238.0, 840.0, 0.64, 20.5, 0.048, true],   # Two-syllable pasture call "Maa-aah! Maa-aa-ah!"
		[218.0, 244.0, 760.0, 0.46, 18.5, 0.040, false],  # Inquisitive upward "Maaa-aa-ah?"
		[248.0, 220.0, 810.0, 0.56, 21.5, 0.052, false],  # Fast shaky goat tremolo "M-a-a-a-a-ah!"
		[202.0, 180.0, 720.0, 0.48, 17.5, 0.038, false],  # Warm brassy "Baa-aa-aah"
		[285.0, 255.0, 890.0, 0.50, 22.0, 0.048, false],  # Bright excited kid "Mee-aa-aa-ah!"
		[175.0, 154.0, 660.0, 0.62, 19.0, 0.044, true],   # Hearty double bleat "Baa-ah, baa-aah!"
	]
	for s: Array in specs:
		_bleat_streams.append(_make_bleat_wav(
			float(s[0]), float(s[1]), float(s[2]), float(s[3]),
			float(s[4]), float(s[5]), bool(s[6])
		))


func _make_plop_wav(f_start: float, f_end: float, duration: float) -> AudioStreamWAV:
	var rate: int = 16000
	var count: int = int(duration * rate)
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	var phase: float = 0.0
	for i in count:
		var t: float = float(i) / float(count)
		var freq: float = lerpf(f_start, f_end, t * t)
		phase += freq / float(rate) * TAU
		var env: float = sin(minf(t * 6.0, 1.0) * PI * 0.5) * pow(1.0 - t, 2.2)
		var sample: float = (sin(phase) * 0.75 + sin(phase * 1.9) * 0.25) * env * 0.42
		var pcm: int = clampi(int(sample * 32767.0), -32768, 32767)
		bytes.encode_s16(i * 2, pcm)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = bytes
	return wav


func _make_barf_splat_wav(f_low: float, f_high: float, duration: float, bubble_hz: float) -> AudioStreamWAV:
	var rate: int = 16000
	var count: int = int(duration * rate)
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	var phase: float = 0.0
	var b_phase: float = 0.0
	var sub_phase: float = 0.0
	var noise_lp: float = 0.0
	var rng_seed: int = int(f_low * 97.0 + bubble_hz * 31.0)
	for i in count:
		var t: float = float(i) / float(count)
		var secs: float = float(i) / float(rate)
		# First half: guttural sub-heavy throat heave ("HUUURK-"), second half: wet bubbly trough splat ("-SPLOOSH-BLORP!")
		var heave_u: float = clampf(t / 0.45, 0.0, 1.0)
		var freq: float = lerpf(f_low * 0.88, f_high * 1.08, heave_u * heave_u) if t < 0.45 else lerpf(f_high * 0.82, f_low * 0.92, (t - 0.45) / 0.55)
		var bubble_mod: float = 1.0 + 0.46 * sin(secs * bubble_hz * TAU) + 0.28 * sin(secs * (bubble_hz * 1.85) * TAU)
		phase += (freq * bubble_mod) / float(rate) * TAU
		b_phase += (freq * 2.45) / float(rate) * TAU
		sub_phase += (freq * 0.5) / float(rate) * TAU
		rng_seed = (rng_seed * 1103515245 + 12345) & 0x7fffffff
		var white: float = (float(rng_seed % 65536) / 32768.0) - 1.0
		noise_lp = lerpf(noise_lp, white, 0.24)
		var wet_spray: float = noise_lp * (0.42 if t >= 0.38 else 0.18) * (0.6 + 0.4 * sin(secs * bubble_hz * 2.2 * TAU))
		var env: float = sin(minf(t * 8.0, 1.0) * PI * 0.5) * pow(1.0 - t, 1.12)
		var pulse_gate: float = 0.66 + 0.34 * sin(secs * bubble_hz * TAU)
		var raw: float = (sin(phase) * 0.56 + sin(sub_phase) * 0.34 + sin(phase * 1.5) * 0.24 + sin(b_phase) * 0.22 + wet_spray)
		var sample: float = tanh(raw * 2.2) * env * pulse_gate * 0.78
		var pcm: int = clampi(int(sample * 32767.0), -32768, 32767)
		bytes.encode_s16(i * 2, pcm)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = bytes
	return wav


## Synthesizes an authentic caprine bleat ("Maaa-aa-aa-ah!") using a rich glottal
## harmonic pulse train filtered through a 3-formant vocal tract resonator (F1, F2, F3)
## with the signature rapid ~19Hz goat laryngeal vibrato & amplitude tremolo quiver.
func _make_bleat_wav(f0_start: float, f0_end: float, f1_target: float, duration: float, vib_hz: float, vib_depth: float, double_pulse: bool) -> AudioStreamWAV:
	var rate: int = 22050
	var count: int = int(duration * rate)
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	var phase: float = 0.0
	var vib_phase: float = 0.0
	# 3-Formant 2-pole resonator state variables (F1: jaw/pharynx, F2: oral/nasal vowel, F3: reedy caprine ring)
	var f2_target: float = f1_target * 2.12
	var f3_target: float = f1_target * 3.65
	var y1_1: float = 0.0
	var y1_2: float = 0.0
	var y2_1: float = 0.0
	var y2_2: float = 0.0
	var y3_1: float = 0.0
	var y3_2: float = 0.0
	var x_prev1: float = 0.0
	var x_prev2: float = 0.0
	for i in count:
		var t: float = float(i) / float(count)
		# Vibrato speeds up slightly mid-bleat like a real goat pushing air through its larynx
		var cur_vib_hz: float = vib_hz * (0.92 + 0.16 * sin(t * PI))
		vib_phase += cur_vib_hz / float(rate) * TAU
		# Asymmetrical goat laryngeal quiver (pitch + amplitude tremolo)
		var vib_wave: float = sin(vib_phase) + 0.32 * sin(vib_phase * 2.0 + 0.4)
		var vib: float = 1.0 + vib_wave * vib_depth
		# Natural goat pitch arch: rises out of nasal "M-", holds warbling plateau, drops at tail end
		var arch: float = 1.0 + 0.06 * sin(minf(t / 0.78, 1.0) * PI)
		var tail_drop: float = 1.0 - 0.15 * pow(clampf((t - 0.76) / 0.24, 0.0, 1.0), 1.7)
		var f0: float = lerpf(f0_start, f0_end, t) * arch * tail_drop * vib
		phase += f0 / float(rate) * TAU

		# Envelope: crisp nasal "M-" onset, sustained quivering body, natural breath release
		var attack: float = clampf(t / 0.055, 0.0, 1.0)
		var release: float = pow(clampf((1.0 - t) / 0.22, 0.0, 1.0), 1.35)
		var env: float = attack * release
		if double_pulse:
			var dip: float = 1.0 - 0.78 * exp(-pow((t - 0.36) / 0.055, 2.0))
			env *= dip

		# Mouth opening transition ("M-" closed lips -> "-AAA-" wide open jaw -> "-ah" relax)
		var mouth_open: float = clampf((t - 0.03) / 0.075, 0.0, 1.0) * (1.0 - 0.18 * clampf((t - 0.80) / 0.20, 0.0, 1.0))
		if double_pulse and absf(t - 0.36) < 0.06:
			mouth_open *= 0.55
		var f1: float = lerpf(360.0, f1_target, mouth_open) * (1.0 + 0.04 * sin(vib_phase))
		var f2: float = lerpf(1120.0, f2_target, mouth_open) * (1.0 + 0.03 * cos(vib_phase))
		var f3: float = f3_target

		# Rich caprine glottal pulse source (strong odd & even harmonics up to 14th overtone + breath noise)
		var glottal: float = 0.0
		for h_idx in range(1, 15):
			var hf: float = float(h_idx)
			if f0 * hf < float(rate) * 0.44:
				# Reedy caprine spectral tilt: slow rolloff so F1/F2/F3 ring brightly
				var h_amp: float = 1.0 / pow(hf, 0.68)
				glottal += sin(phase * hf + hf * 0.42) * h_amp
		glottal *= 0.26
		# Subtle glottal chuff/aspiration noise during open vocal fold phase
		var noise: float = fposmod(sin(float(i) * 12.9898 + 78.233) * 43758.5453, 1.0) * 2.0 - 1.0
		var x: float = glottal + noise * maxf(0.0, sin(phase)) * 0.09

		# Pass glottal source through 3 parallel resonant formant bandpass filters
		var r1: float = exp(-PI * 105.0 / float(rate))
		var a1_1: float = -2.0 * r1 * cos(TAU * f1 / float(rate))
		var a1_2: float = r1 * r1
		var out1: float = (1.0 - r1) * (x - r1 * x_prev2) - a1_1 * y1_1 - a1_2 * y1_2
		y1_2 = y1_1
		y1_1 = out1

		var r2: float = exp(-PI * 155.0 / float(rate))
		var a2_1: float = -2.0 * r2 * cos(TAU * f2 / float(rate))
		var a2_2: float = r2 * r2
		var out2: float = (1.0 - r2) * (x - r2 * x_prev2) - a2_1 * y2_1 - a2_2 * y2_2
		y2_2 = y2_1
		y2_1 = out2

		var r3: float = exp(-PI * 220.0 / float(rate))
		var a3_1: float = -2.0 * r3 * cos(TAU * f3 / float(rate))
		var a3_2: float = r3 * r3
		var out3: float = (1.0 - r3) * (x - r3 * x_prev2) - a3_1 * y3_1 - a3_2 * y3_2
		y3_2 = y3_1
		y3_1 = out3

		x_prev2 = x_prev1
		x_prev1 = x

		# Combine formants + fundamental chest warmth + signature goat amplitude tremolo ("ma-a-a-a-ah")
		var nasal_murmur: float = sin(phase) * 0.22 + sin(phase * 2.0) * 0.14
		var vocal_tract: float = out1 * 1.15 + out2 * 0.95 + out3 * 0.52 + nasal_murmur
		var tremolo: float = 0.66 + 0.34 * (0.5 + 0.5 * sin(vib_phase - 0.45))
		var sample: float = tanh(vocal_tract * 2.2) * env * tremolo * 0.78
		var pcm: int = clampi(int(sample * 32767.0), -32768, 32767)
		bytes.encode_s16(i * 2, pcm)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = bytes
	return wav


## Synthesizes a gentle, sparse, acoustic marimba/harp loop in a pentatonic
## scale with warm pad undertones and plenty of breathing room between phrases.
func _make_pastoral_track(track_index: int) -> AudioStreamWAV:
	var rate: int = 11025
	var duration: float = 16.0
	var count: int = int(duration * rate)
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	var scales: Array = [
		[261.63, 293.66, 329.63, 392.00, 440.00, 523.25],  # C major pentatonic
		[196.00, 220.00, 246.94, 293.66, 329.63, 392.00],  # G major pentatonic
		[220.00, 261.63, 293.66, 329.63, 392.00, 440.00],  # A minor / F warm pentatonic
	]
	var scale_notes: Array = scales[track_index % scales.size()]
	var root_hz: float = float(scale_notes[0]) * 0.5
	var fifth_hz: float = float(scale_notes[3]) * 0.5
	# Sparse, peaceful pluck schedule: [time_sec, note_index, gain]
	var patterns: Array = [
		[[0.4, 0, 0.7], [1.2, 2, 0.6], [2.1, 3, 0.65], [3.6, 4, 0.55], [6.2, 5, 0.6], [7.1, 3, 0.55], [8.2, 2, 0.65], [10.8, 1, 0.55], [12.0, 2, 0.6], [13.2, 0, 0.65]],
		[[0.6, 2, 0.65], [1.6, 3, 0.55], [2.8, 4, 0.6], [5.4, 3, 0.6], [6.4, 1, 0.55], [7.6, 0, 0.65], [10.4, 2, 0.6], [11.6, 4, 0.55], [13.0, 3, 0.6]],
		[[0.5, 0, 0.65], [1.5, 3, 0.6], [2.6, 2, 0.55], [5.0, 4, 0.6], [6.2, 2, 0.55], [7.4, 1, 0.6], [10.2, 3, 0.6], [11.4, 2, 0.55], [12.8, 0, 0.65]],
	]
	var notes: Array = patterns[track_index % patterns.size()]
	for i in count:
		var t: float = float(i) / float(rate)
		# Seamless loop envelope at the very start/end (0.4s crossfade window).
		var loop_env: float = clampf(minf(t / 0.4, (duration - t) / 0.4), 0.0, 1.0)
		# Soft warm drone pad in the background.
		var pad_mod: float = 0.65 + 0.35 * sin(t * TAU / duration)
		var pad: float = (sin(t * root_hz * TAU) * 0.6 + sin(t * fifth_hz * TAU) * 0.4) * 0.055 * pad_mod
		var plucks: float = 0.0
		for n: Array in notes:
			var dt: float = t - float(n[0])
			if dt >= 0.0 and dt < 2.2:
				var hz: float = float(scale_notes[int(n[1])])
				var gain: float = float(n[2])
				var env: float = (1.0 - exp(-dt * 45.0)) * exp(-dt * 2.4)
				var overtone_env: float = exp(-dt * 7.5)
				var tone: float = sin(dt * hz * TAU) * 0.78 + sin(dt * hz * 2.0 * TAU) * 0.18 * overtone_env + sin(dt * hz * 3.0 * TAU) * 0.04 * overtone_env
				plucks += tone * env * gain * 0.19
		var total: float = clampf((pad + plucks) * loop_env, -0.9, 0.9)
		bytes.encode_s16(i * 2, int(total * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = count
	wav.data = bytes
	return wav
