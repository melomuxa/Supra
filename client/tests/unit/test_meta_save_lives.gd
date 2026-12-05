extends GutTest
## M3 group 1: SaveService (atomic write, fallbacks, kill simulation) and LivesService
## (regen from timestamps, clock back/forward, ad cap). docs/qa/interruption-tests.md INT-E / INT-F.

const DIR := "user://test_meta_save_lives"
## 2027-01-15 08:00 UTC; a fixed instant keeps the day-key tests exact.
const T0 := 1800000000

var _econ: EconomyConfig
var _svc: SaveService


func before_each() -> void:
	_econ = EconomyConfig.load_default()
	_svc = SaveService.new(DIR + "/save.json")
	_svc.delete_all()


func after_each() -> void:
	_svc.delete_all()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(DIR))


func _doc(lives: int) -> Dictionary:
	return {"lives": {"lives": lives, "regen_anchor_ts": T0, "ad_day": -1, "ad_count": 0},
			"progress": {}, "settings": {}, "boosters": {}, "attempt_log": []}


func _write_raw(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _lives() -> LivesService:
	return LivesService.new(_econ)


func _regen() -> int:
	return _econ.regen_seconds()


# ------------------------------------------------------------------ config

func test_economy_config_reads_owner_numbers() -> void:
	assert_true(_econ.is_valid(), str(_econ.errors))
	assert_eq(_econ.lives_max, 3, "owner Q14")
	assert_eq(_econ.regen_minutes, 20, "owner Q14")
	assert_eq(_econ.ad_life_daily_cap, 5, "owner Q36")
	assert_eq(_econ.ad_extra_moves_per_round, 1)
	assert_eq(_econ.booster_cap, 5)
	assert_true(_econ.grants.has("tutorial_whip") and _econ.grants.has("city_first_complete"))


func test_economy_null_daily_cap_means_no_cap() -> void:
	var d: Dictionary = DataLoader.read_json(EconomyConfig.PATH)
	d["ads"]["free_life"]["daily_cap"] = null
	var e := EconomyConfig.from_dict(d)
	assert_true(e.is_valid(), str(e.errors))
	assert_eq(e.ad_life_daily_cap, EconomyConfig.NO_CAP)


# -------------------------------------------------------------------- save

func test_save_roundtrip_and_status() -> void:
	assert_eq(_svc.load_doc(), {})
	assert_eq(_svc.last_status, SaveService.STATUS_FRESH)
	assert_true(_svc.write(_doc(2)))
	var s2 := SaveService.new(_svc.path)
	var d := s2.load_doc()
	assert_eq(s2.last_status, SaveService.STATUS_OK)
	assert_eq(int(d["lives"]["lives"]), 2)
	assert_eq(int(d["save_version"]), SaveService.SAVE_VERSION)


func test_second_write_keeps_one_backup() -> void:
	_svc.write(_doc(3))
	_svc.write(_doc(2))
	assert_true(FileAccess.file_exists(_svc.bak_path()))
	assert_false(FileAccess.file_exists(_svc.tmp_path()))
	var bak := JSON.parse_string(FileAccess.get_file_as_string(_svc.bak_path())) as Dictionary
	assert_eq(int(bak["lives"]["lives"]), 3)


func test_empty_and_garbage_main_without_backup_give_fresh() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	for text in ["", "   ", "{\"lives\": ", "not json at all", "[1,2,3]", "{\"save_version\": \"x\"}",
			"{\"save_version\": 1, \"lives\": 3}"]:
		_write_raw(_svc.path, text)
		var s := SaveService.new(_svc.path)
		assert_eq(s.load_doc(), {}, "text: %s" % text)
		assert_eq(s.last_status, SaveService.STATUS_FRESH_CORRUPT, "text: %s" % text)


func test_corrupt_main_falls_back_to_backup() -> void:
	_svc.write(_doc(1))
	_svc.write(_doc(1))
	_write_raw(_svc.path, "{\"save_version\": 1, \"lives\": {\"li")   # truncated
	var s := SaveService.new(_svc.path)
	var d := s.load_doc()
	assert_eq(s.last_status, SaveService.STATUS_FROM_BACKUP)
	assert_eq(int(d["lives"]["lives"]), 1, "the backup, not a fresh full refill")
	# The next write must not rotate the corrupt main over the good backup.
	assert_true(s.write(_doc(0)))
	var bak := JSON.parse_string(FileAccess.get_file_as_string(s.bak_path())) as Dictionary
	assert_eq(int(bak["lives"]["lives"]), 1)


func test_newer_version_is_never_overwritten() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var newer := "{\"save_version\": %d, \"lives\": {}, \"progress\": {}, \"settings\": {}, \"boosters\": {}}" \
			% (SaveService.SAVE_VERSION + 1)
	_write_raw(_svc.path, newer)
	var s := SaveService.new(_svc.path)
	assert_eq(s.load_doc(), {})
	assert_eq(s.last_status, SaveService.STATUS_NEWER_VERSION)
	assert_true(s.read_only)
	assert_false(s.write(_doc(3)), "INT-E08: refuse to overwrite")
	assert_eq(FileAccess.get_file_as_string(_svc.path), newer)


## INT-E02: killed after the temp file was written -> the previous state loads.
func test_kill_after_tmp_write_loads_last_good_state() -> void:
	_svc.write(_doc(3))
	_svc.crash_at = "after_tmp"
	assert_false(_svc.write(_doc(1)))
	assert_true(FileAccess.file_exists(_svc.tmp_path()), "stale temp left behind")
	var s := SaveService.new(_svc.path)
	assert_eq(int(s.load_doc()["lives"]["lives"]), 3)
	assert_eq(s.last_status, SaveService.STATUS_OK)
	assert_true(s.write(_doc(2)), "a stale temp file never blocks the next save")
	assert_eq(int(SaveService.new(_svc.path).load_doc()["lives"]["lives"]), 2)


## Killed between the two renames: main missing, the complete temp file is the newest state.
func test_kill_between_renames_recovers_tmp() -> void:
	_svc.write(_doc(3))
	_svc.write(_doc(2))
	_svc.crash_at = "after_bak"
	assert_false(_svc.write(_doc(1)))
	assert_false(FileAccess.file_exists(_svc.path))
	var s := SaveService.new(_svc.path)
	assert_eq(int(s.load_doc()["lives"]["lives"]), 1)
	assert_eq(s.last_status, SaveService.STATUS_RECOVERED_TMP)


func test_truncated_tmp_with_missing_main_uses_backup() -> void:
	_svc.write(_doc(3))
	_svc.write(_doc(2))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(_svc.path))
	_write_raw(_svc.tmp_path(), "{\"save_version\": 1, \"li")
	var s := SaveService.new(_svc.path)
	assert_eq(int(s.load_doc()["lives"]["lives"]), 3)
	assert_eq(s.last_status, SaveService.STATUS_FROM_BACKUP)


func test_unwritable_dir_fails_without_crash() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	_write_raw(DIR + "/blocker", "a file, not a directory")
	var s := SaveService.new(DIR + "/blocker/save.json")
	assert_false(s.write(_doc(3)))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(DIR + "/blocker"))
	assert_ne(s.last_error, "")


## INT-K05: repeated save/load keeps the file size stable and the state identical.
func test_many_cycles_stable() -> void:
	var size := -1
	for i in 50:
		_svc.write(_doc(2))
		var s := SaveService.new(_svc.path)
		assert_eq(int(s.load_doc()["lives"]["lives"]), 2)
		var n := FileAccess.get_file_as_string(_svc.path).length()
		if size >= 0:
			assert_eq(n, size)
		size = n


# ------------------------------------------------------------------- lives

func test_starts_full_and_fail_costs_one() -> void:
	var l := _lives()
	assert_eq(l.lives_at(T0), 3)
	assert_eq(l.seconds_to_next_life(T0), 0, "no timer at max")
	assert_true(l.lose_life(T0))
	assert_eq(l.lives, 2)
	assert_eq(l.regen_anchor_ts, T0, "the timer starts at the loss")
	assert_eq(l.seconds_to_next_life(T0), _regen())


func test_regen_across_closed_time() -> void:
	var l := _lives()
	l.lose_life(T0)
	l.lose_life(T0)
	var saved := l.to_dict()
	var later := _lives()        # the app was closed; a new process loads the save
	later.load_dict(saved)
	assert_eq(later.lives_at(T0 + _regen() - 1), 1)
	assert_eq(later.lives_at(T0 + _regen()), 2)
	assert_eq(later.lives_at(T0 + 2 * _regen()), 3)


func test_partial_progress_kept() -> void:
	var l := _lives()
	l.lose_life(T0)
	l.lose_life(T0)
	l.lose_life(T0)
	var t := T0 + _regen() + 300
	assert_eq(l.seconds_to_next_life(t), _regen() - 300)
	assert_eq(l.lives, 1)
	var again := _lives()
	again.load_dict(l.to_dict())
	assert_eq(again.seconds_to_next_life(t), _regen() - 300, "progress survives save/load")
	# A second loss below max keeps the running timer.
	again.lose_life(t)
	assert_eq(again.lives, 0)
	assert_eq(again.seconds_to_next_life(t), _regen() - 300)


func test_many_missed_intervals_capped_at_max() -> void:
	var l := _lives()
	for i in 3:
		l.lose_life(T0)
	assert_eq(l.lives, 0)
	assert_false(l.can_start_round(T0))
	assert_eq(l.lives_at(T0 + 100 * _regen()), 3)
	l.refresh(T0 + 100 * _regen())
	assert_eq(l.lives, 3)
	assert_eq(l.seconds_to_next_life(T0 + 100 * _regen()), 0)


func test_clock_backwards_reanchors_and_gains_nothing() -> void:
	# Bug 009 / X4 ruling: an anchor in the future is re-anchored to `now`; the partial interval is
	# lost, no life is gained, and the wait is never longer than one interval.
	var l := _lives()
	l.lose_life(T0)
	l.lose_life(T0)
	var back := T0 - 86400
	assert_eq(l.lives_at(back), 1, "reading never gains")
	assert_eq(l.refresh(back), 0)
	assert_eq(l.lives, 1)
	assert_eq(l.regen_anchor_ts, back, "re-anchored to now")
	assert_eq(l.seconds_to_next_life(back), _regen(), "at most one interval")
	l.lose_life(back)                          # a fail while the clock is back
	assert_eq(l.regen_anchor_ts, back)
	assert_eq(l.lives, 0)
	assert_eq(l.lives_at(back + _regen() - 1), 0)
	assert_eq(l.lives_at(back + _regen()), 1)


func test_clock_backwards_lose_life_and_seconds_to_next_reanchor() -> void:
	var l := _lives()
	l.lose_life(T0)
	assert_eq(l.seconds_to_next_life(T0 - 5000), _regen(), "a one-day correction never freezes the timer")
	var k := _lives()
	k.lose_life(T0)
	k.lose_life(T0 - 100)
	assert_eq(k.lives, 1)
	assert_eq(k.regen_anchor_ts, T0 - 100)


func test_clock_back_then_restored_gains_nothing_while_back() -> void:
	var l := _lives()
	l.lose_life(T0)
	l.lose_life(T0)
	l.refresh(T0 + _regen() / 2)
	assert_eq(l.refresh(T0 - 3600), 0)
	assert_eq(l.lives, 1, "nothing gained while the clock is back")
	assert_eq(l.lives_at(T0 - 3600 + _regen() - 1), 1)
	assert_eq(l.lives_at(T0 - 3600 + _regen()), 2)


## Accepted limitation (docs/tech/meta-layer.md): a forward jump can't be detected offline; it
## can only fill up to max, never beyond, and nothing overflows (INT-F01).
func test_clock_forward_fills_to_max_only() -> void:
	for jump in [3600, 86400, 365 * 86400, 80 * 365 * 86400]:
		var l := _lives()
		l.lose_life(T0)
		l.lose_life(T0)
		l.refresh(T0 + jump)
		assert_eq(l.lives, 3, "jump %d" % jump)
		l.lose_life(T0)                     # clock set back after the jump (INT-F03)
		assert_eq(l.lives, 2)
		assert_eq(l.seconds_to_next_life(T0), _regen(), "timer restarts at the loss, not frozen")


## Unix time is continuous across DST and time-zone changes: the same elapsed seconds give the
## same result at any instant, including across the 2027-03-28 EU DST switch.
func test_dst_like_jumps_do_nothing() -> void:
	var dst := 1806195600   # 2027-03-28 01:00 UTC
	for start in [T0, dst - 600]:
		var l := _lives()
		l.lose_life(start)
		assert_eq(l.lives_at(start + _regen() - 1), 2)
		assert_eq(l.lives_at(start + _regen()), 3)


func test_ad_life_only_below_max() -> void:
	var l := _lives()
	assert_false(l.can_add_life_from_ad(T0))
	assert_false(l.add_life_from_ad(T0))
	assert_eq(l.ads_used_today(T0), 0, "a refused ad is not counted")
	l.lose_life(T0)
	assert_true(l.add_life_from_ad(T0 + 60))
	assert_eq(l.lives, 3)
	assert_eq(l.ads_used_today(T0), 1)
	assert_eq(l.seconds_to_next_life(T0 + 60), 0)


func test_ad_keeps_partial_progress_below_max() -> void:
	var l := _lives()
	for i in 3:
		l.lose_life(T0)
	l.add_life_from_ad(T0 + 300)
	assert_eq(l.lives, 1)
	assert_eq(l.seconds_to_next_life(T0 + 300), _regen() - 300)


func test_ad_daily_cap_and_rollover() -> void:
	var cap := _econ.ad_life_daily_cap
	var l := _lives()
	var t := T0
	for i in cap:
		l.lose_life(t)
		assert_true(l.add_life_from_ad(t), "ad %d" % i)
		t += 60
	l.lose_life(t)
	assert_false(l.can_add_life_from_ad(t), "cap reached")
	assert_false(l.add_life_from_ad(t))
	assert_eq(l.lives, 2)
	# Clock back a day: the counter is not reset.
	assert_false(l.can_add_life_from_ad(T0 - 86400))
	# Save/load keeps the counter.
	var again := _lives()
	again.load_dict(l.to_dict())
	assert_false(again.can_add_life_from_ad(t))
	# Next UTC day: allowed again.
	var next_day := (T0 / 86400 + 1) * 86400 + 5
	assert_eq(again.ads_used_today(next_day), 0)
	again.lose_life(next_day)
	assert_true(again.add_life_from_ad(next_day))
	assert_eq(again.ads_used_today(next_day), 1)
	assert_false(again.can_add_life_from_ad(T0 + 120), "back to the old day after the rollover")


## economy.json daily_cap_period "local_calendar_day": the counter resets at the device's
## local midnight (Tbilisi UTC+4 here), not at UTC midnight.
func test_ad_cap_resets_at_local_midnight() -> void:
	assert_eq(_econ.ad_life_cap_period, EconomyConfig.PERIOD_LOCAL)
	var l := _lives()
	l.utc_offset_s = 4 * 3600
	var day_start := (T0 / 86400 + 1) * 86400          # a UTC midnight
	var local_2300 := day_start + 19 * 3600             # 23:00 in UTC+4
	for i in _econ.ad_life_daily_cap:
		l.lose_life(local_2300)
		l.add_life_from_ad(local_2300)
	l.lose_life(local_2300)
	assert_false(l.can_add_life_from_ad(local_2300 + 3000), "23:50 local, same day")
	l.lose_life(local_2300 + 3660)   # regen refilled meanwhile; below max again
	assert_true(l.can_add_life_from_ad(local_2300 + 3660), "00:01 local, a new day (UTC still the old one)")


func test_max_never_exceeded_by_load() -> void:
	var l := _lives()
	l.load_dict({"lives": 99, "regen_anchor_ts": -5, "ad_count": -3})
	assert_eq(l.lives, 3)
	assert_eq(l.regen_anchor_ts, 0)
	assert_eq(l.ad_count, 0)
	l.load_dict({"lives": -2})
	assert_eq(l.lives, 0)


func test_lose_life_at_zero_is_refused() -> void:
	var l := _lives()
	for i in 3:
		l.lose_life(T0)
	assert_false(l.lose_life(T0))
	assert_eq(l.lives, 0)
