class_name LunarAudio
extends Node

const MIX_RATE: float = 22050.0
const ENGINE_FREQUENCY: float = 60.0
const BREATH_RATE: float = 0.25
const STEP_DURATION: float = 0.10
var engine: AudioStreamPlayer
var breath: AudioStreamPlayer
var steps: AudioStreamPlayer
var throttle: float = 0.0
var walking_mode: bool = false
var engine_phase: float = 0.0
var breath_phase: float = 0.0
var filtered_noise: float = 0.0
var step_frames: int = 0

func _ready() -> void:
    engine = _make_player()
    breath = _make_player()
    steps = _make_player()

func _make_player() -> AudioStreamPlayer:
    var player: AudioStreamPlayer = AudioStreamPlayer.new()
    var stream: AudioStreamGenerator = AudioStreamGenerator.new()
    stream.mix_rate = MIX_RATE
    stream.buffer_length = 0.2
    player.stream = stream
    add_child(player)
    player.play()
    return player

func _process(_delta: float) -> void:
    var playback: AudioStreamGeneratorPlayback = engine.get_stream_playback() as AudioStreamGeneratorPlayback
    if playback:
        for i: int in playback.get_frames_available():
            var sample: float = sin(engine_phase * TAU) * 0.18 * throttle if not walking_mode else 0.0
            playback.push_frame(Vector2(sample, sample))
            engine_phase = fposmod(engine_phase + (ENGINE_FREQUENCY + throttle * 20.0) / MIX_RATE, 1.0)
    playback = breath.get_stream_playback() as AudioStreamGeneratorPlayback
    if playback:
        for i: int in playback.get_frames_available():
            filtered_noise = lerpf(filtered_noise, randf_range(-1.0, 1.0), 0.03)
            var envelope: float = (sin(breath_phase * TAU) + 1.0) * 0.5
            var sample: float = filtered_noise * envelope * 0.18 if walking_mode else 0.0
            playback.push_frame(Vector2(sample, sample))
            breath_phase = fposmod(breath_phase + BREATH_RATE / MIX_RATE, 1.0)
    playback = steps.get_stream_playback() as AudioStreamGeneratorPlayback
    if playback:
        for i: int in playback.get_frames_available():
            var sample: float = 0.0
            if step_frames > 0:
                sample = randf_range(-0.1, 0.1) * float(step_frames) / (STEP_DURATION * MIX_RATE)
                step_frames -= 1
            playback.push_frame(Vector2(sample, sample))

func play_step(_position: Vector3) -> void:
    step_frames = int(STEP_DURATION * MIX_RATE)
