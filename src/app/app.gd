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

const DAMAGED_TEXT: String = "This copy of Fair Deal Solitaire is damaged. Installing it again should fix it."
const CLOCK_STREAM: int = 7   # the generator stream of the clock draws (ARCH 3.4)

## Where the files are. Tests point these at their own folders, and may hand in a library
## they already loaded (the real one takes a moment to read).
var library_root: String = "res://data/deals"
var save_dir: String = "user://"
## A test may set a seeded generator before build(). Else launch makes the clock generator (ARCH 3.6).
var rng: Pcg32 = null
## Tests that do not need sound may switch the service off.
var make_audio: bool = true

var library: DealLibrary = null   # loaded by launch() unless a test set it first
var store: SaveStore = null
var settings: Settings = null
var progress: Progress = null
var game: Game = null          # the game in progress, or null; the play screen sets it on a new game
var audio: AudioService = null
var damaged: bool = false      # the library has problems: nothing else started, nothing saved

var window_size: Vector2 = Vector2.ZERO
var safe_area: Rect2 = Rect2()

var _built: bool = false
var _look: CardLook = CardLook.new()
var _page_layer: Control = null
var _modal_layer: Control = null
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
	_modal_layer = Control.new()
	_modal_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_modal_layer)
	launch()


## ARCH 10.3 step 1. A library with problems stops it after the message: no save is read
## or written.
func launch() -> void:
	if library == null:
		library = DealLibrary.load_from(library_root)
	if not library.problems.is_empty():
		damaged = true
		_show_damaged()
		return
	store = SaveStore.new(save_dir)
	settings = store.load_settings()
	progress = store.load_progress()
	_pick_library_positions()
	_close_locked_choices()
	game = _checked_game(store.load_game())
	if make_audio:
		audio = AudioService.new()
		add_child(audio)
		audio.set_style(settings.style)
		audio.set_enabled(settings.sound)
		audio.set_ambient(settings.ambient)
	_look = _make_look(settings, progress.total_wins())
	theme = UiTheme.build(settings.high_contrast)


## The current look, a copy (ARCH 10.5).
func look() -> CardLook:
	return _look.copy()


## True when a game is saved and may be continued.
func has_game() -> bool:
	return game != null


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
		theme = UiTheme.build(settings.high_contrast)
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


func page_count() -> int:
	return _pages.size()


func modal_count() -> int:
	return _modals.size()


## True while anything lies over the page: a dialog, Pause or an end screen. The coffee button
## on the play screen is hidden then (CLAUDE.md, 2026-11-08).
func overlay_open() -> bool:
	return not _modals.is_empty()


## Closes the top modal, if any.
func pop_modal() -> void:
	if _modals.is_empty():
		return
	_discard(_modals.pop_back())


## Closes the top page and shows the one under it. The first page is never closed this way.
func pop_page() -> void:
	if _pages.size() < 2:
		return
	_discard(_pages.pop_back())
	_pages[_pages.size() - 1].visible = true


## One back press, one step (ARCH 10.3 step 7): the top modal closes; else the top page goes back
## one screen; else a page with open_pause() opens it; else the app is left on the front door.
## Returns &"modal" when a modal closed or opened, &"page" when a page closed, and &"quit" when
## nothing is left, so the caller quits (everything is already saved).
func handle_back() -> StringName:
	if not _modals.is_empty():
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


func _discard(screen: Control) -> void:
	if screen.get_parent() != null:
		screen.get_parent().remove_child(screen)
	if is_inside_tree():
		screen.queue_free()
	else:
		screen.free()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_CLOSE_REQUEST:
			leave_app()
		NOTIFICATION_WM_GO_BACK_REQUEST:
			if handle_back() == &"quit":
				get_tree().quit()


func _on_size_changed() -> void:
	var viewport: Viewport = get_viewport()
	apply_layout(viewport.get_visible_rect().size, Layout.safe_rect(viewport))


# Launch checks -----------------------------------------------------------------------------


func _show_damaged() -> void:
	var label: Label = Label.new()
	label.text = DAMAGED_TEXT
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 64)
	label.add_theme_font_size_override("font_size", 56)
	_page_layer.add_child(label)
	_pages.append(label)


## ARCH 3.6 and 7.5: a fresh install picks each mode's library position with the clock
## generator, and progress.json is saved if any position was picked.
func _pick_library_positions() -> void:
	var sizes: Dictionary = {}
	var before: Array[int] = []
	for mode: StringName in Modes.ALL:
		sizes[mode] = library.size(mode)
		before.append(progress.position(mode))
	if rng == null:
		rng = clock_rng()
	progress.fill_positions(sizes, rng)
	for i: int in Modes.ALL.size():
		if progress.position(Modes.ALL[i]) != before[i]:
			store.save_progress(progress)
			return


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
