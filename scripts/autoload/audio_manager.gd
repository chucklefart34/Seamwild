extends Node
## Audio buses, pooled SFX playback, crossfading music, and named UI sounds.
## Buses: Master -> Music, Master -> SFX. Created at runtime if the project has no bus layout.

const BUS_MASTER: StringName = &"Master"
const BUS_MUSIC: StringName = &"Music"
const BUS_SFX: StringName = &"SFX"
const SFX_POOL_SIZE: int = 10

var _sfx_players: Array[AudioStreamPlayer] = []
var _next_sfx: int = 0
var _music_a: AudioStreamPlayer
var _music_b: AudioStreamPlayer
var _active_music: AudioStreamPlayer
var _music_tween: Tween
var _ui_sounds: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_bus(BUS_MUSIC)
	_ensure_bus(BUS_SFX)

	for i: int in SFX_POOL_SIZE:
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		player.bus = BUS_SFX
		add_child(player)
		_sfx_players.append(player)

	_music_a = _make_music_player()
	_music_b = _make_music_player()
	_active_music = _music_a

	# Placeholder UI sounds (see SfxSynth). Override with register_ui_sound().
	_ui_sounds = {
		&"tap": SfxSynth.blip(900.0, 700.0, 0.06, 0.35),
		&"confirm": SfxSynth.blip(620.0, 1180.0, 0.14, 0.4),
		&"back": SfxSynth.blip(720.0, 430.0, 0.10, 0.35),
		&"error": SfxSynth.blip(230.0, 170.0, 0.18, 0.45),
		&"select": SfxSynth.blip(520.0, 780.0, 0.08, 0.35),
	}

	_apply_all_volumes()
	EventBus.settings_changed.connect(_on_settings_changed)


func register_ui_sound(id: StringName, stream: AudioStream) -> void:
	_ui_sounds[id] = stream


func play_ui(id: StringName) -> void:
	var stream: AudioStream = _ui_sounds.get(id)
	if stream == null:
		push_warning("AudioManager: unknown UI sound '%s'" % id)
		return
	play_sfx(stream, 0.04)


## Plays a one-shot on the SFX bus using a round-robin pool.
func play_sfx(stream: AudioStream, pitch_variance: float = 0.0, volume_db: float = 0.0) -> void:
	if stream == null:
		return
	var player: AudioStreamPlayer = _sfx_players[_next_sfx]
	_next_sfx = (_next_sfx + 1) % _sfx_players.size()
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = 1.0 + randf_range(-pitch_variance, pitch_variance)
	player.play()


## Crossfades to a new music track. Passing the currently playing stream does nothing.
func play_music(stream: AudioStream, fade_seconds: float = 1.0) -> void:
	if stream == null:
		stop_music(fade_seconds)
		return
	if _active_music.playing and _active_music.stream == stream:
		return
	var outgoing: AudioStreamPlayer = _active_music
	var incoming: AudioStreamPlayer = _music_b if _active_music == _music_a else _music_a
	_active_music = incoming
	incoming.stream = stream
	incoming.volume_db = -60.0
	incoming.play()
	if _music_tween:
		_music_tween.kill()
	_music_tween = create_tween().set_parallel(true)
	_music_tween.tween_property(incoming, "volume_db", 0.0, fade_seconds)
	if outgoing.playing:
		_music_tween.tween_property(outgoing, "volume_db", -60.0, fade_seconds)
		_music_tween.chain().tween_callback(outgoing.stop)


func stop_music(fade_seconds: float = 1.0) -> void:
	if not _active_music.playing:
		return
	if _music_tween:
		_music_tween.kill()
	var player: AudioStreamPlayer = _active_music
	_music_tween = create_tween()
	_music_tween.tween_property(player, "volume_db", -60.0, fade_seconds)
	_music_tween.tween_callback(player.stop)


func _make_music_player() -> AudioStreamPlayer:
	var player: AudioStreamPlayer = AudioStreamPlayer.new()
	player.bus = BUS_MUSIC
	add_child(player)
	return player


func _ensure_bus(bus_name: StringName) -> void:
	if AudioServer.get_bus_index(bus_name) != -1:
		return
	AudioServer.add_bus()
	var index: int = AudioServer.bus_count - 1
	AudioServer.set_bus_name(index, bus_name)
	AudioServer.set_bus_send(index, BUS_MASTER)


func _set_bus_linear(bus_name: StringName, linear: float) -> void:
	var index: int = AudioServer.get_bus_index(bus_name)
	if index == -1:
		return
	AudioServer.set_bus_mute(index, linear <= 0.001)
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(linear, 0.001)))


func _apply_all_volumes() -> void:
	_set_bus_linear(BUS_MASTER, SettingsManager.get_float("master_volume"))
	_set_bus_linear(BUS_MUSIC, SettingsManager.get_float("music_volume"))
	_set_bus_linear(BUS_SFX, SettingsManager.get_float("sfx_volume"))


func _on_settings_changed(key: String, _value: Variant) -> void:
	if key.ends_with("_volume"):
		_apply_all_volumes()
