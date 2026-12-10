extends Node
class_name GameClock

signal time_changed(data: Dictionary)

const MINUTES_PER_DAY: int = 1440
const DAYS_PER_MONTH: int = 30
const MONTHS_PER_YEAR: int = 12

const WEEKDAYS: Array[String] = [
	"Saturday", "Sunday", "Monday", "Tuesday",
	"Wednesday", "Thursday", "Friday"
]

const MONTH_NAMES: Array[String] = [
	"January", "February", "March", "April",
	"May", "June", "July", "August",
	"September", "October", "November", "December"
]

var day: int = 1
var month: int = 1
var year: int = 1

var minute_of_day: int = 8 * 60
var _minute_accumulator: float = 0.0


func _ready() -> void:
	_emit_time()


func _process(delta: float) -> void:
	_minute_accumulator += delta

	var minutes_to_advance: int = int(floor(_minute_accumulator))

	if minutes_to_advance > 0:
		_minute_accumulator -= float(minutes_to_advance)
		advance_minutes(minutes_to_advance)


func advance_minutes(amount: int) -> void:
	if amount <= 0:
		return

	minute_of_day += amount

	while minute_of_day >= MINUTES_PER_DAY:
		minute_of_day -= MINUTES_PER_DAY
		_advance_day()

	_emit_time()


## Skips whole days (keeps the time of day). Used by the menu so seasons can be inspected without waiting hours.
func advance_days(count: int) -> void:
	if count <= 0:
		return

	_minute_accumulator = 0.0
	advance_minutes(count * MINUTES_PER_DAY)


## Skips to the first day of the next season (keeps the time of day).
func advance_to_next_season() -> void:
	var start_season: String = _season_for_month(month)
	var guard: int = 0

	while _season_for_month(month) == start_season and guard < 400:
		_advance_day()
		guard += 1

	_minute_accumulator = 0.0
	_emit_time()


func sleep_until_morning(target_hour: int = 6) -> void:
	var target_minutes: int = clampi(target_hour, 5, 10) * 60
	var amount: int

	if minute_of_day < target_minutes:
		amount = target_minutes - minute_of_day
	else:
		amount = MINUTES_PER_DAY - minute_of_day + target_minutes

	_minute_accumulator = 0.0
	advance_minutes(amount)


func _advance_day() -> void:
	day += 1

	if day > DAYS_PER_MONTH:
		day = 1
		month += 1

		if month > MONTHS_PER_YEAR:
			month = 1
			year += 1


func get_calendar_data() -> Dictionary:
	var total_days: int = (
		((year - 1) * MONTHS_PER_YEAR * DAYS_PER_MONTH)
		+ ((month - 1) * DAYS_PER_MONTH)
		+ day - 1
	)

	var weekday_index: int = total_days % WEEKDAYS.size()

	var hour: int = int(minute_of_day / 60)
	var minute: int = minute_of_day % 60

	return {
		"hour": hour,
		"minute": minute,
		"time_text": "%02d:%02d" % [hour, minute],

		"day": day,
		"month": month,
		"year": year,

		"weekday": WEEKDAYS[weekday_index],
		"month_name": MONTH_NAMES[month - 1],

		"date_text": "%s, %d %s, Year %d" % [
			WEEKDAYS[weekday_index],
			day,
			MONTH_NAMES[month - 1],
			year
		],

		"season": _season_for_month(month),
		"is_weekend": weekday_index == 0 or weekday_index == 6,
		"events": _events_for_date(month, day)
	}


func _season_for_month(value: int) -> String:
	match value:
		3, 4, 5:
			return "Spring"
		6, 7, 8:
			return "Summer"
		9, 10, 11:
			return "Autumn"
		_:
			return "Winter"


func _events_for_date(month_value: int, day_value: int) -> Array[String]:
	var events: Array[String] = []

	if month_value == 1 and day_value == 1:
		events.append("New Year Festival")

	elif month_value == 3 and day_value == 20:
		events.append("Spring Festival")

	elif month_value == 6 and day_value == 1:
		events.append("Summer Vacation Begins")

	elif month_value == 9 and day_value == 1:
		events.append("School Year Begins")

	elif month_value == 10 and day_value == 15:
		events.append("Autumn Fair")

	elif month_value == 12 and day_value == 20:
		events.append("Winter Festival")

	return events


func _emit_time() -> void:
	time_changed.emit(get_calendar_data())
