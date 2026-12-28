'Cloned Shades - by @FellippeHeitor - fellippeheitor@gmail.com
'
'(a clone of 'Shades' which was originally developed by
'UOVO - http://www.uovo.dk/ - for iOS)
'
'The goal of this game is to use the arrow keys to choose where
'to lay the next block falling down. If you align 4 blocks of
'the same color shade horizontally, you erase a line. If you
'pile two identical blocks, they will merge to become darker,
'unless they are already the darkest shade available (of 5).
'
'It has a tetris feeling to it, but it's not tetris at all.
'
'The idea is not original, since it's a clone, but I coded it
'from the ground up.
'
'See CHANGELOG.md for the history of changes.
'
OPTION _EXPLICIT
$EXEICON:'./assets/shades.ico'

'Source layout:
'  shades.bas        this file: startup and main menu loop
'  src/types.bi      constants, types and shared variables
'  src/board.bm      the rules of the game, and nothing else
'  src/modes.bm      what makes each game mode different
'  src/states.bm     intro, menus, countdown, game and end screen
'  src/render.bm     everything that draws
'  src/audio.bm      sounds and songs
'  src/input.bm      keyboard and mouse
'  src/settings.bm   settings and highscores (shades.dat)

'$INCLUDE:'src/types.bi'

DIM Mode AS LONG

SetupScreen
SetupModes
LoadSettings
NextPalette
IF INSTR(_OS$, "WIN") THEN MakeIcon

PrepareIntro
LoadSounds
PlayIntro

NextShade = RandomInt&(3)

AlertTimer = _FREETIMER
ON TIMER(AlertTimer, .005) ShowAlert
TIMER(AlertTimer) OFF

_DEST GameScreen
DrawBoard
UpdateScreen

RANDOMIZE TIMER

DO
    _KEYCLEAR 'Clears keyboard buffer to avoid unwanted ESCs - Thanks, Steve.
    NextPalette
    PlaySong ZENSONG, MENUVOLUME
    SELECT CASE MainMenu&
        CASE 3
            Mode = SkillMenu&
            IF Mode > 0 THEN PlayGame Mode
        CASE 4: PlayGame FILLMODE
        CASE 5: SettingsMenu
        CASE 7: EXIT DO
    END SELECT
LOOP

SaveSettings
SYSTEM

'The settings could not be written (read-only folder, for example): carry on
SaveFailed:
RESUME NEXT

'Colors, from the lightest shade to the darkest
Greens:
DATA 245,245,204
DATA 158,255,102
DATA 107,204,51
DATA 58,153,0
DATA 47,127,0

Oranges:
DATA 255,193,153
DATA 255,162,102
DATA 255,115,26
DATA 230,89,0
DATA 128,49,0

Blues:
DATA 204,229,255
DATA 128,190,255
DATA 26,138,255
DATA 0,87,179
DATA 0,50,102

Pinks:
DATA 255,179,255
DATA 255,128,255
DATA 255,26,255
DATA 179,0,178
DATA 77,0,76

'$INCLUDE:'src/board.bm'
'$INCLUDE:'src/modes.bm'
'$INCLUDE:'src/states.bm'
'$INCLUDE:'src/render.bm'
'$INCLUDE:'src/audio.bm'
'$INCLUDE:'src/input.bm'
'$INCLUDE:'src/settings.bm'
