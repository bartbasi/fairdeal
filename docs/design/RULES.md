# Fair Deal Solitaire: game rules

Owner: game designer. Status: approved by Bart at hard stop A, 2026-11-12.

This file is the single source of truth for how every game in version 1 plays, scores and counts. The rules engine, the solver, hints, auto-complete, the UI and the tests all follow it. Every rule has a number. Cite rules as "RULES 4.3.2". When a rule here changes, the number of every other rule stays the same; new rules get new numbers at the end of their section. The number of a removed rule is never used again: 7.6 (a TriPeaks redeal) was removed at hard stop A and is now an idea in LATER.md.

Words like "must" and "never" are exact.

## 0. Decisions made at hard stop A

On 2026-11-12 Bart accepted every recommendation in this section as written. Nothing here is open. The numbers stay, because the contract cites them.

Changes since hard stop A:
- 2026-11-12: Bart decided the game makes no call into Android to read the phone's own settings. The phone's reduced motion and contrast settings are no longer used. 0.3.3, 19.6.1 and 19.7.2 changed.
- 2026-11-12: After the first security review (finding N6), a saved daily date after today no longer blocks the daily record. New 16.11. 16.5 and 16.7 changed to point to it. Before, today's result was not stored and the streak could not grow until the future date came. No approved decision changed.
- 2026-11-12: 10.3.4 now says why two moves never tie on all four keys. The rule itself is unchanged.

### 0.1 Decisions the brief asked for

| # | Decision | Rule |
|---|---|---|
| 0.1.1 | TriPeaks: King and Ace wrap. An Ace plays on a King and a King on an Ace. | 7.3.2 |
| 0.1.2 | TriPeaks: the stock is not redealt. One pass through the stock. | 7.4.3 |
| 0.1.3 | Point values as written. | 9.3 to 9.6 |
| 0.1.4 | A hint costs 20 points in every game and mode. | 10.2.1 |
| 0.1.5 | "Can I still win?" costs the same as a hint, charged only when it answers yes or no. "Not sure" is free. | 11.3 |

### 0.2 Other calls

| # | Decision | Rule |
|---|---|---|
| 0.2.1 | "Proven winnable" means a winning line exists for the actual order of the cards, found by our solver while seeing every card, including face-down cards and the stock order. It does not promise the deal is easy. | 2 |
| 0.2.2 | A hint taken with fewer points than its cost: the score shows 0 and the rest is paid from the next points earned. | 9.2 |
| 0.2.3 | Hints use the solver, which sees face-down cards. A hint only ever shows a move, never a hidden card. | 10.3 |
| 0.2.4 | Spider: a row can be dealt with empty columns when fewer than 10 cards are left on the table. Otherwise no deal while any column is empty. | 5.4.3 |
| 0.2.5 | FreeCell: cards never come back down from a foundation. | 6.4.7 |
| 0.2.6 | Spider: completed runs leave the table by themselves, whatever the auto-move setting. | 5.5 |
| 0.2.7 | TriPeaks: covered cards are face down. | 7.2.4 |
| 0.2.8 | Daily deals: Klondike Draw 1, Spider 1 suit, FreeCell and TriPeaks. | 16.2 |
| 0.2.9 | A win in any one of the four daily deals keeps the daily streak. | 16.5 |
| 0.2.10 | Restart is not a loss. | 8.4, 14.2 |
| 0.2.11 | Leaving a started game for another game or deal ends it as a loss, after a plain confirm. One game in progress at a time. | 14.1.2, 14.1.6 |
| 0.2.12 | Random deals and replays count in the statistics of their mode. | 14.4 |
| 0.2.13 | No move bonus in scores. Skill shows in fewest moves and best time. | 9 |
| 0.2.14 | 4 tables and 4 card backs unlock at 1, 3, 6, 10, 20, 35, 50 and 75 total wins. | 15 |
| 0.2.15 | While a hint shows, a tap on the hinted card makes the hinted move. | 13.1.6 |
| 0.2.16 | Klondike auto-move uses the strict safe rule, and in Draw 3 takes column cards only, never the waste. | 12.1.2 to 12.1.4 |

### 0.3 Looks and settings

| # | Decision | Rule |
|---|---|---|
| 0.3.1 | Lamplight is the default card style. Players can switch to Classic table or Modern clean at any time. All three are open from the start. A switch changes the whole look at once and never changes the game. | 19.3 |
| 0.3.2 | Unlocked tables and card backs are separate choices that work with any style. Each style's own table and back are always available. | 15, 19.4 |
| 0.3.3 | Settings has a Reduce motion row. Changed by Bart on 2026-11-12, after hard stop A: the game reads no setting from the phone. Reduce motion and High contrast are on only when their rows in Settings are on. | 19.6, 19.7.2 |
| 0.3.4 | Large cards in portrait means a bigger index, not wider cards. | 19.5 |

## 1. Terms

**1.1** A card has a rank and a suit. Ranks are numbered: Ace = 1, 2 to 10 as written, Jack = 11, Queen = 12, King = 13.

**1.2** Suits are clubs, diamonds, hearts and spades. Clubs and spades are black. Diamonds and hearts are red. "Opposite color" means one red and one black.

**1.3** A pile is any place cards can sit: a column, the stock, the waste, a foundation, a free cell, a tableau spot in TriPeaks, or the completed runs area in Spider.

**1.4** A pile's top card is the card that was put there last and is not covered. In a column it is the card nearest the player, drawn lowest on screen. A column's bottom card is the first card dealt to it.

**1.5** A sequence is one or more cards on the top of a column, all face up, where each card above the bottom card of the group is exactly one rank lower than the card under it. Each game adds a color or suit condition (4.3.2, 5.3.1, 6.4.4).

**1.6** A move is one action that changes the board: moving a card or a group of cards, drawing from the stock, turning the waste back into the stock, or dealing a Spider row. Things that happen because of a move are part of that move and are not moves of their own: a card turning face up (Klondike, Spider, TriPeaks) and a completed Spider run leaving the table.

**1.7** A player action is a move the player chose, by tap, drag or the auto-complete button. An automatic move is a move the game makes for the player: an auto-move to a foundation (12.1) or a move during auto-complete (12.2).

**1.8** Pile order is the fixed order the rules use to break ties: stock, waste, free cells 0 to 3, foundations 0 to 3, columns 0 to 9, each left to right as numbered. Columns keep their left to right order on screen in every layout, including the left-handed layout, so "leftmost" in this file always matches the screen.

**1.9** A game is one deal from the moment it is dealt until it ends (14.1). A game is started once the player has made at least one move in it, even if that move was later undone.

**1.10** Modes. There are seven modes, and statistics, libraries and deal numbers are kept per mode: Klondike Draw 1, Klondike Draw 3, Spider 1 suit, Spider 2 suits, Spider 4 suits, FreeCell, TriPeaks.

## 2. What "proven winnable" means

**2.1** A deal is proven winnable when our solver, before the game ships, found a complete winning line for that exact deal, under the exact rules in this file, and the line was checked by playing it move by move through the rules engine.

**2.2** The solver sees every card while it searches, including face-down cards and the order of the stock. "Winnable" means a win exists for the cards as they really lie. It does not mean the deal is easy, or that a player who cannot see the hidden cards will always find the line.

**2.3** A player can make moves that turn a winnable deal into one that can no longer be won. Undo and Restart can always take them back to the start, which is winnable.

**2.4** The auto-move setting never changes whether a position can be won. Auto-moves only move safe cards from the places listed in 12.1.4, and a safe card on a foundation is never needed again (12.1.2, 12.1.3).

**2.5** Player-facing wording, for the deal screen and Info: "Winnable deal: we checked that this deal can be won." For random deals: "Random deal: it may not be possible to win."

## 3. Deals and deal numbers

### 3.1 Deal numbers

**3.1.1** Every game has a deal number. A deal is named by its mode and its number, for example "Klondike Draw 3, deal 4417".

**3.1.2** The same mode and number always give the same layout, on every phone and in every future version.

**3.1.3** Klondike Draw 1 and Draw 3 share layouts: the same number deals the same cards in both. Whether it is winnable can differ, so each mode has its own library. Every other mode has its own deck or layout, so the same number gives a different deal in another mode.

**3.1.4** The architect sets the seeded generator, the shuffle and the range of valid numbers in docs/ARCHITECTURE.md. This file defines the unshuffled deck (3.2) and how the shuffled cards go onto the piles (3.3 to 3.6).

**3.1.5** A deal is shown as a winnable deal if its number is in that mode's library, however it was chosen, including a typed number. Otherwise it is shown as a random deal (2.5).

**3.1.6** New winnable deal. Each mode keeps a position in its library on the phone. A new winnable deal plays the library entry at that position, then moves the position on by one, back to the first entry after the last. On a fresh install, each mode's starting position is picked with our own seeded generator, seeded from the clock. So a player sees no repeat until they have played the whole library, and phones start at different places. Typing a number or playing the daily deal does not move the position.

**3.1.7** New random deal. Picks a deal number from the whole valid range with our own seeded generator, seeded from the clock.

### 3.2 The unshuffled deck

**3.2.1** A 52 card deck, before shuffling, is in this order: clubs Ace to King, then diamonds Ace to King, then hearts Ace to King, then spades Ace to King. The card at index i has suit number i div 13 (0 clubs, 1 diamonds, 2 hearts, 3 spades) and rank (i mod 13) + 1.

**3.2.2** Spider uses 104 cards in eight blocks of 13. Each block is one suit, Ace to King. The blocks, in order:
- Spider 4 suits: clubs, diamonds, hearts, spades, clubs, diamonds, hearts, spades. That is two full decks.
- Spider 2 suits: hearts, spades, hearts, spades, hearts, spades, hearts, spades. Four of every heart and four of every spade.
- Spider 1 suit: spades, eight times. Eight of every spade.

**3.2.3** The shuffle turns the unshuffled deck into the shuffled sequence s, where s[0] is the first card dealt. The sections below say where each s[k] goes.

**3.2.4** Columns below are listed bottom card first. The last card listed for a column is its top card.

### 3.3 Klondike deal

**3.3.1** Deal in seven rounds, like a physical deal. In round r (r from 0 to 6), deal one card to each column c from r to 6, in order. The card dealt to column c in round r is face up when c equals r, and face down otherwise.

**3.3.2** That gives, bottom to top (the top card is face up, the rest face down):

| Column | Cards | Count |
|---|---|---|
| 0 | s0 | 1 |
| 1 | s1, s7 | 2 |
| 2 | s2, s8, s13 | 3 |
| 3 | s3, s9, s14, s18 | 4 |
| 4 | s4, s10, s15, s19, s22 | 5 |
| 5 | s5, s11, s16, s20, s23, s25 | 6 |
| 6 | s6, s12, s17, s21, s24, s26, s27 | 7 |

**3.3.3** The stock is s28 to s51, face down. s28 is its top card, the first card drawn. s51 is the last.

**3.3.4** The waste and the four foundations start empty.

**3.3.5** Check: 28 cards in the columns (7 face up, 21 face down) plus 24 in the stock makes 52.

### 3.4 Spider deal

**3.4.1** Deal row by row across the ten columns: s[k] goes to column k mod 10, for k from 0 to 53. Columns 0 to 3 get 6 cards. Columns 4 to 9 get 5 cards.

**3.4.2** Each column's top card is face up. All others are face down. The top cards are s50 to s53 for columns 0 to 3, and s44 to s49 for columns 4 to 9.

**3.4.3** The stock is s54 to s103, face down, in five rows of ten. The n-th row dealt from the stock (n from 0 to 4) is s[54 + 10n] to s[63 + 10n], and card s[54 + 10n + c] goes to column c.

**3.4.4** The completed runs area starts empty.

**3.4.5** Check: 4 x 6 + 6 x 5 = 54 cards on the table (10 face up, 44 face down) plus 50 in the stock makes 104.

### 3.5 FreeCell deal

**3.5.1** Deal row by row across the eight columns: s[k] goes to column k mod 8, for k from 0 to 51. All cards are face up.

**3.5.2** Columns 0 to 3 get 7 cards. Columns 4 to 7 get 6 cards. Column 0 is s0, s8, s16, s24, s32, s40, s48. Column 3 ends with s51. Column 7 is s7, s15, s23, s31, s39, s47.

**3.5.3** The four free cells and four foundations start empty.

**3.5.4** Check: 4 x 7 + 4 x 6 = 52.

### 3.6 TriPeaks deal

**3.6.1** The tableau has 28 spots, named T0 to T27, in four rows. Row 1 is the top of the screen, row 4 the bottom.
- Row 1, the three peak tops, left to right: T0, T1, T2.
- Row 2, six cards: T3 to T8, left to right.
- Row 3, nine cards: T9 to T17, left to right.
- Row 4, ten cards: T18 to T27, left to right.

**3.6.2** s[k] goes to spot Tk, for k from 0 to 27.

**3.6.3** s28 goes face up onto the waste. The stock is s29 to s51, face down. s29 is its top card, the first card drawn.

**3.6.4** Positions, measured in card widths from the left edge of row 4 (useful for layout; the rules need only 3.6.5):
- Row 4: Tk at x = k minus 18.
- Row 3: Tk at x = k minus 8.5.
- Row 2: for peak p (0, 1, 2), the left card T(3 + 2p) at x = 3p + 1 and the right card T(4 + 2p) at x = 3p + 2.
- Row 1: peak top Tp at x = 3p + 1.5.

**3.6.5** Each card in rows 1 to 3 is covered by exactly two cards in the row below it. Row 4 cards are covered by nothing.

| Card | Covered by | | Card | Covered by |
|---|---|---|---|---|
| T0 | T3, T4 | | T9 | T18, T19 |
| T1 | T5, T6 | | T10 | T19, T20 |
| T2 | T7, T8 | | T11 | T20, T21 |
| T3 | T9, T10 | | T12 | T21, T22 |
| T4 | T10, T11 | | T13 | T22, T23 |
| T5 | T12, T13 | | T14 | T23, T24 |
| T6 | T13, T14 | | T15 | T24, T25 |
| T7 | T15, T16 | | T16 | T25, T26 |
| T8 | T16, T17 | | T17 | T26, T27 |

**3.6.6** At the deal, the ten row 4 cards are face up and the other 18 are face down.

**3.6.7** Check: 3 + 6 + 9 + 10 = 28 on the tableau, plus 1 on the waste and 23 in the stock makes 52.

## 4. Klondike (Draw 1 and Draw 3)

### 4.1 Piles

**4.1.1** One stock, one waste, four foundations, seven columns. The deal is in 3.3.

**4.1.2** Foundations are not tied to a suit. An empty foundation takes any Ace. After that it takes only that Ace's suit, until it is empty again.

### 4.2 Stock and waste

**4.2.1** Draw 1: tapping the stock moves its top card face up onto the waste.

**4.2.2** Draw 3: tapping the stock moves its top three cards, one at a time, face up onto the waste. The third card moved ends on top. If the stock has only one or two cards, those are moved. A draw is one move however many cards it moves.

**4.2.3** Only the waste's top card can be played. In Draw 3 the UI shows up to the top three waste cards fanned, and only the top one can be tapped or dragged. When the top card leaves, the card under it becomes the top card and can be played.

**4.2.4** Recycle: tapping the empty stock while the waste has cards turns the whole waste over to become the stock. The waste's bottom card becomes the stock's top card, so the cards come out again in the same order as before. A recycle is one move.

**4.2.5** There is no limit on recycles in either mode.

**4.2.6** Tapping the empty stock while the waste is also empty does nothing and is not a move. No cue (8.1.4).

**4.2.7** No card can ever be put onto the stock or the waste, except by draw and recycle.

### 4.3 Columns

**4.3.1** The cards a player can move from a column are its top card, or any face-up card together with every card above it.

**4.3.2** A card or group can go onto a column whose top card is face up, opposite in color to the moving group's bottom card, and exactly one rank higher. Example: a red 6 (and anything on it) goes onto a black 7.

**4.3.3** Only a King, or a group whose bottom card is a King, can go into an empty column. This applies wherever the King comes from: a column, the waste or a foundation.

**4.3.4** An Ace can go onto an opposite color 2 in a column. It is legal, though almost never useful.

**4.3.5** When a move leaves a face-down card on top of a column, that card turns face up as part of the same move. The player never flips cards by hand. Tapping a face-down card does nothing, with no cue (8.1.4).

**4.3.6** The face-up cards of a Klondike column always form a valid sequence, because cards only land on legal targets. The rules engine may rely on this but tests should check it.

### 4.4 Foundations

**4.4.1** One card at a time goes onto a foundation: the waste's top card, or a column's top card.

**4.4.2** A foundation is built up in suit from Ace to King: an empty foundation takes an Ace; otherwise it takes the next rank of its own suit.

**4.4.3** Moving down: the top card of a foundation can move to a column under the rules in 4.3.2 and 4.3.3. A foundation Ace can move onto an opposite color 2 (4.3.4). It cannot move to the waste, the stock or another foundation.

**4.4.4** A card cannot move from one foundation straight to another.

### 4.5 Winning and losing

**4.5.1** The game is won the moment all 52 cards are on the foundations. It ends at once. Undo is not possible after a win.

**4.5.2** Klondike never declares a loss by itself, because the stock can always be cycled. The player ends a game that cannot go on by giving up or starting another game (14.1). If the rules engine finds no legal move at all, the "No moves left" panel shows (8.6).

## 5. Spider (1, 2 and 4 suits)

### 5.1 Piles

**5.1.1** One stock, ten columns and a completed runs area. The deal and the suits are in 3.2.2 and 3.4.

**5.1.2** There are no free cells and no foundations the player can build on. Cards leave the table only as completed runs (5.5).

### 5.2 Which cards can move

**5.2.1** The player can move a column's top card, or a group from any face-up card to the top of the column, when that group is a same-suit sequence: every card is face up, of the same suit, and each is exactly one rank lower than the card under it.

**5.2.2** A group of any length can move if it meets 5.2.1. No free cells limit it.

**5.2.3** Face-up cards in a column do not have to form a sequence. For example, a 7 of hearts on an 8 of spades is a legal build, but in 2 or 4 suits the 8 and 7 cannot move together.

**5.2.4** Tapping or dragging a face-down card does nothing, with no cue (8.1.4). Tapping or dragging a face-up card that does not head a same-suit sequence to the top of its column moves nothing and shows the "no" cue (8.1.3).

### 5.3 Where cards can go

**5.3.1** A card or group can go onto a column whose top card is exactly one rank higher than the group's bottom card, of any suit.

**5.3.2** Any card or group (meeting 5.2.1) can go into an empty column.

**5.3.3** Nothing can go onto an Ace. A King can only go into an empty column.

**5.3.4** When a move leaves a face-down card on top of a column, that card turns face up as part of the same move.

### 5.4 Dealing a row

**5.4.1** Tapping the stock deals one row: one face-up card onto each of the ten columns, column 0 first, in the order of 3.4.3. A row deal is one move.

**5.4.2** A row cannot be dealt while any column is empty. This is the traditional rule. The deal is refused, nothing changes, it is not a move, and the game shows the "no" cue on the stock (8.1.3) with the message: "Fill every empty column before you deal a new row."

**5.4.3** Exception (0.2.4): if fewer than 10 cards are on the table, a row can be dealt even with empty columns. Reason: with fewer than 10 cards, the empty columns cannot all be filled, so without this rule the player would be stuck for good. With 10 or more cards on the table, the player can always fill every column by moving single top cards, so the traditional rule never traps anyone.

**5.4.4** The stock holds five rows. When it is empty, tapping it does nothing and is not a move. No cue (8.1.4).

**5.4.5** Dealt cards land on whatever is in each column, including Aces and Kings. Building rules do not apply to dealt cards.

### 5.5 Completed runs leave the table

**5.5.1** A completed run is 13 face-up cards on the top of one column, all of the same suit, King at the bottom down to Ace on top.

**5.5.2** After every move, including a row deal, each column is checked from column 0 to column 9. Every completed run found is removed to the completed runs area, as part of that move. This happens whatever the auto-move setting is.

**5.5.3** After a run is removed, a face-down card left on top of that column turns face up. If the column's new top 13 cards form another completed run, it is removed too, and the check repeats until no run is left on that column.

**5.5.4** A removed run never comes back to the table, except when the move that removed it is undone.

**5.5.5** The completed runs area shows how many runs are done, from 0 to 8.

### 5.6 Winning and losing

**5.6.1** The game is won the moment the eighth run is removed: all 104 cards are off the table. It ends at once. Undo is not possible after a win.

**5.6.2** Spider never declares a loss by itself. If the rules engine finds no legal move at all, the "No moves left" panel shows (8.6). A refused deal under 5.4.2 is not a legal move.

## 6. FreeCell

### 6.1 Piles

**6.1.1** Four free cells, four foundations, eight columns. The deal is in 3.5. All cards are face up the whole game. There is no stock.

### 6.2 Free cells

**6.2.1** A free cell holds at most one card.

**6.2.2** A column's top card can move into an empty free cell.

**6.2.3** A card in a free cell can move to a foundation (6.3) or a column (6.4). It cannot move to another free cell.

### 6.3 Foundations

**6.3.1** Foundations are built up in suit from Ace to King, one card at a time, from a column's top card or a free cell. An empty foundation takes any Ace and then only that suit.

### 6.4 Columns and moving groups

**6.4.1** A single card (a column's top card or a free cell card) can go onto a column whose top card is opposite in color and exactly one rank higher, or into an empty column. Any card can go into an empty column.

**6.4.2** Group moves. A group of cards on the top of a column can move as one move if it is a valid sequence (6.4.4), its target is legal for its bottom card under 6.4.1, and its size is at most the limit in 6.4.3.

**6.4.3** The limit. Let F be the number of empty free cells. Let E be the number of empty columns, not counting the target column. (The source column is never empty before the move, so it is never counted.)

    limit = (F + 1) x 2^E

So a move into an empty column has a lower limit than a move onto a card, because the target column does not count. Examples, onto a card: F 4 and E 0 gives 5; F 2 and E 1 gives 6; F 0 and E 2 gives 4. Into an empty column, with 1 empty column in total and F 3: E is 0, so the limit is 4.

**6.4.4** A valid FreeCell sequence: every card above the group's bottom card is opposite in color to the card under it and exactly one rank lower.

**6.4.5** The limit is the most cards that could be moved one at a time through the free cells and empty columns. The game makes the move in one step and does not show the single steps. It counts as one move.

**6.4.6** The player can pick part of a sequence by choosing the card that heads it. Only the cards from that card to the top move.

**6.4.7** Cards on a foundation never come back down. This is the traditional rule (0.2.5).

**6.4.8** Showing the limit. The play screen always shows the current limit for a move onto a card, as "Move up to N cards" ("Move up to 1 card" when N is 1). When at least one column is empty, it also shows the lower limit into an empty column, as "Move up to N cards (M into an empty column)". Both update after every move.

**6.4.9** A group that is a valid sequence but larger than the limit onto a card cannot be picked up. A group within that limit but larger than the limit into an empty column can be picked up, but a drop into an empty column fails. In both cases the card returns to its place, the "no" cue shows (8.1.3) and the game shows: "You can move up to N cards right now."

### 6.5 Winning and losing

**6.5.1** The game is won the moment all 52 cards are on the foundations. It ends at once. Undo is not possible after a win.

**6.5.2** FreeCell never declares a loss by itself. If the rules engine finds no legal move at all, the "No moves left" panel shows (8.6).

## 7. TriPeaks

### 7.1 Piles

**7.1.1** A tableau of 28 spots in three overlapping peaks, a stock and a waste. The deal and the covering table are in 3.6.

### 7.2 Uncovering

**7.2.1** A tableau card is uncovered when both cards that cover it (3.6.5) have left the tableau. Row 4 cards are uncovered from the start.

**7.2.2** Only uncovered cards can be played.

**7.2.3** A card that covers two cards (for example T19 covers T9 and T10) must be gone before either of them is uncovered. Each card needs both of its covering cards gone.

**7.2.4** Covered cards are face down. A card turns face up the moment it is uncovered, as part of the move that uncovered it.

### 7.3 Playing a card

**7.3.1** An uncovered tableau card can be played onto the waste if its rank is exactly one higher or one lower than the waste's top card. Suit and color do not matter. Playing a card is one move.

**7.3.2** King and Ace wrap (0.1.1): an Ace can be played on a King, and a King on an Ace. So the King's neighbors are Queen and Ace, and the Ace's neighbors are King and 2.

**7.3.3** Cards on the waste never move again, except by undo.

**7.3.4** Tapping a covered card does nothing, with no cue (8.1.4). Tapping an uncovered card that does not fit moves nothing and shows the "no" cue (8.1.3). Neither is a move.

### 7.4 Stock

**7.4.1** Tapping the stock moves its top card face up onto the waste. It is one move.

**7.4.2** A draw ends the current run (9.6).

**7.4.3** No redeal (0.1.2). The stock is played through once. When the stock is empty, no more cards can be drawn, and tapping the empty stock does nothing, with no cue (8.1.4). The waste is never turned over to make a new stock.

### 7.5 Winning and losing

**7.5.1** The game is won the moment all 28 tableau cards are gone. Cards left in the stock do not matter (except for the bonus in 9.6.4). It ends at once. Undo is not possible after a win.

**7.5.2** The last tableau card to go is always one of the peak tops T0, T1, T2, because every other card covers some card.

**7.5.3** When the stock is empty and no uncovered card fits on the waste, there are no moves left. The game shows "No more moves" with Undo, Restart and New deal (8.6). This is not yet a loss: the player can still undo. It becomes a loss only when the game ends under 14.1.

## 8. Moves, undo and restart (all games)

### 8.1 Legal moves

**8.1.1** The rules engine lists every legal move in a position, including ones that look pointless. Tap, hints and auto-complete pick from that list. A move that is not on the list never happens, from any source.

**8.1.2** A refused tap, drag or drop changes nothing, is not a move, and does not count for statistics. Some refusals show a small "no" cue: a short shake of the card, plus the invalid move sound. With Reduce motion on, the shake is a brief outline instead (19.6). Which refusals show it is fixed by 8.1.3 and 8.1.4, and every other rule in this file follows them.

**8.1.3** The "no" cue shows for:
- a tap on a face-up card that cannot move or has no legal spot, including a waste card under the top card, a Spider card that does not head a same-suit sequence, a FreeCell foundation card, and an uncovered TriPeaks card that does not fit;
- a drag that starts on a face-up card that cannot be lifted, including a FreeCell group over the limit (with its message, 6.4.9);
- a refused stock tap that has a message: the Spider row deal refused under 5.4.2 (the cue shows on the stock, with the message);
- every failed drop (the card returns to its place, 13.2.3), with the limit message when a FreeCell drop fails for size.

**8.1.4** Nothing happens at all, with no cue and no sound, for:
- a tap or drag on a face-down card, or on a covered TriPeaks card;
- a tap on an empty pile, including an empty stock with nothing to recycle (Klondike with stock and waste both empty, Spider with no rows left, TriPeaks with no cards left to draw);
- a drag dropped back on the pile it came from (the player changed their mind; the card simply settles back).
Reason: these are almost always a finger landing near the right card, and a shake every time would feel like scolding.

### 8.2 What one undo takes back

**8.2.1** Undo takes back one player action together with every automatic thing that followed it: auto-moves (12.1), cards turning face up, and Spider runs leaving the table.

**8.2.2** Undo restores the board exactly: every card's place and face, the stock and waste order, completed runs, the TriPeaks run count, the Klondike held card (12.1.7), and the score as worked out in 9.2.

**8.2.3** Undo never refunds a hint or a paid "Can I still win?" check. It does not change the timer, the undo count or the hint count.

**8.2.4** Undo is unlimited, back to the deal, and always free.

**8.2.5** Auto-move never runs after an undo. If it did, it would redo what the player just undid.

**8.2.6** Each undo adds 1 to the game's undo count. Undo with nothing to undo does nothing and adds nothing.

**8.2.7** There is no redo.

**8.2.8** Auto-complete (12.2) always ends in a win, so it is never undone.

### 8.3 Undo after the game ends

**8.3.1** After a win, undo is not possible.

**8.3.2** After the TriPeaks "No more moves" panel or the "No moves left" panel, undo works as usual and the game goes on.

### 8.4 Restart

**8.4.1** Restart puts the deal back exactly as it was dealt. It works like undoing every move at once.

**8.4.2** It keeps: hints paid (so after a restart the score may stay at 0 until the cost is earned back, see 9.2), the hint count, the undo count and the timer. Restart does not add to the undo count.

**8.4.3** Restart does not end the game and is not a loss.

**8.4.4** Restart asks to confirm first: "Start this deal over? Hints you paid for stay paid."

### 8.5 The move count

**8.5.1** The move count shown in the game is the number of moves in the current history: every move still on the board after undos, player actions and automatic moves alike.

**8.5.2** Undo makes the count go down. Restart sets it to 0.

**8.5.3** Automatic moves count because the player would otherwise make the same moves by hand, so the count is the same with auto-move on or off.

### 8.6 No moves left

**8.6.1** When the rules engine finds no legal move at all, the game shows a quiet panel: "No moves left." with Undo, Restart and New deal. In TriPeaks the wording is "No more moves." (7.5.3).

**8.6.2** The panel does not end the game. Closing it (or tapping Undo) returns to play.

## 9. Scoring

### 9.1 General

**9.1.1** Every game keeps a score, shown on the play screen.

**9.1.2** Time never changes the score. There is no Vegas scoring, no betting, no wagering, no money and nothing that looks like gambling.

**9.1.3** Points come only from progress that cannot be repeated: a card reaching a foundation, a card turning face up, a Spider run done, a TriPeaks card cleared. Plain moves between columns earn nothing, so moving cards back and forth earns nothing.

**9.1.4** Automatic moves earn the same points as the same move made by hand.

### 9.2 How the score is worked out (undo-safe)

**9.2.1** Each move in the history has its points, worked out when it is made (9.3 to 9.6). Earned = the sum of the points of every move in the current history.

**9.2.2** Paid = the sum of every hint cost and every paid "Can I still win?" check in this game. Paid only ever grows. Undo and Restart never lower it.

**9.2.3** Shown score = Earned minus Paid, or 0 if that is below 0.

**9.2.4** Earned is never below 0 in any game, because the only negative points (a Klondike card leaving a foundation) always cancel points the same card earned when it arrived. Only Paid can push Earned minus Paid below 0.

**9.2.5** This gives every required property:
- Undo removes the move from the history, so it takes back exactly the points that move earned.
- Paid is never lowered, so undo never refunds a hint.
- The shown score is never below 0.
- A hint is never refused: Paid can grow past Earned.
- Undo cannot farm points: the score depends only on the current history and on Paid, so undoing and redoing a move returns the same score.

**9.2.6** Why not just stop the score at 0 when a hint costs more than the player has, and forget the rest? Because then undo becomes a free hint. Example: a move earns 10, a 20 point hint drops the score to 0, the player undoes the move and plays it again, and is back at 10 as if the hint were free. With 9.2.3 the score after that is still 0, and the 10 points still owed are paid from the next points earned (0.2.2).

**9.2.7** Info explains it plainly: "A hint costs points. If you have fewer points than the cost, your score shows 0 and the rest comes out of the next points you earn."

**9.2.8** End of game bonuses (only TriPeaks has one, 9.6.4) are added when the game is won. They cannot be undone, because nothing can be undone after a win.

### 9.3 Klondike points (Draw 1 and Draw 3 alike)

| Event | Points |
|---|---|
| A card reaches a foundation, from the waste or a column | +10 |
| A card leaves a foundation for a column | -10 |
| The waste's top card moves to a column | +5 |
| A face-down column card turns face up | +5 |
| A column to column move | 0 |
| A draw or a recycle | 0 |

**9.3.1** A move can earn more than one row. Example: moving a column's top card to a foundation and turning up the card under it earns 10 + 5 = 15.

**9.3.2** The -10 for leaving a foundation takes back exactly what the card earned. Taking a card down and putting it back up is worth 0 in total, so there is no penalty for using that rule and no way to farm it.

**9.3.3** A win without hints scores between 625 and 745: 520 for 52 cards on the foundations, 105 for 21 cards turned face up, and 5 more for each waste card that went to a column on its way. No time bonus.

### 9.4 Spider points (all suit counts alike)

| Event | Points |
|---|---|
| A face-down card turns face up | +5 |
| A completed run leaves the table | +100 |
| Any other move, including a row deal | 0 |

**9.4.1** A win without hints scores 1,020: 800 for 8 runs and 220 for 44 cards turned face up.

**9.4.2** A card turned face up by a run leaving (5.5.3) earns its 5 points as part of that move.

### 9.5 FreeCell points

| Event | Points |
|---|---|
| A card reaches a foundation | +10 |
| Any other move | 0 |

**9.5.1** A win without hints scores 520.

### 9.6 TriPeaks points

**9.6.1** A run is the cards played from the tableau to the waste one after another, with no draw between them. A run starts at the first card played after the deal or after a draw.

**9.6.2** The n-th card of a run earns 10 x n points: the first 10, the second 20, the third 30, and so on, with no cap. A run of 5 cards earns 10 + 20 + 30 + 40 + 50 = 150.

**9.6.3** Clearing a peak top (T0, T1 or T2) earns +100 more, on top of its run points.

**9.6.4** Stock bonus: when the game is won, each card still in the stock earns +20.

**9.6.5** A draw earns 0. There is no penalty for drawing. Its only cost is that it ends the run.

**9.6.6** The run count is part of the position. Undoing a play shortens the run by one. Undoing a draw brings back the run that the draw ended, so the next card continues it.

**9.6.7** The play screen shows the current run length while it is 2 or more, for example "Run 4".

**9.6.8** Example: play 3 cards (10 + 20 + 30), draw, play 2 cards (10 + 20). Earned is 90.

## 10. Hints

### 10.1 What a hint shows

**10.1.1** A hint highlights one move: the card or group to move and the pile it goes to. For a draw, a recycle or a Spider row deal it highlights the stock.

**10.1.2** The highlight stays until the player makes any move, undoes, restarts or taps somewhere else.

**10.1.3** Tapping Hint again while the highlight is showing does nothing and costs nothing.

**10.1.4** The hint button shows its cost before the player taps it, for example "Hint 20". It is never disabled for lack of points.

**10.1.5** No hints after a win.

### 10.2 What a hint costs

**10.2.1** 20 points in every game and mode (0.1.4).

**10.2.2** The cost is added to Paid (9.2.2) when a hint is shown, including the "no way to win from here" answer in 10.3.3.

**10.2.3** When there is no helpful move (10.3.5), nothing is shown and nothing is paid.

**10.2.4** Each hint shown adds 1 to the game's hint count.

### 10.3 How the hint picks a move

**10.3.1** Step 1, the solver. The hint asks the solver for a winning line from the current position, with a time limit of 1 second. If it finds one, the hint is the first move of that line. A "good" move therefore means: a move after which the position can still be won.

**10.3.2** The solver may use face-down cards and the stock order (0.2.3). The hint shows only the move, never a hidden card.

**10.3.3** If the solver proves no winning line exists from here, the hint says: "There is no way to win from here. Undo can take you back." It costs the same as any hint (10.2.2), because it is real help.

**10.3.4** Step 2, the fallback. If the solver runs out of time, the hint uses a move from the first category in that game's list below that has one. Unless the list says otherwise, ties within a category are broken by these keys, in this order:
1. A move onto a card comes before a move into an empty column. An empty column is worth more than a spot on a card, so the fallback never spends one when a move in the same category does without it.
2. Lowest card rank. For a group, the rank of its bottom card, the card that lands on the target.
3. Source in pile order (1.8).
4. Target in pile order (1.8).

Two different moves never tie on all four keys. Once source and target are the same, only the group size can differ, and from one source a bigger group always has a higher bottom card (1.5), so key 2 already puts the smaller group first.

The fallback never suggests a pointless move (10.4).

**10.3.5** If neither step finds a move, the game shows "No helpful move found. Try Undo or Restart." Nothing is paid.

**10.3.6** Fallback order, Klondike:
1. A move to a foundation that is safe under 12.1.2.
2. A column move that turns a face-down card face up.
3. Any other move to a foundation.
4. The waste's top card to a column.
5. A draw or recycle, unless the count in 10.3.10 has reached its limit.

**10.3.7** Fallback order, Spider:
1. A move that completes a run.
2. A move that turns a face-down card face up or empties a column. Same-suit targets first, then other cards, then empty columns. Within each of those three, ties follow keys 2 to 4 of 10.3.4.
3. A move onto a same-suit card one rank higher, when the group is not already sitting on a same-suit card one rank higher.
4. When the stock is not empty and a column is empty: a single top card from a column of 2 or more cards into the empty column.
5. A row deal, if it is allowed.

**10.3.8** Fallback order, FreeCell:
1. A move to a foundation that is safe under 12.1.2.
2. Any other move to a foundation.
3. A free cell card to a column.
4. A group or card onto a non-empty column, when it is not already sitting on a card it could legally sit on.

**10.3.9** Fallback order, TriPeaks:
1. A playable card whose removal uncovers a face-down card.
2. Any playable card.
3. A draw.
Ties in TriPeaks: higher rows first (row 1 before row 4), then left to right.

**10.3.10** Klondike full pass. Count the stock actions (draws and recycles) in the game's current history since the last move that was not a stock action, or since the deal if there is none. Undone moves are not in the history. Let T be the number of cards in the stock plus the waste. T stays the same while the count runs, because draws and recycles only move cards between those two piles. The limit is:
- Draw 1: T + 1.
- Draw 3: 2 x ceil(T / 3) + 1.
Once the count reaches the limit, every waste top card that the stock can still show has been seen with no change to the board, so the fallback stops suggesting the stock.

Why the limit is enough. Draw 3: at most ceil(T / 3) draws finish the current pass, 1 recycle follows, and ceil(T / 3) draws make one full pass, which shows every waste top that any later pass can show, because every pass after a recycle groups the cards the same way. The current pass is counted on its own because it can group the cards differently: after a waste card is played in the middle of a pass, the cards left in that pass fall into different threes. Draw 1 has no grouping, so the rest of the current pass, the recycle and the cards before the starting waste top need at most T actions.

### 10.4 Pointless moves (never suggested by the fallback hint)

**10.4.1** Moving a group whose bottom card is its column's bottom card into an empty column. The board looks the same afterwards.

**10.4.2** Moving a card or group from a card it could legally sit on to another such card, when that move turns up nothing and empties nothing. Tap may do this (13.1.3) and so may a drag, but the fallback hint never does.

**10.4.3** In Klondike, taking a card down from a foundation. The solver may suggest it in step 1, since then it is part of a winning line. Tap and drag may do it (13.1.8).

## 11. "Can I still win?"

**11.1** The check asks the solver whether a winning line exists from the current position, seeing every card. It has a time limit of 3 seconds (the brief's target).

**11.2** It gives exactly one of three answers, and never guesses:
- "Yes, you can still win from here." The solver found a winning line.
- "No, this position can't be won. Undo can take you back." The solver searched every possibility and proved there is no win.
- "Not sure. We couldn't finish checking in time." Time ran out before either.

**11.3** Cost (0.1.5): the same as a hint, 20 points, added to Paid only when the answer is yes or no. "Not sure" is free, because it told the player nothing. The button shows the cost before the tap, like the hint button. It is never refused for lack of points.

**11.4** The check never changes the board. It is not a move.

**11.5** A paid check adds 1 to the game's hint count, since it is a kind of help. There is no separate count for checks.

**11.6** The check is available at any time during a game, including on random deals, where the answer may be no from the very first move.

## 12. Auto-move and auto-complete

### 12.1 Auto-move of safe cards

**12.1.1** Auto-move is a setting, on by default. It applies to Klondike and FreeCell. Spider runs leave by rule (5.5) whatever the setting, and TriPeaks has no foundations, so the setting does not apply to them.

**12.1.2** A card of rank r is safe when it can go to a foundation now and it is an Ace or a 2, or:
- FreeCell: both foundations of the opposite color hold at least r minus 1. Example: a red 6 is safe once both black foundations are at 5 or higher. Nothing left in play could ever need to be built on it, and foundation cards never come back down.
- Klondike: both foundations of the opposite color hold at least r minus 1, and the other foundation of the card's own color holds at least r minus 2. Example: the 6 of hearts is safe once both black foundations are at 5 or higher and diamonds is at 4 or higher.

**12.1.3** Why Klondike needs the stricter rule. Klondike lets cards come back down from a foundation. With only the FreeCell rule, a black 5 could be needed back down on the red 6 to hold a red 4 that is not yet up, and then moving the red 6 up early could lose a winnable game. With the stricter rule, every card that could ever need the red 6 is already on a foundation and has no reason to come down. Aces and 2s are always safe: nothing in play ever needs to sit on an Ace, and an Ace never needs a 2 because it can always go to a foundation.

**12.1.4** Where auto-move looks:
- Klondike Draw 1: the waste's top card and every column's top card.
- Klondike Draw 3: every column's top card only, never the waste. Taking a card out of the waste changes how the remaining cards group into threes on the next pass, which in rare cases could turn a winnable game into a lost one. In Draw 1 every card in the stock and waste can still be reached, so the waste is safe there (0.2.16).
- FreeCell: every free cell card and every column's top card.

**12.1.5** After each player action, while auto-move is on, the game moves safe cards to the foundations one at a time, until none is left. Each time it picks the lowest rank safe card, then by pile order (1.8). Each auto-move is a move (8.5.3). All of them are undone together with the player action that set them off (8.2.1).

**12.1.6** Auto-move never runs after an undo or a restart, and never runs because the setting was just turned on. It next runs after the next player action.

**12.1.7** Klondike held card. When the player moves a card down from a foundation, that card is the held card. Auto-move never moves the held card. It stops being held when it moves again or when a card is put on top of it. Only one card is held at a time; a new take-down replaces it. Without this, auto-move would push the card straight back up before the player could build on it.

**12.1.8** Auto-moves earn points like any move (9.1.4).

### 12.2 Auto-complete

**12.2.1** When the rest of the game is a formality, the game offers a button, "Finish". One tap plays every remaining move to the win. The button stays while the condition holds; the player can ignore it and keep playing.

**12.2.2** Klondike: offered when no column card is face down and the finishing play in 12.2.6 reaches a win. In Draw 1 that is always true once no column card is face down. In Draw 3 the stock order can block it, so the play is checked first.

**12.2.3** Spider: offered when the stock is empty, no card on the table is face down, and every non-empty column is one same-suit sequence from its bottom card to its top card. This always wins (12.2.7).

**12.2.4** FreeCell: offered when, in every column, each card is lower than or equal in rank to the card under it. Free cells may hold anything. This always wins: the lowest card left is always a top card or in a free cell, and it can always go up.

**12.2.5** TriPeaks: never offered. Every card play is a choice until the end.

**12.2.6** Klondike finishing play. Repeat until won:
1. If any card that can be seen (waste top or a column top) can go to a foundation, move the lowest rank one (ties in pile order). This restarts the count.
2. Otherwise, if the stock and waste are both empty, or the count of stock actions since the last foundation move (or since the play began) has reached the limit in 10.3.10, the play fails and the button is not offered.
3. Otherwise draw, or recycle if the stock is empty, and add 1 to the count.
Step 1 is always checked first, so the position after the last counted action is still looked at. The limit uses T as it is at that moment, so a waste card going up, which lowers T and regroups the waste, is covered by the restart.

**12.2.7** Spider finishing play. Repeat until won: take the leftmost column whose top card is not an Ace. Find the leftmost other column whose bottom card is the same suit and one rank lower than that top card, and move that whole column onto it. Completed runs leave as usual. One such column always exists while the condition in 12.2.3 holds.

**12.2.8** FreeCell finishing play. Repeat until won: move the lowest rank card that can go to a foundation, ties in pile order.

**12.2.9** Auto-complete moves count as moves and earn points. They play with a short animation per card. With Reduce motion on, each card fades into place instead (19.6).

## 13. Tap and drag

### 13.1 Tap

**13.1.1** Tapping a face-up card that can move tries to move it, with every card on top of it, to its best legal spot, in the fixed order for its game below. The first spot in the order that is legal wins. If none is legal, the "no" cue shows (8.1.3).

**13.1.2** The card's own pile is never a target. Pointless moves under 10.4.1 are never chosen.

**13.1.3** "Leftmost" means lowest pile number (1.8). Because the card's own column is skipped, tapping the same card again after it moved sends it to the next legal spot, so two equal targets can be tried in turn.

**13.1.4** Tapping the stock draws, recycles or deals, as that game's rules say.

**13.1.5** Tapping a face-down card does nothing, with no cue (8.1.4). Klondike and Spider flip cards by themselves. Tapping an empty pile does nothing either (8.1.4).

**13.1.6** While a hint is showing, tapping the hinted card or group makes the hinted move, even if the order below would pick another spot (0.2.15).

**13.1.7** Klondike order, for a card from the waste or a column:
1. Its foundation, if it is a single card that fits. An Ace goes to the leftmost empty foundation.
2. The leftmost non-empty column it fits.
3. The leftmost empty column, if its bottom card is a King.

**13.1.8** Klondike, for a foundation's top card: the leftmost non-empty column it fits, then the leftmost empty column if it is a King.

**13.1.9** Spider order:
1. The leftmost column whose top card is the same suit and one rank higher.
2. The leftmost column whose top card is any suit and one rank higher.
3. The leftmost empty column.

**13.1.10** FreeCell order, for a column card:
1. Its foundation, if it is a single card that fits.
2. The leftmost non-empty column it fits, within the limit (6.4.3).
3. The leftmost empty free cell, if it is a single card.
4. The leftmost empty column, within the limit for an empty column.
A single card prefers a free cell to an empty column because an empty column is worth more.

**13.1.11** FreeCell order, for a free cell card: its foundation, then the leftmost non-empty column it fits, then the leftmost empty column. A free cell card never moves to another free cell.

**13.1.12** FreeCell foundation cards never move (6.4.7). Tapping one moves nothing and shows the "no" cue (8.1.3).

**13.1.13** TriPeaks: tapping an uncovered card plays it to the waste if it fits (7.3.1). Otherwise the "no" cue shows (8.1.3). Tapping a covered card does nothing (8.1.4).

### 13.2 Drag

**13.2.1** The player can drag any card or group that could move by tap: a group that meets that game's sequence rule, from the card under the finger to the top of the column.

**13.2.2** Dropping it on a pile where the move is legal makes that move. A drop is allowed to make any legal move, including ones tap never picks (for example 10.4.2).

**13.2.3** Dropping it anywhere else returns it to its place with the "no" cue (8.1.3), except a drop back on its own pile, which returns it quietly (8.1.4). Nothing changes. The UI engineer decides how a drop point maps to a pile; the rules only judge the pile.

**13.2.4** A drag that moves less than a small distance is a tap.

**13.2.5** Trying to drag a card that cannot move does not lift it. For a face-down card or a covered TriPeaks card nothing else happens (8.1.4). For a face-up card that cannot be lifted, such as a Spider card that does not head a same-suit sequence or a FreeCell group over the limit, the "no" cue shows (8.1.3).

## 14. How games end and statistics

### 14.1 How a game ends

**14.1.1** A game ends as a win the moment its win condition is met (4.5.1, 5.6.1, 6.5.1, 7.5.1).

**14.1.2** A started game (1.9) ends as a loss when the player:
- taps Give up (it asks to confirm), or
- starts a new deal in any mode, types a deal number, or opens a daily deal, while it is in progress (it asks to confirm), or
- asks for "Show me how" during play, which needs Give up first.

**14.1.3** The confirm wording: "End this game? It will count as not won." Buttons: "End game" and "Keep playing".

**14.1.4** A game that was never started ends without being counted at all, and needs no confirm.

**14.1.5** These never end a game: leaving the app, the phone killing the app, going to the front door, Restart, Undo, a "No moves left" panel, folding or unfolding the phone.

**14.1.6** Only one game is in progress at a time. The front door's Continue card resumes it (0.2.11).

### 14.2 Restarts and replays

**14.2.1** Restart is not a loss (8.4.3). The game goes on.

**14.2.2** Playing a deal again after it ended (a replay by number, or from the end screen) is a new game. It counts like any other game.

### 14.3 What each game records when it ends

**14.3.1** Result (won or not won), final shown score, moves (8.5.1), active time, hints shown, undos.

**14.3.2** Active time counts only while the play screen is showing, the app is in front and the Pause panel is closed. It starts at the first move and stops when the game ends. Undo and Restart do not change it. It is recorded even when the timer is hidden.

### 14.4 Statistics per mode

**14.4.1** Statistics are kept for each of the seven modes (1.10). Every counted game of that mode counts, whatever its source: library deal, random deal, typed number, replay or daily deal (0.2.12).

**14.4.2** The rows, for each mode:

| Row | Meaning |
|---|---|
| Played | Games ended, won or not. |
| Won | Games won. |
| Win rate | Won / Played, as a whole percent, rounded to nearest. Shows "No games yet" when Played is 0. |
| Current streak | Wins in a row, counting back from the most recent counted game. A loss sets it to 0. |
| Best streak | The highest current streak ever reached. |
| Best score | The highest final score of any counted game, won or not. |
| Best time | The shortest active time of any won game. Empty until the first win. |
| Fewest moves | The lowest move count of any won game. Empty until the first win. |
| Hints used | Total hints shown in this mode. |
| Undos used | Total undos in this mode. |

**14.4.3** No shaming. Wins with hints or undos count fully for every row, including records. Nothing is marked as helped. Hint and undo totals sit at the bottom of the statistics screen as plain numbers, with no judgment words, and never on the win screen.

**14.4.4** The win screen shows the score, the moves, the time (only if the timer is shown in Settings), "New best" next to any record just set, and any unlock just earned.

**14.4.5** Statistics are never reset by the game. There is no reset button in version 1.

## 15. Unlocks

**15.1** Tables and card backs unlock by total wins: every won game in every mode, including replays and daily deals. Nothing is bought. Nothing is ever locked again.

**15.2** Each card style's own table and own card back are always open (19.4). Four more tables and four more card backs unlock by total wins (0.2.14):

| Total wins | Unlock | Id |
|---|---|---|
| 1 | A card back | back_2 |
| 3 | A table | table_2 |
| 6 | A card back | back_3 |
| 10 | A table | table_3 |
| 20 | A card back | back_4 |
| 35 | A table | table_4 |
| 50 | A card back | back_5 |
| 75 | A table | table_5 |

The ids are the contract's. table_1 and back_1 stand for "Style's own" (19.4).

**15.3** The art director designs and names each unlocked table and back. Each is one design that works with all three card styles, so it looks the same whichever style is on. A table may be a color, a cloth, a wood or a pattern; the word "table" covers them all. Contrast rules, checked by the contrast script:
- Every unlocked table keeps text and cards at 4.5:1 with the card faces of every style, with High contrast on and off.
- Every card back reads clearly as a card back on every table it can be shown on (19.4.4): a style's own back on its own style's table and on every unlocked table; an unlocked back on every style's own table and on every unlocked table.

**15.4** When a win reaches a threshold, the win screen says, for example: "New card back unlocked. Choose it in Settings." For a table: "New table unlocked. Choose it in Settings."

**15.5** Settings shows locked items with the number of wins still needed, for example "Win 4 more games", or "Win 1 more game". No locked item hints at a purchase.

**15.6** Unlocks do not depend on the card style. Switching the style never locks, unlocks or resets anything.

## 16. Daily deal

**16.1** One daily deal per game, four in total, shown on the game choice screen's Daily Deal card.

**16.2** Modes (0.2.8): Klondike Draw 1, Spider 1 suit, FreeCell, TriPeaks.

**16.3** Choosing the deal.
- Read the phone's local calendar date: year, month and day, in the phone's own time zone.
- D = the number of days from 1 January 2026 to that date, counting calendar days (1 January 2026 is day 0). Work it out from the year, month and day, not by dividing a timestamp, so the time zone cannot shift it.
- N = the number of deals in that mode's daily list. The daily list is that mode's library as shipped in version 1. Its order and size are frozen at the first public release and never change in later versions, even if the library grows.
- The daily deal is entry number ((D mod N) + N) mod N of the daily list. The extra step keeps it valid for dates before 2026.
So every phone with the same date gets the same deal, with no network.

**16.4** The day's result. For each of the four games, the phone keeps today's state: not played, in progress, won, or played (a started daily game that ended under 14.1.2 without a win). A daily game belongs to the date it was dealt on. Finishing it after midnight still counts for that date.

**16.4.1** The Daily Deal card shows each state plainly: "Not played yet" with Play, "In progress" with Continue, "Won" with the score and Play again, and "Played" with Play again. A lost daily is never labeled as lost or failed.

**16.4.2** A won day stays won. A played day becomes won if the player later wins that day's deal, and that win counts for the streak (16.5) like any first win of the day.

**16.5** The daily streak (0.2.9): the number of days in a row on which the player won at least one daily deal. One streak across all four games, plus a best daily streak.
- On a daily win for date W, with L the date of the last daily win: first apply the 2 day limit of 16.11.4. Then: if W equals L, nothing changes. If W is the day after L, the streak goes up by 1. If W is later than that, the streak becomes 1. If W is before L, nothing changes.
- The streak shown is the stored streak if today is on or before the day after L, and 0 otherwise. So it also shows while L is after today (16.11.3).

**16.6** Playing it twice. The player can play today's daily deal again as often as they like, after a win or a loss. The day's result keeps the first win (its score, moves and time), even if it came after a loss (16.4.2). Later plays count in that mode's statistics like any game but do not change the day's result or the streak.

**16.7** Changing the clock. The daily deal always follows the date the phone shows now. A player who sets the clock to another date gets that date's deal. A win for an earlier date than L never raises the streak (16.5). It can lower it only through the 2 day limit (16.11.4). This cannot be fully prevented without a network, and it harms no one, since there are no leaderboards. Dates outside a far range (before 2000 or after 2200) are refused as saved data, so a tampered save cannot break the game.

**16.8** Past days cannot be picked. Only today's deal is offered.

**16.9** A daily deal is a library deal, so it is always winnable and "Show me how" always works for it.

**16.10** Daily deals count in their mode's statistics and toward unlocks like any game.

**16.11** Saved dates after today. The phone's date can go back: the player set the clock back, the clock was wrong, or the player flew west across time zones. Then the saved day of results (16.4) or the last win L (16.5) can be after today. The game has no network, so it cannot tell which of these happened. These rules keep today's daily open, keep the streak honest, and let each date count at most once in a streak.

**16.11.1** Today's daily is never blocked. It can always be played, and it always counts in its mode's statistics and toward unlocks (16.10), whatever dates are saved.

**16.11.2** The day's result. When a daily game dealt for date K ends, and the saved results are for any date other than K, earlier or later, they are cleared and the saved day becomes K. Then the game's result is stored as in 16.4 and 16.6.

**16.11.3** The streak shown. While L is after today, the streak shown is the saved streak (16.5). It cannot grow until the phone's date passes L, because a win for a date before L adds nothing (16.5).

**16.11.4** The 2 day limit. On a daily win for date W, before the steps of 16.5: if L is more than 2 days after W, the streak keeps only its days up to E, the date 2 days after W. A streak is a run of days in a row that ends at L, so:
- k = the saved streak minus the number of days from E to L.
- If k is 1 or more, the streak becomes k and L becomes E.
- Otherwise the streak becomes 0 and there is no last win.

Then the steps of 16.5 run as usual for W. The best daily streak never goes down. Only a daily win applies this limit. Opening the app, viewing the streak, a daily that is not won, and any other game never do.

**16.11.5** Why 2 days. At any moment, the calendar dates of any two time zones are at most 2 days apart. So a last win up to 2 days ahead may be honest, from a trip or a clock that was a day off, and it is kept whole. A last win further ahead came from a phone date that was wrong when that win happened, or is wrong now. Kept whole, it would stop the streak from growing until that date comes, possibly for years.

**16.11.6** What this gives.
- No farming. The streak grows only by 1 for a win on the day after L (16.5). After any daily win, L is at most 2 days after that win's date. So a date never counts twice, and moving the clock never makes the streak higher than winning each of those dates' deals would.
- No loss from travel or a clock that was a day off. A last win up to 2 days ahead is kept whole.
- The cost. If the phone's date is now more than 2 days behind the last win, for example after a clock reset to an old date, a daily win before the date is fixed cuts the streak. The game cannot tell this from a clock that was set ahead earlier. Until that win, nothing is cut.

**16.11.7** Worked examples. All dates are in November 2026.

Example 1, the clock set ahead and back. On 12 Nov, L is 11 Nov and the streak is 5. The player sets the phone to 20 Nov and wins that day's Klondike. 20 Nov is not the day after 11 Nov, so the streak becomes 1 and L is 20 Nov (16.5). The player sets the clock back to 12 Nov. The Daily Deal card shows "Not played yet" for all four games, because the saved results are for 20 Nov. The streak shown is 1 (16.11.3). The player wins the 12 Nov FreeCell. The results become 12 Nov with FreeCell won (16.11.2). L is 8 days after 12 Nov, so E is 14 Nov and k = 1 minus 6, below 1: the streak becomes 0 with no last win. Then 16.5 makes the streak 1 with L 12 Nov. A win on 13 Nov makes it 2. The best daily streak stays at least 5.

Example 2, a flight west. In Tokyo the player wins on 12 and 13 Nov, Tokyo dates: streak 8, L 13 Nov, results for 13 Nov. They land in Los Angeles, where it is still 12 Nov. The streak shown is 8. The card shows "Not played yet", because the results are for 13 Nov. If they win the 12 Nov Klondike, the results become 12 Nov and the streak stays 8: L is only 1 day after 12 Nov, so nothing is cut, and a win before L adds nothing. On 13 Nov in Los Angeles the streak shown is still 8, whether they play or not. A win on 14 Nov makes it 9.

Example 3, trying to farm. On 12 Nov, L is 12 Nov and the streak is 10. The player sets the clock to 13, 14, 15 and 16 Nov in turn and wins each day's deal: streak 14, L 16 Nov. Back on 12 Nov, the streak shown is 14, for four future deals really won. If they play no daily from 12 to 16 Nov, a win on 17 Nov makes it 15, the same as winning every day from 13 to 17 Nov. If they win a daily again on 12 Nov, L is 4 days after 12 Nov, so E is 14 Nov and k = 14 minus 2 = 12. The streak becomes 12 with L 14 Nov, and the win itself adds nothing, since 12 Nov is before L. Wins on 13 and 14 Nov add nothing. A win on 15 Nov makes it 13, the same as winning every day from 13 to 15 Nov.

## 17. "Show me how"

**17.1** Offered after a win and after Give up, whether or not the game was started.

**17.2** It plays the solver's winning line from the deal, with play, pause and step controls. It plays only the solver's moves: no auto-moves, whatever the setting.

**17.3** It never changes statistics, score, unlocks or the daily result.

**17.4** For a deal in the library, the stored winning line plays at once. For any other deal, the solver searches from the deal for up to 10 seconds. While it searches, the screen shows a quiet "Looking for a winning line" with a Cancel button.
- If it finds a line, the replay starts.
- If it proves the deal cannot be won: "This deal can't be won. That's why our default deals are checked first."
- If the 10 seconds run out: "We couldn't find a winning line in time."
- Cancel stops the search at once and returns to the end screen. Nothing else changes.

**17.5** The limit is 10 seconds, not the 3 seconds of "Can I still win?", because the player has already finished the game and chose to wait, and the search starts from the deal rather than from a position near the end.

## 18. Info screen text

The text below is for the Info screen. The ui-engineer lays it out with small examples drawn by the game's own card code. Rule numbers are for us and are not shown.

### 18.1 About the deals

Every deal has a number. You can type a number to play that deal again, or share it with a friend.

Winnable deals are the default. Before a winnable deal ships, our solver has played it all the way to a win, seeing every card, even the face-down ones. So a win is always there to be found. It may still be hard.

Random deals are any shuffle at all. Some of them can't be won by anyone.

Restart takes you back to the start of the same deal. Undo is free and has no limit.

### 18.2 Scores and hints

You earn points for real progress, like a card reaching a foundation. Undo takes back the points the move earned. Time never changes your score.

A hint shows one good move and costs 20 points. If you have fewer points than that, your score shows 0 and the rest comes out of the next points you earn. You can always take a hint.

"Can I still win?" checks your game for a few seconds and answers yes, no, or not sure. A yes or no costs 20 points, like a hint. Not sure is free.

### 18.3 Klondike

How to play: Move every card to the four foundations, building each one up by suit from Ace to King. In the columns, build down in alternating colors, like a red 6 on a black 7. Tap the stock to turn over more cards.

Full rules:
- Seven columns are dealt with the top card face up. The rest of the cards form the stock.
- In the columns, put a card on one that is one rank higher and the other color. You can move a card with everything on top of it.
- Only a King, or a group starting with a King, can go into an empty column.
- A face-down card turns over when it is uncovered.
- Draw 1 turns over one card at a time. Draw 3 turns over three, and you can play the top one. You can go through the stock as many times as you like.
- You can move a card back down from a foundation onto a column if it fits there.
- You win when all 52 cards are on the foundations.
- Points: 10 for a card reaching a foundation, 5 for a card from the stock to a column, 5 for each card you turn face up. Taking a card back down from a foundation takes back its 10 points.

### 18.4 Spider

How to play: Build runs from King down to Ace in one suit. A finished run leaves the table. Clear all eight runs to win. Tap the stock to deal a new card onto every column.

Full rules:
- Ten columns are dealt with the top card face up. The other 50 cards are the stock, five deals of ten.
- Put a card on any card one rank higher, of any suit.
- You can move a group of cards together only when they are all the same suit and in order.
- Any card or group can go into an empty column.
- You can deal a new row only when no column is empty. If fewer than ten cards are left on the table, you can deal anyway.
- A face-down card turns over when it is uncovered.
- 1 suit uses only spades. 2 suits uses spades and hearts. 4 suits uses all four.
- Points: 100 for each finished run, 5 for each card you turn face up.

### 18.5 FreeCell

How to play: Move every card to the four foundations, building each one up by suit from Ace to King. Use the four free cells to hold cards while you sort the columns. In the columns, build down in alternating colors.

Full rules:
- All 52 cards are dealt face up into eight columns.
- Each free cell holds one card.
- In the columns, put a card on one that is one rank higher and the other color. Any card can go into an empty column.
- You can move a group of cards in order, as long as there is room to move them one at a time through the free cells and empty columns. The game shows how many cards you can move right now.
- Cards on the foundations stay there.
- You win when all 52 cards are on the foundations.
- Points: 10 for each card reaching a foundation.

### 18.6 TriPeaks

How to play: Clear the three peaks. Tap any open card that is one rank higher or lower than the card on the pile, in any suit. Keep going to build a run. When you're stuck, tap the stock for a new card.

Full rules:
- 28 cards make three overlapping peaks. A card opens when both cards covering it are gone.
- Play an open card onto the pile if it is one higher or one lower, in any suit. A King and an Ace count as next to each other.
- Tapping the stock turns over a new card for the pile and ends your run.
- You can go through the stock once.
- You win when all three peaks are cleared.
- Points: each card in a run is worth 10 more than the one before: 10, 20, 30 and so on. Clearing the top of a peak adds 100. When you win, each card left in the stock adds 20.

## 19. Settings

### 19.1 The rows

**19.1.1** Settings has these rows, top to bottom:

| Row | Choices | Default | Rule |
|---|---|---|---|
| Card style | Lamplight, Classic table, Modern clean | Lamplight | 19.3 |
| Table | Style's own, then the four unlockable tables in unlock order | Style's own | 19.4 |
| Card back | Style's own, then the four unlockable card backs in unlock order | Style's own | 19.4 |
| Card size | Normal, Large | Normal | 19.5 |
| Four-color suits | On, Off | Off | 19.7 |
| High contrast | On, Off | Off | 19.7 |
| Reduce motion | On, Off | Off | 19.6 |
| Auto-move safe cards | On, Off | On | 12.1 |
| Left-handed layout | On, Off | Off | 19.7 |
| Show timer | On, Off | Off | 19.7 |
| Sound | On, Off | On | 19.7 |
| Ambient track | On, Off | Off | 19.7 |

**19.1.2** Every change takes effect at once, even in the middle of a game, and is saved on the phone.

### 19.2 Settings never change the game

**19.2.1** No setting changes the game in progress: the cards, their places, the moves, the score, the history, the timer, the hint and undo counts, the statistics, the unlocks or the daily result.

**19.2.2** Auto-move is the one row that changes play, and only from the next player action (12.1.6).

### 19.3 Card style

**19.3.1** There are three card styles: Lamplight (the default), Classic table and Modern clean. All three are open from the start. They are never locked and never earned.

**19.3.2** A style sets the whole look and sound of play at once: the card faces, the court cards, its own table, its own card back, the empty pile marks, the win animation and the sounds.

**19.3.3** A switch takes effect at once, even in the middle of a game. Every card is drawn again where it lies, with no animation. Nothing about the game changes (19.2.1).

**19.3.4** All three styles use the same layout and the same card sizes. So a switch never moves a card and never changes how many cards fit in a column.

**19.3.5** Card size, Four-color suits, High contrast and Reduce motion work the same way in every style. Every style meets the contrast rules and reads suits by shape on its own.

### 19.4 Table and Card back

**19.4.1** The Table row lists "Style's own" first, then the four unlockable tables (15.2) in unlock order. The Card back row lists "Style's own" first, then the four unlockable card backs in unlock order.

**19.4.2** "Style's own" means the table, or the card back, of the card style chosen now. It is always open and is the default. When the style changes, it follows the new style.

**19.4.3** An unlocked table or back stays chosen when the style changes. The Table, Card back and Card style rows are separate choices; changing one never changes another.

**19.4.4** So a table on screen is either the current style's own table or one of the four unlockable tables, and the same holds for backs. Another style's own table or back is not in the lists. Switching the style is the way to get it.

**19.4.5** Locked items show the wins still needed (15.5) and cannot be chosen. If a saved choice is not open, for example in a damaged save, "Style's own" is used.

### 19.5 Card size

**19.5.1** Normal or Large. Large means a bigger index: the rank and suit in the card's corner. It does not mean wider cards. In portrait the card width comes from the screen width and the number of columns, and is the same in Normal and Large.

**19.5.2** With Large, a long column squeezes its cards sooner, because each index needs more room. The contract's layout keeps every rank readable.

**19.5.3** In landscape, Large also means a bigger index. The layout sets the card width there too.

### 19.6 Reduce motion

**19.6.1** Off by default. The game uses less motion when this row is on, and only then. The game does not read the phone's own motion setting (0.3.3).

**19.6.2** What changes when Reduce motion is on:
- A card or group moving, from any source (a player move, undo, restart, an auto-move, auto-complete, a draw, a recycle, a Spider row deal, "Show me how"): no slide. It fades in at its new place, quickly (about 100 ms).
- A card turning face up: no turning over. Its face fades in.
- A completed Spider run leaving: it fades out where it lies, and the completed runs count goes up.
- The deal, and Restart: no cards flying from the stock. All cards fade in at their places together.
- A failed drop: the card is back in its place at once, with no slide.
- The "no" cue: no shake. A brief outline shows around the card, with the usual sound.
- The hint highlight: steady, with no pulse or bounce.
- The win: no flying cards, falling shapes or ripples. The cards stay still and the end screen fades in.
- Screens, panels and dialogs: they fade in and out, with no slide or zoom.

**19.6.3** What does not change: dragging (the card follows the finger), the sounds, and the order of moves. Auto-complete and "Show me how" still play one move at a time so the player can follow them.

**19.6.4** Reduce motion never changes the rules, the score or the timer.

### 19.7 The other rows

**19.7.1** Four-color suits: adds a color of its own to clubs and diamonds. Suits still read by shape alone.

**19.7.2** High contrast: stronger contrast for cards, table and text, when this row is on, and only then. The game does not read the phone's own contrast setting (0.3.3).

**19.7.3** Left-handed layout: mirrors the places of the stock, waste, foundations, free cells and the play screen controls. Columns, foundations and free cells keep their left to right order (1.8).

**19.7.4** Show timer: shows the time on the play screen and the win screen. The time is counted either way (14.3.2).

**19.7.5** Sound: all sounds on or off. Ambient track: a quiet background sound, heard only while Sound is on.
