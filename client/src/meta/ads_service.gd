class_name AdsService
extends RefCounted
## Rewarded-ads interface (TECHNICAL_PLAN §5). The real AdMob adapter arrives in M5; until then
## StubAdsService. Adapters only show ads and report the outcome: the eligibility rules
## (once per round, below max, daily cap) are enforced by Meta, and no adapter ever reads or
## changes the assist (R-327).

signal ad_finished(kind: String, outcome: String)

const KIND_EXTRA_MOVES := "extra_moves"
const KIND_FREE_LIFE := "free_life"
const KINDS: Array[String] = [KIND_EXTRA_MOVES, KIND_FREE_LIFE]

const REWARDED := "rewarded"
const DECLINED := "declined"
const FAILED := "failed"
const OFFLINE := "offline"


## Is an ad ready to show (fill, network)? The UI hides the offer when false.
func is_available(_kind: String) -> bool:
	return false


## Shows a rewarded ad; calls `on_done.call(kind, outcome)` exactly once and emits ad_finished.
## The base class has no network: it reports OFFLINE.
func request_rewarded(kind: String, on_done: Callable) -> void:
	_finish(kind, OFFLINE, on_done)


func _finish(kind: String, outcome: String, on_done: Callable) -> void:
	if on_done.is_valid():
		on_done.call(kind, outcome)
	ad_finished.emit(kind, outcome)
