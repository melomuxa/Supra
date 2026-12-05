extends RefCounted
## Shared helper for the M3 UI tests (not a test: no `test_` prefix). A Meta on a throw-away save
## path with a FakeClock and a StubAdsService, the real journey and the real levels.

const T0 := 1800000000


static func save_path(tag: String) -> String:
	return "user://test_ui_%s.json" % tag


## A fresh Meta (the save at `tag` is wiped first).
static func make_meta(tag: String, clock: FakeClock = null, ads: AdsService = null) -> Meta:
	var p := save_path(tag)
	SaveService.new(p).delete_all()
	return Meta.load_from(p, clock if clock != null else FakeClock.new(T0),
			ads if ads != null else StubAdsService.new())


## The same save loaded again (a cold start after a kill).
static func reopen(tag: String, clock: FakeClock, ads: AdsService = null) -> Meta:
	return Meta.load_from(save_path(tag), clock, ads if ads != null else StubAdsService.new())


static func cleanup(tag: String) -> void:
	SaveService.new(save_path(tag)).delete_all()


## A real level shortened so a test can lose quickly.
static func short_level(index: int, moves: int) -> LevelData:
	var lv := GameData.load_level(index)
	lv.moves = moves
	return lv
