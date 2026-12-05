class_name Clock
extends RefCounted
## Wall clock for the meta layer (lives regen, ad day key). Unix seconds (UTC), so time zones
## and DST never matter. Injectable: tests and the QA time tool use FakeClock.


func now_unix() -> int:
	return int(Time.get_unix_time_from_system())


## The device's current offset from UTC in seconds (DST included). Only the daily ad cap's
## "local calendar day" uses it; timers never do.
func utc_offset_s() -> int:
	return int(Time.get_time_zone_from_system().get("bias", 0)) * 60
