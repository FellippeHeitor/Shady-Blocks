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

'Game constants -------------------------------------------------------
'General Use:
CONST False = 0
CONST True = NOT False

'Game definitions:
CONST BlockWidth = 150
CONST BlockHeight = 64
CONST ZENINCREMENT = 1
CONST NORMALINCREMENT = 5
CONST FLASHINCREMENT = 10
CONST ZENMODE = 1
CONST NORMALMODE = 2
CONST FLASHMODE = 3
CONST FILLMODE = 4

'Animations:
CONST TopAnimationSteps = 15
CONST MergeSteps = 32

'Colors:
CONST MaxShades = 4

'Menu actions:
CONST PLAYGAME = 3
CONST PLAYFILL = 4
CONST SETTINGSMENU = 5
CONST LEAVEGAME = 7
CONST SWITCHSOUND = 1
CONST SWITCHMUSIC = 2
CONST COLORSWITCH = 3
CONST RESETHIGHSCORES = 4
CONST MAINMENU = 5

'Misc:
CONST FileID = "CLONEDSHADES"

'Type definitions: ----------------------------------------------------
TYPE ColorRGB
    R AS LONG
    G AS LONG
    B AS LONG
END TYPE

TYPE BoardType
    State AS LONG
    Shade AS LONG
END TYPE

TYPE SettingsFile
    ID AS STRING * 13 '   CLONEDSHADES + CHR$(# of the latest version/beta with new .dat format)
    ColorMode AS LONG '0 = Automatic, 1 = Green, 2 = Orange, 3 = Blue, 4 = Pink
    SoundOn AS _BYTE
    MusicOn AS _BYTE
    HighscoreZEN AS LONG
    HighscoreNORMAL AS LONG
    HighscoreFLASH AS LONG
    HighscoreFILL AS LONG
END TYPE

'Variables ------------------------------------------------------------
'Variables for game control:
DIM SHARED Board(1 TO 12, 1 TO 4) AS BoardType
DIM SHARED Shades(1 TO 5) AS ColorRGB, FadeStep AS LONG
DIM SHARED BlockPos(1 TO 4) AS LONG
DIM SHARED BlockRows(1 TO 12) AS LONG, BgImage AS LONG
DIM SHARED Increment AS LONG
DIM SHARED CurrentRow AS LONG, CurrentColumn AS LONG
DIM SHARED BlockPut AS _BIT, Y AS LONG, PrevY AS LONG
DIM SHARED CurrentShade AS LONG, NextShade AS LONG
DIM SHARED AlignedWithRow AS _BIT, InDanger AS _BIT
DIM SHARED GameOver AS _BIT, GameEnded AS _BIT
DIM SHARED PreviousScore AS LONG, Score AS LONG
DIM SHARED GlobalShade AS LONG, DemoMode AS _BIT
DIM SHARED AlertTimer AS LONG, TotalMerges AS LONG
DIM SHARED TotalLines AS LONG
DIM SHARED InGame AS _BYTE, InitialIncrement AS LONG
DIM SHARED GameMode AS _BYTE, InWatchOut AS _BIT
DIM SHARED PendingKey AS STRING 'Pressed during an animation, for the next block

'Variables for screen pages:
DIM SHARED InfoScreen AS LONG
DIM SHARED OverlayGraphics AS LONG
DIM SHARED GameScreen AS LONG
DIM SHARED MenuTip AS LONG
DIM SHARED MainScreen AS LONG
DIM SHARED UIWidth AS LONG
DIM SHARED UIHeight AS LONG

'Variable for sound:
DIM SHARED DropSound(1 TO 3) AS LONG, Alarm AS LONG
DIM SHARED LineSound AS LONG, SplashSound(1 TO 4) AS LONG, Whistle AS LONG
DIM SHARED BgMusic(1 TO 4) AS LONG, GameOverSound AS LONG
DIM SHARED ShockSound AS LONG

'Other variables
DIM SHARED InMenu AS _BIT, QuitGame AS _BIT
DIM SHARED Settings AS SettingsFile
DIM SHARED SaveFile AS STRING
DIM SHARED BackgroundColor AS LONG
DIM i AS LONG, Choice AS LONG, SettingChoice AS LONG
DIM HighestOfHighest AS LONG

'Screen initialization: ------------------------------------------------
'Default window size is 600x800. If the desktop resolution is smaller
'than 900px tall, resize the UI while keeping the aspect ratio.
UIWidth = 600
UIHeight = 800
IF INSTR(_OS$, "WIN") THEN
    IF _HEIGHT(_SCREENIMAGE) < 900 THEN
        UIHeight = _HEIGHT(_SCREENIMAGE) - 150
        UIWidth = UIHeight * .75
    END IF
END IF

InfoScreen = _NEWIMAGE(300, 400, 32)
OverlayGraphics = _NEWIMAGE(150, 200, 32)
GameScreen = _NEWIMAGE(600, 800, 32)
MainScreen = _NEWIMAGE(UIWidth, UIHeight, 32)

BgImage = _LOADIMAGE("assets/bg.png", 32)
IF BgImage < -1 THEN _DONTBLEND BgImage

BackgroundColor = _RGB32(170, 170, 170)

SCREEN MainScreen

_TITLE "Cloned Shades"

IF BgImage < -1 THEN _PUTIMAGE , BgImage, MainScreen

'Coordinates for block locations in the board: ------------------------
RESTORE BlockPositions
FOR i = 1 TO 4
    READ BlockPos(i)
NEXT i

RESTORE RowCoordinates
FOR i = 1 TO 12
    READ BlockRows(i)
NEXT i

InDanger = False
GameOver = False
GameEnded = False

'Read settings from file "shades.dat", if it exists: ------------------
ChooseSaveFile
IF _FILEEXISTS(SaveFile) THEN
    OPEN SaveFile FOR BINARY AS #1
    GET #1, , Settings
    CLOSE #1
END IF

IF Settings.ID <> FileID + CHR$(7) THEN
    'Invalid settings file or file doesn't exist: use defaults
    Settings.ID = FileID + CHR$(7)
    Settings.ColorMode = 0
    Settings.SoundOn = True
    Settings.MusicOn = True
    Settings.HighscoreZEN = 0
    Settings.HighscoreNORMAL = 0
    Settings.HighscoreFLASH = 0
    Settings.HighscoreFILL = 0
END IF

'RGB data for shades: --------------------------------------------------
SelectGlobalShade

'Since now we already have read the shades' rgb data,
'let's generate the window icon (Windows only):
IF INSTR(_OS$, "WIN") THEN MakeIcon

PrepareIntro

'Load sounds: ---------------------------------------------------------
LoadAssets

Intro

NextShade = RandomInt(3) 'Randomly chooses a shade for the next block

AlertTimer = _FREETIMER
ON TIMER(AlertTimer, .005) ShowAlert
TIMER(AlertTimer) OFF

_DEST GameScreen
IF BgImage < -1 THEN _PUTIMAGE , BgImage, GameScreen ELSE CLS , BackgroundColor
UpdateScreen

RANDOMIZE TIMER

'Main game loop: ------------------------------------------------------
DO
    _KEYCLEAR 'Clears keyboard buffer to avoid unwanted ESCs - Thanks, Steve.
    SelectGlobalShade
    ERASE Board
    InitialIncrement = 1
    REDIM Choices(1 TO 7) AS STRING
    REDIM Info(1 TO 7) AS STRING
    REDIM Tips(1 TO 7) AS LONG
    REDIM Tip(1 TO 8) AS STRING

    Choices(1) = "Cloned Shades" + CHR$(0)
    Choices(2) = " " + CHR$(0)
    Choices(3) = "Classic Mode"
    HighestOfHighest = Settings.HighscoreZEN
    IF Settings.HighscoreNORMAL > HighestOfHighest THEN HighestOfHighest = Settings.HighscoreNORMAL
    IF Settings.HighscoreFLASH > HighestOfHighest THEN HighestOfHighest = Settings.HighscoreFLASH
    IF HighestOfHighest > 0 THEN Info(3) = "Best: " + TRIM$(HighestOfHighest)
    Tips(3) = _NEWIMAGE(320, 130, 32)
    _DEST Tips(3)
    LINE (0, 0)-(319, 129), _RGBA32(255, 255, 255, 235), BF
    LINE (0, 0)-(319, 129), _RGB32(0, 0, 0), B
    Tip(1) = "Your goal in Classic Mode is to make"
    Tip(2) = "as many points as you can by merging"
    Tip(3) = "same color blocks and by creating"
    Tip(4) = "lines of four blocks of the same shade."
    Tip(5) = "There are three different skills to"
    Tip(6) = "choose from: ZEN, NORMAL and FLASH."
    Tip(8) = "Can you believe your eyes?"
    FOR i = 1 TO UBOUND(Tip)
        IF LEN(Tip(i)) THEN PrintShadow _WIDTH(Tips(3)) \ 2 - _PRINTWIDTH(Tip(i)) \ 2, (i - 1) * _FONTHEIGHT, Tip(i), _RGB32(0, 0, 0)
    NEXT i
    _DEST GameScreen

    Choices(4) = "Fill Mode"
    IF Settings.HighscoreFILL > 0 THEN Info(4) = "Best: " + TRIM$(Settings.HighscoreFILL)
    Tips(4) = _NEWIMAGE(400, 130, 32)
    _DEST Tips(4)
    LINE (0, 0)-(399, 129), _RGBA32(255, 255, 255, 235), BF
    LINE (0, 0)-(399, 129), _RGB32(0, 0, 0), B
    Tip(1) = "In Fill Mode you have to tweak your brain"
    Tip(2) = "to do the opposite of what you did in Classic:"
    Tip(3) = "now it's time to pile blocks up and avoid"
    Tip(4) = "merging them at all costs. If you happen"
    Tip(5) = "to forget your goal and end up connecting"
    Tip(6) = "them, an electric response is triggered."
    Tip(8) = "Do you have what it takes?"
    FOR i = 1 TO UBOUND(Tip)
        IF LEN(Tip(i)) THEN PrintShadow _WIDTH(Tips(4)) \ 2 - _PRINTWIDTH(Tip(i)) \ 2, (i - 1) * _FONTHEIGHT, Tip(i), _RGB32(0, 0, 0)
    NEXT i
    _DEST GameScreen

    Choices(5) = "Settings"
    Choices(6) = " " + CHR$(0)
    Choices(7) = "Quit"

    IF Settings.MusicOn AND BgMusic(1) THEN _SNDVOL BgMusic(1), .2: _SNDLOOP BgMusic(1)
    Choice = Menu(3, 7, Choices(), Info(), Tips(), 3)
    SELECT CASE Choice
        CASE PLAYGAME
            REDIM Choices(1 TO 6) AS STRING
            REDIM Info(1 TO 6) AS STRING
            REDIM Tips(1 TO 6) AS LONG

            Choices(1) = "SKILLS" + CHR$(0)
            Choices(2) = "Zen"
            IF Settings.HighscoreZEN > 0 THEN Info(2) = "Best: " + TRIM$(Settings.HighscoreZEN)
            Choices(3) = "Normal"
            IF Settings.HighscoreNORMAL > 0 THEN Info(3) = "Best: " + TRIM$(Settings.HighscoreNORMAL)
            Choices(4) = "Flash"
            IF Settings.HighscoreFLASH > 0 THEN Info(4) = "Best: " + TRIM$(Settings.HighscoreFLASH)
            Choices(5) = " " + CHR$(0)
            Choices(6) = "Go back"

            GameMode = 1 'Default = Zen mode
            SELECT CASE Menu(2, 6, Choices(), Info(), Tips(), 3)
                CASE 2: GameMode = ZENMODE: InitialIncrement = ZENINCREMENT
                CASE 3: GameMode = NORMALMODE: InitialIncrement = NORMALINCREMENT
                CASE 4: GameMode = FLASHMODE: InitialIncrement = FLASHINCREMENT
                CASE 6: GameEnded = True
            END SELECT

            ERASE Board
            Score = 0
            PreviousScore = -1
            TotalMerges = 0
            TotalLines = 0
            NextShade = RandomInt(3)
            RedrawBoard

            IF Settings.MusicOn AND BgMusic(1) THEN _SNDSTOP BgMusic(1)
            IF NOT GameEnded THEN ShowGetReady 3
            IF Settings.MusicOn AND BgMusic(GameMode) THEN _SNDVOL BgMusic(GameMode), .3: _SNDLOOP BgMusic(GameMode)

            StopDanger
            _KEYCLEAR: PendingKey = ""
            InGame = True
            DO WHILE NOT GameOver AND NOT GameEnded
                GenerateNewBlock
                MoveBlock
                CheckDanger
                CheckMerge
                CheckConnectedLines
            LOOP
            InGame = False
            StopDanger
            IF BgMusic(GameMode) THEN _SNDSTOP BgMusic(GameMode)
            IF BgMusic(4) THEN _SNDSTOP BgMusic(4)
            IF GameOver THEN
                IF Settings.SoundOn AND GameOverSound THEN _SNDPLAYCOPY GameOverSound
                SELECT CASE GameMode
                    CASE ZENMODE: IF Settings.HighscoreZEN < Score THEN Settings.HighscoreZEN = Score
                    CASE NORMALMODE: IF Settings.HighscoreNORMAL < Score THEN Settings.HighscoreNORMAL = Score
                    CASE FLASHMODE: IF Settings.HighscoreFLASH < Score THEN Settings.HighscoreFLASH = Score
                END SELECT
                SaveSettings
                ShowEndScreen
            END IF
            GameOver = False
            GameEnded = False
        CASE PLAYFILL
            'Fill mode is actually just a hack. We play in ZENMODE conditions, but the points are
            'calculated differently. Also, DANGER mode displays a different message/color warning.
            GameMode = FILLMODE
            InitialIncrement = ZENINCREMENT

            ERASE Board
            Score = 0
            PreviousScore = -1
            TotalMerges = 0
            TotalLines = 0
            NextShade = RandomInt(3)
            RedrawBoard

            IF Settings.MusicOn AND BgMusic(1) THEN _SNDSTOP BgMusic(1)
            ShowGetReady 3
            IF Settings.MusicOn AND BgMusic(ZENMODE) THEN _SNDVOL BgMusic(ZENMODE), .3: _SNDLOOP BgMusic(ZENMODE)

            StopDanger
            _KEYCLEAR: PendingKey = ""
            InGame = True
            DO WHILE NOT GameOver AND NOT GameEnded
                GenerateNewBlock
                MoveBlock
                CheckDanger
                CheckMerge
                CheckConnectedLines
            LOOP
            InGame = False
            StopDanger
            IF BgMusic(ZENMODE) THEN _SNDSTOP BgMusic(ZENMODE)
            IF BgMusic(4) THEN _SNDSTOP BgMusic(4)
            IF GameOver THEN
                IF Settings.SoundOn AND LineSound THEN _SNDPLAYCOPY LineSound
                IF Settings.HighscoreFILL < Score THEN Settings.HighscoreFILL = Score
                SaveSettings
                ShowEndScreen
            END IF
            GameOver = False
            GameEnded = False
        CASE SETTINGSMENU
            SettingChoice = 1
            DO
                REDIM Choices(1 TO 5) AS STRING
                REDIM Info(1 TO 5) AS STRING
                REDIM Tips(1 TO 5) AS LONG
                IF Settings.SoundOn THEN Choices(1) = "Sound: ON" ELSE Choices(1) = "Sound: OFF"
                IF Settings.MusicOn THEN Choices(2) = "Music: ON" ELSE Choices(2) = "Music: OFF"
                SELECT CASE Settings.ColorMode
                    CASE 0: Choices(3) = "Color: AUTO"
                    CASE 1: Choices(3) = "Color: GREEN"
                    CASE 2: Choices(3) = "Color: ORANGE"
                    CASE 3: Choices(3) = "Color: BLUE"
                    CASE 4: Choices(3) = "Color: PINK"
                END SELECT
                Choices(4) = "Reset Highscores"
                HighestOfHighest = Settings.HighscoreZEN
                IF Settings.HighscoreNORMAL > HighestOfHighest THEN HighestOfHighest = Settings.HighscoreNORMAL
                IF Settings.HighscoreFLASH > HighestOfHighest THEN HighestOfHighest = Settings.HighscoreFLASH
                IF Settings.HighscoreFILL > HighestOfHighest THEN HighestOfHighest = Settings.HighscoreFILL
                IF HighestOfHighest = 0 THEN Choices(4) = Choices(4) + CHR$(0)

                Info(4) = "Can't be undone."
                Choices(5) = "Return"

                SettingChoice = Menu(SettingChoice, 5, Choices(), Info(), Tips(), 3)
                SELECT CASE SettingChoice
                    CASE SWITCHSOUND
                        Settings.SoundOn = NOT Settings.SoundOn
                    CASE SWITCHMUSIC
                        Settings.MusicOn = NOT Settings.MusicOn
                        IF Settings.MusicOn THEN
                            IF BgMusic(1) THEN _SNDLOOP BgMusic(1)
                        ELSE
                            IF BgMusic(1) THEN _SNDSTOP BgMusic(1)
                        END IF
                    CASE COLORSWITCH
                        Settings.ColorMode = Settings.ColorMode + 1
                        IF Settings.ColorMode > 4 THEN Settings.ColorMode = 0
                        SelectGlobalShade
                    CASE RESETHIGHSCORES
                        REDIM Choices(1 TO 2) AS STRING
                        REDIM Info(1 TO 2) AS STRING
                        REDIM Tips(1 TO 2) AS LONG
                        Choices(1) = "Reset"
                        Choices(2) = "Cancel"
                        IF Menu(2, 2, Choices(), Info(), Tips(), 3) = 1 THEN
                            Settings.HighscoreZEN = 0
                            Settings.HighscoreNORMAL = 0
                            Settings.HighscoreFLASH = 0
                            Settings.HighscoreFILL = 0
                            SettingChoice = SWITCHSOUND
                        END IF
                END SELECT
                SaveSettings
            LOOP UNTIL SettingChoice = MAINMENU
        CASE LEAVEGAME
            QuitGame = True
    END SELECT
LOOP UNTIL QuitGame

SaveSettings
SYSTEM

'The settings could not be written (read-only folder, for example): carry on
SaveFailed:
RESUME NEXT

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

BlockPositions:
DATA 0,151,302,453

RowCoordinates:
DATA 735,670,605,540,475,410,345,280,215,150,85,20

'SUBs and FUNCTIONs ----------------------------------------------------

SUB GenerateNewBlock
    DIM i AS LONG, k$
    DIM LineStart AS LONG
    DIM LineEnd AS LONG
    DIM TargetLineStart AS LONG
    DIM TargetLineEnd AS LONG
    DIM LeftSideIncrement AS LONG
    DIM RightSideIncrement AS LONG

    'Randomly chooses where the next block will start falling down
    CurrentColumn = RandomInt(4)
    CurrentShade = NextShade

    'Randomly chooses the next shade. It is done at this point so
    'that the "next" bar will be displayed correctly across the game screen.
    NextShade = RandomInt(3)

    'Block's Y coordinate starts offscreen
    Y = -48: PrevY = Y
    CurrentRow = 12: AlignedWithRow = False

    IF DemoMode THEN EXIT SUB

    'Animate the birth of a new block:
    IF Whistle AND Settings.SoundOn THEN
        _SNDPLAYCOPY Whistle
    END IF

    LineStart = 0
    LineEnd = 599
    TargetLineStart = (CurrentColumn * BlockWidth) - BlockWidth
    TargetLineEnd = CurrentColumn * BlockWidth
    LeftSideIncrement = (TargetLineStart - LineStart) / TopAnimationSteps
    RightSideIncrement = (LineEnd - TargetLineEnd) / TopAnimationSteps

    FOR i = 1 TO TopAnimationSteps
        _LIMIT 120
        IF BgImage < -1 THEN _PUTIMAGE (0, 0)-(599, 15), BgImage, GameScreen, (0, 0)-(599, 15) ELSE LINE (0, 0)-(599, 15), BackgroundColor, BF
        LINE (LineStart, 0)-(LineEnd, 15), Shade&(CurrentShade), BF
        LineStart = LineStart + LeftSideIncrement
        LineEnd = LineEnd - RightSideIncrement
        k$ = INKEY$
        IF k$ <> "" THEN PendingKey = k$: EXIT FOR
        UpdateScreen
    NEXT i
    IF BgImage < -1 THEN _PUTIMAGE (0, 0)-(599, 15), BgImage, GameScreen, (0, 0)-(599, 15) ELSE LINE (0, 0)-(599, 15), BackgroundColor, BF
END SUB

SUB MoveBlock
    DIM MX AS LONG, MY AS LONG, MB AS LONG 'Mouse X, Y and Button

    DIM k$, DropSoundI AS LONG

    FadeStep = 0
    Increment = InitialIncrement
    IF NOT DemoMode THEN BlockPut = False

    DO: _LIMIT 60
        'Before moving the block using Increment, check if the movement will
        'cause the block to move to another row. If so, check if such move will
        'cause to block to be put down.
        '
        'If the block was already aligned, it may have been moved sideways since,
        'so check for something under it in its current column before going on.
        IF AlignedWithRow AND BlockIsResting THEN
            BlockPut = True
        ELSEIF ConvertYtoRow(Y + Increment) <> ConvertYtoRow(Y) AND NOT AlignedWithRow THEN
            Y = BlockRows(ConvertYtoRow(Y))
            AlignedWithRow = True
        ELSE
            Y = Y + Increment
            AlignedWithRow = False
        END IF

        CurrentRow = ConvertYtoRow(Y)

        IF AlignedWithRow AND BlockIsResting THEN BlockPut = True

        IF BlockPut THEN
            IF GameMode = FILLMODE THEN Score = Score + 5 ELSE Score = Score + 2
            DropSoundI = RandomInt(3)
            IF DropSound(DropSoundI) AND Settings.SoundOn AND NOT DemoMode THEN
                _SNDPLAYCOPY DropSound(DropSoundI)
            END IF
            Board(CurrentRow, CurrentColumn).State = True
            Board(CurrentRow, CurrentColumn).Shade = CurrentShade
        END IF

        IF DemoMode AND Board(12, CurrentColumn).State THEN
            'The menu demo filled a column: start over with an empty board
            ERASE Board
            RedrawBoard
            EXIT SUB
        END IF

        IF Board(12, CurrentColumn).State = True AND Board(12, CurrentColumn).Shade <> Board(11, CurrentColumn).Shade THEN
            GameOver = True
            EXIT DO
        END IF

        'Erase previous block put on screen
        IF BgImage < -1 THEN
            _PUTIMAGE (BlockPos(CurrentColumn), PrevY)-(BlockPos(CurrentColumn) + BlockWidth, PrevY + Increment), BgImage, GameScreen, (BlockPos(CurrentColumn), PrevY)-(BlockPos(CurrentColumn) + BlockWidth, PrevY + Increment)
        ELSE
            LINE (BlockPos(CurrentColumn), PrevY)-(BlockPos(CurrentColumn) + BlockWidth, PrevY + Increment), BackgroundColor, BF
        END IF
        PrevY = Y

        'Show the next shade on the top bar unless in DemoMode
        IF FadeStep < 255 AND NOT DemoMode THEN
            FadeStep = FadeStep + 1
            LINE (0, 0)-(599, 15), _RGBA32(Shades(NextShade).R, Shades(NextShade).G, Shades(NextShade).B, FadeStep), BF
        END IF

        'Draw the current block
        LINE (BlockPos(CurrentColumn), Y)-STEP(BlockWidth, BlockHeight), Shade&(CurrentShade), BF

        UpdateScreen

        'Once the block has landed, keys are for the next one (see KeepLastKey)
        IF BlockPut AND NOT DemoMode THEN EXIT DO

        IF NOT DemoMode AND Increment < BlockHeight THEN
            IF PendingKey <> "" THEN
                k$ = PendingKey
                PendingKey = ""
            ELSE
                k$ = INKEY$
            END IF
        END IF

        'Emulate arrow keys if mouse was clicked+held+moved on screen
        'Code courtesy of Steve McNeill:
        STATIC OldX, OldY
        IF NOT DemoMode THEN 'FUNCTION Menu reads the mouse during the demo
            WHILE _MOUSEINPUT: WEND
            MX = _MOUSEX: MY = _MOUSEY: MB = _MOUSEBUTTON(1)
        END IF


        IF MB THEN
            IF ABS(OldX - MX) > 100 THEN
                IF OldX < MX THEN k$ = CHR$(0) + CHR$(77) ELSE k$ = CHR$(0) + CHR$(75)
                OldX = MX
            END IF
            IF ABS(OldY - MY) > 100 THEN
                IF OldY < MY THEN k$ = CHR$(0) + CHR$(80)
                OldY = MY
            END IF
        ELSE
            OldX = MX
            OldY = MY
        END IF

        SELECT CASE k$
            CASE CHR$(0) + CHR$(80) 'Down arrow
                Increment = BlockHeight
            CASE CHR$(0) + CHR$(75) 'Left arrow
                IF CurrentColumn > 1 THEN
                    IF Board(CurrentRow, CurrentColumn - 1).State = False THEN
                        IF BgImage < -1 THEN _PUTIMAGE (BlockPos(CurrentColumn), Y)-(BlockPos(CurrentColumn) + BlockWidth, Y + BlockHeight), BgImage, GameScreen, (BlockPos(CurrentColumn), Y)-(BlockPos(CurrentColumn) + BlockWidth, Y + BlockHeight) ELSE LINE (BlockPos(CurrentColumn), Y)-(BlockPos(CurrentColumn) + BlockWidth, Y + BlockHeight), BackgroundColor, BF
                        CurrentColumn = CurrentColumn - 1
                    END IF
                END IF
            CASE CHR$(0) + CHR$(77) 'Right arrow
                IF CurrentColumn < 4 THEN
                    IF Board(CurrentRow, CurrentColumn + 1).State = False THEN
                        IF BgImage < -1 THEN _PUTIMAGE (BlockPos(CurrentColumn), Y)-(BlockPos(CurrentColumn) + BlockWidth, Y + BlockHeight), BgImage, GameScreen, (BlockPos(CurrentColumn), Y)-(BlockPos(CurrentColumn) + BlockWidth, Y + BlockHeight) ELSE LINE (BlockPos(CurrentColumn), Y)-(BlockPos(CurrentColumn) + BlockWidth, Y + BlockHeight), BackgroundColor, BF
                        CurrentColumn = CurrentColumn + 1
                    END IF
                END IF
            CASE CHR$(27)
                IF GameMusic& THEN _SNDSTOP GameMusic&
                IF BgMusic(4) THEN _SNDSTOP BgMusic(4)
                REDIM Choices(1 TO 2) AS STRING
                REDIM Info(1 TO 2) AS STRING
                REDIM Tips(1 TO 2) AS LONG
                Choices(1) = "Quit"
                Choices(2) = "Resume"
                IF Menu(1, 2, Choices(), Info(), Tips(), 3) = 1 THEN
                    GameEnded = True
                ELSE
                    IF Settings.MusicOn AND GameMusic& <> 0 AND NOT InDanger THEN _SNDLOOP GameMusic&
                    IF Settings.MusicOn AND BgMusic(4) <> 0 AND InDanger THEN _SNDLOOP BgMusic(4)
                END IF
                RedrawBoard
                'CASE " "
                '    GameOver = True
        END SELECT
        IF DemoMode THEN EXIT SUB
    LOOP UNTIL BlockPut OR GameEnded OR GameOver
END SUB

SUB CheckMerge
    'Check if a block merge will be required:
    DIM YStep AS LONG, AnimationLimit AS LONG
    DIM WatchOutColor AS _BIT, PreviousDest AS LONG
    DIM DangerMessage$
    DIM i AS LONG, Merge AS LONG, ShrinkingHeight AS LONG
    DIM RStep AS SINGLE, GStep AS SINGLE, BStep AS SINGLE
    DIM RToGo AS SINGLE, GToGo AS SINGLE, BToGo AS SINGLE

    AnimationLimit = 60 'Default for NORMALINCREMENT
    SELECT CASE InitialIncrement
        CASE ZENINCREMENT: AnimationLimit = 30
        CASE FLASHINCREMENT: AnimationLimit = 90
    END SELECT

    IF BlockPut AND CurrentRow > 1 THEN
        DO
            IF Board(CurrentRow, CurrentColumn).Shade = Board(CurrentRow - 1, CurrentColumn).Shade THEN
                'Change block's color and the one touched to a darker shade, if it's not the darkest yet
                IF GameMode = FILLMODE THEN Score = Score - 5 - CurrentShade * 2 ELSE Score = Score + CurrentShade * 2
                IF Score < 0 THEN Score = 0
                IF CurrentShade < 5 THEN
                    TotalMerges = TotalMerges + 1
                    i = CurrentShade
                    RStep = (Shades(i).R - Shades(i + 1).R) / MergeSteps
                    GStep = (Shades(i).G - Shades(i + 1).G) / MergeSteps
                    BStep = (Shades(i).B - Shades(i + 1).B) / MergeSteps
                    YStep = (BlockHeight) / MergeSteps

                    RToGo = Shades(i).R
                    GToGo = Shades(i).G
                    BToGo = Shades(i).B

                    ShrinkingHeight = BlockHeight * 2

                    IF SplashSound(CurrentShade) AND Settings.SoundOn AND NOT DemoMode AND NOT GameMode = FILLMODE THEN
                        _SNDPLAYCOPY SplashSound(CurrentShade)
                    ELSEIF Settings.SoundOn AND GameMode = FILLMODE THEN
                        IF ShockSound THEN _SNDPLAYCOPY ShockSound
                    END IF

                    FOR Merge = 0 TO MergeSteps: _LIMIT AnimationLimit
                        RToGo = RToGo - RStep
                        GToGo = GToGo - GStep
                        BToGo = BToGo - BStep

                        ShrinkingHeight = ShrinkingHeight - YStep

                        IF BgImage < -1 THEN
                            _PUTIMAGE (BlockPos(CurrentColumn), BlockRows(CurrentRow))-(BlockPos(CurrentColumn) + BlockWidth, BlockRows(CurrentRow) + BlockHeight * 2 + 1), BgImage, GameScreen, (BlockPos(CurrentColumn), BlockRows(CurrentRow))-(BlockPos(CurrentColumn) + BlockWidth, BlockRows(CurrentRow) + BlockHeight * 2 + 1)
                        ELSE
                            LINE (BlockPos(CurrentColumn), BlockRows(CurrentRow))-STEP(BlockWidth, BlockHeight * 2 + 1), BackgroundColor, BF
                        END IF

                        'Draw the merging blocks:
                        LINE (BlockPos(CurrentColumn), BlockRows(CurrentRow) + (BlockHeight * 2) - ShrinkingHeight - 1)-STEP(BlockWidth, ShrinkingHeight + 2), _RGB32(RToGo, GToGo, BToGo), BF
                        IF GameMode = FILLMODE THEN
                            InWatchOut = True
                            PreviousDest = _DEST
                            _DEST OverlayGraphics
                            IF WatchOutColor THEN CLS , _RGB(255, 255, 0) ELSE CLS , _RGBA32(0, 0, 0, 100)
                            WatchOutColor = NOT WatchOutColor
                            DangerMessage$ = "WATCH OUT!"
                            PrintShadow _WIDTH \ 2 - _PRINTWIDTH(DangerMessage$) \ 2, _HEIGHT \ 2 - _FONTHEIGHT \ 2, DangerMessage$, _RGB32(255, 255, 255)
                            _DEST PreviousDest
                        END IF
                        UpdateScreen
                    NEXT Merge
                    InWatchOut = False

                    Board(CurrentRow, CurrentColumn).State = False
                    Board(CurrentRow - 1, CurrentColumn).Shade = i + 1
                ELSE
                    EXIT DO
                END IF
            ELSE
                EXIT DO
            END IF
            CurrentRow = CurrentRow - 1
            CurrentShade = CurrentShade + 1
            Y = BlockRows(CurrentRow)
            PrevY = Y
            CheckDanger
        LOOP UNTIL CurrentRow = 1 OR CurrentShade = 5
    END IF
    KeepLastKey
END SUB

SUB CheckConnectedLines
    'Check for connected lines with the same shade and
    'compute the new score, besides generating the disappearing
    'animation:
    DIM WatchOutColor AS _BIT, PreviousDest AS LONG
    DIM DangerMessage$
    DIM i AS LONG, CurrentMatch AS LONG, MatchLineStart AS LONG, DropSoundI AS LONG

    DO
        CurrentMatch = CheckMatchingLine%
        IF CurrentMatch = 0 THEN EXIT DO

        IF GameMode = FILLMODE THEN Score = Score - 40 ELSE Score = Score + 40
        IF Score < 0 THEN Score = 0

        MatchLineStart = BlockRows(CurrentMatch) + BlockHeight \ 2

        IF LineSound AND Settings.SoundOn AND NOT DemoMode AND NOT GameMode = FILLMODE THEN
            _SNDPLAYCOPY LineSound
        ELSEIF Settings.SoundOn AND GameMode = FILLMODE THEN
            IF ShockSound THEN _SNDPLAYCOPY ShockSound
        END IF

        FOR i = 1 TO BlockHeight \ 2
            _LIMIT 60
            IF BgImage < -1 THEN
                _PUTIMAGE (0, MatchLineStart - i)-(599, MatchLineStart + i), BgImage, GameScreen, (0, MatchLineStart - i)-(599, MatchLineStart + i)
            ELSE
                LINE (0, MatchLineStart - i)-(599, MatchLineStart + i), BackgroundColor, BF
            END IF
            IF GameMode = FILLMODE THEN
                InWatchOut = True
                PreviousDest = _DEST
                _DEST OverlayGraphics
                IF WatchOutColor THEN CLS , _RGB(255, 255, 0) ELSE CLS , _RGBA32(0, 0, 0, 100)
                WatchOutColor = NOT WatchOutColor
                DangerMessage$ = "ARE YOU CRAZY?!"
                PrintShadow _WIDTH \ 2 - _PRINTWIDTH(DangerMessage$) \ 2, _HEIGHT \ 2 - _FONTHEIGHT \ 2, DangerMessage$, _RGB32(255, 255, 255)
                _DEST PreviousDest
            END IF
            UpdateScreen
        NEXT i
        InWatchOut = False

        DestroyLine CurrentMatch
        TotalLines = TotalLines + 1
        RedrawBoard

        DropSoundI = RandomInt(3)
        IF DropSound(DropSoundI) AND Settings.SoundOn AND NOT DemoMode THEN
            _SNDPLAYCOPY DropSound(DropSoundI)
        END IF
        IF DemoMode THEN DemoMode = False
    LOOP
END SUB

FUNCTION ConvertYtoRow (CurrentY)
    'Returns the row on the board through which the block is currently
    'passing.

    IF CurrentY >= -48 AND CurrentY <= 20 THEN
        ConvertYtoRow = 12
    ELSEIF CurrentY > 20 AND CurrentY <= 85 THEN
        ConvertYtoRow = 11
    ELSEIF CurrentY > 85 AND CurrentY <= 150 THEN
        ConvertYtoRow = 10
    ELSEIF CurrentY > 150 AND CurrentY <= 215 THEN
        ConvertYtoRow = 9
    ELSEIF CurrentY > 215 AND CurrentY <= 280 THEN
        ConvertYtoRow = 8
    ELSEIF CurrentY > 280 AND CurrentY <= 345 THEN
        ConvertYtoRow = 7
    ELSEIF CurrentY > 345 AND CurrentY <= 410 THEN
        ConvertYtoRow = 6
    ELSEIF CurrentY > 410 AND CurrentY <= 475 THEN
        ConvertYtoRow = 5
    ELSEIF CurrentY > 475 AND CurrentY <= 540 THEN
        ConvertYtoRow = 4
    ELSEIF CurrentY > 540 AND CurrentY <= 605 THEN
        ConvertYtoRow = 3
    ELSEIF CurrentY > 605 AND CurrentY <= 670 THEN
        ConvertYtoRow = 2
    ELSEIF CurrentY > 670 AND CurrentY <= 735 THEN
        ConvertYtoRow = 1
    END IF
END FUNCTION

FUNCTION Shade& (CurrentShade)
    Shade& = _RGB32(Shades(CurrentShade).R, Shades(CurrentShade).G, Shades(CurrentShade).B)
END FUNCTION

FUNCTION CheckMatchingLine%

    DIM i AS LONG
    DIM a.s AS LONG, b.s AS LONG, c.s AS LONG, d.s AS LONG
    DIM a AS LONG, b AS LONG, c AS LONG, d AS LONG

    FOR i = 1 TO 12
        a.s = Board(i, 1).State
        b.s = Board(i, 2).State
        c.s = Board(i, 3).State
        d.s = Board(i, 4).State

        a = Board(i, 1).Shade
        b = Board(i, 2).Shade
        c = Board(i, 3).Shade
        d = Board(i, 4).Shade

        IF a.s AND b.s AND c.s AND d.s THEN
            IF a = b AND b = c AND c = d THEN
                CheckMatchingLine% = i
                EXIT FUNCTION
            END IF
        END IF

    NEXT i
    CheckMatchingLine% = 0

END FUNCTION

SUB DestroyLine (LineToDestroy AS LONG)

    DIM i AS LONG
    SELECT CASE LineToDestroy
        CASE 1 TO 11
            FOR i = LineToDestroy TO 11
                Board(i, 1).State = Board(i + 1, 1).State
                Board(i, 2).State = Board(i + 1, 2).State
                Board(i, 3).State = Board(i + 1, 3).State
                Board(i, 4).State = Board(i + 1, 4).State

                Board(i, 1).Shade = Board(i + 1, 1).Shade
                Board(i, 2).Shade = Board(i + 1, 2).Shade
                Board(i, 3).Shade = Board(i + 1, 3).Shade
                Board(i, 4).Shade = Board(i + 1, 4).Shade
            NEXT i
            FOR i = 1 TO 4
                Board(12, i).State = False
                Board(12, i).Shade = 0
            NEXT i
        CASE 12
            FOR i = 1 TO 4
                Board(12, i).State = False
                Board(12, i).Shade = 0
            NEXT i
    END SELECT

END SUB

SUB RedrawBoard
    DIM i AS LONG, CurrentColumn AS LONG
    DIM StartY AS LONG, EndY AS LONG

    IF BgImage < -1 THEN _PUTIMAGE , BgImage, GameScreen ELSE CLS , BackgroundColor

    FOR i = 1 TO 12
        FOR CurrentColumn = 4 TO 1 STEP -1
            StartY = BlockRows(i)
            EndY = StartY + BlockHeight

            IF Board(i, CurrentColumn).State = True THEN
                LINE (BlockPos(CurrentColumn), StartY)-(BlockPos(CurrentColumn) + BlockWidth, EndY), Shade&(Board(i, CurrentColumn).Shade), BF
            END IF
        NEXT CurrentColumn
    NEXT i

END SUB

SUB ShowScore
    DIM ScoreString AS STRING
    DIM ModeHighScore AS LONG

    IF Score = PreviousScore THEN EXIT SUB
    PreviousScore = Score

    ScoreString = "Score:" + STR$(Score)

    SELECT CASE GameMode
        CASE ZENMODE: ModeHighScore = Settings.HighscoreZEN
        CASE NORMALMODE: ModeHighScore = Settings.HighscoreNORMAL
        CASE FLASHMODE: ModeHighScore = Settings.HighscoreFLASH
        CASE FILLMODE: ModeHighScore = Settings.HighscoreFILL
    END SELECT

    _DEST InfoScreen
    CLS , _RGBA32(0, 0, 0, 0)

    '_FONT 16
    PrintShadow 15, 15, ScoreString, _RGB32(255, 255, 255)

    _FONT 8
    IF Score < ModeHighScore THEN
        PrintShadow 15, 32, "Highscore: " + TRIM$(ModeHighScore), _RGB32(255, 255, 255)
    ELSEIF Score > ModeHighScore AND ModeHighScore > 0 THEN
        PrintShadow 15, 32, "You beat the highscore!", _RGB32(255, 255, 255)
    END IF
    _FONT 16
    _DEST GameScreen

END SUB

SUB MakeIcon
    'Generates the icon that will be placed on the window title of the game
    DIM Icon AS LONG
    DIM PreviousDest AS LONG
    DIM i AS LONG
    CONST IconSize = 16

    Icon = _NEWIMAGE(IconSize, IconSize, 32)
    PreviousDest = _DEST
    _DEST Icon

    FOR i = 1 TO 5
        LINE (0, i * (IconSize / 5) - (IconSize / 5))-(IconSize, i * (IconSize / 5)), Shade&(i), BF
    NEXT i

    _ICON Icon
    _FREEIMAGE Icon

    _DEST PreviousDest
END SUB

SUB CheckDanger
    'Checks if any block pile is 11 blocks high, which
    'means danger, which means player needs to think faster,
    'which means we'll make him a little bit more nervous by
    'switching our soothing bg song to a fast paced circus
    'like melody.
    'The alarm follows the Sound setting and the song follows the Music setting.
    'The visual warning is always shown.
    IF DemoMode THEN EXIT SUB

    IF Board(11, 1).State OR Board(11, 2).State OR Board(11, 3).State OR Board(11, 4).State THEN
        IF NOT InDanger THEN
            IF Settings.SoundOn AND Alarm THEN _SNDPLAYCOPY Alarm
            IF Settings.MusicOn THEN
                IF GameMusic& THEN _SNDSTOP GameMusic&
                IF BgMusic(4) THEN _SNDLOOP BgMusic(4)
            END IF
            TIMER(AlertTimer) ON
        END IF
        InDanger = True
    ELSEIF InDanger THEN
        IF Settings.MusicOn THEN
            IF BgMusic(4) THEN _SNDSTOP BgMusic(4)
            IF GameMusic& THEN _SNDLOOP GameMusic&
        END IF
        StopDanger
    END IF
END SUB

SUB LoadAssets
    'Loads sound files at startup.
    DIM i AS _BYTE

    LineSound = _SNDOPEN("assets/line.ogg", "SYNC")
    GameOverSound = _SNDOPEN("assets/gameover.ogg", "SYNC")
    Whistle = _SNDOPEN("assets/whistle.ogg", "SYNC,VOL")
    IF Whistle THEN _SNDVOL Whistle, 0.02

    Alarm = _SNDOPEN("assets/alarm.ogg", "SYNC")
    ShockSound = _SNDOPEN("assets/shock.ogg", "SYNC")

    FOR i = 1 TO 3
        IF NOT DropSound(i) THEN DropSound(i) = _SNDOPEN("assets/drop" + TRIM$(i) + ".ogg", "SYNC")
    NEXT i

    FOR i = 1 TO 4
        IF NOT SplashSound(i) THEN SplashSound(i) = _SNDOPEN("assets/water" + TRIM$(i) + ".ogg", "SYNC")
    NEXT i

    BgMusic(1) = _SNDOPEN("assets/Water_Prelude.ogg", "SYNC,VOL")
    BgMusic(2) = _SNDOPEN("assets/Crowd_Hammer.ogg", "SYNC,VOL")
    BgMusic(3) = _SNDOPEN("assets/Upbeat_Forever.ogg", "SYNC,VOL")
    BgMusic(4) = _SNDOPEN("assets/quick.ogg", "SYNC,VOL")
    IF BgMusic(1) THEN _SNDVOL BgMusic(1), .2
    IF BgMusic(4) THEN _SNDVOL BgMusic(4), .8

END SUB

SUB UpdateScreen
    'Display the gamescreen, overlay and score layers
    IF NOT DemoMode THEN ShowScore

    _PUTIMAGE , GameScreen, MainScreen
    IF InMenu OR InDanger OR InWatchOut THEN
        _PUTIMAGE , OverlayGraphics, MainScreen
        IF MenuTip THEN
            _PUTIMAGE (_WIDTH(MainScreen) \ 2 - _WIDTH(MenuTip) \ 2, _HEIGHT(MainScreen) \ 2 - _HEIGHT(MenuTip) \ 2), MenuTip, MainScreen
        END IF
    END IF

    IF NOT InMenu THEN _PUTIMAGE , InfoScreen, MainScreen
    _DISPLAY
END SUB

SUB PrintShadow (x%, y%, Text$, ForeColor&)
    'Shadow:
    COLOR _RGBA32(170, 170, 170, 170), _RGBA32(0, 0, 0, 0)
    _PRINTSTRING (x% + 1, y% + 1), Text$

    'Text:
    COLOR ForeColor&, _RGBA32(0, 0, 0, 0)
    _PRINTSTRING (x%, y%), Text$
END SUB

SUB SelectGlobalShade
    DIM i AS LONG

    IF Settings.ColorMode = 0 THEN
        GlobalShade = (GlobalShade) MOD MaxShades + 1
    ELSE
        GlobalShade = Settings.ColorMode
    END IF
    SELECT CASE GlobalShade
        CASE 1: RESTORE Greens
        CASE 2: RESTORE Oranges
        CASE 3: RESTORE Blues
        CASE 4: RESTORE Pinks
    END SELECT

    FOR i = 1 TO 5
        READ Shades(i).R
        READ Shades(i).G
        READ Shades(i).B
    NEXT i

END SUB

SUB PrepareIntro
    'The intro shows the board about to be cleared,
    'which then happens after assets are loaded. The intro
    'is generated using the game engine.

    DIM LoadingMessage$

    'DemoMode prevents sounds to be played
    DemoMode = True

    _DEST InfoScreen
    _FONT 16
    LoadingMessage$ = "Cloned Shades"
    PrintShadow _WIDTH \ 2 - _PRINTWIDTH(LoadingMessage$) \ 2, _HEIGHT \ 2 - _FONTHEIGHT, LoadingMessage$, _RGB32(255, 255, 255)

    _FONT 8
    LoadingMessage$ = "loading..."
    PrintShadow _WIDTH \ 2 - _PRINTWIDTH(LoadingMessage$) \ 2, _HEIGHT \ 2, LoadingMessage$, _RGB32(255, 255, 255)

    _FONT 16
    _DEST GameScreen

    'Setup the board to show an "about to merge" group of blocks
    'which will end up completing a dark line at the bottom.
    Board(1, 1).State = True
    Board(1, 1).Shade = 5
    Board(1, 2).State = True
    Board(1, 2).Shade = 5
    Board(1, 3).State = True
    Board(1, 3).Shade = 4
    Board(1, 4).State = True
    Board(1, 4).Shade = 5
    Board(2, 3).State = True
    Board(2, 3).Shade = 3
    Board(3, 3).State = True
    Board(3, 3).Shade = 2
    Board(4, 3).State = True
    Board(4, 3).Shade = 2

    CurrentColumn = 3
    CurrentRow = 4
    CurrentShade = 2
    Y = BlockRows(CurrentRow)
    PrevY = Y
    BlockPut = True

    RedrawBoard
    Board(4, 3).State = False

    UpdateScreen
    IF INSTR(_OS$, "WIN") THEN _SCREENMOVE _MIDDLE
END SUB

SUB Intro
    'The current board setup must have been prepared using PrepareIntro first.

    'Use the game engine to show the intro:
    CheckMerge
    CheckConnectedLines

    'Clear the "loading..." text
    _DEST InfoScreen
    CLS , _RGBA32(0, 0, 0, 0)
    _DEST GameScreen

END SUB

SUB ShowAlert
    STATIC FadeLevel
    DIM DangerMessage$
    DIM PreviousDest AS LONG

    IF InMenu OR InWatchOut THEN EXIT SUB

    IF FadeLevel > 100 THEN FadeLevel = 0
    FadeLevel = FadeLevel + 1
    PreviousDest = _DEST
    _DEST OverlayGraphics
    IF GameMode = FILLMODE THEN CLS , _RGBA32(0, 255, 0, FadeLevel) ELSE CLS , _RGBA32(255, 0, 0, FadeLevel)
    IF GameMode = FILLMODE THEN DangerMessage$ = "BE EXTRA CAREFUL!" ELSE DangerMessage$ = "DANGER!"
    PrintShadow _WIDTH \ 2 - _PRINTWIDTH(DangerMessage$) \ 2, _HEIGHT \ 2 - _FONTHEIGHT \ 2, DangerMessage$, _RGB32(255, 255, 255)
    _DEST PreviousDest
END SUB

SUB ShowGetReady (CountDown AS _BYTE)
    DIM Message$, i AS _BYTE, i$, iSnd AS _BYTE
    DIM PreviousDest AS LONG

    PreviousDest = _DEST
    DemoMode = True: InMenu = True
    _DEST OverlayGraphics
    Message$ = "GET READY"
    FOR i = CountDown TO 1 STEP -1
        CLS , _RGBA32(255, 255, 255, 200)
        PrintShadow _WIDTH \ 2 - _PRINTWIDTH(Message$) \ 2, _HEIGHT \ 2 - _FONTHEIGHT \ 2, Message$, _RGB32(0, 0, 0)
        IF i = 1 THEN i$ = "GO!" ELSE i$ = TRIM$(i)
        PrintShadow _WIDTH \ 2 - _PRINTWIDTH(i$) \ 2, _HEIGHT \ 2 - _FONTHEIGHT \ 2 + _FONTHEIGHT, i$, Shade&(5)
        UpdateScreen
        iSnd = RandomInt(3): IF DropSound(iSnd) AND Settings.SoundOn THEN _SNDPLAYCOPY DropSound(iSnd)
        _DELAY .5
    NEXT i
    _DEST PreviousDest
    DemoMode = False: InMenu = False
END SUB

FUNCTION Menu (CurrentChoice AS _BYTE, MaxChoice AS _BYTE, Choices() AS STRING, Info() AS STRING, Tips() AS LONG, TipTime AS DOUBLE)
    'Displays Choices() on the screen and lets the player choose one.
    'Uses OverlayGraphics page to display options.
    'Player must use arrow keys to make a choice then ENTER.

    DIM Choice AS _BYTE, PreviousChoice AS _BYTE
    DIM ChoiceWasMade AS _BIT
    DIM k$, i AS LONG
    DIM ChooseColorTimer AS LONG
    DIM ItemShade AS LONG
    DIM ThisItemY AS LONG
    DIM ThisTime AS DOUBLE, StartTime AS DOUBLE, TipShown AS _BIT
    DIM MouseItem AS LONG, MouseWasDown AS _BYTE, MouseX AS LONG, MouseY AS LONG

    WHILE _MOUSEINPUT: WEND
    MouseWasDown = _MOUSEBUTTON(1)
    MouseX = _MOUSEX: MouseY = _MOUSEY

    DemoMode = True
    InMenu = True
    Choice = CurrentChoice

    IF NOT InGame THEN
        ChooseColorTimer = _FREETIMER
        ON TIMER(ChooseColorTimer, 3.5) SelectGlobalShade
        TIMER(ChooseColorTimer) ON
    END IF

    IF NOT InGame THEN ERASE Board: BlockPut = True

    StartTime = TIMER
    DO
        _LIMIT 30

        'Use the game engine while the menu is displayed, except while InGame:
        IF NOT InGame THEN
            IF BlockPut THEN
                GenerateNewBlock: BlockPut = False
            ELSE
                MoveBlock
            END IF
        END IF

        GOSUB ShowCurrentChoice
        ThisTime = TIMER
        IF ThisTime - StartTime >= TipTime AND NOT TipShown THEN
            'TipTime has passed since the user selected the current choice, so
            'if Tips(Choice) contains an image, it is _PUTIMAGEd on the screen.
            IF Tips(Choice) < -1 THEN
                MenuTip = Tips(Choice)
                TipShown = True
            END IF
        END IF

        k$ = INKEY$

        'Pointing at an item selects it, clicking confirms it
        WHILE _MOUSEINPUT
            MouseItem = MenuItemAt(_MOUSEY, MaxChoice, Choices())
            IF MouseItem > 0 AND MouseItem <> Choice AND (_MOUSEX <> MouseX OR _MOUSEY <> MouseY OR _MOUSEBUTTON(1)) THEN
                Choice = MouseItem
                StartTime = TIMER
                TipShown = False
                MenuTip = False
            END IF
            MouseX = _MOUSEX: MouseY = _MOUSEY
            IF _MOUSEBUTTON(1) AND NOT MouseWasDown AND MouseItem > 0 THEN k$ = CHR$(13)
            MouseWasDown = _MOUSEBUTTON(1)
        WEND

        SELECT CASE k$
            CASE CHR$(0) + CHR$(80) 'Down arrow
                DO
                    Choice = (Choice) MOD MaxChoice + 1
                LOOP WHILE RIGHT$(Choices(Choice), 1) = CHR$(0)
                StartTime = TIMER
                TipShown = False
                MenuTip = False
            CASE CHR$(0) + CHR$(72) 'Up arrow
                DO
                    Choice = (Choice + MaxChoice - 2) MOD MaxChoice + 1
                LOOP WHILE RIGHT$(Choices(Choice), 1) = CHR$(0)
                StartTime = TIMER
                TipShown = False
                MenuTip = False
            CASE CHR$(13) 'Enter
                ChoiceWasMade = True
                MenuTip = False
            CASE CHR$(27) 'ESC
                ChoiceWasMade = True
                Choice = MaxChoice
        END SELECT
    LOOP UNTIL ChoiceWasMade

    IF NOT InGame THEN TIMER(ChooseColorTimer) FREE
    InMenu = False
    DemoMode = False
    _DEST OverlayGraphics
    CLS , _RGBA32(255, 255, 255, 100)
    _DEST GameScreen

    MenuTip = False
    FOR i = 1 TO MaxChoice
        IF Tips(i) < -1 THEN _FREEIMAGE Tips(i)
    NEXT i

    Menu = Choice
    EXIT FUNCTION

    ShowCurrentChoice:
    IF Choice = PreviousChoice THEN RETURN
    _DEST OverlayGraphics
    CLS , _RGBA32(255, 255, 255, 100)

    'Choices ending with CHR$(0) are shown as unavailable/grey.
    ThisItemY = (_HEIGHT(OverlayGraphics) / 2) - (((_FONTHEIGHT * MaxChoice) + _FONTHEIGHT) / 2)
    FOR i = 1 TO MaxChoice
        ThisItemY = ThisItemY + _FONTHEIGHT
        IF i = Choice THEN
            ItemShade = Shade&(5)
            PrintShadow (_WIDTH(OverlayGraphics) \ 2) - (_PRINTWIDTH("> " + Choices(i)) \ 2), ThisItemY, CHR$(16) + Choices(i), ItemShade
        ELSE
            IF RIGHT$(Choices(i), 1) = CHR$(0) THEN
                ItemShade = _RGB32(255, 255, 255)
                PrintShadow (_WIDTH(OverlayGraphics) \ 2) - (_PRINTWIDTH(LEFT$(Choices(i), LEN(Choices(i)) - 1)) \ 2), ThisItemY, LEFT$(Choices(i), LEN(Choices(i)) - 1), ItemShade
            ELSE
                ItemShade = Shade&(4)
                PrintShadow (_WIDTH(OverlayGraphics) \ 2) - (_PRINTWIDTH(Choices(i)) \ 2), ThisItemY, Choices(i), ItemShade
            END IF
        END IF
        IF LEN(Info(i)) AND i = Choice THEN
            _FONT 8
            COLOR Shade&(5)
            _PRINTSTRING ((_WIDTH(OverlayGraphics) \ 2) - (_PRINTWIDTH(Info(i)) \ 2), _HEIGHT(OverlayGraphics) - 8), Info(i)
            _FONT 16
        END IF
    NEXT i
    _DEST GameScreen
    UpdateScreen
    PreviousChoice = Choice
    RETURN

END FUNCTION

SUB ShowEndScreen
    DIM Message$(1 TO 10), k$, i AS LONG
    DIM MessageColor AS LONG, MouseWasDown AS _BYTE

    _DEST OverlayGraphics
    CLS , _RGBA32(255, 255, 255, 150)

    IF GameMode = FILLMODE AND Score > 0 THEN Message$(1) = "YOU WIN!" ELSE Message$(1) = "GAME OVER"
    Message$(3) = "Your score:"
    Message$(4) = TRIM$(Score)
    Message$(5) = "Merged blocks:"
    Message$(6) = TRIM$(TotalMerges)
    Message$(7) = "Lines destroyed:"
    Message$(8) = TRIM$(TotalLines)
    Message$(10) = "ENTER or click..."

    MessageColor = Shade&(5)
    FOR i = 1 TO UBOUND(message$)
        IF i > 1 THEN _FONT 8: MessageColor = _RGB(0, 0, 0)
        IF i = UBOUND(message$) THEN _FONT 16: MessageColor = Shade&(5)
        PrintShadow (_WIDTH(OverlayGraphics) \ 2) - (_PRINTWIDTH(Message$(i)) \ 2), i * 16, Message$(i), MessageColor
    NEXT i

    _DEST MainScreen

    FOR i = 1 TO _HEIGHT(MainScreen) / 2 STEP BlockHeight / 2
        _LIMIT 60
        _PUTIMAGE , GameScreen
        _PUTIMAGE (0, _HEIGHT(MainScreen) / 2 - i)-(_WIDTH(MainScreen) - 1, _HEIGHT(MainScreen) / 2 + i), OverlayGraphics
        _DISPLAY
    NEXT i

    _PUTIMAGE , GameScreen
    _PUTIMAGE , OverlayGraphics
    _DISPLAY
    _DEST GameScreen

    _KEYCLEAR
    WHILE _MOUSEINPUT: WEND
    MouseWasDown = _MOUSEBUTTON(1)
    DO
        _LIMIT 30
        k$ = INKEY$
        WHILE _MOUSEINPUT
            IF _MOUSEBUTTON(1) AND NOT MouseWasDown THEN k$ = CHR$(13)
            MouseWasDown = _MOUSEBUTTON(1)
        WEND
    LOOP UNTIL k$ = CHR$(13)

END SUB

FUNCTION TRIM$ (Number)
    TRIM$ = LTRIM$(RTRIM$(STR$(Number)))
END FUNCTION

FUNCTION BlockIsResting
    'True if the current block is on the ground or on top of another block
    IF CurrentRow = 1 THEN
        BlockIsResting = True
    ELSE
        BlockIsResting = Board(CurrentRow - 1, CurrentColumn).State
    END IF
END FUNCTION

FUNCTION RandomInt (Max AS LONG)
    'Returns a random whole number from 1 to Max. RND can be exactly 0, but never 1,
    'so _CEIL(RND * Max) would return 0 once in a while.
    RandomInt = INT(RND * Max) + 1
END FUNCTION

SUB StopDanger
    'Turns off the visual warning
    DIM PreviousDest AS LONG

    TIMER(AlertTimer) OFF
    InDanger = False
    PreviousDest = _DEST
    _DEST OverlayGraphics
    CLS , _RGBA32(0, 0, 0, 0)
    _DEST PreviousDest
END SUB

FUNCTION GameMusic&
    'Returns the song for the current game mode. Fill mode shares Zen's.
    IF GameMode = FILLMODE THEN GameMusic& = BgMusic(ZENMODE) ELSE GameMusic& = BgMusic(GameMode)
END FUNCTION

SUB ChooseSaveFile
    'Settings and highscores are kept next to the program, except in the macOS app
    '(tools/make_macos_app.sh): changing files inside it breaks its signature, and
    'installing a new version would delete them.
    DIM Folder AS STRING

    SaveFile = "shades.dat"
    IF INSTR(_OS$, "MACOSX") = 0 OR _FILEEXISTS("../Info.plist") = 0 THEN EXIT SUB

    Folder = ENVIRON$("HOME") + "/Library/Application Support/Cloned Shades"
    ON ERROR GOTO SaveFailed
    IF _DIREXISTS(Folder) = 0 THEN MKDIR Folder
    ON ERROR GOTO 0
    SaveFile = Folder + "/shades.dat"
END SUB

SUB SaveSettings
    DIM FileNum AS LONG

    ON ERROR GOTO SaveFailed
    FileNum = FREEFILE
    OPEN SaveFile FOR BINARY AS #FileNum
    PUT #FileNum, , Settings
    CLOSE #FileNum
    ON ERROR GOTO 0
END SUB

FUNCTION MenuItemAt (WindowY AS LONG, MaxChoice AS _BYTE, Choices() AS STRING)
    'Returns the available menu item at this height in the window, or 0.
    'Uses the same positions as ShowCurrentChoice in FUNCTION Menu.
    CONST ItemHeight = 16
    DIM FirstY AS LONG, Item AS LONG

    FirstY = _HEIGHT(OverlayGraphics) / 2 - (ItemHeight * MaxChoice + ItemHeight) / 2 + ItemHeight
    Item = INT((WindowY * _HEIGHT(OverlayGraphics) / _HEIGHT(MainScreen) - FirstY) / ItemHeight) + 1
    IF Item < 1 OR Item > MaxChoice THEN EXIT FUNCTION
    IF RIGHT$(Choices(Item), 1) <> CHR$(0) THEN MenuItemAt = Item
END FUNCTION

SUB KeepLastKey
    'Empties the keyboard buffer after an animation, keeping the last sideways move
    'or ESC for the next block. Down is left out: holding it to drop a block repeats
    'the key, and the next block would drop right away too.
    DIM k$

    IF DemoMode THEN _KEYCLEAR: EXIT SUB
    DO
        k$ = INKEY$
        SELECT CASE k$
            CASE CHR$(0) + CHR$(75), CHR$(0) + CHR$(77), CHR$(27): PendingKey = k$
        END SELECT
    LOOP UNTIL k$ = ""
END SUB
