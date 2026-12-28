'Constants, types and shared variables. Included before the main program.

CONST False = 0
CONST True = -1

'The board and its blocks, in pixels of the 600x800 game screen
CONST Rows = 12, Columns = 4
CONST BlockWidth = 150, BlockHeight = 64
CONST DARKEST = 5 'shades go from 1 (lightest) to 5

'Game modes: rows of the Modes table, filled in by SetupModes
CONST INTROMODE = 0, ZENMODE = 1, NORMALMODE = 2, FLASHMODE = 3, FILLMODE = 4

'What StepBlock tells about the falling block
CONST BLOCKFALLING = 0, BLOCKLANDED = 1, BLOCKTOPPEDOUT = 2

'What is going on: values of State (see states.bm)
CONST LOADING = 0, INMENU = 1, COUNTDOWN = 2, SPAWNING = 3, FALLING = 4, MERGING = 5
CONST CLEARING = 6, ENDSCREEN = 7, QUITTING = 8

'How long things take, in ticks (see TicksPerSecond&) or seconds
CONST CountdownTicks = 15 'for each number
CONST SpawnTicks = 15, MergeSteps = 32, LineSteps = 32, EndScreenSteps = 13
CONST TipTime = 3, PaletteTime = 3.5

'Mouse or finger, in ticks and in pixels of the game screen
CONST HoldTicks = 15 'holding still this long speeds up the block
CONST HoldSpeed = 30 'pixels per tick
CONST SwipeStep = 90 'for each column
CONST StillRange = 16 'moving more than this is a swipe
CONST PauseButtonSize = 90 'the corner where a tap pauses the game
CONST RELEASED = 0, PRESSED = 1, SWIPING = 2 'values of Pointer

CONST MAINMENU = 1, SKILLMENU = 2, SETTINGSMENU = 3, RESETMENU = 4, PAUSEMENU = 5
CONST MaxMenuItems = 7, MenuItemHeight = 16

'Songs: elements of Songs()
CONST ZENSONG = 1, NORMALSONG = 2, FLASHSONG = 3, DANGERSONG = 4
CONST MENUVOLUME = .2, GAMEVOLUME = .3, DANGERVOLUME = .8

CONST Palettes = 4
CONST FileID = "CLONEDSHADES"
CONST FileLength = 35 'bytes in shades.dat

TYPE ColorRGB
    R AS LONG
    G AS LONG
    B AS LONG
END TYPE

TYPE BoardType
    State AS LONG 'True if there is a block
    Shade AS LONG
END TYPE

TYPE ModeType
    Speed AS LONG 'pixels a block falls per frame
    MergeRate AS LONG 'frames per second of the merge animation
    Song AS LONG
    AvoidMerges AS LONG 'True if merges and lines are mistakes
    BlockPoints AS LONG
    MergePoints AS LONG
    ShadePoints AS LONG 'per shade of the merging blocks, added to MergePoints
    LinePoints AS LONG
    FillPoints AS LONG 'at the end, for each cell with a block
END TYPE

TYPE SettingsFile 'the layout of shades.dat
    ID AS STRING * 13 'FileID + CHR$(number of the latest version with a new format)
    ColorMode AS LONG '0 = Automatic, 1 = Green, 2 = Orange, 3 = Blue, 4 = Pink
    SoundOn AS _BYTE
    MusicOn AS _BYTE
    HighscoreZEN AS LONG
    HighscoreNORMAL AS LONG
    HighscoreFLASH AS LONG
    HighscoreFILL AS LONG
END TYPE

'The game, changed only by board.bm -------------------------------------
DIM SHARED Board(1 TO 12, 1 TO 4) AS BoardType
DIM SHARED CurrentRow AS LONG, CurrentColumn AS LONG, Y AS LONG 'the falling block
DIM SHARED CurrentShade AS LONG, NextShade AS LONG
DIM SHARED AlignedWithRow AS LONG 'Y is exactly at a row
DIM SHARED BlockPut AS LONG 'the block has landed
DIM SHARED Score AS LONG, TotalMerges AS LONG, TotalLines AS LONG

'What is going on -------------------------------------------------------
DIM SHARED Modes(0 TO 4) AS ModeType, GameMode AS LONG
DIM SHARED State AS LONG, StateTicks AS LONG 'ticks since State changed
DIM SHARED InGame AS LONG 'False in the intro and the menus, which use the game engine silently
DIM SHARED GameOver AS LONG, InDanger AS LONG
DIM SHARED DangerStart AS DOUBLE, PaletteStart AS DOUBLE, ChoiceStart AS DOUBLE 'from Seconds#
DIM SHARED FallSpeed AS LONG, ClearingRow AS LONG
DIM SHARED CurrentMenu AS LONG, MenuChoice AS LONG, MenuSize AS LONG
DIM SHARED MenuText(1 TO 7) AS STRING, MenuInfo(1 TO 7) AS STRING, MenuAvailable(1 TO 7) AS LONG
DIM SHARED MouseX AS LONG, MouseY AS LONG, MouseWasDown AS LONG 'when last read by a menu
DIM SHARED Pointer AS LONG, PointerX AS LONG, SwipeX AS LONG, HeldTicks AS LONG 'see ReadPointer
DIM SHARED PressedPause AS LONG, PauseAsked AS LONG
DIM SHARED PendingKey AS STRING 'pressed during an animation, for the next block
DIM SHARED Settings AS SettingsFile, SaveFile AS STRING

'Drawing ----------------------------------------------------------------
DIM SHARED Shades(1 TO 5) AS ColorRGB, CurrentPalette AS LONG
DIM SHARED BackgroundColor AS LONG, BgImage AS LONG
DIM SHARED MainScreen AS LONG 'the window
DIM SHARED GameScreen AS LONG 'board and blocks
DIM SHARED OverlayGraphics AS LONG 'menus and warnings, drawn over the board
DIM SHARED InfoScreen AS LONG 'score
DIM SHARED ClassicTip AS LONG, FillTip AS LONG 'explanations shown over the main menu
DIM SHARED BarFrames AS LONG 'frames since the bar at the top started showing the next shade
DIM SHARED PreviousScore AS LONG 'the score last drawn

'Sounds -----------------------------------------------------------------
DIM SHARED DropSound(1 TO 3) AS LONG, SplashSound(1 TO 4) AS LONG
DIM SHARED LineSound AS LONG, Whistle AS LONG, Alarm AS LONG
DIM SHARED ShockSound AS LONG, GameOverSound AS LONG
DIM SHARED Songs(1 TO 4) AS LONG
