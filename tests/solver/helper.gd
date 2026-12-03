# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends RefCounted
## Helpers for tests/solver/: build positions from text, an independent brute force
## search to check the solver's answers against, and test files under user://.
## Pile text: cards separated by spaces, bottom first, "-" before a card for face down.
## "-KS -3H 7C" is two face down cards and a face up 7C on top. A copy number can follow
## a card after a slash: "5S/3".


## Writes text to path, making its folder first.
static func write_file(path: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


## Removes a folder and everything in it. Nothing happens when it is not there.
static func remove_tree(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	for sub: String in DirAccess.get_directories_at(path):
		remove_tree(path.path_join(sub))
	for name: String in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(name))
	DirAccess.remove_absolute(path)


static func pile(text: String) -> PackedInt32Array:
	var result: PackedInt32Array = PackedInt32Array()
	for word: String in text.split(" ", false):
		var down: bool = word.begins_with("-")
		var body: String = word.trim_prefix("-")
		var copy: int = 0
		if body.contains("/"):
			copy = int(body.get_slice("/", 1))
			body = body.get_slice("/", 0)
		var card: int = Card.from_text(body)
		assert(card >= 0, "bad card text " + word)
		card |= copy << 6
		result.append(card if down else (card | Card.UP))
	return result


## A board of the mode with the given piles. Piles not named stay empty.
static func make(mode: StringName, piles: Dictionary) -> Board:
	var board: Board = Board.new(mode)
	for key: Variant in piles:
		var value: Variant = piles[key]
		if typeof(value) == TYPE_PACKED_INT32_ARRAY:
			board.set_pile(int(key), value)
		else:
			board.set_pile(int(key), pile(String(value)))
	return board


## Ace to King of one suit, face up, bottom first.
static func suit_cards(suit: int, copy: int = 0) -> PackedInt32Array:
	var result: PackedInt32Array = PackedInt32Array()
	for rank: int in range(1, 14):
		result.append(Card.make(suit, rank, copy) | Card.UP)
	return result


## Spider: count completed runs of one suit, King first, as the runs area holds them.
## Run r has copy number first_copy + r.
static func spider_runs(count: int, suit: int, first_copy: int) -> PackedInt32Array:
	var result: PackedInt32Array = PackedInt32Array()
	for r: int in count:
		for rank: int in range(13, 0, -1):
			result.append(Card.make(suit, rank, first_copy + r) | Card.UP)
	return result


## A text of a whole board for the brute force: every pile and every card with its
## face, so only positions the rules treat alike share it. Piles of a kind the rules
## treat alike are sorted: foundations and free cells always, Klondike and FreeCell
## columns always, Spider columns once the stock is empty. Written apart from the
## solver's keys on purpose.
static func full_key(board: Board) -> String:
	var game: StringName = Modes.game_of(board.mode)
	var sorted_kinds: Array = [Board.Kind.FOUNDATION, Board.Kind.CELL]
	if game == &"klondike" or game == &"freecell" or (game == &"spider" and board.size(0) == 0):
		sorted_kinds.append(Board.Kind.COLUMN)
	var groups: Dictionary = {}
	var parts: PackedStringArray = PackedStringArray()
	for p: int in board.pile_count():
		var cards: PackedStringArray = PackedStringArray()
		for c: int in board.cards(p):
			cards.append(str(c & 575))  # face and face up; Spider copies are interchangeable
		var text: String = ",".join(cards)
		var kind: Board.Kind = board.kind(p)
		if sorted_kinds.has(kind):
			if not groups.has(kind):
				groups[kind] = PackedStringArray()
			var group: PackedStringArray = groups[kind]
			group.append(text)
		elif kind != Board.Kind.RUNS:
			parts.append(text)
	for kind: Variant in groups:
		var group: PackedStringArray = groups[kind]
		group.sort()
		parts.append("[" + "|".join(group) + "]")
	if game == &"spider":
		parts.append(str(board.runs_done()))
	return "/".join(parts)


## Brute force: every position reachable with Rules.legal_moves(), no pruning. Returns 1
## when a win is reachable, 0 when none is, -1 when more than limit positions had to be
## seen.
static func brute_force(board: Board, limit: int) -> int:
	var seen: Dictionary = {}
	var stack: Array[Board] = [board.copy()]
	seen[full_key(board)] = true
	while not stack.is_empty():
		var b: Board = stack.pop_back()
		if Rules.is_won(b):
			return 1
		for m: int in Rules.legal_moves(b):
			var next: Board = b.copy()
			Rules.apply(next, m)
			var k: String = full_key(next)
			if seen.has(k):
				continue
			if seen.size() >= limit:
				return -1
			seen[k] = true
			stack.append(next)
	return 0


## Mixes cards in place with our own generator (Fisher and Yates from the end).
static func mix(cards: PackedInt32Array, rng: Pcg32) -> void:
	var i: int = cards.size() - 1
	while i >= 1:
		var j: int = rng.below(i + 1)
		var swap: int = cards[i]
		cards[i] = cards[j]
		cards[j] = swap
		i -= 1


## A small random Klondike or FreeCell position: each suit's foundation built up to a
## random height, the cards above it mixed into three columns (the lower part of a
## Klondike column face down), in FreeCell up to three free cells, and in Klondike the
## stock and the waste.
static func random_small(mode: StringName, rng: Pcg32, most_missing: int) -> Board:
	var board: Board = Board.new(mode)
	var f0: int = board.first(Board.Kind.FOUNDATION)
	var c0: int = board.first(Board.Kind.COLUMN)
	var columns: int = board.count(Board.Kind.COLUMN)
	var rest: PackedInt32Array = PackedInt32Array()
	for s: int in 4:
		var height: int = 13 - rng.below(most_missing + 1)
		for rank: int in range(1, 14):
			if rank <= height:
				board.put(f0 + s, Card.make(s, rank) | Card.UP)
			else:
				rest.append(Card.make(s, rank))
	mix(rest, rng)
	var klondike: bool = Modes.game_of(mode) == &"klondike"
	var piles: Array[PackedInt32Array] = []
	for c: int in columns:
		piles.append(PackedInt32Array())
	var talon: PackedInt32Array = PackedInt32Array()
	var cell: int = board.first(Board.Kind.CELL)
	var cells_left: int = 0 if klondike else rng.below(4)
	for card: int in rest:
		if klondike and rng.below(3) == 0:
			talon.append(card)
		elif cells_left > 0:
			board.put(cell, card | Card.UP)
			cell += 1
			cells_left -= 1
		else:
			piles[rng.below(3)].append(card)  # deep columns, so cards block each other
	for c: int in columns:
		var pile: PackedInt32Array = piles[c]
		var down: int = rng.below(pile.size()) if klondike and pile.size() > 1 else 0
		for i: int in pile.size():
			board.put(c0 + c, pile[i] if i < down else pile[i] | Card.UP)
	if klondike:
		var waste: int = rng.below(talon.size() + 1)
		for i: int in talon.size():
			if i < waste:
				board.put(1, talon[i] | Card.UP)
			else:
				board.put(0, talon[i])
	return board


## A position near the end of a real game: line, a winning line of the deal, is played up
## to back moves before its end. With stray true, one more legal move is then played that
## is not the line's next move, when there is one, so the position may be lost. Null when
## line is empty (no line was found).
static func ending(mode: StringName, deal: int, line: PackedInt32Array, back: int, stray: bool, rng: Pcg32) -> Board:
	if line.is_empty():
		return null
	var board: Board = Deal.layout(mode, deal)
	var stop: int = maxi(0, line.size() - back)
	for i: int in stop:
		Rules.apply(board, line[i])
	if stray:
		var others: PackedInt32Array = PackedInt32Array()
		for m: int in Rules.legal_moves(board):
			if m != line[stop]:
				others.append(m)
		if not others.is_empty():
			Rules.apply(board, others[rng.below(others.size())])
	return board
