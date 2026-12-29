# Plan for 2.0

Updated 2026-12-28. The real game runs in the browser with touch controls, and has its new look. The new game design is in, and its pace is approved. What is left is the release.

## 1. Where things stand

| Branch | What | Pushed |
|---|---|---|
| `master` | 2.0, tagged `v2.0` (1.1.1 is `v1.1.1`) | yes |
| `v2-trial` | the QBJS trial | yes |
| `v2` | 2.0: one main loop, browser version in `web/`, touch controls | yes |

Done on `v2`: no timers, whole frames drawn from the state of the game, one main loop with states (`src/states.bm` explains it), the browser build, and the trial's touch controls.

## 2. Checks

Run them after every change, from the repository folder. The first two can run at the same time as the others.

- `tools/test_board.sh ~/git/QB64pe/qb64pe`: 67 checks of the rules, about 3 seconds.
- `tools/compare.py ~/git/QB64pe/qb64pe`: plays 12 games in an earlier commit and in the current code, and compares score, board and sounds on every frame (which sound, not how loud). About 30 seconds, or 55 the first time. `--seeds 4 --frames 1500` is enough while looking for a mistake. It leaves out the mouse.
- `node --js-regexp-modifiers web/build.js dist/web && node web/check.js dist/web`: plays the browser build in Chrome, with keyboard, mouse and touch. About 30 seconds.

`compare.py` switches off the rules that are new in 2.0 (`NEW_RULES`), and compares the rest. `test_board.sh` checks the new ones.

## 3. Playing it on a phone

`web/project.sh` packs `web/shadyblocks-web.zip`. Commit and push it, then open `https://qbjs.org/?mode=auto&src=https://raw.githubusercontent.com/FellippeHeitor/Shady-Blocks/<full commit hash>/web/shadyblocks-web.zip`. Use the full hash: GitHub can serve an old file for a few minutes when the link uses a branch name.

## 4. The new game design

Done. Fellippe played it and the pace is good:

- A new level every 60 blocks or 10 rows (`LevelUpBlocks` and `LevelUpLines` in `src/types.bi`). Each adds to the speed the percentage in the table of `src/modes.bm`: Zen 10, Normal 15, Flash 12, Fill 0. The most is `MaxSpeed`.
- The nth merge of a chain, or nth row from one block, is worth n times its points. Not in Fill, where they are mistakes.
- Highscores of 2.0 are in 16 new bytes at the end of `shades.dat`. The old ones are kept and not shown.

The app, the files and the downloads have the new name and a new icon. `shades.dat` keeps its name, so old saves work.

The repository is now `FellippeHeitor/Shady-Blocks`; the old address forwards to it, so don't create a new `Cloned-Shades`. The local folder keeps its name. A test build of all four packages passed on 2026-12-28.

Released as 2.0 on 2026-12-28.

## Decided by Fellippe

- A pause button in the top right corner (done).
- Fill mode ends when a column reaches the top, with points for how full the board is, and no "YOU WIN!" (done: 10 points for each cell).
- The trial's sound works on his phone: Safari, iOS 27.

- The new name is Shady Blocks, with the subtitle "a skyline puzzle". Everything has it now.

- He likes Crowd Hammer (Normal) best, and had little feeling for the other songs and the effects. They were replaced to match it: dark, earthy, A or E minor. `tools/make_sounds.js` makes the effects. He likes the new ones.
- The end screen says "Sky scraped!".
- It runs smoothly on his phone, as of the version before the new look. Add `&fps` to the link for a frame meter.
- The look goes from sunset to night, with new fonts, menus, effects and colors (done: `src/look.bm`, `src/effects.bm`). Blocks are pieces of buildings, and shade k has k of its 5 windows lit. Effects follow the clock and never use `RND`, so they can't change a game.

## Things that cost time

- Never let a test wait for a key without supplying one: the end screen waits without drawing.
- GitHub's Mac machines can take over 15 minutes to become free, and then the job is cancelled.
- Names in QB64 ignore case: a constant `NEWBLOCK` clashes with `SUB NewBlock`.
- `Line` and `Put` are reserved words in QB64.
- Upstream QBJS needs `node --js-regexp-modifiers` with Node 22.
- End each round by compiling and leaving the game running.
