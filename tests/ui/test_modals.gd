# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends "res://tests/ui/play_base.gd"
## QA round 1, H1 and H2: a modal lies over the table and the cards (its own canvas layer), and every
## ModalPanel lies whole inside the safe area with its buttons inside it. A test cannot wait for
## frames, so frames() does by hand what a few frames do: every container sorts its children, every
## label shapes its text, and a panel fits its content again (it does that when the content's size
## changes, which is a signal that comes a frame later).


## The test runner works before the scene tree runs, so nothing here is in the tree: layers are read
## from the parents, and visibility from the `visible` of every parent.
func tree_app(window: Vector2 = Helper.COVER_VIEWPORT, safe: Rect2 = Helper.COVER_SAFE) -> App:
	var app: App = make_app(window, safe)
	app.safe_override = safe
	return app


## The canvas layer a node is drawn on: the layer of its nearest CanvasLayer parent, else 0 (the pages).
func layer_of(node: Node) -> int:
	var up: Node = node.get_parent()
	while up != null:
		if up is CanvasLayer:
			return (up as CanvasLayer).layer
		up = up.get_parent()
	return 0


## True when the node and every parent has `visible` set.
func shown(node: Node) -> bool:
	var up: Node = node
	while up != null:
		var item: CanvasItem = up as CanvasItem
		if item != null and not item.visible:
			return false
		up = up.get_parent()
	return true


## A few frames of layout, by hand.
func frames(node: Node, count: int = 3) -> void:
	for i: int in count:
		_one_frame(node)


func _one_frame(node: Node) -> void:
	if node is Container:
		(node as Container).notification(Container.NOTIFICATION_SORT_CHILDREN)
	if node is Label:
		(node as Label).get_line_count()
	for child: Node in node.get_children():
		_one_frame(child)
	if node is ModalPanel and node.has_method(&"fit"):
		node.call(&"fit")


## The panel lies inside the safe area, its content fits in it (so every button is in it, as the box
## stacks them), and each button keeps its touch size. `scrolls` says the content may be taller than
## the panel, which then scrolls. The containers do not lay out children outside the tree, so the
## buttons' own rects are not read here: tests/ui/ui_shots.gd and the windowed probe read them.
func inside_safe(modal: ModalPanel, safe: Rect2, name: String, scrolls: bool = false) -> void:
	var rect: Rect2 = modal.panel_rect()
	assert_true(safe.grow(0.01).encloses(rect), "%s: the panel %s lies inside the safe area %s" % [name, rect, safe])
	var frame: StyleBox = modal._panel.get_theme_stylebox(&"panel")
	var content: float = modal._box.get_combined_minimum_size().y + frame.get_minimum_size().y
	if not scrolls:
		assert_true(content <= rect.size.y + 0.01, "%s: the content (%s high) fits the panel (%s high)" % [name, content, rect.size.y])
	assert_true(rect.size.x <= ModalPanel.WIDTH_MAX + 0.01)
	for button: TapButton in modal.buttons():
		assert_true(button.get_combined_minimum_size().y >= Layout.MIN_TOUCH - 0.01, "%s: the %s button keeps its touch size" % [name, button.text])


## A first move, so the game counts as started.
func begin_play(screen: PlayScreen) -> void:
	assert_true(screen.play_move(app_line(screen)[0]))


func app_line(screen: PlayScreen) -> PackedInt32Array:
	return screen.app.library.line(screen.game.mode, screen.game.deal)


## Every kind of ModalPanel, open one at a time over a started game. `check` gets its name and the panel.
func open_each(app: App, screen: PlayScreen, check: Callable) -> void:
	begin_play(screen)
	screen.open_pause()
	check.call("Pause", app.top_modal())
	screen.ask_end_game()
	check.call("End game confirm", app.top_modal())
	app.close_all_modals()
	screen.ask_restart()
	check.call("Restart confirm", app.top_modal())
	app.close_all_modals()
	app.open_number_dialog(screen.game.mode)
	check.call("Deal number", app.top_modal())
	app.close_all_modals()
	screen.won_result = {"best": [&"best_score", &"fewest_moves", &"best_time"], "unlocked": [&"table_2", &"back_2"]}
	app.settings.show_timer = true
	EndPanel.open(app, screen, true)
	check.call("You won", app.top_modal())
	app.close_all_modals()
	EndPanel.open(app, screen, false)
	check.call("Game ended", app.top_modal())
	app.close_all_modals()


# H1 -----------------------------------------------------------------------------------------------


func test_the_modal_layer_is_a_canvas_layer_above_every_page() -> void:
	var app: App = tree_app()
	var screen: PlayScreen = start(&"spider_2", app)
	begin_play(screen)
	assert_eq(layer_of(screen), 0, "the pages draw on the first layer")
	assert_eq(layer_of(screen.view), 0)
	screen.open_pause()
	var pause: Control = app.top_modal()
	assert_true(layer_of(pause) > layer_of(screen.hud), "Pause is on a layer above the pages")
	screen.ask_end_game()
	assert_true(layer_of(app.top_modal()) > layer_of(screen.view), "so is a confirm")
	app.close_all_modals()
	app.open_number_dialog(&"spider_2")
	assert_true(layer_of(app.top_modal()) > 0, "and the deal number dialog")
	app.close_all_modals()
	screen.won_result = {"best": [], "unlocked": []}
	EndPanel.open(app, screen, true)
	assert_true(layer_of(app.top_modal()) > layer_of(screen.view), "and the end screens")


func test_no_z_value_inside_the_table_reaches_a_modal() -> void:
	var app: App = tree_app()
	var screen: PlayScreen = start(&"spider_2", app)
	screen.open_pause()
	# A canvas layer is drawn after every item of the layers below it, whatever their z_index.
	var checked: int = 0
	for node: Node in screen.view.get_children():
		var item: Node2D = node as Node2D
		if item != null:
			item.z_index = RenderingServer.CANVAS_ITEM_Z_MAX
			assert_true(layer_of(item) < layer_of(app.top_modal()), "even at the highest z a table node is under the modal")
			checked += 1
	assert_true(checked > 0, "the view's own nodes were checked")
	screen.view.z_index = RenderingServer.CANVAS_ITEM_Z_MAX
	assert_true(layer_of(screen.view) < layer_of(app.top_modal()))


func test_the_modals_keep_the_apps_theme() -> void:
	var app: App = tree_app()
	var screen: PlayScreen = start(&"klondike_1", app)
	screen.open_pause()
	# A canvas layer is no Control, so the theme does not pass through it by itself.
	assert_eq(app._modal_layer.theme, app.theme)
	var changed: Settings = app.settings.copy()
	changed.high_contrast = true
	var before: Theme = app.theme
	app.apply_settings(changed)
	assert_ne(app.theme, before, "High contrast builds a new theme")
	assert_eq(app._modal_layer.theme, app.theme, "and the modals get it too")


func test_a_page_over_the_play_screen_hides_it_and_every_card() -> void:
	var app: App = tree_app()
	var screen: PlayScreen = start(&"spider_2", app)
	begin_play(screen)
	var cards: Array[Node] = [screen.view, screen.hud]
	for node: Node in screen.view.get_children():
		cards.append(node)   # the cards, the table and the marks hang under the view
	assert_true(shown(screen))
	screen.open_pause()
	(app.top_modal() as PausePanel).button_named(Texts.SETTINGS).tapped.emit()
	assert_true(app.top_page() is SettingsScreen)
	assert_false(shown(screen), "Settings from Pause: the play screen is hidden")
	for card: Node in cards:
		assert_false(shown(card), "and so is every card, whatever its z")
	app.handle_back()
	app.handle_back()
	assert_true(shown(screen))
	for opener: Callable in [app.open_about, app.open_stats, app.open_info, app.open_settings]:
		opener.call()
		assert_false(shown(screen))
		for card: Node in cards:
			assert_false(shown(card))
		app.pop_page()
	app.open_replay(screen.game.mode, screen.game.deal)
	assert_false(shown(screen), "the replay screen has its own table")
	for card: Node in cards:
		assert_false(shown(card))


func test_the_hud_and_the_coffee_button_stay_on_the_page_layer_and_hide_under_a_modal() -> void:
	var app: App = tree_app()
	var screen: PlayScreen = start(&"klondike_1", app)
	assert_eq(layer_of(screen.hud), 0)
	assert_eq(layer_of(screen.hud.coffee_button), 0)
	var shown_before: bool = screen.hud.coffee_button.visible
	screen.open_pause()
	assert_false(screen.hud.coffee_button.visible, "hidden while a modal is open")
	app.close_all_modals()
	assert_eq(screen.hud.coffee_button.visible, shown_before, "and back after")


func test_a_fold_with_a_modal_open_lays_the_modal_out_again_and_back_still_closes_it() -> void:
	var app: App = tree_app()
	var screen: PlayScreen = start(&"spider_1", app)
	begin_play(screen)
	screen.open_pause()
	var pause: PausePanel = app.top_modal() as PausePanel
	app.safe_override = Helper.INNER_SAFE
	app.apply_layout(Helper.INNER_VIEWPORT, Helper.INNER_SAFE)
	frames(pause)
	inside_safe(pause, Helper.INNER_SAFE, "Pause after unfolding")
	assert_eq(pause.size, Helper.INNER_VIEWPORT, "the scrim covers the whole inner window")
	app.safe_override = Helper.COVER_SAFE
	app.apply_layout(Helper.COVER_VIEWPORT, Helper.COVER_SAFE)
	frames(pause)
	inside_safe(pause, Helper.COVER_SAFE, "Pause after folding")
	assert_eq(app.handle_back(), &"modal")
	assert_eq(app.modal_count(), 0)


# H2 -----------------------------------------------------------------------------------------------


func test_every_modal_panel_lies_inside_the_safe_area_with_its_buttons_inside_it_on_the_cover() -> void:
	var app: App = tree_app()
	var screen: PlayScreen = start(&"freecell", app)
	var check: Callable = func(name: String, modal: Control) -> void:
		frames(modal)
		inside_safe(modal as ModalPanel, Helper.COVER_SAFE, name)
	open_each(app, screen, check)


func test_every_modal_panel_lies_inside_the_safe_area_with_its_buttons_inside_it_on_the_inner_screen() -> void:
	var app: App = tree_app(Helper.INNER_VIEWPORT, Helper.INNER_SAFE)
	var screen: PlayScreen = start(&"spider_2", app)
	var check: Callable = func(name: String, modal: Control) -> void:
		frames(modal)
		inside_safe(modal as ModalPanel, Helper.INNER_SAFE, name)
	open_each(app, screen, check)


func test_the_daily_win_screen_with_every_line_fits_the_cover() -> void:
	var app: App = tree_app()
	app.request_daily(&"tripeaks")
	var screen: PlayScreen = app.top_page() as PlayScreen
	screen.won_result = {"best": [&"best_score", &"fewest_moves", &"best_time"], "unlocked": [&"table_2", &"back_2"]}
	app.settings.show_timer = true
	var panel: EndPanel = EndPanel.open(app, screen, true)
	frames(panel)
	inside_safe(panel, Helper.COVER_SAFE, "daily win")
	assert_eq(panel.buttons().size(), 3, "Next deal, Show me how, Choose a game")


func test_a_panel_is_right_at_once_and_after_its_content_was_taller_for_a_moment() -> void:
	# QA H2: a CenterContainer kept the largest size it had while its labels were not yet wrapped,
	# and put the panel below the screen. Nothing may keep a size from a transient.
	var app: App = tree_app()
	var screen: PlayScreen = start(&"freecell", app)
	screen.won_result = {"best": [], "unlocked": []}
	var panel: EndPanel = EndPanel.open(app, screen, true)
	inside_safe(panel, Helper.COVER_SAFE, "at once")
	var tall: Label = panel.add_text("word ".repeat(2000))
	frames(panel)
	inside_safe(panel, Helper.COVER_SAFE, "with a very tall line", true)
	tall.get_parent().remove_child(tall)
	tall.free()
	frames(panel, 4)
	var rect: Rect2 = panel.panel_rect()
	inside_safe(panel, Helper.COVER_SAFE, "after it went")
	assert_near(rect.get_center().y, Helper.COVER_SAFE.get_center().y, 1.0, "and in the middle of the safe area again")


func test_content_taller_than_the_room_scrolls_inside_the_panel() -> void:
	var window: Vector2 = Vector2(1998.0, 700.0)
	var safe: Rect2 = Rect2(0.0, 0.0, 1998.0, 700.0)
	var app: App = tree_app(window, safe)
	var screen: PlayScreen = start(&"klondike_1", app)
	begin_play(screen)
	screen.open_pause()
	var pause: PausePanel = app.top_modal() as PausePanel
	frames(pause)
	var rect: Rect2 = pause.panel_rect()
	assert_true(safe.grow(0.01).encloses(rect), "the panel %s is inside a short window %s" % [rect, safe])
	var frame: StyleBox = pause._panel.get_theme_stylebox(&"panel")
	var content: float = pause._box.get_combined_minimum_size().y + frame.get_minimum_size().y
	assert_true(content > rect.size.y, "the content (%s) is taller than the room, so the panel is as tall as the room allows (%s)" % [content, rect.size.y])
	assert_near(rect.size.y, safe.size.y - 2.0 * ModalPanel.EDGE_MARGIN, 0.01)
	assert_eq(pause._scroll.vertical_scroll_mode, ScrollContainer.SCROLL_MODE_AUTO, "and the rest scrolls inside the panel")


func test_the_deal_number_dialog_sits_in_the_upper_half() -> void:
	var app: App = tree_app()
	app.open_number_dialog(&"klondike_1")
	var dialog: DealNumberDialog = app.top_modal() as DealNumberDialog
	frames(dialog)
	var rect: Rect2 = dialog.panel_rect()
	assert_true(Rect2(Helper.COVER_SAFE.position, Vector2(Helper.COVER_SAFE.size.x, Helper.COVER_SAFE.size.y / 2.0)).grow(0.01).encloses(rect), "in the upper half, clear of the keyboard: %s" % rect)
