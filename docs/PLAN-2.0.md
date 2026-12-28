# Plan for the next session

Written 2026-12-28. Where things stand, what to do next, and what still needs Fellippe's answer.

## 1. First: finish the 1.1.1 release

Fellippe asked for this: fix the landing bug on `master`, then tag `v1.1.1` and publish once the builds pass. The fix is pushed (`48dee93`). When this was written, Windows and Linux had passed, Mac Intel was running and Mac Apple silicon was queued. **The tag did not exist yet.**

1. Check the builds: `gh run view 52399272910`. If GitHub cancelled Mac jobs because it had no free machines, run `gh run rerun 52399272910 --failed`.
2. If all four passed and `git ls-remote --tags origin` shows no `v1.1.1`, tag that exact commit:
   `git tag -a v1.1.1 48dee93 -m "Cloned Shades 1.1.1" && git push origin refs/tags/v1.1.1`
   (The full `refs/tags/` name avoids clashing with branches; there is a local branch called `v1.1`.)
3. The tag builds everything again and publishes the release. Check that it has four downloads and that they unpack.
4. `master` is checked out in a temporary worktree from the last session. Remove it with `git worktree list`, then `git worktree remove <path>`.

## 2. Where the code is

| Branch | What | Pushed |
|---|---|---|
| `master` | 1.1.1 | yes |
| `v2-trial` | the QBJS trial; the phone link points at commit `aef1324` | yes |
| `v2` | 2.0: the code split into `src/`, plus the trial and 1.1.1 | **no** |

Pushing `v2` has not been asked for yet.

Two checks protect the work, both run from the repository folder:
- `tools/test_board.sh ~/git/QB64pe/qb64pe`: 50 checks of the rules, about 3 seconds.
- `tools/compare.py ~/git/QB64pe/qb64pe`: plays 12 games in 1.1 and in the current code and compares score, board, sounds and picture on every frame, about 50 seconds. Intended differences are listed in `FIXES_1_1`. It leaves out the mouse.

The new version was started on Fellippe's Mac, but the screen was locked, so nobody has looked at it yet. Mouse control in the menus and in the game is untested since the split.

## 3. Next step: make `src/` run in the browser

No change to how the game plays. Run both checks after each item, and commit each one separately.

1. **Replace the timers.** QBJS has no `ON TIMER` or `_FREETIMER`. There are two: `AlertTimer` (the danger warning, 200 times a second) and `ColorTimer` (menu colors, every 3.5 seconds). Work both out from the clock when a frame is drawn. `compare.py` calls `ShowAlert` and `NextPalette` itself, so it needs updating at the same time.
2. **Draw the whole frame every time** from the state of the game, instead of erasing and patching (`EraseFallingBlock`, `EraseBlock`, `PrevY`).
3. **One main loop.** Intro, menus, countdown, game, pause and end screen become states, and animations follow elapsed time. Today each one has its own loop, and `Menu&` runs inside `DropBlock` when the game is paused. This is the biggest item. Keep the frame-by-frame comparison working for as long as possible. When a change makes that impossible, first record a new version to compare against.
4. **Remove what QBJS lacks**, or put it behind a check: `_DONTBLEND`, `_ICON`, `_SCREENMOVE`, `_SCREENIMAGE`, `ENVIRON$`, `ON ERROR`. Follow the coding rules in `trial/README.md`.
5. **Browser build.** Turn `trial/build.js`, `trial/web/`, `trial/check.js` and `trial/project.sh` into the real thing. QBJS needs the `$INCLUDE` files merged first; `expand` in `tools/compare.py` does that. The save file helper must keep `shades.dat` rather than `trial.dat`. Large songs make the download slow on a phone, so check the size.

## 4. Then: touch controls

Fellippe tried these on a phone and said they feel right. Copy `ReadPointer` from `trial/trial.bas`:

- A touch only sets the starting point. A tap does nothing.
- Sliding sideways moves the block one column for every 90 game pixels.
- Holding still for 0.25 seconds speeds the block up until the finger lifts.
- Once a swipe starts, it can't turn into a speed-up until the finger lifts.
- After a block lands, the next one doesn't speed up until a new press.

They replace the old mouse dragging (`MouseDrag$`). Finish with a link that plays the real game on a phone. Use the full commit hash in the link, because GitHub can serve an old file for a few minutes when the link uses a branch name.

## 5. After that: the new game design

Starting values, to be tuned by playing: speed that rises every 10 lines or 60 blocks, more points for each merge in a chain, an outline showing where the block will land, and a new name and look.

## Questions for Fellippe

1. **Fill mode:** leave it as it is, fix only the "YOU WIN!" message (it shows for any score above zero), or change the ending so that full columns close and filling all 48 cells wins? Needed before step 5, not before.
2. **New name and look** for 2.0. Needed before its release.
3. **How did the trial's sound behave on the phone?** Which phone and browser? Safari on iPhone is the likeliest to have trouble, and it hasn't been confirmed.

## Things that cost time

- Never let a test wait for a key without supplying one: the end screen waits without drawing.
- GitHub's Mac machines can take over 15 minutes to become free, and then the job is cancelled.
- `Line` and `Put` are reserved words in QB64.
- Upstream QBJS needs `node --js-regexp-modifiers` with Node 22.
- End each round by compiling and leaving the game running.
