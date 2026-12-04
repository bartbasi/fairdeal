# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name InfoText extends RefCounted
## The words of the Info screen. RULES 18.1 to 18.6 are copied here as they stand. The two level
## paragraphs of 18.1 are built by level_paragraphs() from the modes that have levels. Lines marked
## "ours" are the ui-engineer's: RULES gives none. Rule numbers are never shown.

const TITLE: String = "Info"

# Ours: how to play the cards with a finger (RULES 13).
const PLAYING_TITLE: String = "Playing"
const PLAYING: String = "Tap a card to send it to the best place it can go. You can also drag a card, or a group of cards, to where you want it. A drop that does not fit sends the cards back."

const DEALS_TITLE: String = "About the deals"   # RULES 18.1, title ours
const DEALS: PackedStringArray = [
	"Every deal has a number. You can type a number to play that deal again, or share it with a friend.",
	"Winnable deals are the default. Before a winnable deal ships, our solver has played it all the way to a win, seeing every card, even the face-down ones. So a win is always there to be found. It may still be hard.",
	"Random deals are any shuffle at all. Some of them can't be won by anyone.",
]
## After the level paragraphs (RULES 18.1).
const DEALS_LAST: String = "Restart takes you back to the start of the same deal. Undo is free and has no limit."

## RULES 18.1: the first level paragraph, with the list of modes in front, and the line about the others.
const LEVELS_BEFORE: String = "In "
const LEVELS_AFTER: String = ", winnable deals have a level: Easier or Harder. Our solver tries a quick search first, and a bigger one only when the quick one fails. Easier means the quick search won the deal. Harder means it needed the bigger one. A level compares deals of the same game and mode only. The solver sees every card, even the face-down ones, and you don't, so a deal can feel harder or easier than its level. Both can be won. Random deals have no level, and some of them are harder than any winnable deal."
const LEVELS_OTHER: String = "Deals in the other games and modes have no levels."

const SCORES_TITLE: String = "Scores and hints"   # RULES 18.2
const SCORES: PackedStringArray = [
	"You earn points for real progress, like a card reaching a foundation. Undo takes back the points the move earned. Time never changes your score.",
	"A hint shows one good move and costs 20 points. If you have fewer points than that, your score shows 0 and the rest comes out of the next points you earn. You can always take a hint.",
	"\"Can I still win?\" checks your game for a few seconds and answers yes, no, or not sure. A yes or no costs 20 points, like a hint. Not sure is free.",
	"Spider 4 suits is the hardest game to check. There the check often runs out of time and says not sure, and a hint is more often a sensible move than one we checked still leads to a win.",
]

const HOW_TO_PLAY: String = "How to play"   # the labels in front of the two parts of each game (ours)
const FULL_RULES: String = "Full rules"

## Each game: its name, how to play, its full rules, one example (cards as Vector2i(suit, rank), suits
## 0 clubs, 1 diamonds, 2 hearts, 3 spades, and a step as a share of the card width) and the
## example's caption (ours).
const GAMES: Array[Dictionary] = [
	{
		"id": &"klondike", "name": "Klondike",
		"how": "Move every card to the four foundations, building each one up by suit from Ace to King. In the columns, build down in alternating colors, like a red 6 on a black 7. Tap the stock to turn over more cards.",
		"rules": [
			"Seven columns are dealt with the top card face up. The rest of the cards form the stock.",
			"In the columns, put a card on one that is one rank higher and the other color. You can move a card with everything on top of it.",
			"Only a King, or a group starting with a King, can go into an empty column.",
			"A face-down card turns over when it is uncovered.",
			"Draw 1 turns over one card at a time. Draw 3 turns over three, and you can play the top one. You can go through the stock as many times as you like.",
			"You can move a card back down from a foundation onto a column if it fits there.",
			"You win when all 52 cards are on the foundations.",
			"Points: 10 for a card reaching a foundation, 5 for a card from the stock to a column, 5 for each card you turn face up. Taking a card back down from a foundation takes back its 10 points.",
		],
		"cards": [Vector2i(3, 7), Vector2i(2, 6)], "step": 0.6, "caption": "A red 6 on a black 7.",
	},
	{
		"id": &"spider", "name": "Spider",
		"how": "Build runs from King down to Ace in one suit. A finished run leaves the table. Clear all eight runs to win. Tap the stock to deal a new card onto every column.",
		"rules": [
			"Ten columns are dealt with the top card face up. The other 50 cards are the stock, five deals of ten.",
			"Put a card on any card one rank higher, of any suit.",
			"You can move a group of cards together only when they are all the same suit and in order.",
			"Any card or group can go into an empty column.",
			"You can deal a new row only when no column is empty. If fewer than ten cards are left on the table, you can deal anyway.",
			"A face-down card turns over when it is uncovered.",
			"1 suit uses only spades. 2 suits uses spades and hearts. 4 suits uses all four.",
			"Points: 100 for each finished run, 5 for each card you turn face up.",
		],
		"cards": [Vector2i(3, 6), Vector2i(3, 5), Vector2i(3, 4), Vector2i(3, 3)], "step": 0.6, "caption": "A run in one suit moves as a group.",
	},
	{
		"id": &"freecell", "name": "FreeCell",
		"how": "Move every card to the four foundations, building each one up by suit from Ace to King. Use the four free cells to hold cards while you sort the columns. In the columns, build down in alternating colors.",
		"rules": [
			"All 52 cards are dealt face up into eight columns.",
			"Each free cell holds one card.",
			"In the columns, put a card on one that is one rank higher and the other color. Any card can go into an empty column.",
			"You can move a group of cards in order, as long as there is room to move them one at a time through the free cells and empty columns. The game shows how many cards you can move right now.",
			"Cards on the foundations stay there.",
			"You win when all 52 cards are on the foundations.",
			"Points: 10 for each card reaching a foundation.",
		],
		"cards": [Vector2i(0, 9), Vector2i(2, 8), Vector2i(3, 7)], "step": 0.6, "caption": "Build down in alternating colors.",
	},
	{
		"id": &"tripeaks", "name": "TriPeaks",
		"how": "Clear the three peaks. Tap any open card that is one rank higher or lower than the card on the pile, in any suit. Keep going to build a run. When you're stuck, tap the stock for a new card.",
		"rules": [
			"28 cards make three overlapping peaks. A card opens when both cards covering it are gone.",
			"Play an open card onto the pile if it is one higher or one lower, in any suit. A King and an Ace count as next to each other.",
			"Tapping the stock turns over a new card for the pile and ends your run.",
			"You can go through the stock once.",
			"You win when all three peaks are cleared.",
			"Points: each card in a run is worth 10 more than the one before: 10, 20, 30 and so on. Clearing the top of a peak adds 100. When you win, each card left in the stock adds 20.",
		],
		"cards": [Vector2i(1, 5), Vector2i(3, 6), Vector2i(2, 7)], "step": 1.15, "caption": "On a 6, a 5 or a 7 can play.",
	},
]


## RULES 18.1: the level paragraphs, built from the modes whose library has levels. Nothing at all
## when no mode has them. The line about the other games shows only while some mode has no levels.
static func level_paragraphs(with_levels: Array[StringName]) -> PackedStringArray:
	var result: PackedStringArray = PackedStringArray()
	var names: PackedStringArray = level_names(with_levels)
	if names.is_empty():
		return result
	result.append(LEVELS_BEFORE + join_names(names) + LEVELS_AFTER)
	for mode: StringName in Modes.ALL:
		if not with_levels.has(mode):
			result.append(LEVELS_OTHER)
			break
	return result


## The names to list, in the order of RULES 1.10 (Klondike, Spider, FreeCell, TriPeaks): a game's
## name alone when every one of its modes has levels, else the full name of each of its modes that has.
static func level_names(with_levels: Array[StringName]) -> PackedStringArray:
	var names: PackedStringArray = PackedStringArray()
	for game_id: StringName in Texts.GAMES:
		var modes: Array[StringName] = Texts.modes_of(game_id)
		var picked: Array[StringName] = []
		for mode: StringName in modes:
			if with_levels.has(mode):
				picked.append(mode)
		if picked.is_empty():
			continue
		if picked.size() == modes.size():
			names.append(Texts.game_name(game_id))
		else:
			for mode: StringName in picked:
				names.append(Texts.mode_name(mode))
	return names


## Plain English, no comma before "and": "A", "A and B", "A, B and C".
static func join_names(names: PackedStringArray) -> String:
	if names.size() <= 1:
		return "".join(names)
	if names.size() == 2:
		return "%s and %s" % [names[0], names[1]]
	return "%s and %s" % [", ".join(names.slice(0, names.size() - 1)), names[names.size() - 1]]
