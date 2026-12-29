'Tests for the rules of the game, src/board.bm. Run by tools/test_board.sh.
$CONSOLE:ONLY
OPTION _EXPLICIT
'$INCLUDE:'../src/types.bi'

CONST LeftKey = -1, RightKey = 1
DIM SHARED Failures AS LONG, Total AS LONG
DIM Mode AS LONG, h AS LONG, n AS LONG, f AS LONG, lost AS LONG, stray AS LONG, c AS LONG, r AS LONG

ON ERROR GOTO Failed
SetupModes

'Slide right over a stack, trying every possible frame: no block may disappear, and a
'block that has landed must stay in its column
FOR Mode = ZENMODE TO FLASHMODE
    FOR h = 1 TO 10 STEP 3
        lost = 0
        stray = 0
        FOR f = 1 TO 800 \ Modes(Mode).Speed + 20
            NewTest Mode
            FOR n = 1 TO h: Place n, 2, 4 + n MOD 2: NEXT
            Drop 1, 1, f, RightKey
            IF CountBlocks& <> h + 1 THEN lost = lost + 1
            IF Board(CurrentRow, CurrentColumn).State = False THEN stray = stray + 1
        NEXT
        Check "late slide, mode" + STR$(Mode) + ", stack" + STR$(h) + ": frames that lose a block", lost, 0
        Check "late slide, mode" + STR$(Mode) + ", stack" + STR$(h) + ": frames that lose track of it", stray, 0
    NEXT
NEXT

'A key pressed on the frame a block lands must not move it, or it wouldn't merge
lost = 0
FOR f = 1 TO 200
    NewTest NORMALMODE
    Place 1, 1, 1
    Drop 1, 1, f, RightKey
    IF Board(CurrentRow, CurrentColumn).State = False THEN lost = lost + 1
NEXT
Check "frames where a key moves a block that has landed", lost, 0

'Moving sideways stops at the walls and at other blocks
NewTest ZENMODE
StartBlock
CurrentColumn = 1
Check "left wall", MoveSideways&(LeftKey), False
Check "free column", MoveSideways&(RightKey), True
Check "in column 2", CurrentColumn, 2
CurrentColumn = 4
Check "right wall", MoveSideways&(RightKey), False
Place 12, 3, 1
Check "column in use", MoveSideways&(LeftKey), False

'A chain: 2 on 2 on 3 on 4 ends as a single darkest block
NewTest NORMALMODE
Place 1, 1, 4: Place 2, 1, 3: Place 3, 1, 2
Drop 1, 2, 0, 0
MergeAll
Check "chain leaves one block", CountBlocks&, 1
Check "chain ends at the darkest shade", Board(1, 1).Shade, 5
Check "chain score: each merge is worth more", Score, 2 + 4 + 6 * 2 + 8 * 3
StartBlock
Check "the next block starts a new chain", MergeChain, 0

'Darkest blocks don't merge
NewTest NORMALMODE
Place 1, 1, 5
Drop 1, 5, 0, 0
MergeAll
Check "darkest blocks stay apart", CountBlocks&, 2

'Two complete rows clear together and what was above comes down
NewTest NORMALMODE
FOR c = 1 TO 4: Place 1, c, 1: Place 2, c, 2: NEXT
Place 3, 2, 3
ClearAll
Check "both rows cleared", TotalLines, 2
Check "one block left", CountBlocks&, 1
Check "it came down to row 1", Board(1, 2).Shade, 3
Check "row score: the second is worth double", Score, 40 + 80

'Levels
NewTest NORMALMODE
Check "games start at level 1", Level, 1
Check "at the speed of the mode", LevelSpeed!, 5
LevelBlocks = 59
Check "59 blocks are not enough", LevelUp&, False
LevelBlocks = 60
Check "60 blocks are", LevelUp&, True
Check "level 2", Level, 2
Check "is faster", LevelSpeed! * 100, 575
Check "and needs 60 more", LevelUp&, False
LevelLines = 10
Check "or 10 rows", LevelUp&, True
Level = 100
Check "there is a top speed", LevelSpeed!, MaxSpeed
NewTest NORMALMODE
Drop 1, 1, 0, 0
FOR c = 1 TO 4: Place 1, c, 2: NEXT
ClearAll
Check "blocks count", LevelBlocks, 1
Check "rows count", LevelLines, 1
NewTest FILLMODE
LevelBlocks = 60
Check "Fill stays at the same speed", LevelUp&, False

'Top-out, and the exception for a matching block
NewTest NORMALMODE
FOR r = 1 TO 11: Place r, 1, 4 + r MOD 2: NEXT
Drop 1, 1, 0, 0
Check "column topped out", GameOver, True
NewTest NORMALMODE
FOR r = 1 TO 10: Place r, 1, 4 + r MOD 2: NEXT
Place 11, 1, 1
Drop 1, 1, 0, 0
Check "matching block at the top is not game over", GameOver, False
MergeAll
Check "and it merges", Board(11, 1).Shade, 2

'Fill mode scoring and its current end rule
NewTest FILLMODE
FOR n = 1 TO 12: Drop 1, 1 + n MOD 2, 0, 0: MergeAll: NEXT
Check "fill: one full column ends the game", GameOver, True
Check "fill: 12 blocks score", Score, 60
NewTest FILLMODE
Score = 50
Place 1, 1, 1
Drop 1, 1, 0, 0
MergeAll
Check "fill: a merge costs points", Score, 50 + 5 - 7
NewTest FILLMODE
Score = 50
Place 1, 1, 2: Place 2, 1, 1
Drop 1, 1, 0, 0
MergeAll
Check "fill: a chain costs no more than its merges", Score, 50 + 5 - 7 - 9

Score = 3
ScoreLine
Check "fill: the score never goes below zero", Score, 0

NewTest FILLMODE
FOR r = 1 TO 12: Place r, 2, 1: NEXT
Check "fill: cells filled", FilledCells&, 12
Check "fill: bonus", FillBonus&, 120
NewTest ZENMODE
Place 1, 1, 1
Check "no bonus in the other modes", FillBonus&, 0

'Rows
Check "row 1", RowAt&(735), 1
Check "row 12", RowAt&(-48), 12
Check "between rows 1 and 2", RowAt&(671), 1
NewTest ZENMODE
FOR r = 1 TO 10: Place r, 3, 1: NEXT
Check "10 blocks are no danger", BoardInDanger&, False
Place 11, 3, 1
Check "11 blocks are", BoardInDanger&, True

PRINT Total - Failures; "of"; Total; "passed"
IF Failures THEN SYSTEM 1
SYSTEM

Failed:
PRINT "Runtime error"; ERR; "line"; _ERRORLINE; _INCLERRORFILE$; _INCLERRORLINE
SYSTEM 1

SUB NewTest (Mode AS LONG)
    GameMode = Mode
    ResetGame
END SUB

SUB Place (Row AS LONG, Col AS LONG, Sh AS LONG)
    Board(Row, Col).State = True
    Board(Row, Col).Shade = Sh
END SUB

'Drops one block, moving it sideways after frame KeyFrame (0 = never)
SUB Drop (Col AS LONG, Sh AS LONG, KeyFrame AS LONG, Direction AS LONG)
    DIM Frame AS LONG, Result AS LONG, Moved AS LONG

    StartBlock
    CurrentColumn = Col
    CurrentShade = Sh
    DO
        Frame = Frame + 1
        Result = StepBlock&(Modes(GameMode).Speed)
        IF Frame = KeyFrame THEN Moved = MoveSideways&(Direction)
    LOOP WHILE Result = BLOCKFALLING
    GameOver = (Result = BLOCKTOPPEDOUT)
END SUB

SUB MergeAll
    DO WHILE CanMerge&
        ScoreMerge
        MergeDown
    LOOP
END SUB

SUB ClearAll
    DO WHILE FullLine& > 0
        ScoreLine
        RemoveLine FullLine&
    LOOP
END SUB

FUNCTION CountBlocks&
    DIM r AS LONG, c AS LONG, n AS LONG
    FOR r = 1 TO Rows
        FOR c = 1 TO Columns
            IF Board(r, c).State THEN n = n + 1
        NEXT
    NEXT
    CountBlocks& = n
END FUNCTION

SUB Check (What AS STRING, Got AS LONG, Expected AS LONG)
    Total = Total + 1
    IF Got <> Expected THEN
        Failures = Failures + 1
        PRINT "FAIL  "; What; ": got"; Got; ", expected"; Expected
    END IF
END SUB

'$INCLUDE:'../src/board.bm'
'$INCLUDE:'../src/modes.bm'
