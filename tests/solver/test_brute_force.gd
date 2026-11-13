# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends "res://tests/base_test.gd"
## The solver against a brute force on many small positions in every game: random ones
## in Klondike and FreeCell, and in Spider and TriPeaks positions near the end of real
## deals, some after a move off the winning line. Spider takes the first entries of the
## shipped library and their stored lines; TriPeaks solves deals 1 to 12. The brute force
## tries every legal move from Rules.legal_moves() with no pruning, and keys positions its
## own way. Where it finds a win, the solver must answer WIN with a line that wins; where
## it proves there is none, the solver must answer NO_WIN. This checks that the solver's
## pruning, forced moves and keys never lose a win and never invent one. Fixed seeds
## throughout.

const Helper: GDScript = preload("res://tests/solver/helper.gd")
const BRUTE_LIMIT: int = 6000
const SOLVE_NODES: int = 100000


## Checks count positions made by make (a Callable taking a Pcg32 and the case number).
## Positions too big for the brute force are skipped; at least need of them must be
## decided, and at least one must be a win. Lost ones are counted in the message; the
## positions built to be lost in test_positions.gd cover NO_WIN in every game.
func _cross_check(name: String, seed: int, count: int, need: int, make: Callable, limit: int = BRUTE_LIMIT) -> void:
	var rng: Pcg32 = Pcg32.new(seed, 99)
	var decided: int = 0
	var wins: int = 0
	var losses: int = 0
	for i: int in count:
		var board: Board = make.call(rng, i)
		if board == null:
			continue
		var truth: int = Helper.brute_force(board, limit)
		if truth < 0:
			continue
		decided += 1
		var result: SolveResult = Solver.solve(board, 0, SOLVE_NODES, 0)
		if truth == 1:
			wins += 1
			assert_eq(result.outcome, SolveResult.WIN, "%s case %d: a win exists" % [name, i])
			assert_true(Solver.wins(board, result.line), "%s case %d: the line wins" % [name, i])
		else:
			losses += 1
			assert_eq(result.outcome, SolveResult.NO_WIN, "%s case %d: no win exists" % [name, i])
	assert_true(decided >= need, "%s: %d positions decided, need %d" % [name, decided, need])
	assert_true(wins > 0, "%s: wins seen (%d won, %d lost)" % [name, wins, losses])


func test_klondike_draw_1_agrees_with_brute_force() -> void:
	_cross_check("klondike_1", 1, 10, 6, func(rng: Pcg32, _i: int) -> Board: return Helper.random_small(Modes.KLONDIKE_1, rng, 3))


func test_klondike_draw_3_agrees_with_brute_force() -> void:
	_cross_check("klondike_3", 2, 10, 6, func(rng: Pcg32, _i: int) -> Board: return Helper.random_small(Modes.KLONDIKE_3, rng, 3))


func test_freecell_agrees_with_brute_force() -> void:
	_cross_check("freecell", 3, 24, 12, func(rng: Pcg32, _i: int) -> Board: return Helper.random_small(Modes.FREECELL, rng, 3))


func test_spider_agrees_with_brute_force() -> void:
	var library: DealLibrary = DealLibrary.load_from()
	for mode: StringName in [Modes.SPIDER_2, Modes.SPIDER_4]:
		_cross_check(String(mode), 4, 6, 1, func(rng: Pcg32, i: int) -> Board:
			var deal: int = library.deal_at(mode, i >> 1)
			return Helper.ending(mode, deal, library.line(mode, deal), 1 + rng.below(2), i % 2 == 1, rng), 2000)


func test_tripeaks_agrees_with_brute_force() -> void:
	_cross_check("tripeaks", 5, 24, 12, func(rng: Pcg32, i: int) -> Board:
		var deal: int = 1 + (i >> 1)
		var solved: SolveResult = Solver.solve(Deal.layout(Modes.TRIPEAKS, deal), 0, 30000, 0)
		return Helper.ending(Modes.TRIPEAKS, deal, solved.line, 6 + rng.below(10), i % 2 == 1, rng))
