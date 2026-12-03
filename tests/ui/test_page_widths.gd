# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends "res://tests/ui/play_base.gd"
## No scrolling page is wider than its scroll area, and its side margins are equal, at the Fold5
## cover and inner sizes. A control that asks for more width than the page has would widen the
## whole page and push its cards off center, so every control's own minimum width is checked with
## the app's theme.

const WINDOWS: Array = [
	["cover", Vector2(1080.0, 2767.0), Rect2(0.0, 102.0, 1080.0, 2601.0)],
	["inner", Vector2(1998.0, 2400.0), Rect2(0.0, 0.0, 1998.0, 2261.0)],
]
const PAGES: Array[StringName] = [&"about", &"license", &"settings", &"info", &"stats", &"choice"]


func _open(app: App, which: StringName) -> Control:
	app.push_page(Control.new())
	match which:
		&"about":
			app.open_about()
		&"license":
			app.open_license(LicenseText.APP)
		&"settings":
			app.open_settings()
		&"info":
			app.open_info()
		&"stats":
			app.open_stats()
		_:
			app.open_game_choice()
	return app.top_page()


func _themed(node: Node, theme: Theme) -> void:
	if node is Control:
		(node as Control).theme = theme
	for child: Node in node.get_children():
		_themed(child, theme)


## The widest minimum width of any control below `node`.
func _widest(node: Node, found: Array) -> float:
	var widest: float = 0.0
	if node is Control and (node as Control).visible:
		var need: float = (node as Control).get_combined_minimum_size().x
		if need > widest:
			widest = need
			found.clear()
			found.append(node)
	for child: Node in node.get_children():
		var inner: float = _widest(child, found)
		widest = maxf(widest, inner)
	return widest


func test_no_page_is_wider_than_its_scroll_area_and_its_margins_are_equal() -> void:
	var theme: Theme = UiTheme.build(false)
	for entry: Array in WINDOWS:
		for which: StringName in PAGES:
			clean()
			var window: Vector2 = entry[1]
			var safe: Rect2 = entry[2]
			var app: App = make_app(window, safe)
			var page: Control = _open(app, which)
			_themed(page, theme)
			var where: String = "%s %s" % [entry[0], which]
			var frame: Control = page.get("_frame")
			var scroll: ScrollContainer = page.get("scroll") if page is PageScreen else page.get("_scroll")
			var content: Control = page.get("content") if page is PageScreen else page.get("_content")
			var left: float = frame.position.x - safe.position.x
			var right: float = safe.end.x - (frame.position.x + frame.size.x)
			assert_true(absf(left - right) <= 2.0, "%s: margins %f and %f" % [where, left, right])
			assert_true(left > 0.0, "%s: a margin on both sides" % where)
			assert_eq(scroll.horizontal_scroll_mode, ScrollContainer.SCROLL_MODE_DISABLED, "%s: no horizontal scrolling" % where)
			assert_eq(scroll.vertical_scroll_mode, ScrollContainer.SCROLL_MODE_SHOW_NEVER, "%s: no bar takes room from one side" % where)
			var room: float = frame.size.x
			var found: Array = []
			var widest: float = _widest(content, found)
			assert_true(widest <= room + 0.01, "%s: a control asks for %d of %d lpx: %s" % [where, int(widest), int(room), found[0] if not found.is_empty() else "?"])
			assert_true(content.get_combined_minimum_size().x <= room + 0.01, "%s: the content asks for %d of %d" % [where, int(content.get_combined_minimum_size().x), int(room)])
