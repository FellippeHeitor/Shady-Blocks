'Constants, types and shared variables. Included before the main program.

CONST False = 0
CONST True = -1

'The board and its blocks. The board is about 600x800.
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
CONST NightBlocks = 120 'blocks from sunset to night

'Everything is placed on a canvas of this size, whatever the size of the window
CONST CanvasWidth = 640, CanvasHeight = 1040
CONST BoardLeft = 18, BoardTop = 200
CONST MenuItemWidth = 380, MenuItemHeight = 68, TileSize = 88
CONST CardWidth = 460, CardHeight = 510

'Mouse or finger, in ticks and in canvas units
CONST HoldTicks = 15 'holding still this long speeds up the block
CONST HoldSpeed = 30 'per tick
CONST SwipeStep = 96 'for each column
CONST DropStep = 96 'sliding down this far drops the block
CONST StillRange = 16 'moving more than this is a swipe
CONST PauseButtonSize = 110 'the corner where a tap pauses the game
CONST MaxSavedEvents = 200
CONST RELEASED = 0, PRESSED = 1, SWIPING = 2, SWIPEDDOWN = 3 'values of Pointer

CONST MAINMENU = 1, SKILLMENU = 2, SETTINGSMENU = 3, RESETMENU = 4, PAUSEMENU = 5
CONST MaxMenuItems = 5

'Songs: elements of Songs()
CONST ZENSONG = 1, NORMALSONG = 2, FLASHSONG = 3, DANGERSONG = 4
CONST MENUVOLUME = .2, GAMEVOLUME = .3, DANGERVOLUME = .45

'Colors: values of Settings.ColorMode are 0 to Themes - 1. In Theme(), 1 to 5 are the blocks.
CONST Themes = 5, ThemeColors = 10
CONST SKYHIGH = 6, SKYLOW = 7, NIGHTHIGH = 8, NIGHTLOW = 9, SUNCOLOR = 10
CONST SkyLevels = 64 'steps from sunset to night

'Elements of Fonts(). The first three are Righteous, the others Varela Round.
CONST LOGOFONT = 1, TITLEFONT = 2, NUMBERFONT = 3, MENUFONT = 4, TEXTFONT = 5, SMALLFONT = 6

CONST MaxSparks = 90, MaxPopups = 4

CONST FileID = "CLONEDSHADES"
CONST OldFileLength = 35, FileLength = 51 'bytes in shades.dat before 2.0 and since

'Going up a level, which makes blocks fall faster
CONST LevelUpBlocks = 60, LevelUpLines = 10
CONST MaxSpeed = 30

TYPE FlyingType 'a spark, or points that float up
    X AS SINGLE
    Y AS SINGLE
    SpeedX AS SINGLE
    SpeedY AS SINGLE
    Life AS SINGLE 'from 1 to 0
    Tint AS _UNSIGNED LONG
END TYPE

TYPE BoardType
    State AS LONG 'True if there is a block
    Shade AS LONG
END TYPE

TYPE ModeType
    Speed AS LONG 'how much a block falls per tick at level 1
    SpeedUp AS LONG 'percent of Speed added by each level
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
    ColorMode AS LONG '0 = Dusk, 1 = Aurora, 2 = Ember, 3 = Ocean, 4 = Blossom
    SoundOn AS _BYTE
    MusicOn AS _BYTE
    OldZEN AS LONG 'highscores from before 2.0, when points were different: only kept
    OldNORMAL AS LONG
    OldFLASH AS LONG
    OldFILL AS LONG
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
DIM SHARED MergeChain AS LONG, LineChain AS LONG 'merges and lines made by the current block
DIM SHARED Level AS LONG, LevelBlocks AS LONG, LevelLines AS LONG 'since the last level

'What is going on -------------------------------------------------------
DIM SHARED Modes(0 TO 4) AS ModeType, GameMode AS LONG
DIM SHARED State AS LONG, StateTicks AS LONG 'ticks since State changed
DIM SHARED InGame AS LONG 'False in the intro and the menus, which use the game engine silently
DIM SHARED GameOver AS LONG, InDanger AS LONG
DIM SHARED DangerStart AS DOUBLE 'from Seconds#
DIM SHARED BlocksLanded AS LONG, NewBest AS LONG 'in this game
DIM SHARED FallSpeed AS SINGLE, FallPart AS SINGLE 'what is left of a pixel for the next tick
DIM SHARED ClearingRow AS LONG
DIM SHARED CurrentMenu AS LONG, MenuChoice AS LONG, MenuSize AS LONG
DIM SHARED MenuTitle AS STRING, MenuText(1 TO 5) AS STRING, MenuAvailable(1 TO 5) AS LONG
DIM SHARED MenuInfo(1 TO 5) AS STRING, MenuBest(1 TO 5) AS STRING 'shown for the chosen item
DIM SHARED MouseX AS LONG, MouseY AS LONG, MouseWasDown AS LONG 'when last read by a menu
DIM SHARED Pointer AS LONG, PointerX AS LONG, PointerY AS LONG, SwipeX AS LONG, SwipeY AS LONG, HeldTicks AS LONG 'see ReadPointer
DIM SHARED PressedPause AS LONG, PauseAsked AS LONG
DIM SHARED PausedState AS LONG, PausedTicks AS LONG 'where to go on after a pause
DIM SHARED SavedX(1 TO 200) AS LONG, SavedY(1 TO 200) AS LONG, SavedButton(1 TO 200) AS LONG
DIM SHARED SavedEvents AS LONG 'of the pointer, during an animation: see SavePointer
DIM SHARED PendingKey AS STRING 'pressed during an animation, for the next block
DIM SHARED Settings AS SettingsFile, SaveFile AS STRING

'Drawing ----------------------------------------------------------------
DIM SHARED MainScreen AS LONG, Zoom AS SINGLE 'the window, and its pixels per canvas unit
DIM SHARED Fonts(1 TO 6) AS LONG, Theme(1 TO 10) AS _UNSIGNED LONG
DIM SHARED BlockPicture(1 TO 5) AS LONG, TilePicture(1 TO 5) AS LONG
DIM SHARED ItemPicture AS LONG, ChosenPicture AS LONG, CardPicture AS LONG
DIM SHARED PausePicture AS LONG, PanelPicture AS LONG
DIM SHARED SkyPicture AS LONG, SkyLevel AS LONG, Night AS SINGLE 'from 0, sunset, to 1
DIM SHARED StartTime AS DOUBLE, SceneAt AS DOUBLE, WasPlaying AS LONG
DIM SHARED BarFrames AS LONG 'frames since the bar at the top started showing the next shade
DIM SHARED ShownScore AS SINGLE, ShownX AS SINGLE 'they follow the real ones smoothly

'Effects ----------------------------------------------------------------
DIM SHARED Sparks(1 TO 90) AS FlyingType, NextSpark AS LONG, SparkSeed AS LONG
DIM SHARED Popups(1 TO 4) AS FlyingType, PopupText(1 TO 4) AS STRING, NextPopup AS LONG
DIM SHARED EffectsAt AS DOUBLE 'when they were last drawn
DIM SHARED LandedAt AS DOUBLE, LandedRow AS LONG, LandedColumn AS LONG
DIM SHARED SettledAt AS DOUBLE, SettlingRow AS LONG

'Sounds -----------------------------------------------------------------
DIM SHARED DropSound(1 TO 3) AS LONG, MergeSound(1 TO 4) AS LONG 'for each shade
DIM SHARED LineSound AS LONG, MistakeSound AS LONG, Alarm AS LONG, GameOverSound AS LONG
DIM SHARED AppearSound AS LONG, TickSound AS LONG, ChooseSound AS LONG, LevelSound AS LONG
DIM SHARED Songs(1 TO 4) AS LONG
