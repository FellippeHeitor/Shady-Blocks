# Changelog

## Unreleased

- Swiping down drops the block again, with the mouse or a finger. Holding still to speed it up works as before.
- Fixed: the game could not be paused while blocks merged or a row was cleared. Resuming carries on from the same point.

## 2.0

- New name: Shady Blocks, a skyline puzzle. The program, the macOS app and the downloads are renamed too, and there is a new icon.
- A completely new look. Blocks are pieces of buildings at dusk: the darker the shade, the more windows are lit. The sun goes down as you play, and it is night after 120 blocks.
- New fonts, menus, score, end screen and warnings, always sharp at the size of the window.
- Effects: blocks slide sideways, land with a bounce and leave a trail when dropped. Merges and rows throw sparks and show their points.
- A beam shows where the block will land.
- Levels: every 60 blocks or 10 rows, whichever comes first, blocks fall a little faster. Fill mode stays at the same speed.
- Chains: the second merge made by one block is worth double, the third triple, and so on. So are rows cleared by the same block.
- Highscores start again, since points are different. The old ones stay in `shades.dat`, which version 1.1 can still read.
- New sound effects, all tuned to the songs. Merges climb a scale, so a chain of them plays a tune, and the menus are no longer silent.
- New songs for the menu, Zen, Fill, Flash and the danger warning, in the style of the one for Normal, which stays.
- Five sets of colors to choose from: Dusk, Aurora, Ember, Ocean and Blossom. They replace the four palettes and the automatic change.
- The next block and the best score are always on the screen, and the end screen tells when there is a new best.
- Resume comes first in the pause menu, and each menu item says what it does.
- The game also runs in the browser, on computers and phones, from the same source code.
- New mouse and touch controls: press and slide sideways to move a block, or hold still to speed it up. They replace dragging.
- A pause button in the top right corner, for playing without a keyboard.
- Fill mode ends with a bonus of 10 points for each filled cell, and tells how full the board is instead of "YOU WIN!".
- Everything is drawn again in each frame: the bar with the next color no longer gets holes when a block passes, or disappears after a pause.
- The blocks behind the menus carry on when another menu opens.
- The source code is now split into files by what they do, in the `src` folder.

## 1.1.1

- Fixed: pressing left or right at the exact moment a block landed could stop it from merging, and erase it from the screen.

## 1.1

### Fixes
- Moving a block over a neighbouring stack at the last moment could make it sink in and delete the block on top.
- Leaving the menu open for about 10 minutes made the next game end as soon as it started.
- In very rare cases a block could get an invalid column or shade.
- With sound off, the danger warning and its music didn't show up. The alarm now follows the Sound setting, the music follows Music, and the warning is always shown.
- The "GET READY" countdown made noise even with sound off.
- Closing the window lost any new highscores. Scores are now saved after every game, and settings as soon as they change.
- A key pressed while blocks were merging, or while a new block was appearing, was ignored. It now applies to the next block.
- The end screen animation was misaligned on small displays.

### Changes
- The mouse works in menus and on the end screen.
- "Cancel" is now preselected when resetting highscores.
- Sounds and images moved to the `assets` folder.
- Ready-to-play packages for Windows, macOS and Linux.

## 1.0

- Fixed: Disabling music through settings didn't stop the music. Duh.
- Fixed: Shock sound during Fill mode sounded weird because it was being played inside the animation loop, and not once, before animation.
- Fixed: BgMusic selection while in Fill mode.
- Added: If player takes more than 3 seconds to choose a game mode, a brief description is shown on the screen.
- Added: Quick end screen animation.
- Countdown to game start with "GET READY" on the screen.

## Beta 7

- Fixed a bug that prevented the end screen to be shown because of the InDanger timer still being on.
- Added three levels of difficulty, which affect gravity.
- Since speed is different, a new soundtrack was added for faster modes ("Crowd_Hammer.ogg" and "Upbeat_Forever.ogg")
- Added FILL mode (thanks to Pete for the suggestion), in which instead of an infinite game your goal is to fill the screen with blocks, avoiding merges at all costs, since they make you lose points (which is indicated by a "shock.ogg" sound and visual warning.
- Added a new parameter to FUNCTION Menu, Info(), that holds descriptions for menu items. The goal is to be able to show highscores even before starting a game.
- Clicking and dragging emulates keystrokes, allowing basic mouse controls (code courtesy of Steve McNeill - Thanks again!)

## Beta 6

- ESC during the game shows a menu asking user to confirm QUIT or RESUME. The previous behaviour (in beta 5) was to quit to main menu after ESC was hit twice. Now ESC is interpreted as 'oops, I didn't mean to hit ESC'.
- A new sound for when a line is destroyed ("line.ogg"); "wind.ogg" is no longer used/needed.
- Added a sound to the game over screen ("gameover.ogg").
- Fixed menu alignment issues when showing disabled choices.
- Changed code to selectively NOT do what can't be done in MAC OS X (so that now we can compile in MAC OS X, tested in El Capitan).
- Three lines of code changed to make the code backward compatible with QB64 v0.954 (SDL): BackgroundColor goes back to being a shared LONG instead of a CONST (since SDL won't allow _RGB32 in a CONST) and inside SUB CheckMerge we no longer clear the background using a patch from BgImage using _PUTIMAGE with STEP. Turns out the bug was in QB64, not in my code.
- (Added to this list later.) The falling loop is now limited to 60 steps per second. Before this, game speed depended on how fast the computer was.

## Beta 5

- Fixed game starting with the blocks that were put during the menu demonstration.
- Fixed the 'danger' warning coming back from the previous game.
- Added an option to select shades (GREEN, ORANGE, BLUE, PINK) or to have it AUTOmatically rotate everytime you start the game. (thanks to Clippy for suggesting it)
- Added a confirmation message before clearing highscore.
- Added a confirmation message before closing the game with ESC.
- Fixed a bug with page _DEST that caused scores to be put in OverlayGraphics page instead of InfoScreen while InDanger triggered the ShowAlert sub.

## Beta 4

- Adaptative resolution when the desktop isn't at least 900px tall.
- New shades, which are alternated every time a new game is started.
- Visual intro, mimicking the original game's.
- Improved game performance by selectively limiting the layering of images in SUB UpdateScreen.
- Added a "danger mode" visual indication, by turning on a TIMER that overlays a shade of red over the game play, similar to a security alarm.
- Added a menu to start the game or change setting or leave.
- Settings are now saved to "shades.dat", and include switches for sound and music, as well as a highscore.
- Added an end screen, that shows the score, number of merges and number of lines destroyed during game.

## Beta 3

- Converted all audio files to .OGG for smaller files and faster loading.
- Game window now has an appropriate icon, generated at runtime.
- Block movement has been coded again, and now it doesn't rely on POINT to detect blocks touching each other, but it actually evaluates the current Y position. Like it should have been from the start, to be honest.
- Redone the merge animation. Still looks the same, but it had to be redone after the new movement routines have been implemented.
- Added a background image to the game board ("bg.png"), but uses a gray background in case it cannot be loaded for some reason.
- Code is a bit easier to read, after I moved most of the main loop code into separate subroutines.
- SCORES ON THE SCREEN!

## Beta 2

- Been discarded. At some point everything was working well but I managed to screw it all up, to the point I made the decision to go back to beta 1 and start over. I like to mention it here because even failure can teach you a lesson, and this one is not one to forget.

## Beta 1

- So far I got the game to work, but I'm running into issues trying to show scores on the screen, mainly because I relied on POINT to check whether I could move blocks down or not.
- There's no interface except for the actual gameboard.
