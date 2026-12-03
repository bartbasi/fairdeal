# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends "res://tests/ui/play_base.gd"
## About and its license pages (playbook 6.3, 16.3, 15, CLAUDE.md): the brand block in the first
## screenful, the sections in order, the links through Links only, the license texts read from
## their files, reflowed and built in pieces.


func _about(window: Vector2 = Helper.COVER_VIEWPORT, safe: Rect2 = Helper.COVER_SAFE) -> AboutScreen:
	var app: App = make_app(window, safe)
	app.push_page(Control.new())
	app.open_about()
	return app.top_page() as AboutScreen


func _texts(node: Node, found: PackedStringArray) -> PackedStringArray:
	if node is Label:
		found.append((node as Label).text)
	elif node is Button:
		found.append((node as Button).text)
	for child: Node in node.get_children():
		_texts(child, found)
	return found


func test_the_brand_block_is_exactly_the_playbooks() -> void:
	var about: AboutScreen = _about()
	assert_eq(about.title_label.text, "About")
	assert_true(about.wordmark.with_mark, "About draws the wordmark with the mark")
	assert_eq(about.version_label.text, "Version " + str(ProjectSettings.get_setting("application/config/version", "")))
	assert_eq(about.made_by_label.text, "Made by Bart Basi")
	assert_eq(about.copyright_label.text, "Copyright 2026 Play, Inc.")
	assert_eq(about.source_button.text, "Source code: github.com/bartbasi/fairdeal")
	for label: Label in [about.version_label, about.made_by_label, about.copyright_label]:
		assert_eq(label.theme_type_variation, &"", "normal body text, not small and not muted")
	assert_eq(about.made_by_label.theme_type_variation, about.copyright_label.theme_type_variation, "the same weight")


func test_the_page_fits_the_cover_width_and_no_card_is_pushed_wider_than_its_column() -> void:
	var about: AboutScreen = _about()
	var column: float = minf(PageScreen.WIDTH_MAX, Helper.COVER_SAFE.size.x - 2.0 * PageScreen.MARGIN)
	assert_true(about.content.get_combined_minimum_size().x <= column, "the longest license row wraps instead of widening every card")


func test_the_whole_brand_block_is_in_the_first_screenful_at_the_cover_and_inner_sizes() -> void:
	var theme: Theme = UiTheme.build(false)
	var font: Font = theme.get_font(&"font", &"Label")
	var size: int = theme.get_font_size(&"font_size", &"Label")
	var line: float = font.get_height(size)
	for entry: Array in [[Helper.COVER_VIEWPORT, Helper.COVER_SAFE], [Helper.INNER_VIEWPORT, Helper.INNER_SAFE]]:
		clean()
		var window: Vector2 = entry[0]
		var safe: Rect2 = entry[1]
		var about: AboutScreen = _about(window, safe)
		assert_eq(about.content.get_child(0), about.source_button.get_parent().get_parent(), "the brand block is the first card, source line in it")
		var width: float = minf(PageScreen.WIDTH_MAX, safe.size.x - 2.0 * PageScreen.MARGIN) - 64.0
		var source_width: float = font.get_string_size(about.source_button.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size).x
		var source_lines: float = ceilf(source_width / (width - 80.0))
		var source_h: float = maxf(Layout.MIN_TOUCH, source_lines * line + 40.0)
		var block: float = 56.0 + about.wordmark.custom_minimum_size.y + 3.0 * line + source_h + 4.0 * 14.0
		var bar: float = Layout.MIN_TOUCH + PageScreen.GAP
		var visible_height: float = safe.size.y - 2.0 * PageScreen.MARGIN - bar
		assert_true(block <= visible_height, "%s: the block takes %d of %d" % [window, int(block), int(visible_height)])
		assert_eq(about.scroll.scroll_vertical, 0, "opens at the top")


func test_the_sections_come_in_order_and_say_what_the_playbook_says() -> void:
	var about: AboutScreen = _about()
	var all: PackedStringArray = _texts(about, PackedStringArray())
	var at: Callable = func(text: String) -> int: return all.find(text)
	var order: Array = ["What it is", "Offline, no data", "Supporting Fair Deal Solitaire", "Licenses", "Feedback"]
	var last: int = -1
	for title: String in order:
		var index: int = at.call(title)
		assert_true(index > last, "%s comes after the one before" % title)
		last = index
	assert_true(all.has("Fair Deal Solitaire works fully offline. It collects no data, has no ads or accounts and asks for no permissions. Only three buttons open another app on your phone: Buy me a coffee and the source code link open your browser, and Send feedback opens your email app with a draft you can edit. The app itself sends nothing."))
	assert_true(all.has("Fair Deal Solitaire is free, with no ads and no tracking, and it always will be. If you'd like to support more games like it, you can buy me a coffee. Never expected, always appreciated."))
	assert_true(all.has("Fair Deal Solitaire is free software: you can share and change it under the GNU General Public License, version 3, with additional terms. Any copy keeps the attribution above, and changed versions are marked as changed. Fair Deal Solitaire comes with no warranty."))
	assert_true(all.has("I'd love to hear what you think: what you enjoyed, where you got stuck, and what you'd like to see next."))
	for text: String in all:
		assert_false(text.contains("two additional") or text.contains("three additional") or text.contains("2 additional") or text.contains("3 additional"), "never counts the terms: %s" % text)
		assert_false(text.contains("—"), "no em dash")
		assert_false(text.contains("https://"), "no address is shown as text")


func test_the_coffee_button_sits_in_its_own_section_after_offline_and_before_licenses() -> void:
	var about: AboutScreen = _about()
	var cards: Array = about.content.get_children()
	var support: Node = about.coffee_button.get_parent().get_parent()
	var licenses: Node = about.license_buttons[&"app"].get_parent().get_parent()
	assert_true(cards.find(support) < cards.find(licenses))
	assert_eq(about.coffee_button.theme_type_variation, UiTheme.QUIET_BUTTON)
	about.coffee_button.tapped.emit()
	assert_eq(opened, [Links.COFFEE_URL] as Array[String])


func test_the_source_and_feedback_buttons_hand_their_constants_to_the_opener_once() -> void:
	var about: AboutScreen = _about()
	about.source_button.tapped.emit()
	assert_eq(opened, [Links.SOURCE_URL] as Array[String])
	opened.clear()
	about.feedback_button.tapped.emit()
	assert_eq(opened.size(), 1)
	assert_true(opened[0].begins_with("mailto:bartbasi@gmail.com?subject="), "to the one address")
	assert_true(opened[0].contains(Links.version()))
	assert_eq(about.feedback_button.text, "Send feedback")
	assert_eq(about.app.modal_count(), 0)


func test_each_license_row_opens_its_page_and_back_returns_to_about() -> void:
	var about: AboutScreen = _about()
	var app: App = about.app
	var rows: Array = [[&"app", "Fair Deal Solitaire"], [&"engine", "Godot Engine"], [&"android", "Android libraries"], [&"font", "Outfit font"]]
	for row: Array in rows:
		var button: TapButton = about.license_buttons[row[0]]
		assert_true(button.text.begins_with(row[1]), row[1])
		button.tapped.emit()
		var page: LicenseScreen = app.top_page() as LicenseScreen
		assert_not_null(page, row[1])
		assert_eq(page.title_label.text, row[1])
		assert_false(page.missing, "%s reads" % row[1])
		assert_true(page.labels.size() > 0)
		app.handle_back()
		assert_eq(app.top_page(), about)
	assert_eq(about.license_buttons[&"app"].text, "Fair Deal Solitaire\nGNU GPL version 3, with additional terms")
	assert_eq(about.license_buttons[&"engine"].text, "Godot Engine\nMIT license and its parts")
	assert_eq(about.license_buttons[&"font"].text, "Outfit font\nSIL Open Font License 1.1")


func test_the_license_pages_hold_the_files_and_the_engine_texts() -> void:
	var notice: PackedStringArray = LicenseText.paragraphs(LicenseText.APP)
	var joined: String = "\n".join(notice)
	assert_true(joined.contains("Copyright 2026 Play, Inc."))
	assert_true(joined.contains("Based on Fair Deal Solitaire, designed and written by Bart Basi, with assistance from Claude."), "the attribution term reads as one paragraph")
	assert_true(joined.contains("GNU GENERAL PUBLIC LICENSE"), "NOTICE, then the GPL text")
	assert_true(joined.find("Third party parts") < joined.find("GNU GENERAL PUBLIC LICENSE"))
	var engine: String = "\n".join(LicenseText.paragraphs(LicenseText.ENGINE))
	assert_true(engine.contains(Engine.get_license_text().split("\n")[0].strip_edges()), "the engine's own text")
	assert_true(engine.contains("Godot Engine contributors"))
	assert_true(engine.contains("Apache-2.0"))
	var font: String = "\n".join(LicenseText.paragraphs(LicenseText.FONT))
	assert_true(font.contains("SIL OPEN FONT LICENSE Version 1.1"))
	var android: String = "\n".join(LicenseText.paragraphs(LicenseText.ANDROID))
	for name: String in ["AndroidX", "Kotlin standard library", "kotlinx.coroutines", "JetBrains Java Annotations", "JSpecify", "Guava", "LLVM libc++", "with LLVM exceptions"]:
		assert_true(android.contains(name), name)
	assert_true(android.contains("Apache License, version 2.0"))


func test_the_parts_list_names_every_part_notice_names() -> void:
	var notice: String = " ".join(FileAccess.get_file_as_string("res://NOTICE").split("\n"))
	while notice.contains("  "):
		notice = notice.replace("  ", " ")
	for name: String in ["AndroidX libraries", "Kotlin standard library", "kotlinx.coroutines", "JetBrains", "JSpecify", "Guava", "LLVM libc++", "Outfit"]:
		assert_true(notice.contains(name), "NOTICE names %s" % name)
	var parts: String = " ".join(LicenseText.ANDROID_PARTS)
	for name: String in ["AndroidX libraries", "Kotlin standard library", "kotlinx.coroutines", "JetBrains", "JSpecify", "Guava", "LLVM libc++"]:
		assert_true(parts.contains(name), "the About list names %s" % name)


func test_reflow_joins_wrapped_text_and_keeps_the_lines_of_short_blocks() -> void:
	var long_a: String = "This line is long enough to be a line of running text, wrapped by hand"
	var text: String = long_a + "\r\nsecond line.\r\n\r\n   Indented\nnext   \n\n\nLast"
	var result: PackedStringArray = LicenseText.reflow(text)
	assert_eq(result, PackedStringArray([long_a + " second line.", "Indented\nnext", "Last"]))
	assert_eq(LicenseText.reflow(""), PackedStringArray())
	assert_eq(LicenseText.reflow("\n\n"), PackedStringArray())
	# Every word of the GPL survives, in order, and its running text is still joined.
	var gpl: String = FileAccess.get_file_as_string("res://LICENSE")
	var flat: String = " ".join(LicenseText.reflow(gpl)).replace("\n", " ")
	assert_eq(flat.split(" ", false).size(), gpl.replace("\n", " ").split(" ", false).size(), "no word lost or joined")
	assert_true(gpl.split(" ", false).size() > 5000)
	var broken: int = 0
	for paragraph: String in LicenseText.reflow(gpl):
		if paragraph.contains("\n"):
			broken += 1
	assert_true(broken <= 3, "only a title block keeps its lines in the GPL, not %d paragraphs" % broken)


func test_the_copyright_line_of_notice_shows_on_a_line_of_its_own() -> void:
	var lines: PackedStringArray = PackedStringArray()
	for paragraph: String in LicenseText.paragraphs(LicenseText.APP):
		lines.append_array(paragraph.split("\n"))
	assert_true(lines.has("Copyright 2026 Play, Inc."), "exactly this line, alone")
	assert_true(lines.has("Fair Deal Solitaire"), "the name above it")
	assert_false("\n".join(LicenseText.paragraphs(LicenseText.APP)).contains("Fair Deal Solitaire Copyright"))
	# The label of that paragraph shows both lines.
	var app: App = make_app()
	app.open_license(LicenseText.APP)
	var page: LicenseScreen = app.top_page() as LicenseScreen
	assert_eq(page.labels[0].text, "Fair Deal Solitaire\nCopyright 2026 Play, Inc.")


func test_a_license_page_builds_in_pieces_and_never_all_at_once() -> void:
	var app: App = make_app()
	app.open_license(LicenseText.APP)
	var page: LicenseScreen = app.top_page() as LicenseScreen
	var total: int = LicenseText.paragraphs(LicenseText.APP).size()
	assert_true(total > LicenseScreen.FIRST_PIECE * 3, "a long text")
	assert_eq(page.labels.size(), LicenseScreen.FIRST_PIECE, "only the first piece when it opens")
	assert_eq(page.pending.size(), total - LicenseScreen.FIRST_PIECE)
	assert_true(page.is_processing())
	var steps: int = 0
	while page.build_next(LicenseScreen.PIECE) > 0:
		steps += 1
		assert_true(steps < total, "it ends")
	assert_true(steps >= 2, "in more than one piece")
	assert_eq(page.pending.size(), 0)
	# Paragraphs are labels that wrap; one separator line is not a label.
	assert_true(page.labels.size() >= total - 2)
	assert_eq(page.scroll.scroll_vertical, 0)


func test_an_unreadable_text_shows_the_missing_line() -> void:
	var app: App = make_app()
	# The text of a file that is gone: empty paragraphs give the missing line.
	var page: LicenseScreen = LicenseScreen.new()
	page.app = app
	page.which = &"app"
	page.build_frame("Fair Deal Solitaire")
	page.pending = PackedStringArray()
	page.missing = true
	assert_eq(LicenseText.MISSING, "This text could not be read in this copy of Fair Deal Solitaire. Installing the app again should bring it back.")
	assert_eq(LicenseText.reflow(""), PackedStringArray(), "an empty file gives nothing to show")
	page.free()


func test_settings_and_the_front_door_open_about() -> void:
	var app: App = make_app()
	app.push_page(Control.new())
	app.open_settings()
	var settings: SettingsScreen = app.top_page() as SettingsScreen
	settings.about_button.tapped.emit()
	assert_true(app.top_page() is AboutScreen)
	assert_eq(app.handle_back(), &"page")
	assert_eq(app.top_page(), settings)


func test_about_is_always_scrolled_to_the_top() -> void:
	var about: AboutScreen = _about()
	about.scroll.scroll_vertical = 500
	about.scroll_to_top()
	assert_eq(about.scroll.scroll_vertical, 0)
	about.app.open_license(LicenseText.APP)
	about.app.handle_back()
	assert_eq(about.scroll.scroll_vertical, 0)
