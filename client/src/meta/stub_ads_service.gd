class_name StubAdsService
extends AdsService
## Dev / test adapter: answers at once with a configurable outcome. Replace with AdMob in M5
## (docs/tech/ads-spike.md).

var outcome: String = REWARDED
var available: bool = true
var requests: Array[String] = []


func is_available(_kind: String) -> bool:
	return available


func request_rewarded(kind: String, on_done: Callable) -> void:
	requests.append(kind)
	_finish(kind, outcome if available else OFFLINE, on_done)
