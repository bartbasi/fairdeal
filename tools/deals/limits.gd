# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends RefCounted
## What the deal library generator and the verifier share (ARCH 6.5): the candidate order
## and the solve limits. Node limits only, never time, so a run on any machine proves the
## same deals with the same lines. Changing a number here changes which deals are proven
## and their lines, so the whole library would have to be made again.

## Positions expanded at most per candidate deal.
const NODES: Dictionary = {
	&"klondike_1": 50000,
	&"klondike_3": 50000,
	&"spider_1": 50000,
	&"spider_2": 50000,
	&"spider_4": 50000,
	&"freecell": 50000,
	&"tripeaks": 30000,
}
## Positions remembered at most in one phase of a solve: a memory ceiling for the PC.
const STATES: int = 2000000
## The generator stream of library candidates (ARCH 3.4).
const STREAM: int = 1000


static func nodes(mode: StringName) -> int:
	return NODES[mode]


## The first count candidates of the mode, in order (ARCH 6.5): candidate k is the k-th
## distinct value of 1 + rng.below(999999) from Pcg32.new(index of the mode in Modes.ALL,
## 1000).
static func candidates(mode: StringName, count: int) -> PackedInt32Array:
	var rng: Pcg32 = Pcg32.new(Modes.ALL.find(mode), STREAM)
	var seen: Dictionary = {}
	var result: PackedInt32Array = PackedInt32Array()
	while result.size() < count:
		var deal: int = 1 + rng.below(999999)
		if seen.has(deal):
			continue
		seen[deal] = true
		result.append(deal)
	return result


## The solve the generator makes for one deal, and the verifier repeats.
static func solve(mode: StringName, deal: int) -> SolveResult:
	return Solver.solve(Deal.layout(mode, deal), 0, nodes(mode), STATES)
