extends Node
## Efectos de sonido sintetizados por código (no necesita archivos de audio).
## Se generan una vez al arrancar y se reproducen con Sfx.play("nombre").
## Cuando haya sonidos definitivos, basta con cargar un .wav/.ogg en _streams[nombre].

const RATE := 22050
const VOICES := 12

var enabled := true
var volume_db := -4.0
var _streams: Dictionary = {}
var _players: Array = []
var _next := 0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.seed = 1234
	for i in VOICES:
		var p = AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	_build_all()


func _exit_tree() -> void:
	_streams.clear()


## Reproduce un sonido. pitch_var añade variación aleatoria para que no suene repetitivo.
func play(sound: String, pitch_var := 0.06, vol := 0.0) -> void:
	if not enabled or not _streams.has(sound):
		return
	var p: AudioStreamPlayer = null
	for i in VOICES:
		var cand: AudioStreamPlayer = _players[(_next + i) % VOICES]
		if not cand.playing:
			p = cand
			_next = (_next + i + 1) % VOICES
			break
	if p == null:
		p = _players[_next]
		_next = (_next + 1) % VOICES
	p.stream = _streams[sound]
	p.volume_db = volume_db + vol
	p.pitch_scale = 1.0 + _rng.randf_range(-pitch_var, pitch_var)   # su propio azar: no toca el de la partida
	p.play()


func has(sound: String) -> bool:
	return _streams.has(sound)


# --- Recetas -------------------------------------------------------------------

func _build_all() -> void:
	# Interfaz
	_add("click", _tone(0.05, 900, 700, "sine", 0.35, 0.002, 2.0))
	_add("hover", _tone(0.03, 1300, 1300, "sine", 0.12, 0.002, 2.0))
	_add("error", _mix([_tone(0.09, 220, 200, "square", 0.18, 0.003, 1.0), _tone(0.09, 160, 150, "square", 0.18, 0.003, 1.0)], [0.0, 0.09]))
	_add("coin", _mix([_metal(0.25, 2400.0, 0.3), _metal(0.35, 3100.0, 0.25)], [0.0, 0.06]))
	_add("pick", _mix([_tone(0.12, 660, 660, "tri", 0.3, 0.003, 2.0), _tone(0.18, 990, 990, "tri", 0.3, 0.003, 2.0)], [0.0, 0.07]))
	_add("turn", _bell(0.7, 440.0, 0.3))
	_add("enemy_turn", _bell(0.6, 220.0, 0.28))

	# Golpes
	_add("hit", _mix([_tone(0.16, 160, 50, "sine", 0.9, 0.001, 2.5), _noise(0.09, 3000, 600, 0.6, 0.001, 2.0)], [0.0, 0.0]))
	_add("crit", _mix([_tone(0.22, 200, 45, "sine", 1.0, 0.001, 2.0), _noise(0.14, 6000, 900, 0.7, 0.001, 2.0),
		_metal(0.35, 1850.0, 0.25)], [0.0, 0.0, 0.0]))
	_add("slash", _mix([_noise(0.16, 9000, 2500, 0.5, 0.01, 1.5, 1800), _metal(0.3, 2600.0, 0.18)], [0.0, 0.03]))
	_add("heavy", _mix([_tone(0.3, 110, 35, "sine", 1.0, 0.002, 1.6), _noise(0.25, 1500, 200, 0.8, 0.002, 1.5)], [0.0, 0.0]))
	_add("bite", _mix([_noise(0.08, 4000, 1500, 0.6, 0.001, 2.0), _tone(0.12, 140, 70, "saw", 0.35, 0.005, 1.5)], [0.0, 0.02]))
	_add("swing", _noise(0.2, 600, 4000, 0.35, 0.08, 1.2, 300))
	_add("throw", _noise(0.12, 2000, 7000, 0.3, 0.02, 1.5, 1200))
	_add("miss", _noise(0.22, 3500, 800, 0.25, 0.05, 1.2, 600))

	# Jutsus por elemento
	_add("cast", _tone(0.25, 300, 900, "sine", 0.25, 0.02, 1.2, 9.0, 0.02))
	_add("fuego", _mix([_noise(0.5, 900, 300, 0.7, 0.03, 1.2), _crackle(0.5, 0.012, 0.5)], [0.0, 0.0]))
	_add("viento", _noise(0.5, 400, 3000, 0.5, 0.15, 1.0, 250))
	_add("rayo", _mix([_crackle(0.35, 0.06, 0.8), _noise(0.3, 8000, 2000, 0.4, 0.001, 2.5, 2000),
		_tone(0.3, 120, 60, "square", 0.25, 0.001, 2.0)], [0.0, 0.0, 0.0]))
	_add("tierra", _mix([_tone(0.5, 70, 40, "saw", 0.5, 0.01, 1.5), _noise(0.5, 500, 120, 0.8, 0.01, 1.3)], [0.0, 0.0]))
	_add("agua", _bubbles(0.45, 0.6))
	_add("sombra", _mix([_tone(0.6, 220, 110, "saw", 0.22, 0.05, 1.3, 5.0, 0.03), _tone(0.6, 233, 116, "saw", 0.22, 0.05, 1.3)], [0.0, 0.0]))
	_add("neutral", _noise(0.18, 1500, 5000, 0.3, 0.02, 1.5, 800))

	# Estados y efectos
	_add("heal", _mix([_bell(0.5, 784.0, 0.22), _bell(0.5, 988.0, 0.22), _bell(0.6, 1175.0, 0.22)], [0.0, 0.08, 0.16]))
	_add("chakra", _mix([_tone(0.35, 300, 1200, "sine", 0.3, 0.02, 1.0, 12.0, 0.01), _tone(0.35, 600, 2400, "sine", 0.1, 0.02, 1.0)], [0.0, 0.0]))
	_add("guard", _metal(0.5, 620.0, 0.4))
	_add("debuff", _mix([_tone(0.14, 500, 380, "tri", 0.28, 0.003, 1.5), _tone(0.2, 360, 250, "tri", 0.28, 0.003, 1.5)], [0.0, 0.1]))
	_add("burn", _mix([_noise(0.25, 1200, 400, 0.4, 0.01, 1.5), _crackle(0.25, 0.02, 0.35)], [0.0, 0.0]))
	_add("bleed", _mix([_tone(0.12, 260, 120, "sine", 0.4, 0.004, 2.0), _noise(0.1, 900, 300, 0.3, 0.004, 2.0)], [0.0, 0.0]))
	_add("stun", _tone(0.5, 880, 660, "sine", 0.3, 0.005, 1.0, 14.0, 0.08))
	_add("death", _mix([_noise(0.7, 2500, 150, 0.6, 0.005, 1.2), _tone(0.6, 300, 60, "saw", 0.3, 0.005, 1.2)], [0.0, 0.0]))
	_add("summon", _mix([_noise(0.6, 200, 2500, 0.5, 0.2, 0.8, 150), _tone(0.6, 80, 160, "saw", 0.3, 0.2, 0.8)], [0.0, 0.0]))
	_add("enrage", _mix([_tone(0.9, 90, 70, "saw", 0.55, 0.05, 1.0, 7.0, 0.06), _tone(0.9, 135, 100, "saw", 0.35, 0.05, 1.0, 6.0, 0.06),
		_noise(0.9, 900, 300, 0.5, 0.05, 1.0)], [0.0, 0.0, 0.0]))

	# Resultado
	_add("victory", _mix([_tone(0.18, 523, 523, "square", 0.18, 0.005, 1.2), _tone(0.18, 659, 659, "square", 0.18, 0.005, 1.2),
		_tone(0.18, 784, 784, "square", 0.18, 0.005, 1.2), _tone(0.6, 1047, 1047, "square", 0.2, 0.005, 1.5),
		_bell(0.9, 1047.0, 0.25)], [0.0, 0.13, 0.26, 0.39, 0.39]))
	_add("defeat", _mix([_tone(0.35, 392, 380, "tri", 0.3, 0.01, 1.0), _tone(0.35, 311, 300, "tri", 0.3, 0.01, 1.0),
		_tone(0.9, 262, 240, "tri", 0.32, 0.01, 1.3)], [0.0, 0.3, 0.6]))


# --- Generadores ---------------------------------------------------------------

## Tono con barrido de frecuencia f0→f1, envolvente ataque + caída y vibrato opcional.
func _tone(dur: float, f0: float, f1: float, wave: String, vol: float, attack: float, decay_pow: float,
		vib_hz := 0.0, vib_depth := 0.0) -> PackedFloat32Array:
	var n = int(dur * RATE)
	var out = PackedFloat32Array()
	out.resize(n)
	var phase := 0.0
	for i in n:
		var x = float(i) / n
		var f = f0 * pow(f1 / f0, x)
		if vib_hz > 0.0:
			f *= 1.0 + sin(TAU * vib_hz * i / RATE) * vib_depth
		phase = fmod(phase + f / RATE, 1.0)
		var s := 0.0
		match wave:
			"sine":
				s = sin(TAU * phase)
			"square":
				s = 1.0 if phase < 0.5 else -1.0
			"saw":
				s = phase * 2.0 - 1.0
			"tri":
				s = 1.0 - 4.0 * absf(phase - 0.5)
		out[i] = s * vol * _env(i, n, attack, decay_pow)
	return out


## Ruido filtrado: paso bajo que barre de lp0 a lp1 Hz; hp opcional quita graves.
func _noise(dur: float, lp0: float, lp1: float, vol: float, attack: float, decay_pow: float, hp := 0.0) -> PackedFloat32Array:
	var n = int(dur * RATE)
	var out = PackedFloat32Array()
	out.resize(n)
	var y := 0.0
	var low := 0.0
	var a_hp = 1.0 - exp(-TAU * hp / RATE) if hp > 0.0 else 0.0
	for i in n:
		var x = float(i) / n
		var fc = lerpf(lp0, lp1, x)
		var a = 1.0 - exp(-TAU * fc / RATE)
		y += a * (_rng.randf_range(-1.0, 1.0) - y)
		var s = y
		if hp > 0.0:
			low += a_hp * (y - low)
			s = y - low
		out[i] = s * vol * 1.6 * _env(i, n, attack, decay_pow)
	return out


## Chasquidos aleatorios (fuego, electricidad).
func _crackle(dur: float, density: float, vol: float) -> PackedFloat32Array:
	var n = int(dur * RATE)
	var out = PackedFloat32Array()
	out.resize(n)
	var amp := 0.0
	var sgn := 1.0
	for i in n:
		if _rng.randf() < density * 0.1:
			amp = _rng.randf_range(0.4, 1.0)
			sgn = -sgn
		amp *= 0.93
		out[i] = amp * sgn * vol * _env(i, n, 0.002, 1.0)
	return out


## Burbujas: pequeños barridos ascendentes (agua).
func _bubbles(dur: float, vol: float) -> PackedFloat32Array:
	var n = int(dur * RATE)
	var out = PackedFloat32Array()
	out.resize(n)
	var count = 7
	for b in count:
		var start = int(_rng.randf_range(0.0, 0.7) * n)
		var blen = int(RATE * _rng.randf_range(0.04, 0.08))
		var f0 = _rng.randf_range(300.0, 700.0)
		var phase := 0.0
		for i in blen:
			if start + i >= n:
				break
			var x = float(i) / blen
			phase += f0 * (1.0 + x * 1.5) / RATE
			out[start + i] += sin(TAU * phase) * vol * 0.5 * sin(PI * x)
	var y := 0.0
	for i in n:
		y += 0.08 * (_rng.randf_range(-1.0, 1.0) - y)
		out[i] += y * 0.5 * vol * _env(i, n, 0.05, 1.5)
	return out


## Campana: suma de parciales que decaen.
func _bell(dur: float, f: float, vol: float) -> PackedFloat32Array:
	return _partials(dur, f, [1.0, 2.0, 3.0, 4.2], [1.0, 0.5, 0.25, 0.15], vol)


## Sonido metálico (choque de acero): parciales inarmónicos.
func _metal(dur: float, f: float, vol: float) -> PackedFloat32Array:
	return _partials(dur, f, [1.0, 1.47, 2.09, 2.56, 3.91], [1.0, 0.7, 0.5, 0.35, 0.2], vol)


func _partials(dur: float, f: float, ratios: Array, amps: Array, vol: float) -> PackedFloat32Array:
	var n = int(dur * RATE)
	var out = PackedFloat32Array()
	out.resize(n)
	for k in ratios.size():
		var fk = f * ratios[k]
		var ak = amps[k] * vol / ratios.size() * 2.0
		for i in n:
			var x = float(i) / n
			out[i] += sin(TAU * fk * i / RATE) * ak * pow(1.0 - x, 2.0 + k)
	for i in mini(n, 40):
		out[i] *= float(i) / 40.0
	return out


## Mezcla varias capas, cada una con su desfase en segundos.
func _mix(layers: Array, offsets: Array) -> PackedFloat32Array:
	var total := 0
	for i in layers.size():
		total = maxi(total, int(offsets[i] * RATE) + layers[i].size())
	var out = PackedFloat32Array()
	out.resize(total)
	for i in layers.size():
		var off = int(offsets[i] * RATE)
		var l: PackedFloat32Array = layers[i]
		for j in l.size():
			out[off + j] += l[j]
	return out


func _env(i: int, n: int, attack: float, decay_pow: float) -> float:
	var a = int(attack * RATE)
	if i < a:
		return float(i) / a
	var x = float(i - a) / maxf(1.0, n - a)
	return pow(1.0 - x, decay_pow)


func _add(sound: String, samples: PackedFloat32Array) -> void:
	# Normaliza para no saturar cuando las capas se suman por encima del máximo.
	var peak := 0.0
	for v in samples:
		peak = maxf(peak, absf(v))
	if peak > 0.9:
		var k = 0.9 / peak
		for i in samples.size():
			samples[i] *= k
	var bytes = PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		bytes.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
	var w = AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = bytes
	_streams[sound] = w
