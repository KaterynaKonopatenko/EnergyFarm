extends Node
## Win to Win "Dona": battery 6 MWh, solar 1 MW, two consumers.
## Two charge and two sell windows per day (see README 4.7).

const CAPACITY_KWH := 6000.0
const GRID_KW := 920.0
const CHARGE_EFF := 0.95
const DELIVERY := 3.16
const SELL_SHARE := 0.98
const SALES_LEVY := 0.01
const MIN_SPREAD := 0.5
const WINDOWS := [[0, 8], [8, 24]]

const DONA_PRICE := 14.0
const DONA_KWH_DAY := 1000.0
const DONA_START := 8
const DONA_END := 17
const C2_PRICE := 11.0
const C2_KW := [71, 70, 68, 68, 65, 63, 54, 70,
	84, 87, 86, 87, 82, 83, 84, 88,
	84, 77, 60, 68, 73, 72, 73, 73]

const SUN_FIRST_HOUR := 7
const SUN_SHAPE := [90, 260, 400, 490, 520,
	490, 400, 260, 90]
const SUN_KWH_DAY := [1000, 1800, 3000, 4200,
	5200, 6000, 6000, 5300, 3800, 2300, 1200, 800]

var soc_kwh := 0.0
var plan: Array[String] = []
var mode := "idle"
var day_result := 0.0
var last_hour := -1
var last_day := -1

func _process(_delta: float) -> void:
	var total := int(GameClock.game_hours)
	if total == last_hour:
		return
	last_hour = total
	var day := int(total / 24.0)
	if day != last_day:
		last_day = day
		make_plan()
		day_result = 0.0
	run_hour(total % 24)

func price(h: int) -> float:
	return Market.get_price_at(h) / 1000.0

func is_profitable(cheap: int, dear: int) -> bool:
	var earn := price(dear) * SELL_SHARE
	earn *= (1.0 - SALES_LEVY) * CHARGE_EFF
	var pay := price(cheap) + DELIVERY
	return earn - pay > MIN_SPREAD

func make_plan() -> void:
	plan.resize(24)
	plan.fill("idle")
	for w in WINDOWS:
		var hours := range(w[0], w[1])
		hours.sort_custom(
			func(a, b): return price(a) < price(b))
		var i := 0
		var j := hours.size() - 1
		while i < j and is_profitable(hours[i], hours[j]):
			plan[hours[i]] = "charge"
			plan[hours[j]] = "sell"
			i += 1
			j -= 1

func dona_kw(h: int) -> float:
	var weekday: int = GameClock.get_date().weekday
	if weekday == 0 or weekday == 6:
		return 0.0
	if h < DONA_START or h >= DONA_END:
		return 0.0
	return DONA_KWH_DAY / (DONA_END - DONA_START)

func sun_kw(h: int) -> float:
	var i := h - SUN_FIRST_HOUR
	if i < 0 or i >= SUN_SHAPE.size():
		return 0.0
	var month: int = GameClock.get_date().month
	return SUN_KWH_DAY[month - 1] * SUN_SHAPE[i] / 3000.0

func keep_for_sell(h: int) -> bool:
	for w in WINDOWS:
		if h >= w[0] and h < w[1]:
			return plan.slice(h + 1, w[1]).has("sell")
	return false

func can_buy_kwh(h: int) -> float:
	var money := maxf(Economy.money, 0.0)
	return money / (price(h) + DELIVERY)

func run_hour(h: int) -> void:
	var need: float = dona_kw(h) + C2_KW[h]
	var net := sun_kw(h) - need
	var space := (CAPACITY_KWH - soc_kwh) / CHARGE_EFF
	var grid := 0.0
	mode = plan[h]
	if mode == "charge":
		var into := minf(space, GRID_KW + net)
		into = minf(into, can_buy_kwh(h) + net)
		into = maxf(into, 0.0)
		soc_kwh += into * CHARGE_EFF
		grid = into - net
	elif mode == "sell":
		var out := minf(soc_kwh, GRID_KW - net)
		soc_kwh -= out
		grid = -(out + net)
	elif net >= 0.0:
		var into := minf(space, net)
		soc_kwh += into * CHARGE_EFF
		grid = into - net
	else:
		var out := 0.0
		if not keep_for_sell(h):
			out = minf(soc_kwh, -net)
		soc_kwh -= out
		grid = -(out + net)
	grid = maxf(grid, -GRID_KW)
	pay_hour(h, grid)

func pay_hour(h: int, grid: float) -> void:
	var p := price(h)
	var cash: float = dona_kw(h) * DONA_PRICE
	cash += C2_KW[h] * C2_PRICE
	if grid > 0.0:
		cash -= grid * (p + DELIVERY)
	else:
		cash -= grid * p * SELL_SHARE * (1.0 - SALES_LEVY)
	Economy.money += cash
	day_result += cash
