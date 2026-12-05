class_name FakeClock
extends Clock
## Settable clock for tests and the QA time injection (INT-F cases).

var t: int = 0
var offset_s: int = 0


func _init(start: int = 0) -> void:
	t = start


func now_unix() -> int:
	return t


func utc_offset_s() -> int:
	return offset_s


func advance(seconds: int) -> void:
	t += seconds


func set_time(unix: int) -> void:
	t = unix
