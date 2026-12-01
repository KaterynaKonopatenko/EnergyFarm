extends Node
## Game time: starts at current Kyiv date and time,
## x1 = real time, speed buttons make days go faster.

const SECONDS_PER_HOUR := 3600.0
const SECONDS_PER_DAY := 86400
const ALLOWED_SPEEDS := [1.0, 2.0, 5.0, 10.0, 600.0]

var time_scale := 1.0
var start_day_unix := 0
var game_hours := 0.0

func _ready() -> void:
	var utc := Time.get_unix_time_from_system()
	var now := int(utc) + kyiv_offset(int(utc))
	start_day_unix = now - now % SECONDS_PER_DAY
	game_hours = (now - start_day_unix) / SECONDS_PER_HOUR

func _process(delta: float) -> void:
	game_hours += delta * time_scale / SECONDS_PER_HOUR

func set_speed(new_speed: float) -> void:
	if new_speed in ALLOWED_SPEEDS:
		time_scale = new_speed

func get_date() -> Dictionary:
	var sec := int(game_hours * SECONDS_PER_HOUR)
	return Time.get_date_dict_from_unix_time(
		start_day_unix + sec)

func get_time_text() -> String:
	var hour := int(game_hours) % 24
	var minute := int(fmod(game_hours, 1.0) * 60.0)
	return "%02d:%02d" % [hour, minute]

func get_date_text() -> String:
	var d := get_date()
	return "%02d.%02d.%04d" % [d.day, d.month, d.year]

func kyiv_offset(utc: int) -> int:
	var d := Time.get_date_dict_from_unix_time(utc)
	var y: int = d.year
	if utc >= last_sunday(y, 3) and utc < last_sunday(y, 10):
		return 3 * 3600
	return 2 * 3600

func last_sunday(year: int, month: int) -> int:
	var t := Time.get_unix_time_from_datetime_dict({
		"year": year, "month": month, "day": 31,
		"hour": 1, "minute": 0, "second": 0})
	var wd: int = Time.get_date_dict_from_unix_time(t).weekday
	return t - wd * SECONDS_PER_DAY
