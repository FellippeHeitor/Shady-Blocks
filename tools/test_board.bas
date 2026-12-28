'Rules tests for shades.bas. Not run directly: tools/test_board.sh joins this file
'with the game's declarations and routines, swapping keyboard, mouse, frame limiter
'and screen updates for test versions. "'@GAME DECLARATIONS" marks where they go.
$CONSOLE:ONLY
'@GAME DECLARATIONS
DIM SHARED TestFrame AS LONG, TestKeyFrame AS LONG, TestKeyCode AS STRING
DIM SHARED Failures AS LONG, Total AS LONG
DIM t AS LONG, h AS LONG, n AS LONG, f AS LONG, lost AS LONG, c AS LONG, r AS LONG
DIM Speeds(1 TO 3) AS LONG, g AS LONG

ON ERROR GOTO Failed
GameScreen = _NEWIMAGE(600, 800, 32)
OverlayGraphics = _NEWIMAGE(150, 200, 32)
InfoScreen = _NEWIMAGE(300, 400, 32)
MainScreen = _NEWIMAGE(600, 800, 32)
_DEST GameScreen
BackgroundColor = _RGB32(170, 170, 170)
AlertTimer = _FREETIMER
RESTORE BlockPositions
FOR t = 1 TO 4: READ BlockPos(t): NEXT
RESTORE RowCoordinates
FOR t = 1 TO 12: READ BlockRows(t): NEXT
Settings.ColorMode = 1
SelectGlobalShade
Speeds(1) = ZENINCREMENT: Speeds(2) = NORMALINCREMENT: Speeds(3) = FLASHINCREMENT

'Slide right over a stack, trying every possible frame: no block may disappear
FOR t = 1 TO 3
    FOR h = 1 TO 10 STEP 3
        'Groups 1 to 4 are Zen, one stack height each; group 5 is Normal and Flash
        IF t = 1 THEN g = (h + 2) \ 3 ELSE g = 5
        IF g <> VAL(COMMAND$(1)) THEN _CONTINUE
        lost = 0
        FOR f = 1 TO 800 \ Speeds(t) + 20
            NewTest t
            FOR n = 1 TO h: Place n, 2, 4 + n MOD 2: NEXT
            Drop 1, 1, f, CHR$(0) + CHR$(77)
            IF CountBlocks <> h + 1 THEN lost = lost + 1
        NEXT
        Check "late slide, speed" + STR$(Speeds(t)) + ", stack" + STR$(h) + ": frames that lose a block", lost, 0
    NEXT
NEXT

IF VAL(COMMAND$(1)) <> 6 THEN GOTO Finish 'group 6 is everything below

'A key pressed on the frame a block lands must not move it, or it wouldn't merge
lost = 0
FOR f = 1 TO 200
    NewTest 2
    Place 1, 1, 1
    Drop 1, 1, f, CHR$(0) + CHR$(77)
    IF Board(CurrentRow, CurrentColumn).State = False THEN lost = lost + 1
NEXT
Check "frames where a key moves a block that has landed", lost, 0

'A chain: 2 on 2 on 3 on 4 ends as a single darkest block
NewTest 2
Place 1, 1, 4: Place 2, 1, 3: Place 3, 1, 2
Drop 1, 2, 0, ""
CheckMerge
Check "chain leaves one block", CountBlocks, 1
Check "chain ends at the darkest shade", Board(1, 1).Shade, 5
Check "chain score", Score, 2 + 4 + 6 + 8

'Darkest blocks don't merge
NewTest 2
Place 1, 1, 5
Drop 1, 5, 0, ""
CheckMerge
Check "darkest blocks stay apart", CountBlocks, 2

'Two complete rows clear together and what was above comes down
NewTest 2
FOR c = 1 TO 4: Place 1, c, 1: Place 2, c, 2: NEXT
Place 3, 2, 3
CheckConnectedLines
Check "both rows cleared", TotalLines, 2
Check "one block left", CountBlocks, 1
Check "it came down to row 1", Board(1, 2).Shade, 3
Check "row score", Score, 80

'Top-out, and the exception for a matching block
NewTest 2
FOR r = 1 TO 11: Place r, 1, 4 + r MOD 2: NEXT
Drop 1, 1, 0, ""
Check "column topped out", GameOver, True
NewTest 2
FOR r = 1 TO 10: Place r, 1, 4 + r MOD 2: NEXT
Place 11, 1, 1
Drop 1, 1, 0, ""
Check "matching block at the top is not game over", GameOver, False
CheckMerge
Check "and it merges", Board(11, 1).Shade, 2

'Fill mode scoring and its current end rule
NewTest 4
FOR n = 1 TO 12: Drop 1, 1 + n MOD 2, 0, "": CheckMerge: NEXT
Check "fill: one full column ends the game", GameOver, True
Check "fill: 12 blocks score", Score, 60
NewTest 4
Score = 50
Place 1, 1, 1
Drop 1, 1, 0, ""
CheckMerge
Check "fill: a merge costs points", Score, 50 + 5 - 7

'The menu demo must never leave GameOver set
NewTest 1
DemoMode = True: BlockPut = True
FOR n = 1 TO 200000
    IF BlockPut THEN
        GenerateNewBlock: BlockPut = False
    ELSE
        MoveBlock
    END IF
    IF GameOver THEN EXIT FOR
NEXT
Check "idle menu leaves no game over", GameOver, False
DemoMode = False

Finish:
_DEST _CONSOLE
PRINT Total - Failures; "of"; Total; "passed"
IF Failures THEN SYSTEM 1
SYSTEM

Failed:
_DEST _CONSOLE
PRINT "Runtime error"; ERR; "line"; _ERRORLINE
SYSTEM 1

'@GAME DATA

SUB NewTest (Mode AS LONG)
    ERASE Board: NextShade = 1
    GameMode = Mode
    InitialIncrement = ZENINCREMENT
    IF Mode = NORMALMODE THEN InitialIncrement = NORMALINCREMENT
    IF Mode = FLASHMODE THEN InitialIncrement = FLASHINCREMENT
    Score = 0: TotalLines = 0: TotalMerges = 0
    GameOver = False: GameEnded = False: DemoMode = False: InDanger = False
    TestKeyFrame = 0
END SUB

SUB Place (Row AS LONG, Col AS LONG, Sh AS LONG)
    Board(Row, Col).State = True
    Board(Row, Col).Shade = Sh
END SUB

'Drops one block, pressing Code$ on frame KeyFrame (0 = never)
SUB Drop (Col AS LONG, Sh AS LONG, KeyFrame AS LONG, Code AS STRING)
    TestKeyFrame = 0
    GenerateNewBlock
    CurrentColumn = Col: CurrentShade = Sh
    TestFrame = 0: TestKeyFrame = KeyFrame: TestKeyCode = Code
    MoveBlock
    TestKeyFrame = 0
END SUB

FUNCTION TestKey$
    TestFrame = TestFrame + 1
    IF TestKeyFrame > 0 AND TestFrame = TestKeyFrame THEN TestKey$ = TestKeyCode
END FUNCTION

FUNCTION CountBlocks
    DIM r AS LONG, c AS LONG, n AS LONG
    FOR r = 1 TO 12: FOR c = 1 TO 4
            IF Board(r, c).State THEN n = n + 1
    NEXT: NEXT
    CountBlocks = n
END FUNCTION

SUB Check (What AS STRING, Got AS LONG, Expected AS LONG)
    Total = Total + 1
    IF Got <> Expected THEN
        Failures = Failures + 1
        _DEST _CONSOLE
        PRINT "FAIL  "; What; ": got"; Got; ", expected"; Expected
        _DEST GameScreen
    END IF
END SUB

'@GAME ROUTINES
