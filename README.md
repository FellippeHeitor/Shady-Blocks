# Shady Blocks

*A skyline puzzle.* Stack city blocks while the sun sets, merge the ones that match, and don't let them reach the sky.

![The menu, a game at sunset and the same game at night](https://raw.githubusercontent.com/FellippeHeitor/Shady-Blocks/master/docs/screenshot.png)

**[Play it in your browser](https://qbjs.org/?mode=auto&src=https://raw.githubusercontent.com/FellippeHeitor/Shady-Blocks/6bfb2cbeafd7ed20d81474d2a51a2bdfadf65655/web/shadyblocks-web.zip)**, on a computer or a phone, or [download it](https://github.com/FellippeHeitor/Shady-Blocks/releases/latest) for Windows, macOS or Linux.

Written in [QB64](https://www.qb64phoenix.com/), for Windows, macOS, Linux and the browser. It began as *Cloned Shades*, a clone of *Shades* by UOVO for iOS.

## How to play

Choose where each falling block lands.

- Drop a block on another of the **same shade** and they merge into a darker one. There are five shades.
- Fill a **row** with four blocks of the same shade to clear it.
- Merges in a **chain** are worth more and more: double for the second, triple for the third.
- Every 60 blocks or 10 rows you go up a **level**, and blocks fall faster (except in Fill mode).
- The game ends when a column reaches the top.

| Action | Keyboard | Mouse or finger |
|---|---|---|
| Move left or right | Left, Right | Press and slide sideways |
| Drop | Down | Swipe down, or press and hold still to speed it up |
| Menus | Up, Down, Enter | Point and click, or tap |
| Pause | Esc | Button in the top right corner |

## Installing

Download the file for your system from the [releases page](https://github.com/FellippeHeitor/Shady-Blocks/releases) and unpack it. There is nothing to install.

- **Windows:** open `shadyblocks.exe`. If SmartScreen appears, choose *More info*, then *Run anyway*.
- **macOS:** move *Shady Blocks* to your Applications folder. The first time, macOS will refuse to open it: go to *System Settings > Privacy & Security* and choose *Open Anyway*.
- **Linux:** run `./shadyblocks` from the unpacked folder.

## Modes

- **Classic:** score by merging blocks and clearing rows, at one of three speeds: Zen, Normal or Flash.
- **Fill:** the opposite. Pile blocks up and avoid merging, because merges and rows cost points. The game ends when a column reaches the top, with a bonus for each cell you filled.

Settings and highscores are saved in `shades.dat`, next to the program. The macOS app keeps them in `~/Library/Application Support/Shady Blocks` instead.

To keep the settings from version 1.1 on Windows or Linux, copy its `shades.dat` next to the new program. The macOS app finds them by itself.

## Building

You need [QB64 Phoenix Edition](https://www.qb64phoenix.com/). Open `shadyblocks.bas` and run it, or compile from the command line:

```
qb64pe -x shadyblocks.bas -o shadyblocks
```

Keep the `assets/` folder next to the program.

To make the macOS app, run `tools/make_macos_app.sh path/to/qb64pe`. To check the game rules, run `tools/test_board.sh path/to/qb64pe`.

The code is in `shadyblocks.bas` and the `src/` folder; `shadyblocks.bas` lists what each file does. After changing how the code is organized, `tools/compare.py path/to/qb64pe` plays the same games in an earlier version and in yours, and reports any difference.

## How it was made

`shadyblocksTutorial.bas` is an animated tour of the game in 56 steps: first the rules, with plain numbers, and then the looks and the sound. Compile it like the game and keep the `assets/` folder next to it. It runs the code in `src/` and shows it next to each step.

After changing the game, run the tutorial from this folder with `-check report.txt` to find out if any lesson is out of date, and with `-excerpts` to copy the game's code again. The top of the file lists the other options.

## In the browser

The same code also runs in the browser: see [web/README.md](web/README.md).

## More

- [CHANGELOG.md](CHANGELOG.md): what changed in each version
- [docs/RETROSPECTIVE.md](https://github.com/FellippeHeitor/Shady-Blocks/blob/master/docs/RETROSPECTIVE.md): a critical look back at how 1.0 was made
- [credits.txt](credits.txt): music and fonts

## Licence

The game's code is under the [MIT licence](LICENSE). The music and fonts belong to their authors and keep their own terms, listed in [credits.txt](credits.txt).
