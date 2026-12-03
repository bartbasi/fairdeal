# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name Texts extends RefCounted
## Every line of player text the play screens use, in one place. The wording of the messages
## is RULES.md's (the rule numbers are in the comments). A line written by the ui-engineer
## because RULES gives none is marked "ours".

const TITLE: String = "Fair Deal Solitaire"   # the working name until the app has its wordmark
const COFFEE: String = "Buy me a coffee"      # CLAUDE.md, 2026-11-08: one label, normal case

# RULES 5.4.2, 6.4.9, 10.3.3, 10.3.5, 11.2, 14.1.3, 8.4.4, 8.6.1, 7.5.3, 2.5, 15.4, 16.4.1, 4.2
const DEAL_BLOCKED: String = "Fill every empty column before you deal a new row."
const NO_WAY: String = "There is no way to win from here. Undo can take you back."
const NO_HELPFUL: String = "No helpful move found. Try Undo or Restart."
const CHECK_YES: String = "Yes, you can still win from here."
const CHECK_NO: String = "No, this position can't be won. Undo can take you back."
const CHECK_UNSURE: String = "Not sure. We couldn't finish checking in time."
const END_TITLE: String = "End this game?"
const END_TEXT: String = "End this game? It will count as not won."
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
const FULL_HISTORY: String = "This game is too long to go on. Undo or Restart to keep playing."   # ARCH 4.2
const DAMAGED: String = "This copy of Fair Deal Solitaire is damaged. Installing it again should fix it."

# Ours.
const PLAY: String = "Play"
const BACK: String = "Back"
const MENU: String = "Menu"
const UNDO: String = "Undo"
const FINISH: String = "Finish"
const LOOKING: String = "Looking"
const PAUSED: String = "Paused"
const RESUME: String = "Resume"
const RESTART_DEAL: String = "Restart deal"
const START_OVER: String = "Start over"
const NEW_GAME: String = "New game"
const MAIN_MENU: String = "Main menu"
const CONTINUE: String = "Continue"
const DAILY_DEAL: String = "Daily Deal"
const PLAY_AGAIN: String = "Play again"
const CHOOSE_GAME: String = "Choose a game"
const NEW_WINNABLE: String = "New winnable deal"
const NEW_RANDOM: String = "New random deal"
const NEXT_DEAL: String = "Next deal"
const NEW_DEAL: String = "New deal"
const YOU_WON: String = "You won"
const NEW_BEST: String = "New best"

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


static func check_label() -> String:
	return "Can I still win? %d" % Scoring.CHECK_COST
