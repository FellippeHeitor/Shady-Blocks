'Trial for 2.0: one falling block, one sound, one song and one saved score.
'QB64pe and QBJS compile this same file, with no changes in between.
'It uses the 1.x assets, so run it from trial/, next to a copy or link of assets/.
OPTION _EXPLICIT

CONST BoardW = 600, BoardH = 800, BlockW = 150, BlockH = 66
CONST FallSeconds = 4, DropSeconds = .25
CONST HoldDelay = .25, HoldSeconds = .6 'holding the finger or button still speeds up the block
CONST SwipeStep = 90, StillRange = 16 'swipe this far for each column; moving more than StillRange starts a swipe

TYPE SettingsFile 'the same layout as shades.dat in 1.x
    ID AS STRING * 13
    ColorMode AS LONG
    SoundOn AS _BYTE
    MusicOn AS _BYTE
    HighscoreZEN AS LONG
    HighscoreNORMAL AS LONG
    HighscoreFLASH AS LONG
    HighscoreFILL AS LONG
END TYPE

DIM SHARED Settings AS SettingsFile
DIM SHARED MainScreen AS LONG, GameScreen AS LONG, Background AS LONG
DIM SHARED DropSound AS LONG, Music AS LONG
DIM SHARED BlockCol AS LONG, BlockY AS SINGLE, BlockShade AS LONG, Dropping AS LONG
DIM SHARED Score AS LONG, Pressing AS LONG, HeldFor AS SINGLE
DIM SHARED SwipeX AS LONG
DIM Before AS DOUBLE, Now AS DOUBLE, Elapsed AS DOUBLE, k AS LONG

MainScreen = _NEWIMAGE(BoardW, BoardH, 32)
GameScreen = _NEWIMAGE(BoardW, BoardH, 32)
SCREEN MainScreen
_TITLE "Cloned Shades 2.0 trial"
Background = _LOADIMAGE("assets/bg.png", 32)
DropSound = _SNDOPEN("assets/drop1.ogg")
Music = _SNDOPEN("assets/quick.ogg")
_SNDVOL Music, .3
_SNDLOOP Music

LoadSettings
RANDOMIZE TIMER
NewBlock
Before = TIMER(.001)
DO
    Now = TIMER(.001)
    Elapsed = Now - Before
    IF Elapsed < 0 THEN Elapsed = 0 'midnight
    IF Elapsed > .1 THEN Elapsed = .1 'the window was in the background
    Before = Now

    k = _KEYHIT
    IF k = 19200 AND BlockCol > 0 THEN BlockCol = BlockCol - 1
    IF k = 19712 AND BlockCol < 3 THEN BlockCol = BlockCol + 1
    IF k = 20480 THEN Dropping = 1
    ReadPointer Elapsed

    IF Dropping = 1 THEN
        BlockY = BlockY + BoardH / DropSeconds * Elapsed
    ELSEIF HeldFor >= HoldDelay THEN
        BlockY = BlockY + BoardH / HoldSeconds * Elapsed
    ELSE
        BlockY = BlockY + BoardH / FallSeconds * Elapsed
    END IF
    IF BlockY >= BoardH - BlockH THEN Land

    DrawFrame
    _DISPLAY
    _LIMIT 60
LOOP UNTIL k = 27
SYSTEM

SUB NewBlock
    BlockCol = INT(RND * 4)
    BlockShade = INT(RND * 5) + 1
    BlockY = -BlockH
    Dropping = 0
    IF Pressing = 1 THEN Pressing = 2 'don't speed this one up until a new press
    HeldFor = 0
END SUB

SUB Land
    _SNDPLAYCOPY DropSound
    Score = Score + BlockShade
    IF Score > Settings.HighscoreZEN THEN
        Settings.HighscoreZEN = Score
        SaveSettings
    END IF
    NewBlock
END SUB

SUB ReadPointer (Elapsed AS DOUBLE)
    'Mouse or finger: a press sets the starting point. Moving sideways from there is a
    'swipe, which moves the block. Holding still speeds the block up instead.
    'Pressing is 0 when up, 1 when down, and 2 when it can't speed up the block until
    'released: it became a swipe, or it's still down from the last block.
    DIM x AS LONG

    DO WHILE _MOUSEINPUT: LOOP
    IF _MOUSEBUTTON(1) = 0 THEN
        Pressing = 0
        HeldFor = 0
        EXIT SUB
    END IF

    x = _MOUSEX
    IF Pressing = 0 THEN
        Pressing = 1
        SwipeX = x
        EXIT SUB
    END IF

    IF Pressing = 1 THEN
        IF HeldFor < HoldDelay THEN
            IF ABS(x - SwipeX) > StillRange THEN Pressing = 2 ELSE HeldFor = HeldFor + Elapsed
            IF HeldFor >= HoldDelay THEN SwipeX = x
        ELSEIF ABS(x - SwipeX) >= SwipeStep THEN
            Pressing = 2 'fingers drift, so it takes a whole step to stop speeding up
        END IF
    END IF
    IF Pressing = 1 THEN EXIT SUB
    HeldFor = 0

    DO WHILE x - SwipeX >= SwipeStep AND BlockCol < 3
        SwipeX = SwipeX + SwipeStep
        BlockCol = BlockCol + 1
    LOOP
    DO WHILE SwipeX - x >= SwipeStep AND BlockCol > 0
        SwipeX = SwipeX - SwipeStep
        BlockCol = BlockCol - 1
    LOOP
    'At the edge of the board the starting point stays with the finger, so that turning
    'back takes a single step
    IF BlockCol = 3 AND x > SwipeX THEN SwipeX = x
    IF BlockCol = 0 AND x < SwipeX THEN SwipeX = x
END SUB

SUB DrawFrame
    DIM i AS LONG

    _DEST GameScreen
    _PUTIMAGE (0, 0)-(BoardW - 1, BoardH - 1), Background, GameScreen
    FOR i = 0 TO 3 'preview bar and columns
        LINE (i * BlockW, 0)-(i * BlockW + BlockW - 1, BoardH - 1), _RGBA32(255, 255, 255, 20 + 20 * (i MOD 2)), BF
    NEXT
    'where the block will land
    LINE (BlockCol * BlockW, BoardH - BlockH)-(BlockCol * BlockW + BlockW - 1, BoardH - 1), _RGBA32(0, 0, 0, 60), BF
    LINE (BlockCol * BlockW, BlockY)-(BlockCol * BlockW + BlockW - 1, BlockY + BlockH - 1), ShadeColor~&(BlockShade), BF
    COLOR _RGB32(255, 255, 255), _RGBA32(0, 0, 0, 0)
    _PRINTSTRING (15, 15), "Score:" + STR$(Score)
    _PRINTSTRING (15, 35), "Best:" + STR$(Settings.HighscoreZEN)
    _DEST MainScreen
    _PUTIMAGE , GameScreen, MainScreen
END SUB

FUNCTION ShadeColor~& (Shade AS LONG)
    ShadeColor~& = _RGB32(170 - Shade * 30, 230 - Shade * 30, 170 - Shade * 30)
END FUNCTION

SUB LoadSettings
    DIM Bytes AS STRING

    IF _FILEEXISTS("trial.dat") THEN
        'QBJS writes a TYPE correctly but can't read one that has a fixed-length
        'string, so the file is read as one string and taken apart
        OPEN "trial.dat" FOR BINARY AS #1
        Bytes = SPACE$(LOF(1))
        GET #1, , Bytes
        CLOSE #1
        IF LEN(Bytes) = 35 THEN
            Settings.ID = LEFT$(Bytes, 13)
            Settings.ColorMode = CVL(MID$(Bytes, 14, 4))
            Settings.SoundOn = -SGN(ASC(Bytes, 18))
            Settings.MusicOn = -SGN(ASC(Bytes, 19))
            Settings.HighscoreZEN = CVL(MID$(Bytes, 20, 4))
            Settings.HighscoreNORMAL = CVL(MID$(Bytes, 24, 4))
            Settings.HighscoreFLASH = CVL(MID$(Bytes, 28, 4))
            Settings.HighscoreFILL = CVL(MID$(Bytes, 32, 4))
        END IF
    END IF
    IF Settings.ID <> "CLONEDSHADES" + CHR$(7) THEN
        Settings.ID = "CLONEDSHADES" + CHR$(7)
        Settings.SoundOn = -1
        Settings.MusicOn = -1
        Settings.HighscoreZEN = 0
    END IF
END SUB

SUB SaveSettings
    OPEN "trial.dat" FOR BINARY AS #1
    PUT #1, , Settings
    CLOSE #1
END SUB
