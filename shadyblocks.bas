'Shady Blocks: a skyline puzzle - by @FellippeHeitor - fellippeheitor@gmail.com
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
$EXEICON:'./assets/shadyblocks.ico'

'It is compiled with QB64pe for the desktop and with QBJS for the browser, which lacks a
'few things: those are between $IF WIN, $IF MAC or $IF LINUX and $END IF. See web/README.md.
'
'Source layout:
'  shadyblocks.bas   this file: startup and main loop
'  src/types.bi      constants, types and shared variables
'  src/board.bm      the rules of the game, and nothing else
'  src/modes.bm      what makes each game mode different
'  src/states.bm     intro, menus, countdown, game and end screen
'  src/render.bm     draws the board, the score, the menus and the end screen
'  src/look.bm       colors, fonts, shapes and the sky
'  src/effects.bm    sparks, floating points and small movements
'  src/audio.bm      sounds and songs
'  src/input.bm      keyboard and mouse
'  src/settings.bm   settings and highscores (shades.dat)

'$INCLUDE:'src/types.bi'

RANDOMIZE TIMER
SetupScreen
SetupModes
LoadSettings
ApplyTheme
$IF WIN THEN
    MakeIcon
$END IF

StartTime = Seconds#
PrepareIntro
UpdateScreen
$IF WIN OR MAC OR LINUX THEN
    _SCREENMOVE _MIDDLE
$END IF
LoadSounds
NextShade = RandomInt&(3)

DO
    _LIMIT 60
    Advance
    IF State = QUITTING THEN EXIT DO
    UpdateScreen
LOOP

SaveSettings
SYSTEM

$IF WIN OR MAC OR LINUX THEN
    'The settings could not be written (read-only folder, for example): carry on
    SaveFailed:
    RESUME NEXT
$END IF

'Colors of each theme: five blocks from the lightest shade to the darkest, then the sky
'(top and bottom at sunset, top and bottom at night) and the sun
Dusk:
DATA 255,209,128, 255,150,92, 232,84,112, 142,62,148, 62,52,150
DATA 74,48,110, 255,140,100, 10,12,38, 48,38,96, 255,214,140

Aurora:
DATA 226,250,190, 136,226,150, 44,176,140, 22,116,124, 28,66,104
DATA 24,74,98, 250,206,130, 6,16,36, 18,72,84, 255,236,170

Ember:
DATA 255,222,150, 255,170,72, 240,104,44, 176,48,48, 98,28,62
DATA 96,32,60, 255,150,70, 22,8,24, 82,28,48, 255,226,130

Ocean:
DATA 206,240,255, 120,204,250, 48,140,228, 38,84,184, 40,44,122
DATA 46,84,150, 255,190,160, 6,12,40, 24,58,110, 255,232,190

Blossom:
DATA 255,220,232, 255,164,200, 236,98,164, 164,56,150, 90,40,120
DATA 110,64,140, 255,176,176, 20,10,40, 78,38,98, 255,226,196

'$INCLUDE:'src/board.bm'
'$INCLUDE:'src/modes.bm'
'$INCLUDE:'src/states.bm'
'$INCLUDE:'src/render.bm'
'$INCLUDE:'src/look.bm'
'$INCLUDE:'src/effects.bm'
'$INCLUDE:'src/audio.bm'
'$INCLUDE:'src/input.bm'
'$INCLUDE:'src/settings.bm'
