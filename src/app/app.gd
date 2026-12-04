# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name App extends Control
## The composition root (docs/ARCHITECTURE.md section 10.3). It creates the library, the save
## store, the settings, the progress, the saved game and the audio service once, checks what it
## loaded, routes between screens, saves when the app is left, and handles the back button.
##
## Screens are added with push_page() and push_modal(). A page that wants the layout calls
## apply_layout(window, safe). A page that opens Pause when back is pressed on it, with nothing
## else open, has a method open_pause(). Screens that run work in the background (a SolveTask,
## the timer) connect to the `leaving` signal and stop it there.

## Emitted by leave_app(), before the game is saved: cancel any SolveTask and stop the timer.
signal leaving
## Emitted by apply_settings() with the settings from before the change.
signal settings_changed(old: Settings)
## Emitted when a modal opens or closes: the coffee button on the play screen hides while one is open.
signal overlay_changed

const DAMAGED_TEXT: String = Texts.DAMAGED
const CLOCK_STREAM: int = 7   # the generator stream of the clock draws (ARCH 3.4)
const MODAL_LAYER: int = 10   # the canvas layer of the modals; the pages draw on layer 0

## Where the files are. Tests point these at their own folders, and may hand in a library
## they already loaded (the real one takes a moment to read).
var library_root: String = "res://data/deals"
var save_dir: String = "user://"
## A test may set a seeded generator before build(). Else launch makes the clock generator (ARCH 3.6).
var rng: Pcg32 = null
## Tests that do not need sound may switch the service off.
var make_audio: bool = true
## Tests that push their own screens switch the front door off.
var auto_front_door: bool = true
## Tests: the date key ("2026-11-20") to use for today, instead of the phone's calendar.
var today_override: String = ""
## Tests: a pixel scale for the table view that does not depend on the screen.
var pixel_scale_override: float = 0.0
## Screenshots and tests: a safe area to use instead of Layout.safe_rect() when it has size.
var safe_override: Rect2 = Rect2()
## The mode last picked on each game card of the game choice, by game id. Kept while the app runs.
var chosen_modes: Dictionary = {}

var library: DealLibrary = null   # loaded by launch() unless a test set it first
var store: SaveStore = null
var settings: Settings = null
var progress: Progress = null
var game: Game = null          # the game in progress, or null; the play screen sets it on a new game
var audio: AudioService = null
## Frame times to the log, in debug builds only (ARCH 10.3 step 9, 12.4). null in a release build.
var perf: PerfProbe = null
var perf_scene: String = "idle"
var damaged: bool = false      # the library has problems: nothing else started, nothing saved

var window_size: Vector2 = Vector2.ZERO
var safe_area: Rect2 = Rect2()

var _built: bool = false
var _look: CardLook = CardLook.new()
var _page_layer: Control = null
var _modal_canvas: CanvasLayer = null   ## its own canvas layer, above everything the pages draw
var _modal_layer: Control = null
var _trash: Array[Control] = []
var _pages: Array[Control] = []
var _modals: Array[Control] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_tree().quit_on_go_back = false
	get_viewport().size_changed.connect(_on_size_changed)
	build()
	_on_size_changed()


## The layers, then launch. Safe to call twice: only the first call does anything.
func build() -> void:
	if _built:
		return
	_built = true
	_page_layer = Control.new()
	_page_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_page_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_page_layer)
	# Modals live on their own canvas layer (QA H1). A card's z_index sorts across its whole canvas,
	# so a modal at z 0 on the pages' layer is drawn under the cards. A higher layer is drawn after
	# every item of the layer below it, whatever their z, so no value inside the table can cross it.
	_modal_canvas = CanvasLayer.new()
	_modal_canvas.layer = MODAL_LAYER
	add_child(_modal_canvas)
	_modal_layer = Control.new()
	_modal_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_modal_canvas.add_child(_modal_layer)
	if OS.is_debug_build():
		perf = PerfProbe.new()
		add_child(perf)
	launch()


## ARCH 10.3 step 1. A library with problems stops it after the message: no save is read
## or written.
func launch() -> void:
	if library == null:
		library = DealLibrary.load_from(library_root)
	if not library.problems.is_empty():
		damaged = true
		_set_theme(UiTheme.build(false))   # settings are not read: the message still shows in Outfit
		_show_damaged()
		return
	store = SaveStore.new(save_dir)
	settings = store.load_settings()
	progress = store.load_progress()
	_pick_positions()
	_close_locked_choices()
	game = _checked_game(store.load_game())
	if make_audio:
		audio = AudioService.new()
		add_child(audio)
		audio.set_style(settings.style)
		audio.set_enabled(settings.sound)
		audio.set_ambient(settings.ambient)
	_look = _make_look(settings, progress.total_wins())
	_set_theme(UiTheme.build(settings.high_contrast))
	if auto_front_door:
		show_front_door()


## The play screen names what is happening, for the probe's summary per scene (ARCH 12.4):
## "deal", "drag", "win", "style" or "idle". Nothing happens in a release build.
func set_perf_scene(scene: String) -> void:
	perf_scene = scene
	if perf != null:
		perf.set_scene(scene)


## Ends `scene` if it is still the one running: a late "settled" never cuts a newer scene short.
func end_perf_scene(scene: String) -> void:
	if perf_scene == scene:
		set_perf_scene("idle")


## The theme of the pages and of the modals. A canvas layer is not a Control, so the theme does not
## pass through it by itself: the modal layer gets the same one.
func _set_theme(new_theme: Theme) -> void:
	theme = new_theme
	if _modal_layer != null:
		_modal_layer.theme = new_theme


## The current look, a copy (ARCH 10.5).
func look() -> CardLook:
	return _look.copy()


## True when a game is saved and may be continued.
func has_game() -> bool:
	return game != null


## RULES 20.4.3: the level choice for New winnable deal in effect for the mode. Any for a mode
## without levels, whatever was saved for it.
func level_choice(mode: StringName) -> StringName:
	if progress == null or library == null or not library.has_levels(mode):
		return Progress.ANY
	return progress.level_choice(mode)


## The game card's level row (RULES 20.4.5): stores and saves the choice, and touches nothing else. It
## ends no game and asks nothing. Nothing when damaged, when the mode has no levels or for a choice
## that is not one of Progress.CHOICES.
func set_level_choice(mode: StringName, choice: StringName) -> void:
	if damaged or progress == null or not library.has_levels(mode) or not Progress.CHOICES.has(choice):
		return
	progress.set_level_choice(mode, choice)
	store.save_progress(progress)


## The tag after a deal number (ARCH 3.5, RULES 20.6): &"random" for a deal not in the library,
## else its level (&"easier" or &"harder"), or &"" when the mode has no levels. Looked up each time,
## never saved (RULES 20.6.3).
func deal_tag(mode: StringName, deal: int) -> StringName:
	if library == null or not library.has(mode, deal):
		return &"random"
	return library.level_of(mode, deal)


## Saves settings, then builds the new look and applies it (ARCH 10.5). Does nothing when the
## library is damaged. Screens learn of the change from the settings_changed signal.
func apply_settings(new_settings: Settings) -> void:
	if damaged or new_settings == null:
		return
	var old: Settings = settings
	settings = new_settings
	store.save_settings(settings)
	_look = _make_look(settings, progress.total_wins())
	if audio != null:
		audio.set_style(settings.style)
		audio.set_enabled(settings.sound)
		audio.set_ambient(settings.ambient)
	if old == null or old.high_contrast != settings.high_contrast:
		_set_theme(UiTheme.build(settings.high_contrast))
	settings_changed.emit(old)


## Tells every open page and modal the window and the safe area. Called on every resize.
func apply_layout(window: Vector2, safe: Rect2) -> void:
	window_size = window
	safe_area = safe
	for screens: Array[Control] in [_pages, _modals]:
		for screen: Control in screens:
			if screen.has_method(&"apply_layout"):
				screen.call(&"apply_layout", window, safe)


## Focus loss, app pause and close request (ARCH 7.7, 10.3 step 6): screens stop their work,
## then the game is saved. Settings and progress were saved when they changed.
func leave_app() -> void:
	leaving.emit()
	save_game()


## Writes game.json. Never writes a won game (SaveStore refuses it), nothing when there is no
## game, and nothing at all when the library is damaged.
func save_game() -> void:
	if damaged or store == null or game == null:
		return
	store.save_game(game)


# Screens and the back button ---------------------------------------------------------------


## Shows a page above the others. The page under it is hidden until this one goes.
func push_page(page: Control) -> void:
	if not _pages.is_empty():
		_pages[_pages.size() - 1].visible = false
	_pages.append(page)
	_page_layer.add_child(page)
	if window_size != Vector2.ZERO and page.has_method(&"apply_layout"):
		page.call(&"apply_layout", window_size, safe_area)


## Shows a modal (a dialog, Pause, an overlay) above every page.
func push_modal(modal: Control) -> void:
	_modals.append(modal)
	_modal_layer.add_child(modal)
	if window_size != Vector2.ZERO and modal.has_method(&"apply_layout"):
		modal.call(&"apply_layout", window_size, safe_area)
	overlay_changed.emit()


func page_count() -> int:
	return _pages.size()


func modal_count() -> int:
	return _modals.size()


## The page on top, or null.
func top_page() -> Control:
	return null if _pages.is_empty() else _pages[_pages.size() - 1]


## The modal on top, or null.
func top_modal() -> Control:
	return null if _modals.is_empty() else _modals[_modals.size() - 1]


## True while anything lies over the page: a dialog, Pause or an end screen. The coffee button
## on the play screen is hidden then (CLAUDE.md, 2026-11-08).
func overlay_open() -> bool:
	return not _modals.is_empty()


## Closes the top modal, if any.
func pop_modal() -> void:
	if _modals.is_empty():
		return
	_discard(_modals.pop_back())
	overlay_changed.emit()


## Closes the top page and shows the one under it. The first page is never closed this way.
func pop_page() -> void:
	if _pages.size() < 2:
		return
	_discard(_pages.pop_back())
	var shown: Control = _pages[_pages.size() - 1]
	shown.visible = true
	if shown.has_method(&"page_returned"):   # the play screen brings Pause back when Info or Settings closes
		shown.call(&"page_returned")


## One back press, one step (ARCH 10.3 step 7): the top modal closes; else the top page goes back
## one screen; else a page with open_pause() opens it; else the app is left on the front door.
## Returns &"modal" when a modal closed or opened, &"page" when a page closed, and &"quit" when
## nothing is left, so the caller quits (everything is already saved).
func handle_back() -> StringName:
	if not _modals.is_empty():
		var modal: Control = _modals[_modals.size() - 1]
		if modal.has_method(&"on_back"):
			modal.call(&"on_back")
		else:
			pop_modal()
		return &"modal"
	if not _pages.is_empty():
		var top: Control = _pages[_pages.size() - 1]
		if top.has_method(&"open_pause"):
			top.call(&"open_pause")
			return &"modal"
		if _pages.size() > 1:
			pop_page()
			return &"page"
	return &"quit"


## Closes one particular modal, wherever it is in the stack. Does nothing if it is not open.
func close_modal(modal: Control) -> void:
	var at: int = _modals.find(modal)
	if at < 0:
		return
	_modals.remove_at(at)
	_discard(modal)
	overlay_changed.emit()


## Closes every modal.
func close_all_modals() -> void:
	while not _modals.is_empty():
		pop_modal()


## Back to the front door: every page above the first closes. The game is not ended (RULES 14.1.5).
func go_home() -> void:
	close_all_modals()
	while _pages.size() > 1:
		pop_page()


# Screens of the game flow ----------------------------------------------------------------------


## Today's date key, from the phone's calendar (RULES 16.3) or the test's override.
func today() -> String:
	if today_override != "":
		return today_override
	return Daily.today_key(Time.get_date_dict_from_system())


func show_front_door() -> void:
	push_page(FrontDoor.create(self))


## "Play" on the front door (CLAUDE.md, 2026-11-07).
func open_game_choice() -> void:
	push_page(GameChoice.create(self))


## The Settings page (RULES 19). Every row takes effect at once, even mid-game.
func open_settings() -> void:
	push_page(SettingsScreen.create(self))


## Info (playbook 6.2): opened only when tapped, always scrolled to the top.
func open_info() -> void:
	push_page(InfoScreen.create(self))


## About (playbook 6.3): opened from the front door and from a row in Settings.
func open_about() -> void:
	push_page(AboutScreen.create(self))


## One license text (playbook 6.3): a page above About.
func open_license(which: StringName) -> void:
	push_page(LicenseScreen.create(self, which))


## "Show me how" for a deal (RULES 17): a page above the play screen. It never touches a Game.
func open_replay(replay_mode: StringName, replay_deal: int) -> void:
	var screen: ReplayScreen = ReplayScreen.create(self, replay_mode, replay_deal)
	push_page(screen)
	screen.begin()


## The deal number dialog of a mode (ARCH 3.5, RULES 21.2.4).
func open_number_dialog(mode: StringName) -> void:
	push_modal(DealNumberDialog.create(self, mode))


## Statistics (RULES 14.4).
func open_stats() -> void:
	push_page(StatsScreen.create(self))


## The Continue card: the saved game on its play screen.
func continue_game() -> void:
	if game == null:
		return
	_open_play()


## The three ways to start a deal. A started game in progress asks first (RULES 14.1.2, 14.1.3).
func request_winnable(mode: StringName) -> void:
	_request(mode, &"winnable", 0)


func request_random(mode: StringName) -> void:
	_request(mode, &"random", 0)


func request_daily(mode: StringName) -> void:
	_request(mode, &"daily", 0)


## A typed deal number (round C's dialog calls this).
func request_number(mode: StringName, number: int) -> void:
	_request(mode, &"number", number)


func _request(mode: StringName, kind: StringName, number: int) -> void:
	if damaged or not Modes.is_mode(mode):
		return
	if game != null and game.started:
		var dialog: ConfirmDialog = ConfirmDialog.create(self, Texts.END_TITLE, Texts.END_TEXT, Texts.END_BUTTON, Texts.KEEP_BUTTON,
				func() -> void:
					end_game(false)
					_begin(mode, kind, number))
		push_modal(dialog)
		return
	_begin(mode, kind, number)


## Ends the game in progress. A started game is counted, won or not (RULES 14.1, 14.4); one
## that was never started is not counted at all (14.1.4). Then game.json is deleted. Returns
## what Progress.record_game() returns, with "best" and "unlocked" empty when nothing counted.
func end_game(won: bool) -> Dictionary:
	var result: Dictionary = {"best": [], "unlocked": []}
	if damaged or game == null:
		return result
	if game.started or won:
		result = progress.record_game(game, won)
		store.save_progress(progress)
	store.delete_game()
	game = null
	return result


## Deals the new game and opens its play screen.
func _begin(mode: StringName, kind: StringName, number: int) -> void:
	var deal: int = 0
	var key: String = ""
	match kind:
		&"winnable":
			if not library.has_levels(mode):
				deal = library.deal_at(mode, progress.take_position(mode, library.size(mode)))
			else:   # RULES 20.5, ARCH 10.3 step 3: pick a level, walk that level's position, take its deal
				if rng == null:
					rng = clock_rng()
				var level: StringName = Progress.pick_level(level_choice(mode), library.level_size(mode, &"easier"),
						library.level_size(mode, &"harder"), rng)
				var index: int = progress.take_level_position(mode, level, library.level_size(mode, level))
				deal = library.level_deal_at(mode, level, index)
		&"random":
			if rng == null:
				rng = clock_rng()
			deal = Deal.MIN + rng.below(Deal.MAX - Deal.MIN + 1)
		&"daily":
			key = today()
			deal = library.daily_deal(mode, key)
		_:
			deal = number
	var fresh: Game = Game.create(mode, deal, key, progress.take_serial())
	if fresh == null:
		push_error("App: no game for %s deal %d" % [mode, deal])
		return
	store.save_progress(progress)
	game = fresh
	store.save_game(game)
	_open_play()


func _open_play() -> void:
	close_all_modals()
	var top: Control = _pages[_pages.size() - 1] if not _pages.is_empty() else null
	if top is PlayScreen:   # the finished or abandoned game's screen is replaced, not stacked
		_discard(_pages.pop_back())
	var screen: PlayScreen = PlayScreen.create(self)
	push_page(screen)
	screen.begin()


## A closed screen may still be running one of its own methods (a button of a dialog closes
## the dialog), so it is never freed on the spot: queue_free() in the tree, else it waits in
## _trash until the App goes.
func _discard(screen: Control) -> void:
	if screen.has_method(&"shutdown"):   # a screen with work running stops it first (ARCH 5.2)
		screen.call(&"shutdown")
	if screen.get_parent() != null:
		screen.get_parent().remove_child(screen)
	if is_inside_tree():
		screen.queue_free()
	else:
		_trash.append(screen)


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_PREDELETE:
			for screen: Control in _trash:
				if is_instance_valid(screen):
					screen.free()
			_trash.clear()
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_CLOSE_REQUEST:
			leave_app()
		NOTIFICATION_WM_GO_BACK_REQUEST:
			if handle_back() == &"quit":
				get_tree().quit()


func _on_size_changed() -> void:
	var viewport: Viewport = get_viewport()
	var safe: Rect2 = safe_override if safe_override.size != Vector2.ZERO else Layout.safe_rect(viewport)
	apply_layout(viewport.get_visible_rect().size, safe)


# Launch checks -----------------------------------------------------------------------------


func _show_damaged() -> void:
	var label: Label = Label.new()
	label.text = DAMAGED_TEXT
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.theme_type_variation = UiTheme.HEADING
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 64)
	_page_layer.add_child(label)
	_pages.append(label)


## ARCH 3.6 and 7.5: a fresh install picks each mode's library position with the clock generator,
## in Modes.ALL order, then each level's position in each mode with levels (RULES 20.5.1). The same
## draw fills a level position a save from before levels lacks (RULES 20.10.1). progress.json is
## saved once, if any position was picked.
func _pick_positions() -> void:
	var sizes: Dictionary = {}
	var level_sizes: Dictionary = {}
	var before: Array[int] = []
	for mode: StringName in Modes.ALL:
		sizes[mode] = library.size(mode)
		before.append(progress.position(mode))
		if library.has_levels(mode):
			var by_level: Dictionary = {}
			for level: StringName in Progress.LEVELS:
				by_level[level] = library.level_size(mode, level)
				before.append(progress.level_position(mode, level))
			level_sizes[mode] = by_level
	if rng == null:
		rng = clock_rng()
	progress.fill_positions(sizes, rng)
	progress.fill_level_positions(level_sizes, rng)
	var after: Array[int] = []
	for mode: StringName in Modes.ALL:
		after.append(progress.position(mode))
		if level_sizes.has(mode):
			for level: StringName in Progress.LEVELS:
				after.append(progress.level_position(mode, level))
	if after != before:
		store.save_progress(progress)


## The one generator for the clock draws (ARCH 3.6): library positions, then random deals.
static func clock_rng() -> Pcg32:
	return Pcg32.new((int(Time.get_unix_time_from_system()) * 1000003 + Time.get_ticks_usec()) & 0xFFFFFFFF, CLOCK_STREAM)


## A table or back that is not open falls back to the style's own (ARCH 7.5). The file is not
## changed until the player changes a setting.
func _close_locked_choices() -> void:
	var wins: int = progress.total_wins()
	if not Unlocks.is_open(settings.table, wins):
		settings.table = &"table_1"
	if not Unlocks.is_open(settings.back, wins):
		settings.back = &"back_1"


## ARCH 7.6, 7.7, 10.3.2 point 3: a loaded game is used only when its serial is above
## Progress.recorded and, for a daily, its mode is a daily mode and its deal is the one the
## library gives for its date. Otherwise game.json is deleted and there is no Continue card.
## Serial Game.MAX_SERIAL passes: it plays and resumes, and is only never counted.
func _checked_game(loaded: Game) -> Game:
	if loaded == null:
		return null
	var good: bool = loaded.serial > progress.recorded
	if good and loaded.daily != "":
		good = Daily.MODES.has(loaded.mode) and library.daily_deal(loaded.mode, loaded.daily) == loaded.deal
	if good:
		return loaded
	store.delete_game()
	return null


static func _make_look(from: Settings, wins: int) -> CardLook:
	var made: CardLook = CardLook.new()
	made.style = from.style
	made.size = CardLook.LARGE if from.card_size == &"large" else CardLook.NORMAL
	made.four_color = from.four_color
	made.high_contrast = from.high_contrast
	made.table = from.table if Unlocks.is_open(from.table, wins) else &"table_1"
	made.back = from.back if Unlocks.is_open(from.back, wins) else &"back_1"
	return made
