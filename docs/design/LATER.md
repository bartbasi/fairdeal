# Ideas for later versions

Owner: game designer. Nothing here is in version 1. Each idea needs Bart's go ahead before anyone builds it. Ideas that would add network code, purchases, ads, accounts or anything like gambling are never listed.

## From the brief (section 3.10)

- More games: Pyramid, Golf, Yukon.
- Achievements.

## Play and help

- **"Show me how from here."** After "Can I still win?" answers yes, let the player watch the rest of the winning line from the current position.
- **"Take me back to a winnable spot."** After "Can I still win?" answers no, undo step by step until the solver says yes again.
- **Klondike stuck notice.** Once the full pass count in RULES 10.3.10 reaches its limit, show a quiet "No new moves" note pointing to Undo and "Can I still win?".
- **TriPeaks finish button.** Offer one when every remaining tableau card is face up and the solver finds a line in a short time.
- **Redo** after undo.
- **One game in progress per game**, so starting Spider does not end a Klondike game.

## Scoring and records

- **A move based win bonus**, for example a bonus that shrinks with each move, so winning scores without hints differ by skill. Never time based.
- **Separate statistics for winnable and random deals**, if players feel random losses hurt their win rate.
- **Statistics reset**, with a confirm step, if players ask for it.
- **A separate "Checks used" count** for paid "Can I still win?" checks. In version 1 a paid check counts as a hint (RULES 11.5).

## Difficulty levels

Version 1 has two levels, Easier and Harder, by whether the solver's quick first search won the deal, in Klondike Draw 1 and Draw 3, FreeCell and Spider 2 suits (RULES 20, approved by Bart on 2026-12-03). A mode keeps its levels only if Bart's level check bears them out: his verdict for each mode, from normal play, before release (RULES 20.3.4). Ideas kept out of version 1:

- **Statistics per level**, for players who want to see how they do on Harder deals alone. Version 1 keeps one set per mode (RULES 20.8.2).
- **A measure closer to a person.** A later library run with a second solver that cannot see face-down cards, or that plays a fixed simple strategy, counting how often it wins each deal. That would rate a deal by what a player can see, not by what our full solver needed. It needs its own long run.
- **A third level, or levels for Spider 1 suit, Spider 4 suits and TriPeaks**, only if such a measure finds a real third kind of deal, or real differences in those modes. The long run's records show neither: the quick first search won all but 17 Spider 1 suit deals and only 20 Spider 4 suits deals, and TriPeaks has one search (RULES 20.3.2). A line of searching per move drawn by choice was considered for Spider 1 suit and TriPeaks and left out, because it would be our choice, not a fact.
- **The player's own record per level on the game card**, for example "Harder: won 12 of 30". Only with statistics per level.

## Daily deal

- **Calendar of past daily deals** to play days the player missed. Results for past days would not change the streak.
- **Daily deals in every mode**, for example Klondike Draw 3 and Spider 4 suits, as extra cards for players who want them.

## Rule variants (each needs its own solver library)

- Klondike with a limit on stock passes.
- FreeCell with fewer free cells, as a harder mode.
- TriPeaks with all cards face up.
- TriPeaks with a redeal. Version 1 plays the stock once (RULES 7.4.3, decided at hard stop A on 2026-11-12). This was RULES 7.6 before that, written out so it is ready if it is ever wanted:
  - Two forms: one redeal per game, or no limit. With no limit a game can never run out of moves, so it ends only by a win or End game.
  - When the stock is empty, the waste holds 2 or more cards, and a redeal is still allowed, tapping the stock redeals. Every waste card except the top card is turned over, as one pile, to become the new stock. The waste's top card stays face up as the waste's top card, so play continues from it.
  - Turning the pile over puts the waste's bottom card on top of the new stock, so it is the first card drawn, the same as the Klondike recycle (RULES 4.2.4). The new stock holds every card that went to the waste, including cards played from the tableau.
  - A redeal is one move. It earns 0 points and ends the current run, like a draw (RULES 9.6.5). Undo takes it back, including the count of redeals used.
  - When the stock is empty and the waste holds only its top card, or no redeal is left, tapping the stock does nothing, with no cue (RULES 8.1.4).
  - "No more moves" (RULES 7.5.3) shows when the stock is empty, no redeal can be made, and no uncovered card fits on the waste. With no limit it never shows: the stock and waste always hold at least 24 cards between them, so a redeal is always possible once the stock is empty.
  - The stock bonus (RULES 9.6.4) is paid only in a game with no redeal in its current history. Otherwise recycled cards would earn a bonus they did not earn.
  - Hints: the TriPeaks fallback (RULES 10.3.9) suggests a redeal after a draw, as a fourth item. With no limit it stops suggesting a redeal once a full pass through the stock and a redeal have passed with no card played, counted with the Draw 1 limit in RULES 10.3.10 (T + 1), which is enough because a TriPeaks draw moves one card, so there is no grouping.
  - Info text, replacing the stock line: one redeal, "When the stock runs out, you can turn the pile over once to make a new stock."; no limit, "When the stock runs out, you can turn the pile over to make a new stock."
  - It would be a separate mode with its own solver library and its own statistics, because a redeal changes which deals can be won.
