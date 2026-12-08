# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends SceneTree
## Renders real screens of the app at phone size for the Google Play listing and writes them
## to docs/store/graphics/. It runs the real App inside a SubViewport, with the bundled deal
## library, a throwaway save folder under user:// and no sound. Every game is a deal from the
## shipped library, played forward by its stored winning line, so the pictures can be made again
## exactly. It needs a rendering display, so run it without --headless, from the repo root:
##     godot --path . --script res://tools/store/make_screenshots.gd
## Optional: -- --only=phone_2_choose_game (one picture, by the name in SHOTS).
## It opens a window for a minute or two and exits 0 when every file is written.
## Nothing here ships in the APK, and it never touches the player's real saves.
##
## Size: 1080 x 2160 pixels, twice as tall as wide, the tallest shape Play accepts. The
## pictures are 24 bit PNG with no see-through pixels.
##
## What the phone is: a 1080 x 2160 screen is less tall than the 1080 x 2400 base, so the
## window is height limited and the app's logical view is 1200 x 2400 lpx (ARCH 8.3). The
## SubViewport has that view size, stretched onto 1080 x 2160 pixels, so everything is drawn
## at the scale this phone would use. The height over the width is 2.0, so the layout is
## portrait (Layout.is_landscape is false below 1.5). The safe area leaves 96 lpx at the top
## for a camera cutout and 64 lpx at the bottom for the gesture bar (Layout.GESTURE_MARGIN).

const OUT_DIR: String = "res://docs/store/graphics"
const SAVE_DIR: String = "user://store_shots/"
const PIXELS: Vector2i = Vector2i(1080, 2160)
const VIEW: Vector2 = Vector2(1200.0, 2400.0)
const SAFE: Rect2 = Rect2(0.0, 96.0, 1200.0, 2240.0)
## The date the pictures pretend it is, so the Daily Deal card is the same every time.
const TODAY: String = "2026-12-10"

## Each picture: its file, how it is made, the deal and how many moves of the stored line to play.
## Kinds: "play" (a game some moves in), "choice" (the game choice screen), "won" (a game played
## to its win, then the end screen). A style other than lamplight is switched on through Settings.
const SHOTS: Array[Dictionary] = [
	{"name": "phone_1_klondike", "kind": "play", "mode": &"klondike_1", "deal": 498568, "moves": 34, "style": &"lamplight", "size": &"normal"},
	{"name": "phone_2_choose_game", "kind": "choice"},
	{"name": "phone_3_spider", "kind": "play", "mode": &"spider_2", "deal": 827133, "moves": 60, "style": &"lamplight", "size": &"normal"},
	{"name": "phone_4_freecell", "kind": "play", "mode": &"freecell", "deal": 13702, "moves": 30, "style": &"lamplight", "size": &"large"},
	{"name": "phone_5_tripeaks", "kind": "play", "mode": &"tripeaks", "deal": 651695, "moves": 16, "style": &"lamplight", "size": &"normal"},
	{"name": "phone_6_you_won", "kind": "won", "mode": &"freecell", "deal": 814041, "style": &"lamplight", "size": &"normal"},
	{"name": "phone_7_classic_table", "kind": "play", "mode": &"klondike_3", "deal": 962187, "moves": 30, "style": &"classic", "size": &"normal"},
	{"name": "phone_8_modern_clean", "kind": "play", "mode": &"spider_4", "deal": 871770, "moves": 60, "style": &"modern", "size": &"normal"},
]

var _only: String = ""
var _host: SubViewport
var _app: App
var _failed: int = 0


func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=")
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("make_screenshots.gd needs a display. Run it without --headless.")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	_wipe()
	await _start_app()
	for shot: Dictionary in SHOTS:
		if not _only.is_empty() and _only != shot["name"]:
			continue
		match shot["kind"]:
			"choice":
				await _choice_shot(shot)
			"won":
				await _won_shot(shot)
			_:
				await _play_shot(shot)
	_app.queue_free()
	_host.queue_free()
	await _frames(2)
	_wipe()
	quit(1 if _failed > 0 else 0)


func _frames(count: int) -> void:
	for i: int in count:
		await process_frame


## The real App on the bundled data, with its own save folder, no sound and Reduce motion on, so
## every picture is taken from a board that has settled.
func _start_app() -> void:
	_host = SubViewport.new()
	_host.size = PIXELS
	_host.size_2d_override = Vector2i(VIEW)
	_host.size_2d_override_stretch = true
	_host.disable_3d = true
	_host.transparent_bg = false
	_host.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_host)
	_app = App.new()
	_app.save_dir = SAVE_DIR
	_app.make_audio = false
	_app.today_override = TODAY
	_app.safe_override = SAFE
	_host.add_child(_app)
	await _frames(5)
	_app.apply_layout(VIEW, SAFE)
	_set_style(&"lamplight", &"normal")
	await _frames(10)


## The card style and the card size are set through Settings, as a player does. Reduce motion is
## on and auto move is off, so the stored line is played move by move and nothing else moves a card.
func _set_style(style: StringName, card_size: StringName) -> void:
	var changed: Settings = _app.settings.copy()
	changed.style = style
	changed.card_size = card_size
	changed.reduce_motion = true
	changed.auto_move = false
	_app.apply_settings(changed)


## A game of the library, opened through the app's own deal number request.
func _open_game(mode: StringName, deal: int) -> PlayScreen:
	if not _app.library.has(mode, deal):
		printerr("Deal %d of %s is not in the library." % [deal, mode])
		_failed += 1
		return null
	_app.request_number(mode, deal)
	await _frames(40)
	var screen: PlayScreen = _app.top_page() as PlayScreen
	if screen == null:
		printerr("The play screen did not open for %s." % mode)
		_failed += 1
	return screen


## Plays the first `count` moves of the stored winning line, one by one, through the play screen.
func _play_moves(screen: PlayScreen, count: int) -> void:
	var line: PackedInt32Array = _app.library.line(screen.game.mode, screen.game.deal)
	for i: int in mini(count, line.size()):
		if not screen.play_move(line[i]):
			printerr("Move %d of the line for %s was refused." % [i, screen.game.mode])
			_failed += 1
			return


func _leave_game() -> void:
	_app.close_all_modals()
	_app.end_game(false)
	_app.pop_page()


func _play_shot(shot: Dictionary) -> void:
	_set_style(shot["style"], shot["size"])
	await _frames(10)
	var screen: PlayScreen = await _open_game(shot["mode"], shot["deal"])
	if screen == null:
		return
	_play_moves(screen, shot["moves"])
	await _frames(60)
	await _shoot(shot["name"])
	_leave_game()
	await _frames(10)


## The whole stored line is played, so the real win flow runs and the end screen opens.
func _won_shot(shot: Dictionary) -> void:
	_set_style(shot["style"], shot["size"])
	await _frames(10)
	var screen: PlayScreen = await _open_game(shot["mode"], shot["deal"])
	if screen == null:
		return
	_play_moves(screen, 100000)
	for i: int in 600:
		if _app.top_modal() is EndPanel:
			break
		await process_frame
	await _frames(40)
	if not (_app.top_modal() is EndPanel):
		printerr("The end screen did not open.")
		_failed += 1
	await _shoot(shot["name"])
	_leave_game()
	await _frames(10)


## The game choice screen, no game in progress, so the Daily Deal card is the first card and the
## Klondike card follows it with its Any, Easier and Harder row.
func _choice_shot(shot: Dictionary) -> void:
	_set_style(&"lamplight", &"normal")
	_app.open_game_choice()
	await _frames(30)
	await _shoot(shot["name"])
	_app.pop_page()
	await _frames(10)


func _shoot(file_name: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = _host.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	var path: String = OUT_DIR.path_join(file_name + ".png")
	var err: Error = img.save_png(path)
	print("%s %dx%d: %s" % [path, img.get_width(), img.get_height(), error_string(err)])
	if err != OK or img.get_size() != Vector2i(PIXELS):
		_failed += 1


func _wipe() -> void:
	if not DirAccess.dir_exists_absolute(SAVE_DIR):
		return
	for file_name: String in DirAccess.get_files_at(SAVE_DIR):
		DirAccess.remove_absolute(SAVE_DIR + file_name)
	DirAccess.remove_absolute(SAVE_DIR)
