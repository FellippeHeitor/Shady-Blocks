# QBJS trial for 2.0

Can one source file run on the desktop with QB64pe and in the browser with QBJS? **Yes.** `trial.bas` has a falling block, a landing sound, a looping song and a saved best score. Both compilers build it with no changes in between.

Tested in headless Chrome with QBJS upstream (`8930229`) and the `fix/qb64pe-compat` branch (`0d1be7e`), against QB64pe 4.8.1. Not tested: a real phone, Safari, Firefox.

## What works

Scaled and see-through drawing, keyboard, swipes and holds, sound effects, looping music, and scores that survive a reload. It ran at 57 to 60 frames per second, even with the processor slowed 6 times. The save file is byte for byte the one QB64pe writes, in the 1.x layout.

`web/platform.js` adds the two things QBJS lacks: it keeps save files in the browser's storage, and corrects mouse and finger positions when the screen is scaled.

## Rules for the 2.0 code

These give different results in QBJS (`probe.bas` shows each one):

| In QBJS | So in 2.0 |
|---|---|
| Comparisons give 1, not -1, so `NOT` on them is wrong | Write `= 0` instead of `NOT` |
| Assigning a TYPE variable shares it instead of copying it | Copy field by field |
| `GET` can't read a TYPE with a fixed-length string (`PUT` is fine) | Read the file as one string and take it apart |
| Storing 2.5 in a LONG gives 3, not 2 | Use `INT` or `\` |
| Integers don't overflow | Don't rely on it |
| Upstream only: a SUB can't change a plain argument | Return results from a FUNCTION |

## Running it

From the repository folder:

```
node trial/build.js trial/trial.bas dist/trial [path to qbjs]
python3 -m http.server 8000 -d dist/trial
```

Then open http://localhost:8000. Upstream QBJS needs a newer Node than 22, or `node --js-regexp-modifiers`.

`trial/check.js` runs the automatic checks. The "language" lines in the table above are expected to fail.

## On a phone

[Play it on qbjs.org](https://qbjs.org/?mode=auto&src=https://raw.githubusercontent.com/FellippeHeitor/Cloned-Shades/v2-trial/trial/shades-trial.zip). Swipe sideways to move the block, and hold still to speed it up. After changing the trial, run `trial/project.sh` to pack it again.
