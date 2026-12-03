# Solver speed report: phase 4, for hard stop B

Solver engineer, 2026-11-12. Every number here was measured on this PC unless it says "estimate". Nothing ran on the Fold5 in phase 4, so all phone numbers are estimates.

## 1. Headline

- **All seven modes work.** Each has a 100 deal test library in data/deals/. tools/deals/verify.gd replayed all 700 stored lines through `Rules` to a win, and 35 fresh solves (5 per mode) found the very same lines.
- **Share of candidate deals proven winnable** at the generator's limit (50,000 nodes per deal; TriPeaks 30,000): Klondike Draw 1 79%, Draw 3 69%, Spider 1 suit 99%, 2 suits 83%, 4 suits 53%, FreeCell 100%, TriPeaks 90%.
- **5,000 proven deals per mode** need about 132 hours of process time on this PC. With 8 processes in parallel that is about 16 to 17 hours of wall time; with 6 processes, about 18 to 19 hours. Four suit Spider is 60 of the 132 hours.
- **On the phone (estimate)**, the 1 second hint and the 3 second check find a winning line for most positions in TriPeaks and FreeCell, and for most positions past the middle of a game in Klondike and in Spider 1 and 2 suits. Four suit Spider almost never finishes in time: hints there fall back to `Hints.fallback()` and checks say "Not sure". No answer is ever a guess.

## 2. This PC and how it was measured

- Intel Core i7-10750H laptop CPU (6 cores, 12 threads, 2.6 GHz base), 11.8 GB of memory, Windows 11, Godot 4.7.2.
- A **node** is one position expanded: its legal moves listed, and each child position keyed (and in most searches scored). Its cost is set by the rules engine calls: `legal_moves` 30 to 50 microseconds, apply plus revert 6 to 10, `is_legal` about 2, plus about 8 to 15 to key a position.
- The library run (section 4) used 8 processes at once on this 6 core machine, so its times run longer than a single process would. Section 3 gives single process speeds.

## 3. Nodes per second on this PC

One process, nothing else running, the full plan of each mode (section 9), 8 deals each:

| Mode | Nodes per second |
|---|---|
| Klondike Draw 1 | 1,078 |
| Klondike Draw 3 | 2,098 |
| Spider 1 suit | 1,641 |
| Spider 2 suits | 2,055 |
| Spider 4 suits | 2,223 |
| FreeCell | 1,687 |
| TriPeaks | 11,457 |

Klondike Draw 1 is the slowest per node: each position also walks the whole talon, to offer every reachable stock card and to find safe ones. During the 8 process run, each process ran at about 60 to 95% of these speeds, depending on how many others were still running.

## 4. Per mode, at the generator's limit

Every candidate the generator solved, in candidate order (ARCH 6.5): 1,150 deals in all. Times are per deal, with 8 processes running.

| Mode | Candidates | Proven winnable | Proven lost | Not sure (node limit) |
|---|---|---|---|---|
| Klondike Draw 1 | 180 | 143 (79.4%) | 2 (1.1%) | 35 (19.4%) |
| Klondike Draw 3 | 210 | 144 (68.6%) | 16 (7.6%) | 50 (23.8%) |
| Spider 1 suit | 120 | 119 (99.2%) | 0 | 1 (0.8%) |
| Spider 2 suits | 135 | 112 (83.0%) | 0 | 23 (17.0%) |
| Spider 4 suits | 270 | 142 (52.6%) | 0 | 128 (47.4%) |
| FreeCell | 115 | 115 (100%) | 0 | 0 |
| TriPeaks | 120 | 108 (90.0%) | 0 | 12 (10.0%) |

Solve time of a proven deal, and of any candidate, in ms:

| Mode | Proven: median | p90 | worst | Any candidate: median | p90 | worst |
|---|---|---|---|---|---|---|
| Klondike Draw 1 | 409 | 7,385 | 19,534 | 587 | 57,688 | 108,598 |
| Klondike Draw 3 | 3,281 | 4,907 | 19,512 | 3,661 | 39,637 | 58,751 |
| Spider 1 suit | 74 | 1,869 | 6,028 | 74 | 1,869 | 44,501 |
| Spider 2 suits | 1,057 | 14,911 | 20,613 | 2,344 | 38,759 | 115,423 |
| Spider 4 suits | 10,638 | 16,860 | 27,619 | 17,996 | 41,223 | 105,861 |
| FreeCell | 1,689 | 3,259 | 22,482 | 1,689 | 3,259 | 22,482 |
| TriPeaks | 7 | 394 | 2,371 | 8 | 2,371 | 4,360 |

Nodes a proven deal needed (median, p90, worst): Klondike Draw 1 268, 3,840, 11,889. Draw 3 3,424, 5,009, 20,836. Spider 1 suit 206, 2,591, 12,666. 2 suits 2,539, 20,704, 35,192. 4 suits 13,908, 18,038, 28,566. FreeCell 2,619, 3,853, 42,789. TriPeaks 71, 3,965, 21,529.

Line lengths of proven deals, in moves (each move is 3 characters):

| Mode | Median | p95 | Worst | Mean |
|---|---|---|---|---|
| Klondike Draw 1 | 188 | 250 | 1,024 | 203.5 |
| Klondike Draw 3 | 152 | 181 | 280 | 152.8 |
| Spider 1 suit | 123 | 134 | 136 | 123.1 |
| Spider 2 suits | 172 | 255 | 861 | 189.9 |
| Spider 4 suits | 217 | 335 | 446 | 229.5 |
| FreeCell | 91 | 129 | 146 | 96.2 |
| TriPeaks | 48 | 51 | 51 | 47.1 |

No line came near `DealLibrary.MAX_LINE_MOVES` (2,000). Klondike lines count every draw and recycle.

What the numbers say:

- "Proven lost" is rare. A NO_WIN needs the complete search to finish, and in most deals it cannot within the limit. That is expected: the library needs wins, not proofs of losses.
- Proven deals need far fewer nodes than the limit. Most of the compute goes to deals that end "not sure", which use all 50,000 nodes: 82% of the Klondike Draw 1 compute, 59% of Spider 2 suits. See option 2 in section 8.
- Bias: the library holds the deals our solver can prove within its limit. A deal it cannot prove in time is left out, so the library leans away from the deals that are hardest for the solver. Those are not always the hardest for people. Random deals cover everything else.

## 5. 5,000 proven deals per mode on this PC

Candidates needed are 5,000 divided by the proven share. Process time is 5,000 times the measured process seconds per proven deal (all candidates' time, divided by the deals proven), with 8 processes running.

| Mode | Candidates needed | Process seconds per proven deal | Process hours for 5,000 |
|---|---|---|---|
| Klondike Draw 1 | about 6,300 | 17.9 | 24.9 |
| Klondike Draw 3 | about 7,300 | 16.5 | 22.9 |
| Spider 1 suit | about 5,050 | 0.9 | 1.3 |
| Spider 2 suits | about 6,050 | 14.0 | 19.4 |
| Spider 4 suits | about 9,500 | 43.2 | 60.0 |
| FreeCell | about 5,000 | 2.0 | 2.8 |
| TriPeaks | about 5,550 | 0.5 | 0.7 |
| All seven | about 44,750 | | about 132 |

- **8 processes** (as in this run): about 132 / 8 = 16 to 17 hours of wall time. The 100 deal run solved 1,150 candidates in 35 minutes of wall time this way.
- **6 processes** (one per core): about 18 to 19 hours. Each process runs faster, but fewer run.
- The generator is resumable and the result does not depend on the number of shards, so the run can be split over several nights, or over another PC, and merged.
- The shares come from 115 to 270 candidates per mode, so each could be off by about 3 to 5 points. The run itself will show the true shares; `--until` should leave a margin of 5 to 10%.
- **Memory:** a search phase holds at most about 265 bytes per position it has seen (measured on four suit Spider). At 50,000 nodes the generator's last phase sees well under 400,000 positions, so a process stays near or below 100 MB. The ceiling is 2,000,000 positions per phase (`tools/deals/limits.gd`), about 500 MB, as a safety net.

## 6. Library size

The 100 deal library is 318 KB. At 5,000 deals per mode the line text would be about 15.6 MB raw (Klondike Draw 1 3.1 MB, Draw 3 2.3, Spider 1 suit 1.9, 2 suits 2.9, 4 suits 3.4, FreeCell 1.4, TriPeaks 0.7), under the 24 MB budget of ARCH 6.3, with no shortening pass. The largest lines chunk, four suit Spider, would be about 170 KB, well under its 2 MB cap.

## 7. Hints (1 s) and checks (3 s) on the phone

**Phone speed (estimate).** The Fold5's fastest core (Cortex-X3) is about as fast per thread as this PC, and its other big cores somewhat slower. The solver runs on a low priority thread, which Android may place on a slower core. I assume the phone runs the solver 2.5 times slower than this PC (the high end of the contract's 2 to 3 times). If it runs on a big core it may be closer to 1 to 1.5 times. This needs a measurement on the Fold5 (suggestion 1 in the DM report).

So a 1 s hint gets about 430 (Klondike Draw 1) to 900 nodes, 4,600 in TriPeaks, and a 3 s check three times that. I ran `Solver.solve` with exactly those node budgets on 100 positions per mode. They were the first 20 library deals of each mode, taken at the start, a quarter, half and three quarters of the way along their stored winning line (so a win exists), and one position three random moves off the line at the halfway point (it may or may not be winnable).

Hint, 1 s on the phone (answers yes, no, not sure, out of 20):

| Mode | Start | 1/4 | 1/2 | 3/4 | Off the line |
|---|---|---|---|---|---|
| Klondike Draw 1 | 12, 0, 8 | 13, 0, 7 | 14, 0, 6 | 18, 0, 2 | 14, 0, 6 |
| Klondike Draw 3 | 8, 0, 12 | 12, 0, 8 | 16, 0, 4 | 20, 0, 0 | 17, 1, 2 |
| Spider 1 suit | 11, 0, 9 | 13, 0, 7 | 16, 0, 4 | 19, 0, 1 | 14, 1, 5 |
| Spider 2 suits | 2, 0, 18 | 6, 0, 14 | 15, 0, 5 | 20, 0, 0 | 14, 0, 6 |
| Spider 4 suits | 0, 0, 20 | 0, 0, 20 | 0, 0, 20 | 1, 0, 19 | 0, 0, 20 |
| FreeCell | 16, 0, 4 | 19, 0, 1 | 20, 0, 0 | 20, 0, 0 | 19, 1, 0 |
| TriPeaks | 19, 0, 1 | 19, 0, 1 | 20, 0, 0 | 20, 0, 0 | 14, 6, 0 |

Check, 3 s on the phone:

| Mode | Start | 1/4 | 1/2 | 3/4 | Off the line |
|---|---|---|---|---|---|
| Klondike Draw 1 | 15, 0, 5 | 16, 0, 4 | 16, 0, 4 | 19, 0, 1 | 16, 0, 4 |
| Klondike Draw 3 | 10, 0, 10 | 16, 0, 4 | 19, 0, 1 | 20, 0, 0 | 18, 1, 1 |
| Spider 1 suit | 16, 0, 4 | 16, 0, 4 | 18, 0, 2 | 19, 0, 1 | 16, 2, 2 |
| Spider 2 suits | 10, 0, 10 | 13, 0, 7 | 18, 0, 2 | 20, 0, 0 | 16, 0, 4 |
| Spider 4 suits | 0, 0, 20 | 0, 0, 20 | 0, 0, 20 | 6, 0, 14 | 0, 0, 20 |
| FreeCell | 19, 0, 1 | 20, 0, 0 | 20, 0, 0 | 20, 0, 0 | 19, 1, 0 |
| TriPeaks | 20, 0, 0 | 20, 0, 0 | 20, 0, 0 | 20, 0, 0 | 14, 6, 0 |

What this means:

- A "no" appears only where the whole reachable space is small enough to search, mostly TriPeaks and positions late in a game. Each one is a proof.
- **When the limit is not enough**, nothing is guessed:
  - The hint uses `Hints.fallback()` (RULES 10.3.4), and pays only if it shows a move.
  - The check says "Not sure. We couldn't finish checking in time." and costs nothing (RULES 11.3).
  - "Show me how" on a deal outside the library gets 10 s and may end with "We couldn't find a winning line in time." Library deals always replay their stored line.
- **Four suit Spider** will mostly give fallback hints and "Not sure" checks on the phone, as ARCH 5.6 expected. If the phone turns out faster than assumed, more late game positions get a yes.
- **Frames:** the solve runs on a `SolveTask` worker thread, not in the frame (ARCH 5.2). It reads the clock and the cancel flag before every node. Measured on this PC, from `cancel()` to `finish()` returning:
  - the search notices the flag within 0.1 to 1.6 ms;
  - freeing its position tables takes up to about 8 ms after a long best first search;
  - with the low priority thread the contract asks for, Windows sometimes added up to about 27 ms before the join returned, and the whole cancel took 13 to 45 ms in the worst cases.

  So `finish()` called right after `cancel()` can block the main thread for one or two frames, more on the phone. That happens only when the player moves while a hint or check is running. Suggestion 2 in the DM report avoids it.
- **Memory:** `PHONE_MAX_STATES` stays at 400,000. Measured: 265 bytes per position for four suit Spider (about 101 MB at the ceiling), 171 for Klondike (about 70 MB). That is inside the 150 MB of ARCH 12. A 3 s check on the phone keeps only about 20,000 positions (about 5 MB), so the ceiling is only a safety net.

## 8. Options for hard stop B

The run is feasible as specified: about 16 to 19 hours on this PC for 5,000 deals in every mode. If that is too long, these cut it, in order of how much they save:

1. **A smaller four suit Spider library.** 2,500 deals instead of 5,000 saves about 30 process hours (about 4 hours of wall time). Four suit Spider is the expert mode and probably the least played.
2. **A lower node limit for the long run.** Most of the time goes to deals that end "not sure". A limit of about 20,000 to 25,000 might roughly halve the run, at the cost of some deals proven at 50,000. It changes which deals are proven, so it should be measured first with a 100 deal run (about 30 minutes) before the long run.
3. **More machines.** The shards can run on another PC; the merge gives the same library either way.
4. **More time.** The generator stops and resumes at any point, so the run can be spread over several nights.

My recommendation: keep 5,000 deals per mode and the 50,000 node limit, and run four suit Spider last. That way the six faster modes finish in the first night, about 9 to 10 hours with 8 processes. If four suit Spider's share of the time is a problem, take option 1.

## 9. How the solver works, briefly

- **One rules engine.** Every move the solver plays comes from `Rules.legal_moves()` or passed `Rules.is_legal()`, and positions change only through `Rules.apply()` and `Rules.revert()`.
- **A plan of searches per mode** (`Solver.PLANS`), sharing the node or time budget:
  - First, quick searches find most wins fast: a narrow beam search, then a 64 wide beam, or, in Spider 1 and 2 suits, a depth first search. Some of them leave out moves that look pointless, so they may only answer yes or not sure.
  - Last comes a complete search, best first or depth first. It leaves out only moves proven never to lose a win, and it alone may answer no.
- **Pruning proven never to lose a win:**
  - A safe card that `Rules.next_auto_move()` would play is the only move tried (RULES 2.4, 12.1.2). In Klondike Draw 1 this includes a safe card anywhere in the talon.
  - Moves into empty piles of one kind go to the first empty one.
  - Positions are keyed exactly, up to the symmetries of the rules: column order, foundations, free cells, the Draw 1 waste boundary, and copies of a Spider card.
- **Klondike talon plays** are made as one action: the stock moves that bring a card to the top of the waste, then the play. Every winning line can be written that way.
- **Every yes is checked:** a winning line is replayed on a fresh board through `Rules.is_legal()` and `Rules.apply()` before it counts. A line that fails is a solver bug: `push_error`, and the answer becomes "not sure".
- **Checked by tests** in tests/solver/ (65 tests): hand-built won and lost positions in every game; the key symmetries; limits, cancel, time and repeatability; `SolveTask`; `Replay`; `DealLibrary` against damaged files; 20 stored lines per mode. They also run the solver against a separate brute force on small positions. Outside the suite, another 381 random Klondike positions were checked the same way, with no disagreement.

## 10. How to run the long generation

Run from the repo root. Each shard is one process, wrapped in `timeout`. Keep `--shards` the same for a mode from start to end: the work file names include it.

```bash
# For example, Klondike Draw 1 with 8 shards. --until is the number of candidates: 6,300 plus a margin.
for s in 0 1 2 3 4 5 6 7; do
  timeout 86400 godot --headless --path . --script res://tools/deals/generate.gd -- --mode=klondike_1 --until=6800 --shard=$s --shards=8 &
done; wait
godot --headless --path . --script res://tools/deals/merge.gd -- --mode=klondike_1 --shards=8 --target=5000
godot --headless --path . --script res://tools/deals/verify.gd -- --mode=klondike_1 --resolve=20
```

Suggested `--until` per mode: Klondike Draw 1 6,800; Draw 3 7,900; Spider 1 suit 5,300; 2 suits 6,600; 4 suits 10,300; FreeCell 5,200; TriPeaks 6,000. If the merge reports too few proven deals, run the same shard commands again with a larger `--until`: they carry on where they stopped. Work files go to `user://deals_work/` (in `%APPDATA%\Godot\app_userdata\Fair Deal Solitaire\deals_work\`), never into data/.

The first 100 proven deals of each mode in the long run are exactly the 100 deals in the test library now, since both take candidates in the same order.

## 11. Q6: re-verifying the library

Replaying every stored line through `Rules` from `Deal.layout()` to a win (tools/deals/verify.gd) is a complete proof that each deal is winnable, and it took about 0.1 to 1 second per mode for 100 deals. The re-solve of a sample (`--resolve`) shows the solver is still deterministic and finds the very same lines, which catches any drift in the solver or the rules. I recommend the replay of every line as the release check, with a re-solve sample of 20 per mode beside it.

## 12. Full run, 2026-11-12 to 2026-11-13

The long library run, as measured. It ran on this PC with 8 shards per mode, one mode at a time, while other work shared the machine. Wall times come from the run log (`%APPDATA%\Godot\app_userdata\Fair Deal Solitaire\deals_run\run.log`). The other numbers come from the merge reports.

| Mode | Wall time | Candidates solved | Candidates used | Proven winnable |
|---|---|---|---|---|
| TriPeaks | 12 min 51 s | 6,000 | 5,538 | 5,000 (90.3%) |
| Spider 1 suit | 26 min 8 s | 5,300 | 5,073 | 5,000 (98.6%) |
| FreeCell | 41 min 42 s | 5,200 | 5,047 | 5,000 (99.1%) |
| Spider 2 suits | 3 h 49 min | 6,600 | 5,887 | 5,003 (85.0%) |
| Klondike Draw 3 | 4 h 17 min | 7,900 | 7,493 | 5,000 (66.7%) |
| Klondike Draw 1 | 3 h 54 min | 6,800 | 6,180 | 5,000 (80.9%) |
| Spider 4 suits | 10 h 38 min | 10,300 | 9,669 | 5,000 (51.7%) |
| All seven | 24 h 0 min | 48,100 | 44,887 | |

- **Candidates solved** is the run's `--until` (section 10). **Candidates used** is how far the merge walked, in candidate order, to reach 5,000 proven deals. The rest is the margin.
- **Spider 2 suits** proved 5,003 deals. 3 were left out because their lines are over 2,000 moves (`DealLibrary.MAX_LINE_MOVES`), so it holds 5,000 like every other mode: 35,000 deals in all.
- **Proven lost:** Klondike Draw 3 547 (7.3%), Draw 1 86 (1.4%), none elsewhere. Every other candidate that was not proven stopped at the node limit ("not sure").
- **Against the estimate in section 5:** 44,887 candidates used against about 44,750 expected. The candidates used took 175 process hours against about 132, and the run took 24 hours of wall time against 16 to 17. Each process ran at about 40 to 60% of its section 3 speed (the merge reports' nodes per second), against 60 to 95% in phase 4, because other work shared the machine.
