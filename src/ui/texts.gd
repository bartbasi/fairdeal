# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name Texts extends RefCounted
## Every line of player text the play screens use, in one place. The wording of the messages
## is RULES.md's (the rule numbers are in the comments). A line written by the ui-engineer
## because RULES gives none is marked "ours".

const TITLE: String = "Fair Deal Solitaire"   # the name, confirmed at hard stop A
const COFFEE: String = "Buy me a coffee"      # CLAUDE.md, 2026-11-08: one label, normal case

# RULES 5.4.2, 6.4.9, 10.3.3, 10.3.5, 11.2, 14.1.3, 8.4.4, 8.6.1, 7.5.3, 2.5, 15.4, 16.4.1, 4.2
const DEAL_BLOCKED: String = "Fill every empty column before you deal a new row."
const NO_WAY: String = "There is no way to win from here. Undo can take you back."
const NO_HELPFUL: String = "No helpful move found. Try Undo or Restart."
const CHECK_YES: String = "Yes, you can still win from here."
const CHECK_NO: String = "No, this position can't be won. Undo can take you back."
const CHECK_UNSURE: String = "Not sure. We couldn't finish checking in time."
const END_TITLE: String = "End this game?"
const END_TEXT: String = "It will count as not won."
const END_BUTTON: String = "End game"
const KEEP_BUTTON: String = "Keep playing"
const RESTART_TEXT: String = "Start this deal over? Hints you paid for stay paid."
const NO_MOVES: String = "No moves left."
const NO_MORE_MOVES: String = "No more moves."
const WINNABLE_NOTE: String = "Winnable deal: we checked that this deal can be won."
const RANDOM_NOTE: String = "Random deal: it may not be possible to win."
const NEW_BACK: String = "New card back unlocked. Choose it in Settings."
const NEW_TABLE: String = "New table unlocked. Choose it in Settings."
const NOT_PLAYED: String = "Not played yet"
const IN_PROGRESS: String = "In progress"
const WON: String = "Won"
const PLAYED: String = "Played"
const FULL_HISTORY: String = "This game has reached its move limit. Use Undo or Restart deal to keep playing."   # RULES 8.1.5
const DAMAGED: String = "This copy of Fair Deal Solitaire is damaged. Installing it again should fix it."

# Ours.
const PLAY: String = "Play"
const SETTINGS: String = "Settings"
const INFO: String = "Info"
const ABOUT: String = "About"
const STATISTICS: String = "Statistics"
const BACK: String = "Back"
const MENU: String = "Menu"
const UNDO: String = "Undo"
const FINISH: String = "Finish"
const LOOKING: String = "Looking"
const CHECKING: String = "Checking"   # RULES 21.3.1
const PAUSED: String = "Paused"
const RESUME: String = "Resume"
const RESTART_DEAL: String = "Restart deal"
const START_OVER: String = "Start over"
const GAME_ENDED: String = "Game ended"   # RULES 21.7.2
const GAME_IN_PROGRESS: String = "Game in progress"   # RULES 21.2.2
const SHOW_ME_HOW: String = "Show me how"
const MAIN_MENU: String = "Main menu"
const CONTINUE: String = "Continue"
const DAILY_DEAL: String = "Daily Deal"
const PLAY_AGAIN: String = "Play again"
const CHOOSE_GAME: String = "Choose a game"
const NEW_WINNABLE: String = "New winnable deal"
const NEW_RANDOM: String = "New random deal"
const NEXT_DEAL: String = "Next deal"
const YOU_WON: String = "You won"
const NEW_BEST: String = "New best"

# "Show me how" (RULES 17.4, ARCH 5.5). Cancel, Pause, Step and the move counter are ours.
const SEARCHING: String = "Looking for a winning line"
const CANT_BE_WON: String = "This deal can't be won. That's why our default deals are checked first."
const NO_LINE_IN_TIME: String = "We couldn't find a winning line in time."
const REPLAY_FAILED: String = "This replay could not be played in this copy of Fair Deal Solitaire. Installing the app again should fix it."
const CANCEL: String = "Cancel"
const PAUSE: String = "Pause"
const STEP: String = "Step"

# The deal number dialog (ARCH 3.5). The hint line is ARCH 3.5's; "Type a number" is RULES 21.2.4.
const TYPE_NUMBER: String = "Type a number"
const NUMBER_HINT: String = "Type a number from 1 to 999999."

# Levels (RULES 20.1.6, 20.4.1, 21.2.4). The row's order is Progress.CHOICES.
const LEVEL_ANY: String = "Any"
const LEVEL_EASIER: String = "Easier"
const LEVEL_HARDER: String = "Harder"
const LEVEL_NOTE: String = "Easier means our solver's quick first search won the deal. The solver sees every card."

const GAMES: Array[StringName] = [&"klondike", &"spider", &"freecell", &"tripeaks"]


static func game_name(game_id: StringName) -> String:
	match game_id:
		&"klondike":
			return "Klondike"
		&"spider":
			return "Spider"
		&"freecell":
			return "FreeCell"
	return "TriPeaks"


static func mode_name(mode: StringName) -> String:
	match mode:
		Modes.KLONDIKE_1:
			return "Klondike Draw 1"
		Modes.KLONDIKE_3:
			return "Klondike Draw 3"
		Modes.SPIDER_1:
			return "Spider 1 suit"
		Modes.SPIDER_2:
			return "Spider 2 suits"
		Modes.SPIDER_4:
			return "Spider 4 suits"
		Modes.FREECELL:
			return "FreeCell"
	return "TriPeaks"


## The short label of a mode on its game card: "Draw 1", "2 suits", and so on.
static func variant_name(mode: StringName) -> String:
	match mode:
		Modes.KLONDIKE_1:
			return "Draw 1"
		Modes.KLONDIKE_3:
			return "Draw 3"
		Modes.SPIDER_1:
			return "1 suit"
		Modes.SPIDER_2:
			return "2 suits"
		Modes.SPIDER_4:
			return "4 suits"
	return mode_name(mode)


## The modes of one game, in order: Klondike Draw 1 and 3, Spider 1, 2 and 4 suits.
static func modes_of(game_id: StringName) -> Array[StringName]:
	var result: Array[StringName] = []
	for mode: StringName in Modes.ALL:
		if Modes.game_of(mode) == game_id:
			result.append(mode)
	return result


## "4:07" or "1:02:03".
static func time_text(ms: int) -> String:
	var seconds: int = maxi(0, ms) / 1000
	var hours: int = seconds / 3600
	var minutes: int = (seconds % 3600) / 60
	if hours > 0:
		return "%d:%02d:%02d" % [hours, minutes, seconds % 60]
	return "%d:%02d" % [minutes, seconds % 60]


## RULES 6.4.8: the FreeCell limit line, "" for any other game.
static func limit_text(board: Board) -> String:
	if Modes.game_of(board.mode) != &"freecell":
		return ""
	var limits: Vector2i = Rules.freecell_limits(board)
	var text: String = "Move up to %d card%s" % [limits.x, "" if limits.x == 1 else "s"]
	if limits.y > 0:
		text = "Move up to %d card%s (%d into an empty column)" % [limits.x, "" if limits.x == 1 else "s", limits.y]
	return text


## RULES 10.1.4 and 11.3: a button that shows its cost before the tap.
static func hint_label() -> String:
	return "Hint %d" % Scoring.HINT_COST


## `stacked` breaks the label in two for a 160 lpx button: "Can I still" over "win? 20". On a wide
## button it is one line.
static func check_label(stacked: bool = false) -> String:
	return ("Can I still\nwin? %d" if stacked else "Can I still win? %d") % Scoring.CHECK_COST


## RULES 20.6.1, 21.3.2: "deal 4417", then the tag of App.deal_tag(): " (Random)", " (Easier)",
## " (Harder)" or nothing.
static func deal_text(deal: int, tag: StringName, capital: bool = false) -> String:
	return "%s %d%s" % ["Deal" if capital else "deal", deal, tag_text(tag)]


## RULES 21.3.2, 21.3.6: the words put in front of a daily deal's mode.
const DAILY_PREFIX: String = "Daily: "


## RULES 21.3.2: the full form of the deal line, "Daily: Klondike Draw 1, deal 372533 (Harder)". Pause
## shows it always (21.4.5).
static func full_deal_line(mode: StringName, daily: bool, deal: int, tag: StringName) -> String:
	return "%s, %s" % [mode_line(mode, daily), deal_text(deal, tag)]


## The mode, with "Daily: " in front of a daily deal's.
static func mode_line(mode: StringName, daily: bool) -> String:
	return (DAILY_PREFIX if daily else "") + mode_name(mode)


## RULES 21.3.6, portrait: the forms of the first line of the top bar, longest first. A shorter form
## only drops words from the front. For a deal that is not a daily the first two are the same.
static func portrait_forms(mode: StringName, daily: bool, deal: int, tag: StringName) -> PackedStringArray:
	return PackedStringArray([
		full_deal_line(mode, daily, deal, tag),
		full_deal_line(mode, false, deal, tag),
		deal_text(deal, tag, true),
	])


## RULES 21.3.6, landscape: the forms of the mode line, longest first.
static func mode_forms(mode: StringName, daily: bool) -> PackedStringArray:
	return PackedStringArray([mode_line(mode, daily), mode_line(mode, false)])


## RULES 21.3.6, landscape: the forms of the deal line, longest first. The last resort drops "Deal ".
static func deal_forms(deal: int, tag: StringName) -> PackedStringArray:
	return PackedStringArray([deal_text(deal, tag, true), "%d%s" % [deal, tag_text(tag)]])


## The tag after a deal number, with its leading space. Empty for any other tag.
static func tag_text(tag: StringName) -> String:
	match tag:
		&"random":
			return " (Random)"
		&"easier":
			return " (%s)" % LEVEL_EASIER
		&"harder":
			return " (%s)" % LEVEL_HARDER
	return ""


## The name of a level choice: "Any", "Easier" or "Harder".
static func level_name(choice: StringName) -> String:
	match choice:
		&"easier":
			return LEVEL_EASIER
		&"harder":
			return LEVEL_HARDER
	return LEVEL_ANY


## RULES 20.6.4: "FreeCell (Easier)", or the mode's name alone when `level` is &"".
static func mode_with_level(mode: StringName, level: StringName) -> String:
	var name: String = mode_name(mode)
	if level == &"easier" or level == &"harder":
		return "%s (%s)" % [name, level_name(level)]
	return name


## RULES 6.4.9: N is the limit that refused the move.
static func over_limit(limit: int) -> String:
	return "You can move up to %d card%s right now." % [limit, "" if limit == 1 else "s"]
