extends Node

const SAMPLE_RATE = 22050

var players = {}


func _ready():
    if DisplayServer.get_name() == "headless":
        return
    _add_player("fusion", _make_tone(600.0, 900.0, 0.12))
    _add_player("damage", _make_tone(220.0, 80.0, 0.22))
    _add_player("powerup", _make_tone(500.0, 1000.0, 0.25))
    _add_player("switch", _make_tone(350.0, 500.0, 0.08))


func _add_player(effect_name, stream):
    var player = AudioStreamPlayer.new()
    player.stream = stream
    player.volume_db = -10.0
    add_child(player)
    players[effect_name] = player


func play(effect_name):
    if players.has(effect_name):
        players[effect_name].play()


func _exit_tree():
    for player in players.values():
        player.stop()
        player.stream = null
    players.clear()


func _make_tone(start_frequency, end_frequency, duration):
    var stream = AudioStreamWAV.new()
    stream.format = AudioStreamWAV.FORMAT_16_BITS
    stream.mix_rate = SAMPLE_RATE
    stream.stereo = false
    var sample_count = int(SAMPLE_RATE * duration)
    var data = PackedByteArray()
    data.resize(sample_count * 2)
    var phase = 0.0
    for i in range(sample_count):
        var progress = float(i) / sample_count
        var frequency = lerp(start_frequency, end_frequency, progress)
        phase += TAU * frequency / SAMPLE_RATE
        var envelope = minf(1.0, minf(progress * 20.0, (1.0 - progress) * 20.0))
        var sample = sin(phase) * envelope * 0.35
        data.encode_s16(i * 2, int(sample * 32767.0))
    stream.data = data
    return stream
