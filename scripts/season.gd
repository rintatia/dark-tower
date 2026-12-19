class_name Season
extends RefCounted
## Real-world calendar events. The Winter Festival (Christmas) runs from
## 1 December to 6 January on the player's own device clock.

## -1 = follow the calendar, 0 = force off, 1 = force on (tests/screens).
static var force: int = -1

static func festive() -> bool:
	if force >= 0:
		return force == 1
	var d := Time.get_date_dict_from_system()
	var m := int(d["month"])
	var day := int(d["day"])
	return m == 12 or (m == 1 and day <= 6)

## The festival year a gift belongs to (Jan 1-6 counts as the December before).
static func festival_year() -> int:
	var d := Time.get_date_dict_from_system()
	return int(d["year"]) - (1 if int(d["month"]) == 1 else 0)

static func is_christmas_day() -> bool:
	var d := Time.get_date_dict_from_system()
	return int(d["month"]) == 12 and (int(d["day"]) == 24 or int(d["day"]) == 25)

## New Year part of the festival: 31 December to 6 January (fireworks).
static var force_new_year: int = -1

static func new_year() -> bool:
	if force_new_year >= 0:
		return force_new_year == 1
	var d := Time.get_date_dict_from_system()
	return (int(d["month"]) == 12 and int(d["day"]) == 31) or (int(d["month"]) == 1 and int(d["day"]) <= 6)

## The year being welcomed.
static func new_year_number() -> int:
	var d := Time.get_date_dict_from_system()
	return int(d["year"]) + (1 if int(d["month"]) == 12 else 0)
