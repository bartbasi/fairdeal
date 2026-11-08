# Ideas for later versions

Owner: game designer. Nothing here is in version 1. Each idea needs Bart's go ahead before anyone builds it. Ideas that would add network code, purchases, ads, accounts or anything like gambling are never listed.

## From the brief (section 3.10)

- More games: Pyramid, Golf, Yukon.
- Achievements.

## Play and help

- **"Show me how from here."** After "Can I still win?" answers yes, let the player watch the rest of the winning line from the current position.
- **"Take me back to a winnable spot."** After "Can I still win?" answers no, undo step by step until the solver says yes again.
- **Klondike stuck notice.** After a full pass through the stock with no other move, show a quiet "No new moves" note pointing to Undo and "Can I still win?".
- **TriPeaks finish button.** Offer one when every remaining tableau card is face up and the solver finds a line in a short time.
- **Redo** after undo.
- **One game in progress per game**, so starting Spider does not end a Klondike game.

## Scoring and records

- **A move based win bonus**, for example a bonus that shrinks with each move, so winning scores without hints differ by skill. Never time based.
- **Separate statistics for winnable and random deals**, if players feel random losses hurt their win rate.
- **Statistics reset**, with a confirm step, if players ask for it.

## Daily deal

- **Calendar of past daily deals** to play days the player missed. Results for past days would not change the streak.
- **Daily deals in every mode**, for example Klondike Draw 3 and Spider 4 suits, as extra cards for players who want them.

## Rule variants (each needs its own solver library)

- Klondike with a limit on stock passes.
- FreeCell with fewer free cells, as a harder mode.
- TriPeaks with all cards face up.
