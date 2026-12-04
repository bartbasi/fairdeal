# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name InfoScreen extends PageScreen
## Info (playbook 6.2, RULES 18): what the deals are, how scores and hints work, and each game's
## short how to play and full rules, with a small example drawn by the game's own card code. It
## opens only when tapped and always scrolled to the top.

var example_rows: Array[CardRow] = []


static func create(app_root: App) -> InfoScreen:
	var screen: InfoScreen = InfoScreen.new()
	screen.app = app_root
	screen._build()
	return screen


func _build() -> void:
	build_frame(InfoText.TITLE)
	var playing: VBoxContainer = add_card()
	add_label(playing, InfoText.PLAYING_TITLE, UiTheme.HEADING)
	add_label(playing, InfoText.PLAYING)
	var deals: VBoxContainer = add_card()
	add_label(deals, InfoText.DEALS_TITLE, UiTheme.HEADING)
	for paragraph: String in InfoText.DEALS:
		add_label(deals, paragraph)
	for paragraph: String in InfoText.level_paragraphs(modes_with_levels()):
		add_label(deals, paragraph)
	add_label(deals, InfoText.DEALS_LAST)
	var scores: VBoxContainer = add_card()
	add_label(scores, InfoText.SCORES_TITLE, UiTheme.HEADING)
	for paragraph: String in InfoText.SCORES:
		add_label(scores, paragraph)
	for game: Dictionary in InfoText.GAMES:
		_add_game(game)
	app.settings_changed.connect(_on_settings_changed)
	visibility_changed.connect(scroll_to_top)
	scroll_to_top()


## The modes whose library has levels, asked of the library each time Info opens (RULES 18.1).
func modes_with_levels() -> Array[StringName]:
	var result: Array[StringName] = []
	for mode: StringName in Modes.ALL:
		if app.library.has_levels(mode):
			result.append(mode)
	return result


func _add_game(game: Dictionary) -> void:
	var box: VBoxContainer = add_card()
	add_label(box, game["name"], UiTheme.HEADING)
	add_label(box, InfoText.HOW_TO_PLAY, UiTheme.CAPTION)
	add_label(box, game["how"])
	var row: CardRow = CardRow.new()
	var cards: Array[Vector2i] = []
	for card: Vector2i in game["cards"]:
		cards.append(card)
	row.set_cards(cards, game["step"])
	row.set_look(app.look())
	box.add_child(row)
	example_rows.append(row)
	add_label(box, game["caption"], UiTheme.CAPTION)
	add_label(box, InfoText.FULL_RULES, UiTheme.CAPTION)
	for rule: String in game["rules"]:
		add_label(box, "- " + rule)


func _on_settings_changed(_old: Settings) -> void:
	for row: CardRow in example_rows:
		row.set_look(app.look())
