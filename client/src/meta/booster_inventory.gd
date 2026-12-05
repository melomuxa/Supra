class_name BoosterInventory
extends RefCounted
## Chokha Whip / Mountain Wind counts (earned only, owner Q23; economy.json `boosters`).
## Grants are one-time per scope: "true" = once ever, "per_city" / "per_region" = once per id.
## Over the cap the extra is lost (economy.md §2); grant() reports how much was lost so the UI
## can say so. Replaces src/ui/dev_booster_stub.gd in wave B.

const IDS: Array[String] = [Match3Game.BOOSTER_WHIP, Match3Game.BOOSTER_WIND]

var cap: int
var grants: Dictionary
var counts: Dictionary = {}
## Claimed grant keys: "tutorial_whip", "city_first_complete:kakheti.sagarejo", ...
var claimed: Array[String] = []


func _init(cfg: EconomyConfig) -> void:
	cap = cfg.booster_cap
	grants = cfg.grants
	for id in IDS:
		counts[id] = 0


func count(id: String) -> int:
	return int(counts.get(id, 0))


## Spends one; false when there is none (the UI must not offer it then).
func consume(id: String) -> bool:
	if count(id) <= 0:
		return false
	counts[id] = count(id) - 1
	return true


func claim_key(grant_key: String, scope_id: String = "") -> String:
	var g: Dictionary = grants.get(grant_key, {})
	if g.get("once", "true") == "true" or scope_id == "":
		return grant_key
	return "%s:%s" % [grant_key, scope_id]


func is_claimed(grant_key: String, scope_id: String = "") -> bool:
	return claimed.has(claim_key(grant_key, scope_id))


## Applies a grant once. `scope_id` = "region.city" for per_city, the region id for per_region.
## Returns {} when unknown or already claimed, else {"key", "added": {id: n}, "lost": {id: n}}.
func grant(grant_key: String, scope_id: String = "") -> Dictionary:
	if not grants.has(grant_key):
		return {}
	var key := claim_key(grant_key, scope_id)
	if claimed.has(key):
		return {}
	claimed.append(key)
	var added := {}
	var lost := {}
	for id in IDS:
		var n := SafeRead.get_int(grants[grant_key], id)
		var room := maxi(0, cap - count(id))
		added[id] = mini(n, room)
		lost[id] = n - int(added[id])
		counts[id] = count(id) + int(added[id])
	return {"key": key, "added": added, "lost": lost}


func to_dict() -> Dictionary:
	return {"counts": counts.duplicate(), "claimed": Array(claimed)}


func load_dict(d: Dictionary) -> void:
	var c := SafeRead.to_dict(d.get("counts"))
	for id in IDS:
		counts[id] = clampi(SafeRead.get_int(c, id), 0, cap)
	claimed = []
	var cl: Variant = d.get("claimed", [])
	if typeof(cl) == TYPE_ARRAY:
		for k in cl:
			if typeof(k) == TYPE_STRING:
				claimed.append(k)
