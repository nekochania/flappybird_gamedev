extends RefCounted
## Хранит активность по коротким интервалам всей записи. При сравнении тактов
## крайние интервалы входят в среднее пропорционально времени пересечения.

var activity := PackedFloat32Array()
var bucket_duration := 0.1

func strongest_maneuver_bar(first_bar: float, bar_duration: float) -> int:
	if bucket_duration * activity.size() < first_bar + 2.0 * bar_duration:
		return -1
	var first := _mean_activity(first_bar, bar_duration)
	var second := _mean_activity(first_bar + bar_duration, bar_duration)
	# Порог сочетает минимальную разницу на тихих участках и относительную
	# на громких. При близких значениях маршрут продолжает чередование.
	if absf(first - second) < maxf(0.035, maxf(first, second) * 0.13):
		return -1
	return 0 if first > second else 1

func _mean_activity(start: float, duration: float) -> float:
	var first_bucket := floori(start / bucket_duration)
	var last_bucket := mini(activity.size() - 1, ceili((start + duration) / bucket_duration) - 1)
	var weighted_sum := 0.0
	for index in range(first_bucket, last_bucket + 1):
		var lower := maxf(start, index * bucket_duration)
		var upper := minf(start + duration, (index + 1) * bucket_duration)
		weighted_sum += activity[index] * (upper - lower)
	return weighted_sum / duration
