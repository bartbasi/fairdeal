# Kickoff brief: Play, Inc. solitaire collection

Bart Basi, 2026-11-07. Working name until Bart confirms one: "Fair Deal Solitaire" (see section 9). Working folder: C:\bart\solitaire.

## 0. Read this first

You are the main Claude Code session for this project and you are the Development Manager (DM) described in the playbook. Before planning anything:

1. Read C:\bart\playbook\PLAYINC_PLAYBOOK.md in full and follow it. This brief only adds what is specific to this game. Where the two disagree, stop and ask Bart.
2. Save this brief word for word as docs/BRIEF.md.
3. Ask Bart the playbook section 15 questions that this brief does not settle (listed in section 10 below). Ask them together, in one message.
4. Write the project CLAUDE.md from playbook template 16.6, with the decisions in section 6 of this brief copied in and dated.
5. Create the agent files in section 7, then start phase 1 in section 8.

Stop and ask whenever something is unclear or would force a guess. Do not pick an interpretation silently.

## 1. What we are making

A solitaire collection for Android phones with four games in version 1: Klondike, Spider, FreeCell and TriPeaks. Free, offline, no ads, no purchases, no accounts, under the playbook rules. Every card face, card back, table, effect and sound is made in code. The rules are the traditional public rules of each game. The look, layout, names and features of existing solitaire apps are not copied, and no other app's name appears anywhere players can see.

The hook that sets it apart: every deal is fair. By default every deal is proven winnable by our own solver before the player ever sees it, every deal has a number the player can replay, and when a player gives up, the game can show how that deal is won. No ads ever interrupt a game.

## 2. Why: the market findings behind this design

Research done 2026-11-07. Use these as design pillars. Do not cite or name any app below anywhere in the product.

- **Ads are the number one complaint in the category.** Review analyses of the biggest solitaire apps keep finding the same top complaint: frequent ads, ads that will not close, and ads that freeze or crash the game. Many apps charge a subscription just to remove them. Our free, no-ads stance is the main selling point. Say so plainly in the store listing.
- **The audience is huge and broad.** Klondike is the most played solitaire game, with Spider and FreeCell the next most popular. Solitaire players span all ages, including many older players who rarely play other games.
- **Winnable deals are an expected feature.** The leading apps offer solver-verified winnable deals, unlimited undo, unlimited hints, left-handed mode, statistics and a daily challenge. These are table stakes. We match them without ads or paywalls. Our hints cost score points, never money.
- **Not every Klondike deal can be won.** Published research puts Klondike winnability at about 82% even when the player knows where every card is. Random deals will sometimes be lost no matter how well the player plays. That is why winnable deals are the default here, and why random deals are labeled honestly.
- **TriPeaks is the quick, casual pick.** Fast games, simple one-up or one-down rule, and the highest win rate of the popular variants. It is a mobile favorite and covers short sessions the other three don't.
- **FreeCell is almost always winnable** and is the strategy player's game. Spider at one suit is the gentlest entry for new players; four suits is for experts.
- **Readability matters more than flash.** Players praise clean, large, easy to read cards and simple layouts. Busy screens, tiny indices and long drag chains hurt on phones.

## 3. Game design requirements

The game designer turns these into docs/design/RULES.md with exact rules per game, including every edge case. Anything beyond this list goes to Bart as a suggestion, not into the game.

### 3.1 The four games

- **Klondike.** Draw 1 and Draw 3. Unlimited passes through the stock in both. Only a King (or a King-led stack) fills an empty column. Cards can be moved back down from a foundation.
- **Spider.** Two decks, ten columns. One suit, two suits and four suits. A new row cannot be dealt while any column is empty (traditional rule; the designer confirms and states it).
- **FreeCell.** Four free cells, four foundations, eight columns. Moving a stack is allowed when enough free cells and empty columns exist to move it one card at a time; the game shows the limit.
- **TriPeaks.** Three overlapping peaks of 28 cards, a stock and a waste pile. Play any uncovered card one rank above or below the top waste card. The designer states whether King and Ace wrap (traditional versions differ) and whether the stock can be redealt; Bart approves at hard stop A. Runs of cleared cards in a row are the heart of TriPeaks scoring (see 3.6).

### 3.2 Deals

- Every deal comes from a seed run through our own seeded shuffle. Write the shuffle and random number generator ourselves (for example PCG32) in plain GDScript, never Godot's built-in RNG, so a deal number gives the same deal on every phone and every future version of the game.
- **Winnable deals (default).** Each game and mode ships with a library of deal seeds proven winnable by our solver at build time. Target at least 5,000 per mode. Seeds are tiny, so this costs almost no space.
- **Random deals (option).** Any seed. The deal screen says plainly that a random deal may not be winnable.
- **Deal numbers.** Every game shows its deal number. The player can type a number to replay any deal. This is how players share a hard deal with a friend, with no network.
- **Restart deal.** Start the same deal over at any time.

### 3.3 "Show me how"

- After the player gives up or wins, they can watch the solver play the deal from the start, with play, pause and step controls.
- For library deals, the replay from the start must always work. The architect decides whether solutions are stored with the library or solved on the phone, based on size and speed.
- During play, "Can I still win?" checks the current position with a short time limit (target 3 seconds). It answers yes, no, or "not sure" if time runs out. Never guess. Bart decides at hard stop A whether this check is free or costs points like a hint.

### 3.4 Controls

- Tap a card to move it to its best legal spot. Drag also works. Both are always on.
- Unlimited undo, always free.
- Hints are always available and cost score points (see 3.6). A hint highlights one good move. The hint button shows its cost before the player taps it.
- Auto-complete when the rest of the game is a formality, with one tap to confirm.
- Optional auto-move of safe cards to the foundations (on by default, can be turned off).
- Left-handed layout option.
- Touch targets at least 48 dp. No long drag chains needed to play.

### 3.5 Readability and accessibility

- Card indices large enough to read at arm's length on the Fold5 cover screen. Two card sizes: Normal and Large.
- Four-color suits option (for example green clubs and blue diamonds) for colorblind players and anyone who likes it. Suits must also read by shape alone.
- High contrast option. Respect reduced motion.
- Color is never the only signal.

### 3.6 Scoring, stats and progression

- No Vegas scoring and nothing that looks like gambling. Keep the content rating Everyone.
- Every game keeps a score. The game designer sets the point values per game in RULES.md (for example points for cards played to a foundation in Klondike, Spider and FreeCell, and growing points for long runs in TriPeaks).
- Each hint costs points. The designer sets the cost per game. The score never goes below zero, and a hint is never refused for lack of points, so a stuck player is never locked out.
- Scoring must be undo-safe: undoing a move takes back the points that move earned, so undo cannot be used to farm points. Undoing does not refund a hint.
- Undo stays free.
- Each finished game also records moves and time. The timer is hidden by default and can be shown in Settings. No time pressure anywhere, and time never changes the score.
- Statistics per game and mode: played, won, win rate, current and best streak, best score, best time, fewest moves. Hints and undos used are recorded but never shame the player.
- A small set of table colors and card backs unlocks by winning games. Everything is earned by playing. Nothing is bought.

### 3.7 Daily deal

- One daily deal per game, chosen from the winnable library by the phone's local date. Same deal on every phone, no network.
- Saves the day's result and a play streak, both on the phone only.

### 3.8 Sessions and saving

- Leaving the app at any point, including killing it mid-game, and coming back resumes the exact game, including undo history.
- Saves follow the playbook security rules exactly.

### 3.9 Rules engine

- The rules for all four games run in plain classes with no UI or Node dependencies. The UI, the hint system, auto-complete, the solver and the tests all use the same rules engine, so a move is legal in one place if and only if it is legal everywhere.

### 3.10 Not in version 1

Pyramid, Golf, Yukon, Vegas scoring, achievements and haptics. Haptics would need an Android permission, which the playbook does not allow. Candidates for later versions go in docs/design/LATER.md.

## 4. Look and sound

Solitaire players want the game to feel familiar. Our look should be warm and clean, not clever. The art director builds three original card and table styles as playable slices of the same Klondike deal, on Bart's phone, in both orientations, so Bart judges them in his hand rather than from mockups. Each slice shows a full deal in play, all four suits, the court cards (J, Q, K) and an ace, one card back, the table, the HUD, a win animation and a few sound effects.

The three directions to pitch:

1. **Classic table.** Green felt, crisp white cards, traditional pip layouts, original court cards in a simple flat style. Why: the look players expect and trust. Lowest risk for reach.
2. **Lamplight.** Warm wood and soft lamplight, cream cards with gentle shadows, a cozy evening feel. Why: cozy is a mainstream draw, and warm tones are easy on older eyes. Fits the Play, Inc. family next to Forkline and WoodLogic.
3. **Modern clean.** Flat cards with large indices and minimal pips, calm solid backgrounds, very high readability. Why: the most readable at phone size and cheapest to make beautiful in code. Risk: can look generic, so it needs a distinct touch.

All court card art is original and drawn in code. No traced or redrawn court cards from any existing deck or app. For each pitch the art director writes one page in docs/art/: the idea, palette tokens with contrast checks, a court card sheet, how it would look as a 512 x 512 store icon and as the first store screenshot, and the risks. The test for the icon and first screenshot: a stranger can tell at a glance it is solitaire. The art director recommends one. Bart picks.

Sound: soft, synthesized card sounds (deal, flip, place, invalid move, win) and an optional very quiet ambient track, off by default. One easy sound toggle.

## 5. Screens and orientation

- Portrait is the default, for one-handed play on normal phones and the Fold5 cover screen.
- On a foldable's inner screen, or any window close to square or wider than tall, the game switches to a landscape layout on its own. No setting. Use the same approach Forkline uses (see its docs/ARCHITECTURE.md if it is on this machine); the architect confirms it still holds for Godot 4.7.2.
- Spider's ten columns are the tightest layout in portrait. The architect and ui-engineer prove a readable Spider layout on the Fold5 cover screen before building the other screens.
- Both layouts are tested on both Fold5 screens, including folding and unfolding mid-game without losing state.
- The front door, Info, About, Settings and Pause screens follow playbook section 6. The front door primary button is "Play" and leads to a game choice: Klondike, Spider, FreeCell, TriPeaks, with a Continue card on top when a game is in progress and a Daily Deal card.
- Info holds the full rules of each game, with a short "how to play" for first-time players. No forced tutorial.

## 6. Decisions already made (Bart, 2026-11-07)

- Version 1 games: Klondike (Draw 1 and Draw 3), Spider (1, 2 and 4 suits), FreeCell, TriPeaks.
- Hints cost score points. Undo stays free.
- Winnable deals by default, random deals as an option, deal numbers, "Show me how".
- No networking of any kind.
- Portrait by default, landscape automatically on foldable inner screens.
- The design team pitches three original card and table styles (section 4). Bart picks one.
- Models: Claude Opus 5.5 and Claude Sonnet 5.5 only. Effort levels high and max only.
- Name: working name Fair Deal Solitaire, to be confirmed at hard stop A (section 9).
- Everything else follows the playbook defaults: Godot 4.7.2, GDScript statically typed, Android first, assets made in code, GPL v3 with the Play, Inc. terms, NOTICE file and attribution exactly as in the other Play, Inc. games, Buy Me a Coffee at buymeacoffee.com/playinc.

## 7. The team: agents, models and effort

### 7.1 Who does what

| Agent | Model | Effort | Owns | Job |
|---|---|---|---|---|
| DM (main session) | claude-opus-5-5 | high | CLAUDE.md, project.godot, LICENSE, NOTICE, README, tests/run_tests.gd, tests/base_test.gd, git | Plans, launches every agent, integrates, commits, the only one who talks to Bart |
| game-designer | claude-opus-5-5 | high | docs/design/ | Exact rules and edge cases for all four games, scoring and hint costs, controls, stats, unlocks, daily deal; reviews feel and can send work back |
| architect | claude-opus-5-5 | high | docs/ARCHITECTURE.md | The contract: data model, every public class and signal, shuffle and seed format, save format, deal library format, orientation and Spider layout approach, performance budget |
| solver-engineer | claude-opus-5-5 | max | src/solver/, tools/deals/, data/deals/, tests/solver/ | The solver for all four games, the build-time deal library generator, "Show me how" replays and the "Can I still win?" check |
| rules-engineer | claude-sonnet-5-5 | high | src/rules/, tests/rules/ | The pure rules engine for all four games, the seeded shuffle, undo history, scoring, hints and auto-complete logic, save and load of game state |
| art-director | claude-opus-5-5 | high | docs/art/, src/theme/, prototypes/styles/ | The three style slices, then the design system for the chosen style: tokens, card faces, court cards, backs, tables, wordmark, contrast script |
| render-engineer | claude-sonnet-5-5 | high | src/render/, shaders/ | Cards, tables and animations drawn in code in the chosen style, at 60 fps |
| ui-engineer | claude-sonnet-5-5 | high | src/ui/, scenes/ui/, tests/ui/ | Every screen and the HUD, tap and drag input, portrait and landscape layouts, safe areas, playbook standard screens and the coffee button |
| audio-engineer | claude-sonnet-5-5 | high | src/audio/ | Synthesized card sounds and the optional ambient track, mixing, the sound toggle |
| release-engineer | claude-sonnet-5-5 | high | scripts/, export_presets.cfg, tools/store/, docs/store/, docs/release.md | Build and install scripts, export preset, license and APK contents check, store graphics from code, listing and privacy policy drafts |
| qa-reviewer | claude-opus-5-5 | high | docs/reviews/qa-*.md | Finds bugs on Windows and on the phone. Plays real games in every mode. Never fixes code |
| security-reviewer | claude-opus-5-5 | high | docs/reviews/security-*.md | Checks the playbook section 11 baseline every round. Never fixes code |

Why these choices:

- **Opus on judgment, Sonnet on volume.** The rules, contract, solver, look and reviews decide whether the game is correct, fair and good looking. Those get Opus. Well-specified build work with clear tests gets Sonnet.
- **Max goes to one agent: the solver engineer.** The whole "fair deal" promise rests on the solver being correct and fast enough to build thousands of verified deals, and Spider with four suits is a hard search problem. One wrong call there breaks the hook. Everything else in a solitaire game is well understood, so high is enough.
- **Smaller than Forkline on purpose.** There is no level designer or balance analyst because the solver and the deal library do that job. The security reviewer drops to high from Forkline's max because this game has no network code and a simple save file; it still checks the full baseline. If the reviewer finds the baseline needs deeper work, the DM raises it to max and tells Bart.
- **The DM stays on high.** It runs the longest session, and high keeps it responsive.
- If any agent stalls, sprawls or adds unrequested features, the DM narrows the task or, for the max agent, drops it to high for that task, and tells Bart.

Cost note for Bart: the DM runs at most three agents at once, at most two of them on Opus, and works phase by phase. Never launch the whole team together. Generating the deal library is long-running local compute, not model work; the solver engineer writes the generator and the DM runs it as a script.

### 7.2 Setting the agents up

Create one file per agent in .claude/agents/, with the full model ID and effort in the frontmatter so nothing drifts if aliases change. Leave the Agent tool out of every agent's tools so no agent can spawn its own agents. Example:

```markdown
---
name: solver-engineer
description: Owns the solver, the deal library generator, Show me how replays and the Can I still win check. Use for anything that proves a deal winnable.
tools: Read, Write, Edit, Glob, Grep, Bash
model: claude-opus-5-5
effort: max
---

You are the solver engineer for {App}, a Play, Inc. solitaire collection.
Read docs/BRIEF.md, CLAUDE.md and docs/ARCHITECTURE.md before any task.
You may edit only src/solver/, tools/deals/, data/deals/ and tests/solver/.
Ask the DM for anything outside them.
[Role details from section 7.1, plus the rules in 7.3.]
```

Launch the main session from C:\bart\solitaire:

```bash
claude --model claude-opus-5-5 --effort high
```

### 7.3 Rules every agent follows

- Read docs/BRIEF.md, CLAUDE.md and docs/ARCHITECTURE.md before starting any task.
- Edit only the paths you own. Contract changes and changes to anyone else's area go through the DM.
- Never commit or push. Only the DM commits.
- Keep it simple. No features, settings or abstractions beyond the task. Ideas go in your report as suggestions.
- Correctness and security first, then feel and polish. A rules bug is a Critical finding.
- Writing style from the playbook: plain, short sentences, no em dashes, no double hyphens in prose.
- End every task with the playbook report: files changed, how it was proven (command and result, test names, screenshot path), open questions, contract change requests.

## 8. Phases and hard stops

1. **Kickoff.** Section 0 steps. Ask Bart the open questions. Write CLAUDE.md and the agent files.
2. **Scaffold.** DM and release-engineer: playbook checklist step 3, plus build and install scripts. Done when the empty project opens headless, the test runner exits 0 and a debug APK installs on the Fold5.
3. **Design.** In parallel: the game designer writes docs/design/RULES.md; the architect writes the first docs/ARCHITECTURE.md, including the Spider portrait layout proof; the art director builds the three style slices on the phone.
   - **Hard stop A.** Bart approves the rules, picks the style, confirms the name and package name, approves the point values and hint costs, the TriPeaks wrap and redeal rules, and decides whether "Can I still win?" costs points like a hint. Delete the two unchosen slices from prototypes/ after he picks.
4. **Rules and solver.** The rules engineer builds and tests the rules engine for all four games. The solver engineer builds the solver against it and a small test library (100 deals per mode). Report solve times per mode.
   - **Hard stop B.** Bart sees the solve-time report and the planned library size before the long generation run. If four-suit Spider is too slow to reach the target, propose options (smaller library, longer run, or a time budget per deal) instead of guessing.
5. **Build.** Render, UI (including front door, Info, About, Settings, Pause and the coffee button), audio, stats, unlocks and the daily deal, in parallel, each against the contract. The DM runs the full deal library generation.
6. **Integration.** All four games playable on Windows, then on the Fold5, both screens, both orientations.
   - **Hard stop C, playtest.** Bart plays all four games on his phone. Fix what he flags before polish.
7. **Polish.** Animations, win effects, sound mix, unlockable tables and backs, accessibility options.
8. **Reviews.** QA and security reviews per the playbook. Fix every Critical and High and review again. Bart decides on Medium and Low.
   - **Hard stop D.** Ask before creating the GitHub repo (github.com/bartbasi) and the first push.
9. **Store and release.** Store material and privacy policy per the playbook. Ask first before turning on Pages, before any signing, and before any Play Console work. Do not touch the freeplayinc.org site; tell Bart when real screenshots exist so the site can add the game.

End every phase with a short status for Bart: done, verified, next, blocking. Keep the task list current.

## 9. Name

Solitaire is one of the most searched categories in the store, and as a new publisher we need the store title to carry the word "Solitaire" and the most searched game name. Play Store titles allow 30 characters.

Shortlist, checked only with web searches on 2026-11-07 (no exact app title found for any of them). Before Bart decides, search each one in Google Play on a phone and run a quick trademark search; if anything looks close, it's a question for a lawyer.

| Name | Store title (characters) | Notes |
|---|---|---|
| Fair Deal | Fair Deal Solitaire: Klondike (29) | First pick. Says the hook twice: every deal is winnable, and the app is a fair deal (free, no ads). Familiar phrase, easy to remember. Watch for: a large golf-themed solitaire app starts with "Fair" (Fairway), so search results may sit near it. |
| Lamplight | Lamplight Solitaire: Klondike (29) | Warm and cozy, pairs with the Lamplight style. Says nothing about fairness. |
| Porchlight | Porchlight Solitaire: Klondike (30) | Friendly, small-town feel. Uses every one of the 30 characters, so no room to adjust later. |

Ruled out: Square Deal (an older card game with that name exists, and "Square Solitaire" is taken), Honest Deal and Clean Deal (weaker, and too close to deal-site wording).

The package name is settled at hard stop A, before any install that matters. The playbook scheme gives io.github.bartbasi.fairdeal if Fair Deal is chosen.

## 10. Questions still open for kickoff (playbook section 15)

Ask Bart these together at kickoff, with the playbook's recommendation where it has one:

1. Package name scheme (playbook recommends io.github.bartbasi.{app}). Final name comes at hard stop A, but the scheme can be settled now.
2. Buy me a coffee: front door and About only (default), or also a quiet row in Pause?
3. Source code line in About: plain text or a tappable link?
4. Send feedback button in About: yes or no?
5. Font: Outfit, the system font, or decided with the style at hard stop A? Card indices may need a different font from the UI; the art director proposes.

## 11. Done means

- All headless tests pass, exit code 0.
- The rules engine passes a test for every rule and edge case in docs/design/RULES.md, for all four games.
- Every seed in the shipped deal library is re-verified winnable by a clean run of the solver, and the library meets the size Bart approved at hard stop B for every mode.
- Scoring tests prove that undo takes back earned points, that undo never refunds a hint, and that the score never goes below zero, in every game.
- The same deal number gives the same deal on Windows and on the Fold5, checked for at least 100 seeds per mode.
- "Show me how" plays every sampled library deal to a win from the start.
- "Can I still win?" never answers yes for a lost position or no for a winnable one in the test set; it says "not sure" when time runs out.
- 60 fps on the Fold5 during dealing, dragging and the win animation, on both screens.
- Killing the app mid-game, then reopening, resumes the exact game with full undo history.
- Folding and unfolding mid-game switches layout without losing state.
- The release APK requests no permissions, and its bundled parts all appear in NOTICE, README and About (playbook section 3 check).
- Every playbook Always item checked off, and every Critical and High review finding fixed.
