extends Node
## Player resources: stored energy (kWh) and money (WIN) owned stations

const START_MONEY := 100000.0
const SOLAR_PANEL_PRICE := 5000.0

var energy_kwh := 0.0
var money := START_MONEY
var solar_panels := 1

func buy_solar_panel() -> void:
	if money < SOLAR_PANEL_PRICE:
		return
	money -= SOLAR_PANEL_PRICE
	solar_panels += 1
