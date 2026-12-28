'Language checks for 2.0. Runs in QB64pe and in QBJS, and writes what it finds to
'probe.txt, so the two can be compared line by line. trial/check.js runs both.
$CONSOLE:ONLY
OPTION _EXPLICIT
TYPE Cell
    Shade AS LONG
    Y AS SINGLE
END TYPE
TYPE SettingsFile
    ID AS STRING * 13
    ColorMode AS LONG
    SoundOn AS _BYTE
    MusicOn AS _BYTE
    HighscoreZEN AS LONG
    HighscoreNORMAL AS LONG
    HighscoreFLASH AS LONG
    HighscoreFILL AS LONG
END TYPE
DIM SHARED Board(1 TO 4, 1 TO 12) AS Cell
DIM a AS Cell, b AS Cell, n AS LONG, Flag AS LONG, s AS STRING, S1 AS SettingsFile, S2 AS SettingsFile
DIM Bytes AS _BYTE, i AS LONG, Wide AS _INTEGER64

OPEN "probe.txt" FOR OUTPUT AS #1
Flag = (3 > 2)
PRINT #1, "comparison value:"; Flag
IF NOT (3 > 2) THEN s = "wrong" ELSE s = "right"
PRINT #1, "NOT comparison: "; s
Flag = (3 > 2)
IF NOT Flag THEN s = "wrong" ELSE s = "right"
PRINT #1, "NOT variable: "; s
n = 5: AddOne n
PRINT #1, "SUB changes argument:"; n
a.Shade = 1: b = a: b.Shade = 2
PRINT #1, "TYPE copy:"; a.Shade; b.Shade
Board(1, 1).Shade = 3: Board(2, 1) = Board(1, 1): Board(2, 1).Shade = 4
PRINT #1, "TYPE copy in array:"; Board(1, 1).Shade; Board(2, 1).Shade
Darken Board(1, 1)
PRINT #1, "SUB changes TYPE argument:"; Board(1, 1).Shade
n = 7 / 2: PRINT #1, "LONG = 7 / 2:"; n
n = 5 / 2: PRINT #1, "LONG = 5 / 2:"; n
PRINT #1, "integer division:"; 17 \ 5; -7 \ 2; -7 MOD 3
Bytes = 200: PRINT #1, "_BYTE overflow:"; Bytes
PRINT #1, "bits:"; (6 AND 3); (6 OR 1); (6 XOR 3)
s = "ABCDEF": MID$(s, 2, 2) = "xy": PRINT #1, "MID$ statement: "; s
n = 0: FOR i = 1 TO 3: n = n + StaticCount: NEXT: PRINT #1, "STATIC:"; n
PRINT #1, "function result, SELECT CASE: "; Name$(2); Name$(9)
S1.ID = "CLONEDSHADES" + CHR$(7): S1.SoundOn = -1: S1.HighscoreZEN = 1234: S1.HighscoreFILL = -56
OPEN "probe.dat" FOR BINARY AS #2: PUT #2, , S1: CLOSE #2
OPEN "probe.dat" FOR BINARY AS #2: GET #2, , S2: PRINT #1, "file length:"; LOF(2): CLOSE #2
PRINT #1, "file values:"; S2.SoundOn; S2.HighscoreZEN; S2.HighscoreFILL; LEN(S2.ID)
IF S2.ID = "CLONEDSHADES" + CHR$(7) THEN PRINT #1, "file ID: right" ELSE PRINT #1, "file ID: wrong"
CLOSE #1
SYSTEM

SUB AddOne (x AS LONG)
    x = x + 1
END SUB

SUB Darken (c AS Cell)
    c.Shade = c.Shade + 1
END SUB

FUNCTION StaticCount
    STATIC Calls AS LONG
    Calls = Calls + 1
    StaticCount = Calls
END FUNCTION

FUNCTION Name$ (n AS LONG)
    SELECT CASE n
        CASE 1: Name$ = "one"
        CASE 2 TO 4: Name$ = "few"
        CASE ELSE: Name$ = "many"
    END SELECT
END FUNCTION
