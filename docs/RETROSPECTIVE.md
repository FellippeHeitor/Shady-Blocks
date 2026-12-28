# Cloned Shades: a look back, commit by commit

This is a review of the ten commits that led to version 1.0: what each one got right, what it got wrong, and what can be learned from it. Line numbers refer to `shades.bas` at tag `v1.0`.

It was written by reading every version of the source, checking runtime behaviour against the QB64pe source, and modelling the movement and menu logic separately.

All ten commits were made within 35 minutes on 14-15 April 2019, so they are an import of versions saved earlier. Mentions of OS X El Capitan and QB64 0.954 suggest that the work itself is older.

## The commits

### `5c13c79` Beta 1: the whole game in one loop

- **Good:** The rules are complete from the start: chain merges, line clears, a next-shade preview and a danger alarm. The preview bar that shrinks into the drop column is an elegant cue.
- **Weak:** `POINT` uses screen pixels as the collision map, so nothing can be drawn over the board. The changelog names this flaw itself.
- **Bug:** `BlockHeight_1` is a typo for `BlockHeight + 1`. It silently became a new variable, so the floor test never fires. `OPTION _EXPLICIT` would have caught it.

### `5840092` Beta 2: the discarded one

- **Good:** Collision moved from pixels to the board array, and off-screen layers appeared. Both ideas underpin everything that came later.
- **Weak:** Only the falling loop copies the hidden layer to the screen, so merge animations are invisible and the score is overwritten on the next frame. This is probably what went wrong with it.
- **Weak:** The loading-bar block is pasted about a dozen times.

### `ab79f58` Beta 3: the rewrite

- **Good:** The best commit of the set. The main loop becomes five readable calls: generate, move, danger, merge, lines. The game, overlay and score layers are combined in one place, `UpdateScreen`.
- **Good:** The changelog records the failed beta and what it taught.
- **Weak:** The falling loop has no frame limit, so game speed depends on the CPU.
- **Weak:** The subs communicate only through shared globals, including a shared `i`.

### `8c45962` Beta 4: from prototype to product

- **Good:** The smartest technique in the project: the intro and the menu background run on the real game engine, through `DemoMode`.
- **Good:** Palettes, saved settings and an end screen arrive together.
- **Weak:** `DemoMode` checks spread through the game logic, and the danger overlay is drawn from a 200 Hz timer that interrupts other drawing.

### `1249c65` Beta 5: listening to players

- **Good:** Credits a player's suggestion, adds confirmations, and puts a version byte in the save file.
- **Weak:** The score-on-the-wrong-page bug came from that timer. Saving and restoring `_DEST` fixed the symptom and kept the cause.

### `9ef5b93` Beta 6: portability

- **Good:** Platform checks, unused files removed, and careful tracking of a bug to QB64 itself.
- **Weak:** This commit finally adds `_LIMIT 60` to the falling loop, arguably the most important fix in the project, and the changelog doesn't mention it.

### `7a07a05` Beta 7: modes

- **Good:** Fill mode is the most original idea here. It inverts the goal using the same rules, and its scoring is balanced: a merge never pays.
- **Weak:** The ending doesn't match the goal. The game stops when one column tops out, so 12 unmerged blocks in a single column say "YOU WIN!".
- **Weak:** It was built by copying the Classic branch, and special cases for music and scores followed.

### `b407b70` Version 1.0

- **Good:** Delayed tips, a countdown, and the fix for music after pausing.
- **Regression:** `INT(RND * n) + 1` became `_CEIL(RND * n)`. `RND` can return exactly 0, which gives column or shade 0. It is rare (1 in 16.7 million calls), but the old code was correct.

### `112129e` Adds icon to binary

- One real line changed, but the diff shows 722 because the file was also re-indented. Those are better as two commits.

### `8875767` Adds binary for release

- The executable adds 2.8 MB to every clone. Release files belong on the GitHub release page.

## Bugs found in 1.0

| Bug | Lines |
|---|---|
| Sliding over a neighbouring stack at the last possible frame deletes its top block. That is 1 frame in 66 per row on Zen, about 1 in 14 on Normal and 1 in 7 on Flash. | 630-646 |
| After roughly 10 minutes idle in the menu, the demo tops out and leaves `GameOver` set, so the next game ends instantly. | 658 |
| `_CEIL(RND * n)` can return 0. | 296, 395, 436, 580, 585, 650, 890, 1297 |
| Turning sound off also disables the danger visuals and music. | 1086 |
| The countdown plays sounds even with sound off. | 1297 |
| Scores are saved only through the Quit menu, so closing the window loses them. | 526 |
| The mouse works in play, but not in menus or on the end screen. | 1353, 1471 |
| Key presses are discarded during the spawn and merge animations. | 611, 838 |

## Overall

- **Strengths:** a good eye for feel and feedback, a finished product, and honest changelogs. Reusing the engine for the intro and menu is good design.
- **Main weakness:** new features tended to add a flag or a copied branch instead of changing the structure. Lines declaring shared variables grew from 6 to 30, and most of the bugs above come from state leaking between modes.
- **Game design:** speed never increases and chains earn no bonus, so a long Classic game stays flat. Apart from Fill mode, it is a polished clone without much identity of its own.
