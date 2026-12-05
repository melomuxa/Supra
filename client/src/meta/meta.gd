class_name Meta
extends RefCounted
## The meta layer facade (docs/tech/meta-layer.md): owns the clock, the save, lives, progress,
## attempts, settings, ads and boosters. Every state change is written in one atomic save.
## Not an autoload yet: wave B wires it into the UI.

signal lives_changed(lives: int)
signal progress_changed
signal boosters_changed
signal save_failed(reason: String)

const GRANT_CITY := "city_first_complete"
const GRANT_REGION := "region_first_complete"
const GRANT_TUTORIAL_PREFIX := "tutorial_"
## `start_attempt` refused because the last save failed (and a retry failed too): the UI shows a
## message instead of starting a round whose fail could be dodged by a kill (X3).
const ERR_SAVE_FAILED := "save_failed"
## `resume_attempt` result when the stored attempt was dropped as a free quit.
const STATUS_DROPPED_UPDATED := "dropped_updated"
const STATUS_DROPPED_TOO_LONG := "dropped_too_long"

var clock: Clock
var save_service: SaveService
var economy: EconomyConfig
var rules: RulesConfig
var lives: LivesService
var progress: ProgressState
var attempts: AttemptService
var settings: SettingsState
var ads: AdsService
var boosters: BoosterInventory
## SaveService status of the last load (the UI shows a message for fresh_corrupt / newer_version).
var load_status: String = ""
## False after a failed write until a later write succeeds. While false, start_attempt is refused.
var last_save_ok: bool = true
var _ad_pending: bool = false
var _ad_token: int = 0


## Production / test entry: data files from res://data, the save at `path`.
static func load_from(path: String = SaveService.DEFAULT_PATH, p_clock: Clock = null,
		p_ads: AdsService = null) -> Meta:
	return create(path, p_clock if p_clock != null else Clock.new(), EconomyConfig.load_default(),
			DataLoader.load_rules(),
			ProgressState.journey_from_regions(DataLoader.read_json(DataLoader.REGIONS_PATH)), p_ads)


## Everything injected (tests with tweaked economy numbers or a small journey).
static func create(path: String, p_clock: Clock, p_economy: EconomyConfig, p_rules: RulesConfig,
		journey: Array[Dictionary], p_ads: AdsService = null) -> Meta:
	var m := Meta.new()
	m.clock = p_clock
	m.economy = p_economy
	m.rules = p_rules
	m.save_service = SaveService.new(path)
	m.ads = p_ads if p_ads != null else StubAdsService.new()
	m.lives = LivesService.new(p_economy)
	m.progress = ProgressState.new(journey)
	m.attempts = AttemptService.new(m.progress, m.lives)
	m.settings = SettingsState.new()
	m.boosters = BoosterInventory.new(p_economy)
	if p_rules.ad_extra_moves != p_economy.ad_extra_moves:
		push_warning("rules.json ad_extra_moves (%d) != economy.json ads.extra_moves.moves (%d)"
				% [p_rules.ad_extra_moves, p_economy.ad_extra_moves])
	p_economy.adopt_rules(p_rules)   # the core's value (rules.json) wins
	m._apply(m.save_service.load_doc())
	m.load_status = m.save_service.last_status
	m._sync_ad_offset()
	return m


func now() -> int:
	return clock.now_unix()


# ------------------------------------------------------------------ save

func to_doc() -> Dictionary:
	var doc := {"save_version": SaveService.SAVE_VERSION, "saved_at": now(),
			"lives": lives.to_dict(), "progress": progress.to_dict(), "settings": settings.to_dict(),
			"boosters": boosters.to_dict(), "attempt_log": attempts.attempt_log.duplicate(true)}
	var a := attempts.to_dict()
	doc["attempt"] = a if not a.is_empty() else null
	return doc


func save() -> bool:
	last_save_ok = save_service.write(to_doc())
	if not last_save_ok:
		save_failed.emit(save_service.last_error)
	return last_save_ok


func _apply(doc: Dictionary) -> void:
	if doc.is_empty():
		return
	lives.load_dict(doc["lives"])
	progress.load_dict(doc["progress"])
	settings.load_dict(doc["settings"])
	boosters.load_dict(doc["boosters"])
	attempts.load_dict(doc.get("attempt"), doc.get("attempt_log", []))


# ----------------------------------------------------------------- lives

func lives_now() -> int:
	if lives.refresh(now()) > 0:
		lives_changed.emit(lives.lives)
	return lives.lives


func seconds_to_next_life() -> int:
	return lives.seconds_to_next_life(now())


func can_start_round() -> bool:
	return lives.can_start_round(now())


# -------------------------------------------------------------- attempts

## The frozen plan for the next attempt at `lv` (R-321, R-324).
func plan_attempt(lv: LevelData) -> Dictionary:
	return AssistPolicy.plan(lv, progress.fail_streak(lv.id), settings.assist_enabled, rules)


## Starts an attempt; {} when refused (no Khinkali, level locked, or an attempt is open), or
## {"error": ERR_SAVE_FAILED} while saving does not work (one retry is made first).
## The returned dict carries the plan: start the core with `run_seed` and `moves`.
func start_attempt(lv: LevelData) -> Dictionary:
	if not last_save_ok and not save():
		return {"error": ERR_SAVE_FAILED}
	if not progress.is_unlocked(lv.id):
		return {}
	var plan := plan_attempt(lv)
	plan["data_hash"] = DataFingerprint.of(lv, rules)
	return attempts.start(lv.id, plan, now())


## After every accepted core command (autosave per turn). A whip / wind spends the booster in
## the same atomic save. Returns false if refused.
func record_command(cmd: Dictionary) -> bool:
	if not attempts.record_command(cmd):
		return false
	var kind := str(cmd.get("cmd", ""))
	if kind == AttemptService.CMD_WHIP or kind == AttemptService.CMD_WIND:
		var id := Match3Game.BOOSTER_WHIP if kind == AttemptService.CMD_WHIP else Match3Game.BOOSTER_WIND
		if not boosters.consume(id):
			push_warning("booster %s used with an empty inventory" % id)
		boosters_changed.emit()
	save()
	return true


func level_lost() -> void:
	attempts.mark_lost()
	save()


func leave_fail_screen() -> Dictionary:
	var entry := attempts.leave_fail_screen(now())
	if not entry.is_empty():
		_after_fail()
	return entry


func quit_attempt() -> Dictionary:
	var r := attempts.quit(now())
	if r["charged"]:
		_after_fail()
	else:
		save()
	return r


## Returns {"log", "progress", "grants": [BoosterInventory.grant() results]}.
func win_attempt(score: int, stars: int) -> Dictionary:
	var r := attempts.win(score, stars)
	if r.is_empty():
		return {}
	var grants: Array[Dictionary] = []
	var p: Dictionary = r["progress"]
	if p["city_completed"] != "":
		_add_grant(grants, boosters.grant(GRANT_CITY, p["city_completed"]))
	if p["region_completed"] != "":
		_add_grant(grants, boosters.grant(GRANT_REGION, p["region_completed"]))
	r["grants"] = grants
	save()
	progress_changed.emit()
	if not grants.is_empty():
		boosters_changed.emit()
	return r


## The stored mid-level attempt after a cold start, or {}. Pass the level loaded for
## `level_id` so the data fingerprint is checked: a level or rules change since the attempt was
## stored drops it as a free quit and returns {"status": STATUS_DROPPED_UPDATED} (show a message).
## A stored list over the command cap was dropped on load: {"status": STATUS_DROPPED_TOO_LONG}.
## Without `lv` the fingerprint is not checked.
func resume_attempt(lv: LevelData = null) -> Dictionary:
	if attempts.last_drop != "":
		var reason := attempts.last_drop
		attempts.last_drop = ""
		save()
		progress_changed.emit()
		return {"status": STATUS_DROPPED_TOO_LONG if reason == AttemptService.DROP_TOO_LONG
				else STATUS_DROPPED_UPDATED}
	var a := attempts.resume_attempt()
	if a.is_empty():
		return {}
	var stored_hash := str(a.get("data_hash", ""))
	if lv != null and stored_hash != "" and stored_hash != DataFingerprint.of(lv, rules):
		return drop_unreplayable()
	return a


## The stored attempt cannot be replayed (level gone or changed): a free quit, nothing charged.
func drop_unreplayable() -> Dictionary:
	attempts.drop_unreplayable()
	attempts.last_drop = ""
	save()
	progress_changed.emit()
	return {"status": STATUS_DROPPED_UPDATED}


## Call after replaying a resumed attempt through the core, with the core's `status`
## ("playing" | "won" | "lost"), `score` and `stars`. A replay that ended is closed here:
## won -> win_attempt (returns {"status": "won", "result": win_attempt's dict}); lost -> the fail
## screen state (level_lost; no charge yet) {"status": "lost"}; still playing -> {} and the stored
## attempt stays open. Safe to call when nothing is stored.
func finish_if_replay_ended(game_status: String, score: int = 0, stars: int = 0) -> Dictionary:
	if not attempts.has_attempt():
		return {}
	match game_status:
		Match3Game.STATUS_WON:
			return {"status": game_status, "result": win_attempt(score, stars)}
		Match3Game.STATUS_LOST:
			if attempts.current["state"] != AttemptService.STATE_LOST_PENDING:
				level_lost()
			return {"status": game_status}
	return {}


func _after_fail() -> void:
	save()
	lives_changed.emit(lives.lives)
	progress_changed.emit()


# -------------------------------------------------------------- boosters

## The booster tutorial finished (`booster` = "whip" | "wind"): its one-time grant.
func grant_tutorial_booster(booster: String) -> Dictionary:
	var g := boosters.grant(GRANT_TUTORIAL_PREFIX + booster)
	if not g.is_empty():
		save()
		boosters_changed.emit()
	return g


static func _add_grant(out: Array[Dictionary], g: Dictionary) -> void:
	if not g.is_empty():
		out.append(g)


# ------------------------------------------------------------------- ads

## Eligibility by the rules (not ad fill): +5 moves once per round on the fail screen;
## +1 Khinkali only below max and under the daily cap. Never reads the assist (R-327).
func ad_eligible(kind: String) -> bool:
	_sync_ad_offset()
	match kind:
		AdsService.KIND_EXTRA_MOVES:
			return attempts.can_use_extra_moves_ad(economy.ad_extra_moves_per_round)
		AdsService.KIND_FREE_LIFE:
			return lives.can_add_life_from_ad(now())
	return false


func can_offer_ad(kind: String) -> bool:
	return not _ad_pending and ad_eligible(kind) and ads.is_available(kind)


## Rewarded +1 Khinkali ads still allowed today: the daily cap minus today's count (the local
## day). -1 when there is no cap. It is only the cap: at max Khinkali no ad is offered anyway.
func ads_left_today() -> int:
	_sync_ad_offset()
	if lives.ad_daily_cap == EconomyConfig.NO_CAP:
		return -1
	return maxi(0, lives.ad_daily_cap - lives.ads_used_today(now()))


## True while a rewarded ad is showing: the UI disables both ad buttons.
func ad_in_flight() -> bool:
	return _ad_pending


## Forgets a pending ad (the adapter died, the app came back from the background). A callback
## that arrives later is ignored.
func cancel_pending_ad() -> void:
	_ad_pending = false
	_ad_token += 1


## Shows a rewarded ad if eligible (false = not requested, or another ad is in flight). On
## "rewarded" the reward is applied and saved before `on_done.call(kind, outcome)`; for
## extra_moves the caller then runs Game.continue_level(). Declined / failed / offline change
## nothing. If the ad was rewarded but the reward could no longer be applied (the attempt ended
## while the ad was loading, the cap was reached) on_done gets FAILED, never "rewarded".
## `on_done` is called at most once; duplicate or stale callbacks are ignored.
func request_rewarded(kind: String, on_done: Callable = Callable()) -> bool:
	if _ad_pending or not ad_eligible(kind):
		return false
	_ad_pending = true
	_ad_token += 1
	var token := _ad_token
	ads.request_rewarded(kind, func(_k: String, outcome: String) -> void:
		if token != _ad_token or not _ad_pending:
			return
		_ad_pending = false
		var applied := _on_ad_done(kind, outcome)
		var reported := AdsService.FAILED if outcome == AdsService.REWARDED and not applied else outcome
		if on_done.is_valid():
			on_done.call(kind, reported))
	return true


## Applies a reward. Returns true when the outcome was rewarded AND the reward was applied.
func _on_ad_done(kind: String, outcome: String) -> bool:
	if outcome != AdsService.REWARDED:
		return false
	_sync_ad_offset()
	if kind == AdsService.KIND_EXTRA_MOVES:
		if not attempts.apply_extra_moves_ad(economy.ad_extra_moves_per_round):
			return false
		save()
		return true
	if kind == AdsService.KIND_FREE_LIFE:
		if not lives.add_life_from_ad(now()):
			return false
		attempts.mark_ad_life_used()
		save()
		lives_changed.emit(lives.lives)
		return true
	return false


## The ad-cap day is the device's local day: keep the Clock's UTC offset in the lives service.
func _sync_ad_offset() -> void:
	lives.utc_offset_s = clock.utc_offset_s()


# ------------------------------------------------------------------- dev

## DEBUG BUILDS ONLY (no-op in release): opens every level. The flag is saved with the progress.
func dev_unlock_all() -> void:
	if not OS.is_debug_build():
		return
	progress.journey_complete = true
	save()
	progress_changed.emit()


## DEBUG BUILDS ONLY (no-op in release): +n of each booster, up to the cap. Stands in for the
## booster tutorial grant until M4 (D-320).
func dev_grant_boosters(n: int) -> void:
	if not OS.is_debug_build():
		return
	for id in BoosterInventory.IDS:
		boosters.counts[id] = mini(boosters.cap, boosters.count(id) + n)
	save()
	boosters_changed.emit()


# -------------------------------------------------------------- settings

func set_setting(key: String, value: Variant) -> void:
	var d := settings.to_dict()
	d[key] = value
	settings.load_dict(d)
	save()
