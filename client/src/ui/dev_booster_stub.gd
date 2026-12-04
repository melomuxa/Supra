class_name DevBoosterStub
extends RefCounted
## DEV-ONLY STUB of the booster inventory. The real inventory (grants, saving) is the meta
## layer's job in M3 (economy.md, R-150: the rules logic does not know about it).
## Until then every level starts with DEV_COUNT of each booster. Replace, do not tune.

const DEV_COUNT := 2
const IDS: Array[String] = [Match3Game.BOOSTER_WHIP, Match3Game.BOOSTER_WIND]

var _counts: Dictionary = {}


func reset() -> void:
	for id in IDS:
		_counts[id] = DEV_COUNT


func count(id: String) -> int:
	return int(_counts.get(id, 0))


## Spends one after the logic accepted the booster (booster_used).
func spend(id: String) -> void:
	_counts[id] = maxi(0, count(id) - 1)
