# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends SceneTree
## Draws the front door, the game choice, the play screen of every game and Pause on the Fold5
## cover and inner screens and writes screenshots to a folder. Needs a display, so no
## --headless. A tool, not a test (the runner only runs test_*.gd). From the repo root:
##
##     godot --path . --script res://tests/ui/ui_shots.gd -- --out=docs/art/screens
##
## The App runs in a SubViewport of the screen's real pixel size, with the lpx view the app
## uses, so the atlas is baked at the size the phone uses. It saves to its own folder under
## user://, never to the real saves.
##
## `-- --set=qa` draws only the screens of the QA round 1 findings instead: Pause and the End game
## confirm over a Spider 2 suits game about 60 moves in, the "You won" and "Game ended" screens on
## both windows, and the no moves panel. It prints each panel's rect next to the window's.
##
## `-- --set=levels` draws the screens of the difficulty levels (round D2): the game choice with the level
## row on a card with levels and on one without, the Daily Deal card, the play screen with the tag
## and Info's deals card, on both windows.

const COVER_VIEWPORT: Vector2 = Vector2(1080.0, 2767.0)
const COVER_SAFE: Rect2 = Rect2(0.0, 102.0, 1080.0, 2601.0)
const COVER_PX: Vector2i = Vector2i(904, 2316)
const INNER_VIEWPORT: Vector2 = Vector2(1998.0, 2400.0)
const INNER_SAFE: Rect2 = Rect2(0.0, 0.0, 1998.0, 2261.0)
const INNER_PX: Vector2i = Vector2i(1812, 2176)
const SAVE_DIR: String = "user://tests/ui_shots"

var _out: String = ""
var _set: String = "all"
var _sub: SubViewport = null
var _app: App = null


func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
		elif arg.begins_with("--set="):
			_set = arg.trim_prefix("--set=")
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless" or _out.is_empty():
		printerr("ui_shots.gd needs a display and --out=<folder>.")
		quit(1)
		return
	if not _out.is_absolute_path():
		_out = ProjectSettings.globalize_path("res://").path_join(_out)
	DirAccess.make_dir_recursive_absolute(_out)
	_sub = SubViewport.new()
	_sub.size = COVER_PX
	_sub.size_2d_override = Vector2i(COVER_VIEWPORT)
	_sub.size_2d_override_stretch = true
	_sub.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_sub)
	_app = App.new()
	_app.save_dir = SAVE_DIR
	_sub.add_child(_app)
	await _frames(5)
	_layout(COVER_VIEWPORT, COVER_SAFE)
	if _set == "about":
		await _about_shots()
		quit(0)
		return
	if _set == "qa":
		await _qa_shots()
		quit(0)
		return
	if _set == "levels":
		await _level_shots()
		quit(0)
		return
	await _frames(60)
	_shot("app_front_door_cover.png")
	_app.open_about()
	await _frames(10)
	_shot("app_about_cover.png")
	_app.open_license(LicenseText.APP)
	await _frames(30)
	_shot("app_license_cover.png")
	_app.pop_page()
	_app.pop_page()
	_app.open_settings()
	await _frames(10)
	_shot("app_settings_cover.png")
	_app.pop_page()
	_app.open_game_choice()
	await _frames(30)
	_shot("app_game_choice_cover.png")
	_app.pop_page()
	for mode: StringName in [&"klondike_1", &"spider_4", &"freecell", &"tripeaks"]:
		_app.request_winnable(mode)
		await _frames(120)
		_shot("app_play_%s_cover.png" % mode)
		var screen: PlayScreen = _app.top_page() as PlayScreen
		if mode == &"klondike_1":
			screen.open_pause()
			await _frames(30)
			_shot("app_pause_cover.png")
			_app.close_all_modals()
		_app.end_game(false)
		_app.pop_page()
	_sub.size = INNER_PX
	_sub.size_2d_override = Vector2i(INNER_VIEWPORT)
	_layout(INNER_VIEWPORT, INNER_SAFE)
	await _frames(60)
	_shot("app_front_door_inner.png")
	_app.open_about()
	await _frames(10)
	_shot("app_about_inner.png")
	_app.pop_page()
	for mode: StringName in [&"klondike_3", &"spider_4", &"freecell", &"tripeaks"]:
		_app.request_winnable(mode)
		await _frames(120)
		_shot("app_play_%s_inner.png" % mode)
		_app.end_game(false)
		_app.pop_page()
	quit(0)


## `-- --set=about`: About at the top and scrolled so the "Offline, no data" card is in view, on
## the cover and the inner window. Prints the card's rect and the page's scroll range.
func _about_shots() -> void:
	for inner: bool in [false, true]:
		var tag: String = "inner" if inner else "cover"
		if inner:
			_sub.size = INNER_PX
			_sub.size_2d_override = Vector2i(INNER_VIEWPORT)
			_layout(INNER_VIEWPORT, INNER_SAFE)
		await _frames(10)
		_app.open_about()
		await _frames(10)
		_shot("about_top_%s.png" % tag)
		var about: AboutScreen = _app.top_page() as AboutScreen
		var card: Control = about.coffee_button.get_parent().get_parent() as Control
		var offline: Control = null
		var cards: Node = card.get_parent()
		for i: int in cards.get_child_count():
			if cards.get_child(i) == card:
				offline = cards.get_child(i - 1) as Control
		about.scroll.scroll_vertical = int(offline.global_position.y - about.scroll.global_position.y) + about.scroll.scroll_vertical
		await _frames(5)
		print("frame %s, content min %s" % [about.content.get_parent().get_parent().get_global_rect(), about.content.get_combined_minimum_size()])
		for i: int in cards.get_child_count():
			print("  card %d min %s" % [i, (cards.get_child(i) as Control).get_combined_minimum_size()])
		for id: StringName in about.license_buttons:
			print("  license %s min %s" % [id, about.license_buttons[id].get_combined_minimum_size()])
		print("offline card %s, scroll max %d" % [offline.get_global_rect(), int(about.scroll.get_v_scroll_bar().max_value)])
		_shot("about_offline_%s.png" % tag)
		_app.pop_page()


# QA round 1 -------------------------------------------------------------------------------------------


## The rect of the top modal's panel and of its buttons, printed next to the window and safe area.
func _report(name: String, window: Vector2, safe: Rect2) -> void:
	var modal: ModalPanel = _app.top_modal() as ModalPanel
	if modal == null:
		print("%s: no modal open" % name)
		return
	var rect: Rect2 = modal.panel_rect()
	var inside: bool = safe.grow(0.5).encloses(rect)
	var buttons_in: bool = true
	for button: TapButton in modal.buttons():
		if not rect.grow(0.5).encloses(button.get_global_rect()):
			buttons_in = false
	print("%s: window %s, safe %s, panel %s, panel inside safe %s, every button inside panel %s" % [name, window, safe, rect, inside, buttons_in])


## Plays the first `count` moves of the stored line, one by one.
func _play_moves(screen: PlayScreen, count: int) -> void:
	var line: PackedInt32Array = _app.library.line(screen.game.mode, screen.game.deal)
	for i: int in mini(count, line.size()):
		screen.play_move(line[i])


func _wait_for_end_panel() -> void:
	for i: int in 900:
		if _app.top_modal() is EndPanel:
			break
		await process_frame
	await _frames(10)


func _qa_settings(reduce_motion: bool) -> void:
	var changed: Settings = _app.settings.copy()
	changed.auto_move = false
	changed.reduce_motion = reduce_motion
	_app.apply_settings(changed)


func _qa_win(mode: StringName, file: String, window: Vector2, safe: Rect2) -> void:
	_app.request_winnable(mode)
	var screen: PlayScreen = _app.top_page() as PlayScreen
	await _frames(90)
	_play_moves(screen, 100000)
	await _wait_for_end_panel()
	_report(file, window, safe)
	_shot(file)
	_app.close_all_modals()
	_app.end_game(false)
	_app.pop_page()


func _qa_window(tag: String, window: Vector2, safe: Rect2) -> void:
	_qa_settings(true)
	_app.request_winnable(&"spider_2")
	var screen: PlayScreen = _app.top_page() as PlayScreen
	await _frames(90)
	_play_moves(screen, 60)
	await _frames(60)
	screen.open_pause()
	await _frames(20)
	_report("pause_" + tag, window, safe)
	_shot("qa_pause_spider2_%s.png" % tag)
	screen.ask_end_game()
	await _frames(20)
	_report("end_confirm_" + tag, window, safe)
	_shot("qa_end_confirm_spider2_%s.png" % tag)
	(_app.top_modal() as ConfirmDialog).confirm()
	await _frames(20)
	_report("game_ended_" + tag, window, safe)
	_shot("qa_game_ended_spider2_%s.png" % tag)
	_app.close_all_modals()
	_app.pop_page()
	_qa_settings(false)
	await _qa_win(&"freecell", "qa_you_won_freecell_%s_motion_on.png" % tag, window, safe)
	_qa_settings(true)
	await _qa_win(&"freecell", "qa_you_won_freecell_%s_reduced.png" % tag, window, safe)


func _qa_shots() -> void:
	await _qa_window("cover", COVER_VIEWPORT, COVER_SAFE)
	# The no moves panel: TriPeaks deal 1, drawn until the rules find no move.
	_qa_settings(true)
	_app.request_number(&"tripeaks", 1)
	var screen: PlayScreen = _app.top_page() as PlayScreen
	await _frames(90)
	for i: int in 40:
		if Rules.legal_moves(screen.game.board).is_empty():
			break
		screen.tap(Vector2i(0, -1))
		await _frames(25)
	await _frames(30)
	_report("no_moves_cover", COVER_VIEWPORT, COVER_SAFE)
	_shot("qa_no_moves_tripeaks_cover.png")
	_app.close_all_modals()
	_app.end_game(false)
	_app.pop_page()
	_sub.size = INNER_PX
	_sub.size_2d_override = Vector2i(INNER_VIEWPORT)
	_layout(INNER_VIEWPORT, INNER_SAFE)
	await _frames(60)
	await _qa_window("inner", INNER_VIEWPORT, INNER_SAFE)


# Difficulty levels (round D2) -------------------------------------------------------------------------


## Scrolls a page's scroll container so that `node` is at its top.
func _scroll_to(scroll: ScrollContainer, node: Control) -> void:
	scroll.scroll_vertical = int(node.global_position.y - scroll.global_position.y) + scroll.scroll_vertical


## The card (a PanelContainer) that holds `child`.
func _card_of(child: Control) -> Control:
	var node: Node = child
	while node != null and not (node is PanelContainer):
		node = node.get_parent()
	return node as Control


func _level_shots() -> void:
	for inner: bool in [false, true]:
		var tag: String = "inner" if inner else "cover"
		if inner:
			_sub.size = INNER_PX
			_sub.size_2d_override = Vector2i(INNER_VIEWPORT)
			_layout(INNER_VIEWPORT, INNER_SAFE)
		await _frames(30)
		_app.open_game_choice()
		await _frames(20)
		var choice: GameChoice = _app.top_page() as GameChoice
		_shot("d2_choice_daily_%s.png" % tag)
		for game_id: StringName in [&"klondike", &"spider", &"tripeaks"]:
			choice.select_mode(&"klondike_1" if game_id == &"klondike" else (&"spider_1" if game_id == &"spider" else &"tripeaks"))
			choice.refresh()   # a call to select_mode() does not press the mode button a finger would
			await _frames(3)
			_scroll_to(choice._scroll, _card_of(choice.winnable_buttons[game_id]))
			await _frames(5)
			_shot("d2_choice_%s_%s.png" % [game_id, tag])
		choice.select_mode(&"spider_2")
		choice.refresh()
		await _frames(3)
		_scroll_to(choice._scroll, _card_of(choice.winnable_buttons[&"spider"]))
		await _frames(5)
		_shot("d2_choice_spider_2suits_%s.png" % tag)
		_app.set_level_choice(&"freecell", &"harder")
		choice.refresh()
		await _frames(3)
		_scroll_to(choice._scroll, _card_of(choice.winnable_buttons[&"freecell"]))
		await _frames(5)
		_shot("d2_choice_freecell_harder_%s.png" % tag)
		_app.set_level_choice(&"freecell", &"any")
		_app.pop_page()
		for step: Array in [[&"freecell", &"winnable"], [&"klondike_1", &"daily"]]:
			if step[1] == &"winnable":
				_app.set_level_choice(step[0], &"easier")
				_app.request_winnable(step[0])
			else:
				_app.request_daily(step[0])
			await _frames(90)
			var screen: PlayScreen = _app.top_page() as PlayScreen
			print("%s: %s | info rect %s" % [tag, screen.hud.info_label.text.replace("
", " / "), screen.hud.info_rect])
			_shot("d2_play_%s_%s.png" % [step[1], tag])
			_app.end_game(false)
			_app.pop_page()
		_app.set_level_choice(&"freecell", &"any")
		_app.open_info()
		await _frames(10)
		var info: InfoScreen = _app.top_page() as InfoScreen
		var heading: Control = null
		for label_node: Node in info.find_children("*", "Label", true, false):
			if (label_node as Label).text == InfoText.DEALS_TITLE:
				heading = label_node as Control
		_scroll_to(info.scroll, _card_of(heading))
		await _frames(5)
		_shot("d2_info_deals_%s.png" % tag)
		_app.pop_page()


func _layout(window: Vector2, safe: Rect2) -> void:
	_app.safe_override = safe
	_app.apply_layout(window, safe)


func _frames(count: int) -> void:
	for i: int in count:
		await process_frame


func _shot(file: String) -> void:
	var image: Image = _sub.get_texture().get_image()
	var path: String = _out.path_join(file)
	print("%s %dx%d: %s" % [path, image.get_width(), image.get_height(), error_string(image.save_png(path))])
