extends Node
## Day-ahead market (WIN/MWh). Real RDN price
## one year before the game date

const CSV_PATH := "res://data/prices/rdn.csv"

var prices := {}

func _ready() -> void:
	var f := FileAccess.open(CSV_PATH,FileAccess.READ)
	if f == null:
		push_error("Cannot open " + CSV_PATH)
		return
	f.get_line()
	while not f.eof_reached():
		var row := f.get_line().split(",")
		if row.size() == 2 :
			prices[row[0]] = row[1].to_float()
		
func get_price() -> float:
	var hour := int(GameClock.game_hours) % 24
	return get_price_at(hour)
	
func get_price_at(hour: int) -> float:
	var d := GameClock.get_date()
	var day: int = d.day
	if d.month == 2 and day == 29:
		day = 28
	for back in [1, 2, 0]:
		var key := "%04d-%02d-%02dT%02d:00" % [
			d.year - back, d.month, day, hour]
		if prices.has(key):
			return prices[key]
	return 0.0
	
func sell_all() -> void:
	var mwh := Economy.energy_kwh/1000.0
	Economy.money += mwh * get_price()
	Economy.energy_kwh = 0.0
	
