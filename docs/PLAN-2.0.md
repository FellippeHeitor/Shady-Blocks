# Plan for 2.0

Updated 2026-12-28. The real game now runs in the browser with touch controls. What is left is the new game design, and a few answers from Fellippe.

## 1. Where things stand

| Branch | What | Pushed |
|---|---|---|
| `master` | 1.1.1, tagged `v1.1.1` | yes |
| `v2-trial` | the QBJS trial | yes |
| `v2` | 2.0: one main loop, browser version in `web/`, touch controls | yes |

Done on `v2`: no timers, whole frames drawn from the state of the game, one main loop with states (`src/states.bm` explains it), the browser build, and the trial's touch controls.

## 2. Checks

Run them after every change, from the repository folder. The first two can run at the same time as the others.

- `tools/test_board.sh ~/git/QB64pe/qb64pe`: 53 checks of the rules, about 3 seconds.
- `tools/compare.py ~/git/QB64pe/qb64pe`: plays 12 games in an earlier commit and in the current code, and compares score, board, sounds and picture on every frame. About 30 seconds, or 55 the first time. `--seeds 4 --frames 1500` is enough while looking for a mistake. It leaves out the mouse.
- `node --js-regexp-modifiers web/build.js dist/web && node web/check.js dist/web`: plays the browser build in Chrome, with keyboard, mouse and touch. About 30 seconds.

The new game design changes the games on purpose, so `compare.py` will need a new `REFERENCE`, or to be retired.

## 3. Playing it on a phone

`web/project.sh` packs `web/shades-web.zip`. Commit and push it, then open `https://qbjs.org/?mode=auto&src=https://raw.githubusercontent.com/FellippeHeitor/Cloned-Shades/<full commit hash>/web/shades-web.zip`. Use the full hash: GitHub can serve an old file for a few minutes when the link uses a branch name.

## 4. Next: the new game design

Starting values, to be tuned by playing: speed that rises every 10 lines or 60 blocks, more points for each merge in a chain, an outline showing where the block will land, and a new name and look.

## Decided by Fellippe

- A pause button in the top right corner (done).
- Fill mode ends when a column reaches the top, with points for how full the board is, and no "YOU WIN!" (done: 10 points for each cell).
- The trial's sound works on his phone: Safari, iOS 27.

- The new name is Shady Blocks. It shows in the game; the app, the files and the repository still have the old one.

Still open: the new look, and whether the phone keeps up now. He saw frames drop after some rows were stacked. It couldn't be reproduced, but effects no longer make new players and frames follow the screen. Add `&fps` to the link for a frame meter.

## Things that cost time

- Never let a test wait for a key without supplying one: the end screen waits without drawing.
- GitHub's Mac machines can take over 15 minutes to become free, and then the job is cancelled.
- Names in QB64 ignore case: a constant `NEWBLOCK` clashes with `SUB NewBlock`.
- `Line` and `Put` are reserved words in QB64.
- Upstream QBJS needs `node --js-regexp-modifiers` with Node 22.
- End each round by compiling and leaving the game running.
