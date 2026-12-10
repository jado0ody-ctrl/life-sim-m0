class_name WeatherModel
extends RefCounted
## Deterministic weather. The same calendar date and time block always gives the same weather, so skipping days
## or loading a saved game never needs a stored random state. What can fall depends on the season (snow: winter only).

const CLEAR := "Clear"
const CLOUDY := "Cloudy"
const RAIN := "Rain"
const SNOW := "Snow"
const BLOCK_HOURS := 8

# Cumulative limits per season: roll < first = Clear, roll < second = Cloudy, otherwise precipitation.
const LIMITS := {
	"Spring": [0.45, 0.75],
	"Summer": [0.70, 0.96],
	"Autumn": [0.40, 0.72],
	"Winter": [0.35, 0.65],
}


static func weather_for(year: int, month: int, day: int, hour: int, season: String) -> String:
	var block: int = floori(float(hour) / float(BLOCK_HOURS))
	var h: int = hash("%d-%d-%d-%d" % [year, month, day, block])
	var roll: float = float(absi(h) % 1000) / 1000.0
	var limits: Array = LIMITS.get(season, LIMITS["Spring"])
	if roll < float(limits[0]):
		return CLEAR
	if roll < float(limits[1]):
		return CLOUDY
	if season == "Winter":
		return SNOW
	return RAIN


static func is_precipitation(weather: String) -> bool:
	return weather == RAIN or weather == SNOW
