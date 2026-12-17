extends RefCounted
## Оценивает темп по повторяемости атак, а первую долю по их положению внутри периода.
## Результат включает динамику даже тогда, когда надёжный ритм найти не удалось.

const Dynamics := preload("res://scripts/game/track_dynamics.gd")

const HOP_SECONDS := 0.01
const TEMPO_SECONDS := 50.0
const HOPS_PER_BUCKET := 10
const MIN_BPM := 60.0
const MAX_BPM := 180.0
# При шаге 10 мс интервал между ударами для 60–180 BPM составляет 100–33 шага.
const MIN_LAG := 33
const MAX_LAG := 100

# Эмпирические веса детектора. В басах обычно заметнее бочка, а широкая полоса
# позволяет услышать атаки и без баса. Для маршрута всплеск важнее ровного фона.
const BASS_WEIGHT := 0.65
const FULL_WEIGHT := 0.35
const LEVEL_WEIGHT := 0.28
const ATTACK_WEIGHT := 1.65

const MIN_PEAK := 0.055
const MEAN_GATE := 1.25
const PEAK_GATE := 0.055
const DOUBLE_PERIOD_WEIGHT := 0.30
const PENALTY_PER_HOP := 0.0015
const MIN_SCORE := 0.12
const CONFIDENT_SCORE := 0.30
const MATCH_RADIUS_HOPS := 5
const MATCH_THRESHOLD := 0.045
const GRID_THRESHOLD := 0.04
const LEADING_EDGE_THRESHOLD := 0.035

class Result:
	var bpm := 0.0
	var first_beat_seconds := 0.0
	var tentative := false
	var dynamics: Dynamics

	func has_grid() -> bool:
		return bpm > 0.0

class Features:
	const STRIDE := 4
	const BASS_CUTOFF_HZ := 150.0
	const LOG_GAIN := 256.0

	var energy := PackedFloat32Array()
	var bass_energy := PackedFloat32Array()
	var hop_seconds: float
	var _hop_frames: int
	var _coeff: float
	var _low_pass := 0.0
	var _full_sum := 0.0
	var _low_sum := 0.0
	var _in_hop := 0

	func _init(sample_rate_hz: float) -> void:
		_hop_frames = roundi(sample_rate_hz * HOP_SECONDS)
		hop_seconds = float(_hop_frames) / sample_rate_hz
		# Коэффициент однополюсного фильтра рассчитан для каждого четвёртого
		# аудиокадра. Состояние фильтра и неполное окно переживают границы блоков.
		_coeff = 1.0 - exp(-TAU * BASS_CUTOFF_HZ / (sample_rate_hz / STRIDE))

	func append_pcm(frames: PackedVector2Array) -> void:
		for index in range(0, frames.size(), STRIDE):
			var frame := frames[index]
			var mono := (frame.x + frame.y) * 0.5
			_low_pass += (mono - _low_pass) * _coeff
			_full_sum += (absf(frame.x) + absf(frame.y)) * 0.5
			_low_sum += absf(_low_pass)
			_in_hop += STRIDE
			if _in_hop >= _hop_frames:
				# Логарифм сжимает динамический диапазон. Усиление подобрано для суммы
				# по прореженным отсчётам, делённой на длину окна в исходных кадрах.
				energy.append(log(1.0 + _full_sum / _in_hop * LOG_GAIN))
				bass_energy.append(log(1.0 + _low_sum / _in_hop * LOG_GAIN))
				_in_hop -= _hop_frames
				_full_sum = 0.0
				_low_sum = 0.0

func analyze(features: Features) -> Result:
	var result := Result.new()
	var onsets := _measure_onsets(features.energy, features.bass_energy)
	result.dynamics = _build_dynamics(features.energy, onsets, features.hop_seconds)
	# Для выбора маршрутов нужна вся песня. Дорогой поиск периода ограничен
	# первыми 50 секундами и меняет только копию массива атак.
	var tempo_hops := mini(onsets.size(), int(TEMPO_SECONDS / features.hop_seconds))
	_estimate(onsets.slice(0, tempo_hops), features.hop_seconds, result)
	return result

func _measure_onsets(energy: PackedFloat32Array, bass: PackedFloat32Array) -> PackedFloat32Array:
	var onsets := PackedFloat32Array()
	onsets.resize(energy.size())
	for i in range(2, energy.size()):
		# Берём только рост за два окна (около 20 мс), чтобы затухание звука
		# не стало вторым ложным ударом.
		var low_rise := maxf(0.0, bass[i] - bass[i - 2])
		var full_rise := maxf(0.0, energy[i] - energy[i - 2])
		onsets[i] = low_rise * BASS_WEIGHT + full_rise * FULL_WEIGHT
	return onsets

func _build_dynamics(energy: PackedFloat32Array, onsets: PackedFloat32Array, hop_seconds: float) -> Dynamics:
	var result := Dynamics.new()
	result.bucket_duration = hop_seconds * HOPS_PER_BUCKET
	var sum := 0.0
	for i in energy.size():
		sum += LEVEL_WEIGHT * energy[i] + ATTACK_WEIGHT * onsets[i]
		if (i + 1) % HOPS_PER_BUCKET == 0:
			result.activity.append(sum / HOPS_PER_BUCKET)
			sum = 0.0
	return result

func _estimate(onsets: PackedFloat32Array, hop_seconds: float, result: Result) -> void:
	if onsets.size() < MAX_LAG * 4:
		return
	var peak := 0.0
	for rise in onsets:
		peak = maxf(peak, rise)
	if peak < MIN_PEAK:
		return
	var average := 0.0
	for rise in onsets:
		average += rise
	average /= onsets.size()
	# В тихом фрагменте нижнюю границу даёт доля пика, в плотном — средний фон.
	var threshold := maxf(average * MEAN_GATE, peak * PEAK_GATE)
	for i in onsets.size():
		onsets[i] = maxf(0.0, onsets[i] - threshold)

	var scores := PackedFloat32Array()
	scores.resize(MAX_LAG + 2)
	var best_lag := MIN_LAG
	for lag in range(MIN_LAG - 1, MAX_LAG + 2):
		# Нормированная корреляция сравнивает атаки с их сдвинутой копией.
		# Учитываем также каждый второй удар, а небольшой штраф за длинный
		# период снижает вероятность принять за темп его половину.
		var score := _correlation(onsets, lag)
		scores[lag] = (score + DOUBLE_PERIOD_WEIGHT * _correlation(onsets, lag * 2)) * (1.0 - PENALTY_PER_HOP * lag)
		if lag >= MIN_LAG and lag <= MAX_LAG and scores[lag] > scores[best_lag]:
			best_lag = lag
	if scores[best_lag] < MIN_SCORE:
		return
	var before := scores[best_lag - 1]
	var after := scores[best_lag + 1]
	# Вершина параболы через максимум и двух соседей даёт долю шага.
	# При почти плоской вершине деление на малую кривизну ненадёжно.
	var curvature := before - 2.0 * scores[best_lag] + after
	var adjustment := clampf(0.5 * (before - after) / curvature, -0.5, 0.5) if curvature < -0.00001 else 0.0
	var period_hops := best_lag + adjustment
	var first_hop := _find_grid_start(onsets, period_hops)
	if first_hop < 0:
		return
	period_hops = _refine_period(onsets, first_hop, period_hops)
	result.bpm = clampf(60.0 / (period_hops * hop_seconds), MIN_BPM, MAX_BPM)
	result.first_beat_seconds = first_hop * hop_seconds
	result.tentative = scores[best_lag] < CONFIDENT_SCORE

# Подгоняем прямую «номер доли → позиция атаки» методом наименьших квадратов.
# Её наклон уточняет период. Даже малая ошибка BPM уводит сетку к концу песни.
func _refine_period(onsets: PackedFloat32Array, first_hop: int, estimate: float) -> float:
	var count := 0.0
	var sum_index := 0.0
	var sum_frame := 0.0
	var sum_index_sq := 0.0
	var sum_product := 0.0
	var period_hops := estimate
	var origin := float(first_hop)
	for beat in range(ceili((onsets.size() - first_hop) / estimate)):
		var expected := roundi(origin + beat * period_hops)
		var matched := -1
		var strongest := MATCH_THRESHOLD
		for i in range(maxi(0, expected - MATCH_RADIUS_HOPS), mini(onsets.size(), expected + MATCH_RADIUS_HOPS + 1)):
			if onsets[i] > strongest:
				matched = i
				strongest = onsets[i]
		if matched < 0:
			continue
		count += 1.0
		sum_index += beat
		sum_frame += matched
		sum_index_sq += beat * beat
		sum_product += beat * matched
		if count >= 5.0:
			var fitted := (count * sum_product - sum_index * sum_frame) / (count * sum_index_sq - sum_index * sum_index)
			if absf(fitted - estimate) < 1.5:
				period_hops = fitted
				origin = (sum_frame - period_hops * sum_index) / count
	return period_hops

func _correlation(onsets: PackedFloat32Array, lag: int) -> float:
	var dot_product := 0.0
	var left_power := 0.0
	var right_power := 0.0
	for i in range(lag, onsets.size()):
		var left := onsets[i - lag]
		var right := onsets[i]
		dot_product += left * right
		left_power += left * left
		right_power += right * right
	return dot_product / maxf(sqrt(left_power * right_power), 0.00001)

# Для каждой фазы суммируем соседние пики через один период. Начало ищем
# по переднему фронту с подтверждением на одной из двух следующих долей.
func _find_grid_start(onsets: PackedFloat32Array, period_hops: float) -> int:
	var phase_score := 0.0
	var phase := 0
	for candidate in roundi(period_hops):
		var score := 0.0
		var point := float(candidate)
		while point < onsets.size() - 3:
			score += _local_peak(onsets, roundi(point))
			point += period_hops
		if score > phase_score:
			phase_score = score
			phase = candidate
	var beat := float(phase)
	while beat + period_hops * 2.0 < onsets.size():
		var index := roundi(beat)
		if _local_peak(onsets, index) > GRID_THRESHOLD and (
			_local_peak(onsets, roundi(beat + period_hops)) > GRID_THRESHOLD
			or _local_peak(onsets, roundi(beat + period_hops * 2.0)) > GRID_THRESHOLD
		):
			for i in range(maxi(0, index - 4), mini(onsets.size(), index + 4)):
				if onsets[i] > LEADING_EDGE_THRESHOLD:
					return i
		beat += period_hops
	return -1

func _local_peak(onsets: PackedFloat32Array, center: int) -> float:
	var result := 0.0
	for i in range(maxi(0, center - 3), mini(onsets.size(), center + 4)):
		result = maxf(result, onsets[i])
	return result
