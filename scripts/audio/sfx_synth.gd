class_name SfxSynth
extends RefCounted
## Generates tiny placeholder sounds in code so the game has real audio feedback
## before any audio assets exist. Replace with AudioStream files in assets/audio/sfx/ later.


## A short pitched "blip" sweeping from freq_start to freq_end with a soft decay envelope.
static func blip(freq_start: float, freq_end: float, duration: float, volume: float = 0.5,
		mix_rate: int = 22050) -> AudioStreamWAV:
	var sample_count: int = maxi(1, int(duration * mix_rate))
	var data: PackedByteArray = PackedByteArray()
	data.resize(sample_count * 2)
	var phase: float = 0.0
	var attack_samples: float = mix_rate * 0.004
	for i: int in sample_count:
		var t: float = float(i) / float(sample_count)
		var freq: float = lerpf(freq_start, freq_end, t)
		phase += TAU * freq / float(mix_rate)
		var envelope: float = (1.0 - t) * (1.0 - t) * minf(1.0, float(i) / attack_samples)
		var sample: float = sin(phase) * 0.75 + sin(phase * 2.0) * 0.18
		var value: int = int(clampf(sample * envelope * volume, -1.0, 1.0) * 32767.0)
		data.encode_s16(i * 2, value)

	var stream: AudioStreamWAV = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = mix_rate
	stream.stereo = false
	stream.data = data
	return stream
