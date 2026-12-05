class_name LivesService
extends RefCounted
## Golden Khinkali (owner Q14/Q35/Q36, economy.json `lives` + `ads.free_life`).
## State = `lives` + `regen_anchor_ts`; regeneration is computed on read from timestamps, so the
## timer runs while the app is closed. All times are unix seconds passed in by the caller.
##
## Clock rules (docs/tech/meta-layer.md):
## - Backwards: while lives < max, an anchor in the future (`anchor > now`) is re-anchored to
##   `now`: the partial interval is lost and no life is gained. A backwards clock never grants
##   anything and never freezes the timer for more than one interval (bug 009).
## - Forwards: cannot be detected offline (accepted limitation); it can at most refill to max.
## - At max there is no timer; the timer starts at the moment a life is lost from max.

const SECONDS_PER_DAY := 86400

var max_lives: int
var regen_s: int
var ad_lives: int
var ad_only_below_max: bool
var ad_daily_cap: int
var ad_cap_local_day: bool
## The device's UTC offset for the "local calendar day" of the ad cap (set by Meta from the
## Clock before each ad call; 0 = UTC). Never used by the regen timer.
var utc_offset_s: int = 0

var lives: int
## Start of the current regen interval; meaningful only while lives < max.
var regen_anchor_ts: int = 0
## Day number the ad counter belongs to ((unix + offset) / 86400), and the count for that day.
var ad_day: int = -1
var ad_count: int = 0


func _init(cfg: EconomyConfig) -> void:
	max_lives = cfg.lives_max
	regen_s = cfg.regen_seconds()
	ad_lives = cfg.ad_life_amount
	ad_only_below_max = cfg.ad_life_only_below_max
	ad_daily_cap = cfg.ad_life_daily_cap
	ad_cap_local_day = cfg.ad_life_cap_period == EconomyConfig.PERIOD_LOCAL
	lives = max_lives


func to_dict() -> Dictionary:
	return {"lives": lives, "regen_anchor_ts": regen_anchor_ts, "ad_day": ad_day, "ad_count": ad_count}


## Defensive: clamps every value, so a hand-edited save can never exceed max.
func load_dict(d: Dictionary) -> void:
	lives = clampi(SafeRead.get_int(d, "lives", max_lives), 0, max_lives)
	regen_anchor_ts = maxi(0, SafeRead.get_int(d, "regen_anchor_ts", 0))
	ad_day = SafeRead.get_int(d, "ad_day", -1)
	ad_count = maxi(0, SafeRead.get_int(d, "ad_count", 0))


## Applies the regeneration earned up to `now` (call before reading or changing lives).
## Returns the number of lives gained.
func refresh(now: int) -> int:
	if lives >= max_lives:
		lives = max_lives
		return 0
	if regen_anchor_ts > now:   # the clock moved backwards: re-anchor, nothing is gained
		regen_anchor_ts = now
	var elapsed := now - regen_anchor_ts
	if elapsed < regen_s:
		return 0
	@warning_ignore("integer_division")
	var gained := mini(elapsed / regen_s, max_lives - lives)
	lives += gained
	regen_anchor_ts += gained * regen_s
	if lives >= max_lives:
		lives = max_lives
		regen_anchor_ts = now
	return gained


## Lives at `now` without changing state (an anchor in the future counts as `now`: nothing gained).
func lives_at(now: int) -> int:
	if lives >= max_lives:
		return max_lives
	var elapsed := now - mini(regen_anchor_ts, now)
	if elapsed < regen_s:
		return lives
	@warning_ignore("integer_division")
	return mini(max_lives, lives + elapsed / regen_s)


func is_full(now: int) -> bool:
	return lives_at(now) >= max_lives


## 0 at max. A clock moved backwards re-anchors (refresh), so the wait is at most one interval.
func seconds_to_next_life(now: int) -> int:
	refresh(now)
	if lives >= max_lives:
		return 0
	var elapsed := now - regen_anchor_ts
	return regen_s - (elapsed % regen_s)


func can_start_round(now: int) -> bool:
	return lives_at(now) >= 1


## A fail (owner Q14/Q35: every failed round from round 1). Returns false if there was none.
func lose_life(now: int) -> bool:
	refresh(now)
	if lives <= 0:
		return false
	if lives >= max_lives:
		regen_anchor_ts = now
	lives -= 1
	return true


## The ad counter for `now`'s day (local calendar day by default). A clock or time zone moved
## back to an earlier day keeps the stored day and its count (no reset); only a later day resets it.
func ads_used_today(now: int) -> int:
	return ad_count if _day(now) <= ad_day else 0


func can_add_life_from_ad(now: int) -> bool:
	if ad_only_below_max and is_full(now):
		return false
	if ad_daily_cap != EconomyConfig.NO_CAP and ads_used_today(now) >= ad_daily_cap:
		return false
	return true


## +ad_lives after a rewarded ad (only below max, under the daily cap). Partial regen progress
## is kept. Returns false (and changes nothing) when not allowed.
func add_life_from_ad(now: int) -> bool:
	refresh(now)
	if not can_add_life_from_ad(now):
		return false
	var day := _day(now)
	if day > ad_day:
		ad_day = day
		ad_count = 0
	ad_count += 1
	lives = mini(max_lives, lives + ad_lives)
	if lives >= max_lives:
		regen_anchor_ts = now
	return true


func _day(now: int) -> int:
	var t := now + (utc_offset_s if ad_cap_local_day else 0)
	@warning_ignore("integer_division")
	return t / SECONDS_PER_DAY if t >= 0 else -1
