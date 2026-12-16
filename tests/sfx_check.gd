extends SceneTree
## Comprueba los sonidos sintetizados: duración, pico y volumen medio de cada uno.
## Con --export=CARPETA guarda cada sonido como .wav para escucharlo.
##   godot --headless --path . -s res://tests/sfx_check.gd -- --export=C:/ruta

const SfxScript = preload("res://scripts/audio/sfx.gd")


func _initialize() -> void:
	var sfx = SfxScript.new()
	root.add_child(sfx)
	if sfx._streams.is_empty():
		sfx._build_all()
	var export_dir := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--export="):
			export_dir = a.substr(9)
	var bad := 0
	for sound in sfx._streams:
		var w: AudioStreamWAV = sfx._streams[sound]
		var data = w.data
		var n = data.size() / 2
		var peak := 0.0
		var sum := 0.0
		var clipped := 0
		for i in n:
			var v = absf(data.decode_s16(i * 2) / 32000.0)
			peak = maxf(peak, v)
			sum += v * v
			if v >= 0.999:
				clipped += 1
		var rms = sqrt(sum / maxf(1, n))
		var flag = ""
		if peak < 0.05:
			flag = "  <-- muy bajo"
			bad += 1
		elif clipped > n * 0.01:
			flag = "  <-- satura"
			bad += 1
		print("%-11s %.2fs  pico %.2f  rms %.3f%s" % [sound, float(n) / w.mix_rate, peak, rms, flag])
		if export_dir != "":
			w.save_to_wav("%s/%s.wav" % [export_dir, sound])
	print("sonidos: %d, con problemas: %d" % [sfx._streams.size(), bad])
	quit()
