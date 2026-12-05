class_name OutOfLivesPopup
extends Control
## S12 "Out of Khinkali" (docs/ux/m3-screens.md §3). Opened by Retry at 0, a level tap at 0, or a
## tap on the list's Khinkali bar at 0. Never blocks leaving. Shows the real countdown, the
## +1 Khinkali ad (`Meta.request_rewarded("free_life")`) with its states (loading / failed / not
## finished / offline / daily cap reached), and turns into "play now" at the first Khinkali.

## Closed without playing (Close X or Back to map).
signal closed
## "Play now" pressed.
signal play_requested
signal toast_requested(text: String)

var meta: Meta

var _bar: KhinkaliBar
var _title: Label
var _countdown: Label
var _body: Label
var _ad_btn: AdButton
var _caption: Label
var _offline: Label
var _done: Label
var _status: Label
var _play: Button
var _back: Button
var _ad_kind := AdsService.KIND_FREE_LIFE


func setup(p_meta: Meta, area_width: float) -> OutOfLivesPopup:
	meta = p_meta
	name = "OutOfLivesPopup"
	var width := PopupFrame.width_for(area_width)
	var box := PopupFrame.build(self, width)
	var close := CloseButton.new()
	close.pressed.connect(func() -> void: closed.emit())
	box.add_child(close)
	_title = UiTheme.label("", "fontHeadline", true)
	_title.name = "Title"
	box.add_child(_title)
	_bar = KhinkaliBar.new().setup(p_meta, false, false)
	_bar.gained.connect(func() -> void: toast_requested.emit(I18n.t("ui.khinkali.new")))
	_bar.alignment = FlowContainer.ALIGNMENT_CENTER
	box.add_child(_bar)
	_countdown = UiTheme.label("", "fontTitle", true)
	_countdown.name = "Countdown"
	box.add_child(_countdown)
	_body = UiTheme.label(I18n.t("ui.khinkali.empty.body"), "fontBody")
	_body.name = "Body"
	box.add_child(_body)
	_ad_btn = AdButton.new().setup(I18n.t("ui.ad.watch_khinkali"), PopupFrame.inner_width(width))
	_ad_btn.name = "AdButton"
	_ad_btn.pressed.connect(_on_ad_pressed)
	_ad_btn.timed_out.connect(_on_ad_timeout)
	PopupFrame.footer(box).add_child(_ad_btn)
	_status = UiTheme.label("", "fontCaption", false, "colorTextSecondary")
	_status.name = "AdStatus"
	PopupFrame.footer(box).add_child(_status)
	_offline = UiTheme.label(I18n.t("ui.offline.short"), "fontCaption", false, "colorTextSecondary")
	_offline.name = "Offline"
	PopupFrame.footer(box).add_child(_offline)
	_caption = UiTheme.label("", "fontCaption", false, "colorTextSecondary")
	_caption.name = "LeftToday"
	PopupFrame.footer(box).add_child(_caption)
	_done = UiTheme.label(I18n.t("ui.ad.daily_done"), "fontBody", false, "colorTextSecondary")
	_done.name = "DailyDone"
	PopupFrame.footer(box).add_child(_done)
	_play = UiTheme.button(I18n.t("ui.play"))
	_play.name = "Play"
	_play.pressed.connect(func() -> void: play_requested.emit())
	PopupFrame.footer(box).add_child(_play)
	_back = UiTheme.button(I18n.t("ui.to_map"))
	_back.name = "BackToMap"
	_back.pressed.connect(func() -> void: closed.emit())
	PopupFrame.footer(box).add_child(_back)
	var tick := Timer.new()
	tick.wait_time = UiTokens.num("khinkaliTickMs") / 1000.0
	tick.autostart = true
	tick.timeout.connect(refresh)
	add_child(tick)
	refresh()
	return self


## Re-reads Meta and shows the right state. Called every second and after every ad outcome.
func refresh() -> void:
	var lives := meta.lives_now()
	var play_state := lives > 0
	_title.text = I18n.t("ui.khinkali.new") if play_state else I18n.t("ui.khinkali.empty.title")
	_body.visible = not play_state
	_countdown.visible = not play_state
	_play.visible = play_state
	_bar.refresh(false)
	if play_state:
		_ad_btn.visible = false
		_status.visible = false
		_offline.visible = false
		_caption.visible = false
		_done.visible = false
		return
	_countdown.text = I18n.t("ui.khinkali.next_in", {"time": _bar.countdown_text()})
	var left := meta.ads_left_today()
	if left == 0:
		# cap reached: the button and the caption are removed, one plain line instead
		_ad_btn.visible = false
		_caption.visible = false
		_offline.visible = false
		_done.visible = true
		return
	_done.visible = false
	_ad_btn.visible = true
	var online := meta.ads.is_available(_ad_kind)
	_ad_btn.set_unavailable(not online)
	_ad_btn.set_loading(meta.ad_in_flight())
	_offline.visible = not online
	_caption.visible = left > 0
	if left > 0:
		_caption.text = I18n.t("ui.ad.left_today", {"n": left})
	_status.visible = _status.text != ""


func _on_ad_pressed() -> void:
	_status.text = ""
	_ad_btn.set_loading(true)   # before the request: the stub answers synchronously
	if not meta.request_rewarded(_ad_kind, _on_ad_done):
		_ad_btn.set_loading(false)
	refresh()


func _on_ad_done(_kind: String, outcome: String) -> void:
	_ad_btn.set_loading(false)
	match outcome:
		AdsService.REWARDED:
			_status.text = ""
			toast_requested.emit(I18n.t("ui.ad.khinkali_added"))
		AdsService.DECLINED:
			_status.text = I18n.t("ui.ad.not_finished")
		_:
			_status.text = I18n.t("ui.ad.failed")
	refresh()


func _on_ad_timeout() -> void:
	meta.cancel_pending_ad()
	_ad_btn.set_loading(false)
	_status.text = I18n.t("ui.ad.failed")
	refresh()


func is_play_state() -> bool:
	return _play.visible


func ad_button() -> AdButton:
	return _ad_btn
