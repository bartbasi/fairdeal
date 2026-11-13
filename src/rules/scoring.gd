# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name Scoring extends RefCounted
## Every point value of RULES 9 and every cost (ARCH 4.5). Every other move earns 0.

const KLONDIKE_TO_FOUNDATION: int = 10  ## RULES 9.3: a card reaches a foundation, from the waste or a column
const KLONDIKE_FROM_FOUNDATION: int = -10  ## RULES 9.3: a card leaves a foundation for a column
const KLONDIKE_WASTE_TO_COLUMN: int = 5  ## RULES 9.3: the waste's top card moves to a column
const KLONDIKE_FLIP: int = 5  ## RULES 9.3: a face down column card turns face up
const SPIDER_FLIP: int = 5  ## RULES 9.4
const SPIDER_RUN: int = 100  ## RULES 9.4: a completed run leaves the table
const FREECELL_TO_FOUNDATION: int = 10  ## RULES 9.5
const TRIPEAKS_RUN_STEP: int = 10  ## RULES 9.6.2: the n-th card of a run earns n x 10, no cap
const TRIPEAKS_PEAK: int = 100  ## RULES 9.6.3: clearing T0, T1 or T2, on top of its run points
const TRIPEAKS_STOCK_CARD: int = 20  ## RULES 9.6.4: each card left in the stock at the win
const HINT_COST: int = 20  ## RULES 0.1.4, 10.2.1: every game and mode
const CHECK_COST: int = 20  ## RULES 0.1.5, 11.3: paid only for a yes or no answer
