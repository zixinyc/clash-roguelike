class_name DemoSynthAudio
extends Node

const WAV_POOLS := {
	"select": ["res://audio/sfx_ui_select_card_a.wav", "res://audio/sfx_ui_select_card_b.wav", "res://audio/sfx_ui_select_card_c.wav"],
	"click": ["res://audio/sfx_ui_click_a.wav", "res://audio/sfx_ui_click_b.wav", "res://audio/sfx_ui_click_c.wav"],
	"hover": ["res://audio/sfx_ui_hover_a.wav", "res://audio/sfx_ui_hover_b.wav", "res://audio/sfx_ui_hover_c.wav"],
	"error": ["res://audio/sfx_ui_error_a.wav", "res://audio/sfx_ui_error_b.wav", "res://audio/sfx_ui_error_c.wav"],
	"clash": ["res://audio/sfx_clash_metal_a.wav", "res://audio/sfx_clash_metal_b.wav", "res://audio/sfx_clash_metal_c.wav"],
	"coin_break": ["res://audio/sfx_clash_coin_break_a.wav", "res://audio/sfx_clash_coin_break_b.wav", "res://audio/sfx_clash_coin_break_c.wav"],
	"strike": ["res://audio/sfx_hit_slash_a.wav", "res://audio/sfx_hit_slash_b.wav", "res://audio/sfx_hit_slash_c.wav", "res://audio/sfx_hit_flesh_a.wav", "res://audio/sfx_hit_flesh_b.wav", "res://audio/sfx_hit_flesh_c.wav"],
	"guard": ["res://audio/sfx_guard_block_a.wav", "res://audio/sfx_guard_block_b.wav", "res://audio/sfx_guard_block_c.wav"],
	"cast": ["res://audio/sfx_skill_cast_a.wav", "res://audio/sfx_skill_cast_b.wav", "res://audio/sfx_skill_cast_c.wav"],
	"card_place": ["res://audio/sfx_card_place_a.wav", "res://audio/sfx_card_place_b.wav", "res://audio/sfx_card_place_c.wav"],
	"victory": ["res://audio/sfx_victory_a.wav", "res://audio/sfx_victory_b.wav", "res://audio/sfx_victory_c.wav"],
	"defeat": ["res://audio/sfx_defeat_a.wav", "res://audio/sfx_defeat_b.wav", "res://audio/sfx_defeat_c.wav"],
	"break": ["res://audio/sfx_clash_coin_break_a.wav", "res://audio/sfx_clash_coin_break_b.wav", "res://audio/sfx_clash_coin_break_c.wav"],
}

var player: AudioStreamPlayer
var _players: Array[AudioStreamPlayer] = []
var _next_player := 0
var samples: Dictionary = {}
var wav_samples: Dictionary = {}
var _last_variant: Dictionary = {}
var _rng := RandomNumberGenerator.new()
var enabled := true

func _ready() -> void:
	_rng.randomize()
	for i in 8:
		var p := AudioStreamPlayer.new()
		p.volume_db = -10.0
		add_child(p)
		_players.append(p)
	player = _players[0]
	for kind in WAV_POOLS.keys():
		var loaded: Array[AudioStream] = []
		for path in WAV_POOLS[kind]:
			if ResourceLoader.exists(path):
				var stream := load(path) as AudioStream
				if stream != null:
					loaded.append(stream)
		if not loaded.is_empty():
			wav_samples[kind] = loaded
	for kind in ["select", "clash", "strike", "guard", "victory", "defeat", "break"]:
		samples[kind] = _make_sound(kind)

func play_sound(kind: String) -> void:
	if not enabled:
		return
	if wav_samples.has(kind):
		var pool: Array = wav_samples[kind]
		var idx := _rng.randi_range(0, pool.size() - 1)
		if pool.size() > 1 and _last_variant.get(kind, -1) == idx:
			idx = (idx + 1 + _rng.randi_range(0, pool.size() - 2)) % pool.size()
		_last_variant[kind] = idx
		var p := _players[_next_player]
		_next_player = (_next_player + 1) % _players.size()
		p.stream = pool[idx]
		p.volume_db = -16.0 if kind == "hover" else (-11.0 if kind in ["select", "click", "card_place"] else -8.5)
		p.pitch_scale = _rng.randf_range(0.95, 1.05) if kind not in ["victory", "defeat"] else 1.0
		p.play()
		return
	if not samples.has(kind):
		return
	player.stream = samples[kind]
	player.volume_db = -18.0
	player.pitch_scale = 1.0
	player.play()

func _make_sound(kind: String) -> AudioStreamWAV:
	var length := 0.16
	if kind == "victory" or kind == "defeat":
		length = 0.9
	elif kind == "break":
		length = 0.35
	var frequency := 520.0
	if kind == "clash": frequency = 980.0
	if kind == "strike": frequency = 120.0
	if kind == "guard": frequency = 430.0
	if kind == "break": frequency = 340.0
	var sample_rate := 22050
	var data := PackedByteArray()
	data.resize(int(sample_rate * length) * 2)
	var noise_rng := RandomNumberGenerator.new()
	noise_rng.seed = 412
	for i in int(data.size() / 2):
		var t := float(i) / sample_rate
		var envelope := exp(-t * (28.0 if length < 0.5 else 4.5)) * minf(t * 700.0, 1.0)
		var wave := sin(TAU * frequency * t)
		if kind == "clash":
			wave = wave * 0.35 + sin(TAU * frequency * 1.47 * t) * 0.3 + noise_rng.randf_range(-0.35, 0.35)
		elif kind == "break":
			wave = sin(TAU * (frequency * t - 140.0 * t * t)) * 0.45 + noise_rng.randf_range(-0.65, 0.65) * 0.55
		elif kind == "strike":
			wave = sin(TAU * (frequency * t - 55.0 * t * t)) * 0.6 + noise_rng.randf_range(-0.3, 0.3)
		elif kind == "victory":
			var note: float = [440.0, 554.37, 659.25][mini(2, int(t * 5.0))]
			wave = sin(TAU * note * t) * 0.5 + sin(TAU * note * 2 * t) * 0.15
		elif kind == "defeat":
			wave = sin(TAU * (220 * t - 70 * t * t)) * 0.5
		data.encode_s16(i * 2, int(clampf(wave * envelope, -1.0, 1.0) * 20000))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = sample_rate
	stream.data = data
	return stream
