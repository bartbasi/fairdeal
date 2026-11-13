# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name SolveResult extends RefCounted
## What one solve found (ARCH 5.1).

const WIN: int = 0  ## a winning line was found and checked
const NO_WIN: int = 1  ## the whole search space was searched: no win exists
const UNKNOWN: int = 2  ## stopped first: time, nodes, memory or a cancel

var outcome: int = UNKNOWN
## WIN: the moves from the given position to the win; empty otherwise. Empty with WIN
## only when the given position was already won.
var line: PackedInt32Array = PackedInt32Array()
## UNKNOWN: &"time", &"nodes", &"memory" or &"cancel"; &"" otherwise. &"error" when a
## found line failed its replay check, which only a solver bug can cause.
var stopped_by: StringName = &""
var nodes: int = 0  ## positions expanded
var elapsed_ms: int = 0
