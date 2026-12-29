# Shady Blocks in the browser

The same source as the desktop version (`shadyblocks.bas` and `src/`), built with [QBJS](https://github.com/boxgaming/qbjs).

```
node web/build.js dist/web [path to qbjs]
python3 -m http.server 8000 -d dist/web
```

Then open http://localhost:8000. Upstream QBJS needs a newer Node than 22, or `node --js-regexp-modifiers`.

| File | What it does |
|---|---|
| `build.js` | Merges the `$INCLUDE` files and builds the page. Any warning from QBJS stops it, because QBJS leaves out what it doesn't know. |
| `platform.js` | What QBJS lacks: keeps `shades.dat` in the browser's storage, queues mouse and finger events, fits the screen, and paints the page around the game with the colors of its sky. |
| `index.html` | The page. It waits for a tap, since browsers only allow sound after one. |
| `check.js` | Plays the build in headless Chrome: `node web/check.js dist/web [screenshot folder]`. About 30 seconds. |
| `project.sh` | Packs the game as `web/shadyblocks-web.zip`, to play at `https://qbjs.org/?mode=auto&src=<address of the zip>`. |
| `tutorial.sh` | Packs the tutorial (`shadyblocksTutorial.bas`) in the same way, as `web/shadyblocks-tutorial-web.zip`. It doesn't need `platform.js`. |
| `qbjs-org.js` | Only for qbjs.org: covers its page with the game, and plays the songs from GitHub to keep the zip small. The commit it takes them from has to be pushed. |

## Rules for the code

These give different results in QBJS:

| In QBJS | So |
|---|---|
| Comparisons give 1, not -1, so `NOT` on them is wrong | Write `= 0` or `= False` instead of `NOT` |
| `\` goes before `*`: `a * b \ c` is `a * (b \ c)` | Use parentheses |
| `ERASE`, `ON TIMER`, `ON ERROR`, `_ICON` and `_SCREENIMAGE` don't exist | Do without, or put them between `$IF WIN OR MAC OR LINUX THEN` and `$END IF` |
| Image numbers are positive | Compare with 0, not with `-1` |
| `_FONTHEIGHT` and the height of `_PRINTSTRING` are different | Use `WriteText`, which makes up for it |
| Assigning a TYPE variable shares it instead of copying it | Copy field by field |
| `GET` can't read a TYPE with a fixed-length string (`PUT` is fine) | Read the file as one string and take it apart |
| Storing 2.5 in a LONG gives 3, not 2 | Use `INT` or `\` |
| Integers don't overflow | Don't rely on it |
| Upstream only: a SUB can't change a plain argument | Return results from a FUNCTION |

`$IF WEB THEN` is for code that only the browser runs, and `$IF JAVASCRIPT THEN` for JavaScript. The trial that came before this is in commit `aef1324`, in the `trial` folder.
