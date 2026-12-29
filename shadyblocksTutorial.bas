'How Shady Blocks is made: a step-by-step, animated tour of shadyblocks.bas and src/
'
'First the rules of the game are built piece by piece, with plain numbers. Then the same
'numbers become a city at sunset.
'
'What moves on the stage is the game itself: the files in src/ are included below, all but
'settings.bm, so the tutorial can't touch the highscores. The code on the right side of the
'window comes from there too. The lines that the lessons show are copied in
'tutorial/excerpts.bm. After changing the game, use -check to see what is out of date and
'-excerpts to write that file again.
'
'Keys: Left and Right change the step, C opens the contents, M turns the sound on or off, and
'A, D and S play where the lesson allows it.
'
'Options (not in the browser):
'    -step 12          start at step 12
'    -tour 8           go to the next step by itself every 8 seconds
'    -check file.txt   write to a file whatever doesn't fit, can't be found in the game's code
'                      or is out of date, and quit. Run it from the repository's folder.
'    -shots folder     save three pictures of each step, and quit after the last one
'    -last 20          which one is the last for -shots
'    -excerpts         write tutorial/excerpts.bm again, and quit. Also from that folder.
'
OPTION _EXPLICIT

'Source layout:
'  shadyblocksTutorial.bas   this file: variables, startup and main loop
'  tutorial/lessons.bm       what each step says, and the code it shows
'  tutorial/engine.bm        window, panels, input, and tools for drawing on the stage
'  tutorial/rules.bm         what moves on the stage in part 1
'  tutorial/looks.bm         and in part 2
'  tutorial/excerpts.bm      lines of the game, written by -excerpts

'$INCLUDE:'src/types.bi'

'Window: the stage where everything moves, with the text below it and the code at the right
CONST WinW = 1440, WinH = 800
CONST StageW = 860, StageH = 540, StageTop = 44
CONST TextTop = 584, FootTop = 752
CONST CodeLeft = 860, CodeW = 580

'Lessons ----------------------------------------------------------------
TYPE LessonType
    Chapter AS LONG
    Visual AS LONG
    Phase AS LONG
    FirstCode AS LONG
    LastCode AS LONG
END TYPE
CONST CODEHEAD = 1, CODEGAME = 2, CODEIDEA = 3
DIM SHARED Lesson(1 TO 100) AS LessonType, TotalSteps AS LONG
DIM SHARED LessonTitle(1 TO 100) AS STRING, LessonText(1 TO 100) AS STRING, LessonMarks(1 TO 100) AS STRING
DIM SHARED ChapterTitle(1 TO 40) AS STRING, ChapterStart(1 TO 40) AS LONG, TotalChapters AS LONG
DIM SHARED LooksChapter AS LONG 'the first one of part 2
DIM SHARED CodeText(1 TO 2500) AS STRING, CodeKind(1 TO 2500) AS LONG, TotalCode AS LONG
DIM SHARED SourceText(1 TO 4000) AS STRING, SourceFile(1 TO 4000) AS STRING
DIM SHARED SourceNumber(1 TO 4000) AS LONG, SourceUsed(1 TO 4000) AS LONG
DIM SHARED TotalSource AS LONG, NextSourceFile AS STRING, NextSourceNumber AS LONG
DIM SHARED Problems AS STRING
DIM SHARED Current AS LONG, T AS LONG 'frames since the step started
DIM SHARED ActiveMarks AS STRING, InComment AS LONG, Keywords AS STRING
DIM SHARED PanelDirty AS LONG, ShowContents AS LONG

'What each step shows
CONST VGAME = 1, VLOOP = 2, VTICKS = 3, VSTATES = 4, VTABLE = 5, VFALL = 6, VMOVE = 7, VMERGE = 8
CONST VROWS = 9, VPOINTS = 10, VDANGER = 11
CONST VCANVAS = 12, VTHEME = 13, VROUND = 14, VBLOCK = 15, VSKY = 16, VLAYERS = 17, VMOTION = 18
CONST VSPARKS = 19, VINFO = 20, VSOUND = 21, VPLAY = 22

'Input --------------------------------------------------------------------
DIM SHARED PointX AS SINGLE, PointY AS SINGLE 'the mouse, on the stage
DIM SHARED IsDown AS LONG, Clicked AS LONG, OnStage AS LONG, KeyCode AS LONG, HoverButton AS LONG
DIM SHARED SliderGrab AS LONG, SliderTouched(1 TO 10) AS LONG
DIM SHARED Hint AS STRING, LastHint AS STRING

'Looks --------------------------------------------------------------------
DIM SHARED Stage AS LONG, Scratch AS LONG, SolidTexture AS LONG
DIM SHARED CodeFont AS LONG, UiFonts(1 TO 5) AS LONG
CONST HUGETEXT = 1, TITLETEXT = 2, BODYTEXT = 3, LABELTEXT = 4, TINYTEXT = 5
CONST cBack = &HFF14121E~&, cPanel = &HFF1B1928~&, cCode = &HFF110F19~&, cLine = &HFF37334D~&
CONST cText = &HFFECEAF6~&, cDim = &HFFA29EBC~&, cOrange = &HFFFF965C~&, cBlue = &HFF6EB4FF~&
CONST cGreen = &HFF69D85E~&, cPink = &HFFFF6E8C~&, cYellow = &HFFFFEC96~&, cWhite = &HFFFFFFFF~&

'The game draws on a picture of its own, MainScreen, that is then put on the stage. There
'are two: the whole canvas, and a closer look at the lower part of the board.
CONST ALLVIEW = 1, CLOSEVIEW = 2
DIM SHARED ViewNow AS LONG, ViewZoom AS SINGLE, ViewFonts(1 TO 2, 1 TO 6) AS LONG
DIM SHARED ViewLeft AS SINGLE, ViewTop AS SINGLE 'where the canvas starts on the stage
'What DrawGame draws
CONST LSKY = 1, LPANEL = 2, LBLOCKS = 4, LSTRIP = 8, LINFO = 16, LEFFECTS = 32, LCOVERS = 64
CONST LBOARD = 39, LALL = 127

'Automatic player ---------------------------------------------------------
DIM SHARED UserPlaying AS LONG 'frames until the computer plays again
DIM SHARED PilotTurn AS LONG, PilotColumn AS LONG, PilotWait AS LONG
'A turn played for a lesson: see PlayTurn
DIM SHARED TurnWait AS LONG, TurnCount AS LONG

DIM SHARED AllThemes(1 TO 5, 1 TO 10) AS _UNSIGNED LONG
DIM SHARED SoundsLoaded AS LONG, WantedSound AS LONG

DIM i AS LONG, StartAt AS LONG, TourSeconds AS SINGLE, CheckFile AS STRING, WriteAgain AS LONG
DIM ShotsFolder AS STRING, LastShot AS LONG

$IF JAVASCRIPT THEN
    // The game paints the page around it, which here belongs to the lessons
    window.ShadesPlatform = { paintPage: function () {}, cover: function () {}, paintCovers: function () {} };
$END IF

RANDOMIZE TIMER
SCREEN _NEWIMAGE(WinW, WinH, 32)
_TITLE "How Shady Blocks is made"
Stage = _NEWIMAGE(StageW, StageH, 32)
Scratch = _NEWIMAGE(400, StageH, 32)
SolidTexture = _NEWIMAGE(1, 1, 32)
$IF WIN OR MAC OR LINUX THEN
    _DONTBLEND SolidTexture
$END IF
LoadFonts
ReadThemes
SetupModes
Settings.SoundOn = False
Settings.MusicOn = False
StartTime = Seconds#

StartAt = 1
$IF WIN OR MAC OR LINUX THEN
    FOR i = 1 TO _COMMANDCOUNT
        SELECT CASE LCASE$(COMMAND$(i))
            CASE "-step": StartAt = VAL(COMMAND$(i + 1))
            CASE "-tour": TourSeconds = VAL(COMMAND$(i + 1))
            CASE "-check": CheckFile = COMMAND$(i + 1)
            CASE "-shots": ShotsFolder = COMMAND$(i + 1)
            CASE "-last": LastShot = VAL(COMMAND$(i + 1))
            CASE "-excerpts": WriteAgain = True
        END SELECT
    NEXT i
    IF LEN(CheckFile) > 0 OR WriteAgain <> 0 THEN CHDIR _STARTDIR$
$END IF

IF WriteAgain THEN
    LoadSource
    DefineSteps
    WriteExcerpts
    SYSTEM
END IF
DefineExcerpts
DefineSteps
IF LEN(CheckFile) > 0 THEN
    CheckLessons CheckFile
    SYSTEM
END IF

IF StartAt < 1 THEN StartAt = 1
IF StartAt > TotalSteps THEN StartAt = TotalSteps
GoToStep StartAt

DO
    ReadInput
    IF TourSeconds > 0 AND T > TourSeconds * 60 THEN GoToStep Current MOD TotalSteps + 1
    Hint = ""

    _DEST Stage
    Zoom = 1
    LINE (0, 0)-(StageW, StageH), cBack, BF
    IF ShowContents THEN DrawContents ELSE DrawVisual Lesson(Current).Visual, Lesson(Current).Phase
    IF Hint <> LastHint THEN PanelDirty = True
    LastHint = Hint

    _DEST 0
    IF PanelDirty THEN DrawPanels
    _PUTIMAGE (0, StageTop), Stage, 0
    $IF WIN OR MAC OR LINUX THEN
        IF LEN(ShotsFolder) > 0 THEN
            IF T = 90 OR T = 200 OR T = 330 THEN _SAVEIMAGE ShotsFolder + "/" + RIGHT$("0" + TRIM$(Current), 2) + "-" + TRIM$(T) + ".png", 0
            IF T > 330 THEN
                IF Current = TotalSteps OR Current = LastShot THEN SYSTEM
                GoToStep Current + 1
                T = -1
            END IF
        END IF
    $END IF
    T = T + 1
    _DISPLAY
    NextFrame
LOOP

'Colors of each theme, as in shadyblocks.bas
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

'$INCLUDE:'tutorial/lessons.bm'
'$INCLUDE:'tutorial/engine.bm'
'$INCLUDE:'tutorial/rules.bm'
'$INCLUDE:'tutorial/looks.bm'
'$INCLUDE:'tutorial/excerpts.bm'

'The game
'$INCLUDE:'src/board.bm'
'$INCLUDE:'src/modes.bm'
'$INCLUDE:'src/states.bm'
'$INCLUDE:'src/render.bm'
'$INCLUDE:'src/look.bm'
'$INCLUDE:'src/effects.bm'
'$INCLUDE:'src/audio.bm'
'$INCLUDE:'src/input.bm'
