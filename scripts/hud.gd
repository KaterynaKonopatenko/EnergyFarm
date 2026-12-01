extends CanvasLayer
## Updates HUD labels and wires up HUD buttons

@onready var energy_label: Label = $VBoxContainer/EnergyLabel
@onready var money_label: Label = $VBoxContainer/MoneyLabel
@onready var clock_label: Label = $VBoxContainer/ClockLabel
@onready var price_label: Label = $VBoxContainer/PriceLabel
@onready var speed_buttons: HBoxContainer = $VBoxContainer/SpeedButtons
@onready var sell_button: Button = $VBoxContainer/SellButton
@onready var buy_button: Button = $VBoxContainer/BuyPanelButton
@onready var station_label: Label = $VBoxContainer/StationLabel

const MODE_TEXT := {
	"charge" : "заряд",
	"sell" : "продаж",
	"idle" : "живлення споживачів",
}

func _ready() -> void:
	sell_button.pressed.connect(Market.sell_all)
	buy_button.pressed.connect(Economy.buy_solar_panel)
	for speed in GameClock.ALLOWED_SPEEDS:
		var button := Button.new()
		button.text = "x" + str(int(speed))
		button.pressed.connect(GameClock.set_speed.bind(speed))
		speed_buttons.add_child(button)

func _process(_delta: float) -> void:
	var speed := int(GameClock.time_scale)
	var time_text := GameClock.get_time_text()
	var price := Market.get_price()
	var kwh := Economy.energy_kwh
	energy_label.text = "Енергія: %.1f кВт·год, панелей: %d" % [kwh,Economy.solar_panels]
	money_label.text = "Монети: %.0f WIN" % Economy.money
	var date_text := GameClock.get_date_text()
	clock_label.text = "%s  %s (x%d)" % [
		date_text, time_text, speed]
	price_label.text = "Ціна: %.0f WIN/МВт·год" % price
	var mode: String = MODE_TEXT[Station.mode]
	station_label.text = "АКБ: %.0f кВт·год, %s" % [
		Station.soc_kwh, mode]
	station_label.text += ", за день: %+.0f WIN" % [
		Station.day_result]
