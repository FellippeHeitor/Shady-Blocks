#!/usr/bin/env python3
"""Checks that the game still plays exactly like an earlier version.

Usage: tools/compare.py path/to/qb64pe [--ref commit] [--seeds 12] [--frames 4500]

Builds both versions as console programs with the clock, keyboard, sounds and random
numbers replaced by predictable ones, plays the same games in both, and compares score,
board and sounds frame by frame, and the saved file at the end. The mouse is left out,
and so are the pictures: the two versions look nothing alike.

The earlier version's games are kept in the temporary folder and used again while nothing
that affects them has changed. --fresh plays them again.
"""
import argparse, hashlib, os, pickle, re, shutil, subprocess, sys, tempfile
from concurrent.futures import ThreadPoolExecutor
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

# The version to compare with. 3fe2d5b plays exactly like 1.1, but for the differences listed
# in this file at that commit.
REFERENCE = "3fe2d5b"

# Intended differences from it, applied to its source so that the rest can be compared
FIXES = [
    # Exactly one frame is drawn for each step of anything, waiting included
    ("        PrintCentered _HEIGHT \\ 2 - _FONTHEIGHT \\ 2 + _FONTHEIGHT, Text, Shade&(5)\n        UpdateScreen\n", "        PrintCentered _HEIGHT \\ 2 - _FONTHEIGHT \\ 2 + _FONTHEIGHT, Text, Shade&(5)\n"),
    ("        _DELAY .5\n", "        DIM TestWait AS LONG\n        FOR TestWait = 1 TO 15\n            _LIMIT 30\n            UpdateScreen\n        NEXT\n"),
    ("    IF Result <> BLOCKFALLING AND CurrentRow = Rows THEN\n        'A column is full: start over with an empty board\n        ERASE Board\n        EXIT SUB\n    END IF\n    UpdateScreen\n", "    IF Result <> BLOCKFALLING AND CurrentRow = Rows THEN ERASE Board\n"),
    ("    _PUTIMAGE , GameScreen\n    _PUTIMAGE , OverlayGraphics\n    _DISPLAY\n    _DEST GameScreen\n", "    _DEST GameScreen\n"),
    ("        _LIMIT 30\n        k = INKEY$\n", "        _LIMIT 60\n        _PUTIMAGE , GameScreen, MainScreen\n        _PUTIMAGE , OverlayGraphics, MainScreen\n        _DISPLAY\n        k = INKEY$\n"),
    # The menu is drawn in every frame, so its colors and its tip are always up to date
    ("        IF Choice <> DrawnChoice THEN\n            DrawMenu Choice, MaxChoice, Choices(), Info()\n            UpdateScreen\n            DrawnChoice = Choice\n        END IF\n", "        DrawMenu Choice, MaxChoice, Choices(), Info()\n"),
    ("THEN MenuTip = Tips(Choice)\n", "THEN MenuTip = Tips(Choice)\n        UpdateScreen\n"),
    # The blocks behind the menus carry on when another menu opens
    ("        ERASE Board\n        BlockPut = True\n", "        IF TestMenuOpen = 0 THEN ERASE Board: BlockPut = True\n        TestMenuOpen = 1\n"),
    ("    GameMode = Mode\n", "    GameMode = Mode\n    TestMenuOpen = 0\n"),
    ("DIM SHARED BarFrames AS LONG", "DIM SHARED TestMenuOpen AS LONG, BarFrames AS LONG"),
    # The random numbers start before the intro, and it goes straight to the menu
    ("LoadSounds\nPlayIntro\n\nNextShade = RandomInt&(3)\n", "RANDOMIZE TIMER\nLoadSounds\nNextShade = RandomInt&(3)\nPlayIntro\n"),
    ("_DEST GameScreen\nUpdateScreen\n\nRANDOMIZE TIMER\n", "_DEST GameScreen\n"),
    # Fill mode ends with a bonus for each filled cell
    ("        KeepHighscore GameMode, Score\n", "        IF Modes(GameMode).AvoidMerges THEN Score = Score + 10 * TestFilled&\n        KeepHighscore GameMode, Score\n"),
    ("SUB PauseGame\n", "FUNCTION TestFilled&\n    DIM r AS LONG, c AS LONG, n AS LONG\n    FOR r = 1 TO 12: FOR c = 1 TO 4: n = n - (Board(r, c).State <> 0): NEXT: NEXT\n    TestFilled& = n\nEND FUNCTION\n\nSUB PauseGame\n"),
    # Resume is the first choice of the pause menu. There, it is the second.
    ("Menu&(1, 2, Choices(), Info(), Tips()) = 1 THEN GameEnded", "Menu&(2, 2, Choices(), Info(), Tips()) = 1 THEN GameEnded"),
    # Quitting is over at once
    ("        DropBlock\n", "        DropBlock\n        IF GameEnded THEN EXIT DO\n"),
]

# The sounds were all replaced. Each new one has to play when the old one did.
SOUNDS = {"line": "row", "whistle": "appear", "alarm": "danger", "shock": "mistake", "water1": "merge1", "water2": "merge2",
    "water3": "merge3", "water4": "merge4", "Water_Prelude": "Double_Drift", "Upbeat_Forever": "Perigrine_Grandeur", "quick": "Monkoto"}
ADDED = {"tick", "choose"} # the old menus were silent

def same_names(trace):
    """The trace with only the names of the sounds, as they are called now"""
    out = []
    for line in trace:
        if line[:1] != " ":
            what, file = line.split()[:2]
            name = os.path.splitext(os.path.basename(file))[0]
            if name in ADDED: continue
            line = what + " " + SOUNDS.get(name, name)
        out.append(line)
    return out

# The rules that are new in 2.0, switched off so that the rest can be compared. They are
# tested by test_board.bas.
NEW_RULES = [
    ("Times& = Links", "Times& = 1"), # chains
    ("    Level = Level + 1\n    LevelUp& = True\n", ""),
]

def old_file(data):
    """shades.dat as it was before 2.0, with the new highscores in the place of the old ones"""
    return data[:19] + data[35:51] if len(data) == 51 else data

TRACE = r'''
SUB TraceFrame
    DIM p AS LONG, r AS LONG, c AS LONG, s AS STRING
    TestFrame = TestFrame + 1
    TestIdle = 0
    @STEP
    IF TestFrame > 1 THEN TestClock = TestClock + TestStep
    FOR r = 12 TO 1 STEP -1
        FOR c = 1 TO 4
            IF Board(r, c).State THEN s = s + CHR$(48 + Board(r, c).Shade) ELSE s = s + "."
        NEXT
    NEXT
    PRINT #99, TestFrame; Score; TotalMerges; TotalLines; s
    IF TestFrame >= VAL(COMMAND$(2)) THEN CLOSE #99: SYSTEM
    TestRnd = (TestRnd * 1103515245 + 12345) AND 2147483647
    r = (TestRnd \ 65536) MOD 1000
    IF @PLAYING AND TestFrame MOD 400 = 0 THEN
        'Real rows are hard to complete: make one out of whatever is at the bottom
        IF Board(1, 1).State AND Board(1, 2).State AND Board(1, 3).State AND Board(1, 4).State THEN
            FOR c = 1 TO 4: Board(1, c).Shade = 5: NEXT
        END IF
    END IF
    IF @PLAYING THEN
        'Mostly looks for a block of the same shade to land on, as people do
        c = CurrentColumn
        FOR p = 1 TO 4
            IF TestTop(p) = CurrentShade AND TestTop(c) <> CurrentShade THEN c = p
        NEXT
        IF VAL(COMMAND$(1)) MOD 3 = 0 THEN
            'Every third player is reckless, and loses
            r = r + 1000
            IF r < 1150 THEN TestKey = CHR$(0) + CHR$(80)
        END IF
        SELECT CASE r
            CASE 0 TO 199
                IF c < CurrentColumn THEN TestKey = CHR$(0) + CHR$(75)
                IF c > CurrentColumn THEN TestKey = CHR$(0) + CHR$(77)
                IF c = CurrentColumn AND r < 80 THEN TestKey = CHR$(0) + CHR$(80)
            CASE 200 TO 219: TestKey = CHR$(0) + CHR$(75)
            CASE 220 TO 239: TestKey = CHR$(0) + CHR$(77)
            CASE 240: TestKey = CHR$(27)
        END SELECT
    ELSE
        SELECT CASE r
            CASE 0 TO 39: TestKey = CHR$(0) + CHR$(80)
            CASE 40 TO 44: TestKey = CHR$(0) + CHR$(72)
            CASE 50 TO 109: TestKey = CHR$(13)
        END SELECT
    END IF
END SUB

FUNCTION TestTop& (Col AS LONG)
    'The shade on top of a column
    DIM r AS LONG
    FOR r = 1 TO 12
        IF Board(r, Col).State THEN TestTop& = Board(r, Col).Shade
    NEXT
END FUNCTION

FUNCTION TestInkey$
    TestIdle = TestIdle + 1
    IF TestIdle > 50 THEN TestIdle = 0: TestKey = CHR$(13) 'waiting without drawing, as the end screen does
    TestInkey$ = TestKey
    TestKey = ""
END FUNCTION

FUNCTION TestOpen& (f AS STRING)
    TestSounds = TestSounds + 1
    TestName(TestSounds) = f
    TestVolume(TestSounds) = 1
    TestOpen& = TestSounds
END FUNCTION

SUB TestPlay (h AS LONG)
    PRINT #99, "play "; TestName(h); TestVolume(h)
END SUB

SUB TestVol (h AS LONG, v AS SINGLE)
    TestVolume(h) = v
END SUB

SUB TestLoop (h AS LONG)
    TestPlaying(h) = -1
    PRINT #99, "loop "; TestName(h); TestVolume(h)
END SUB

SUB TestStop (h AS LONG)
    IF TestPlaying(h) THEN PRINT #99, "stop "; TestName(h)
    TestPlaying(h) = 0
END SUB
'''

def expand(read, name):
    """The program with its $INCLUDE files in place"""
    text = read(name).replace("\r\n", "\n")
    return re.sub(r"^\s*'\$INCLUDE:\s*'(.+?)'.*$", lambda m: expand(read, os.path.normpath(os.path.join(os.path.dirname(name), m.group(1)))), text, flags=re.M | re.I)

def testable(text):
    def swap(pattern, new, text, least=1):
        text, n = re.subn(pattern, new, text)
        if n < least: sys.exit("compare.py: nothing matches " + pattern)
        return text
    text = swap(r"\$EXEICON.*", "$CONSOLE:ONLY", text)
    text = swap(r"(?m)^OPTION _EXPLICIT$", "OPTION _EXPLICIT\n_DEST _CONSOLE\nDIM SHARED TestFrame AS LONG, TestIdle AS LONG, TestClock AS DOUBLE, TestStep AS DOUBLE, TestKey AS STRING, TestRnd AS _INTEGER64, TestSounds AS LONG\n"
        "DIM SHARED TestName(1 TO 50) AS STRING, TestVolume(1 TO 50) AS SINGLE, TestPlaying(1 TO 50) AS LONG\n"
        'OPEN "trace.txt" FOR OUTPUT AS #99\nTestRnd = VAL(COMMAND$(1)) * 7919', text)
    text = swap(r"(?m)^\s*(SCREEN MainScreen|_TITLE .*)$", "", text, 2)
    text = swap(r"RANDOMIZE TIMER", "RANDOMIZE VAL(COMMAND$(1))", text)
    text = re.sub(r"ON TIMER\(.*", "", text)
    text = re.sub(r"\bTIMER\(\w+\) (ON|OFF|FREE)", "TestClock = TestClock", text)
    text = re.sub(r"\bTIMER\(\.001\)", "TestClock", text)
    text = re.sub(r"(?<![\w.])TIMER\b(?!\()", "TestClock", text)
    text = swap(r"\b_LIMIT ([\w.()]+)", r"TestStep = 1 / \1", text)
    text = swap(r"(?m)\b_DISPLAY\b", "TraceFrame", text)
    text = swap(r"INKEY\$", "TestInkey$", text)
    text = swap(r"\b_KEYCLEAR\b", 'TestKey = ""', text)
    text = swap(r"\b_MOUSEINPUT\b", "0", text)
    text = swap(r"\b_MOUSE(X|Y|BUTTON\(1\))", "0", text)
    text = swap(r"_SNDOPEN\((.*), \"[A-Z,]+\"\)", r"TestOpen&(\1)", text)
    for a, b in (("PLAYCOPY", "Play"), ("VOL", "Vol"), ("LOOP", "Loop"), ("STOP", "Stop")):
        text = swap(r"\b_SND" + a + r"\b", "Test" + b, text)
    text = re.sub(r"\b_(ICON \w+|SCREENMOVE _MIDDLE)", "TestClock = TestClock", text)
    one_loop = "SUB Advance" in text # animations are counted in ticks of the clock
    trace = TRACE.replace("@STEP", "TestStep = TickTime#" if one_loop else "")
    return text + trace.replace("@PLAYING", "InGame AND State <> INMENU" if one_loop else "InGame AND NOT InMenu")

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("qb64pe"); ap.add_argument("--ref", default=REFERENCE); ap.add_argument("--seeds", type=int, default=12)
    ap.add_argument("--frames", type=int, default=4500); ap.add_argument("--no-fixes", action="store_true"); ap.add_argument("--keep", action="store_true", help="keep the test programs"); ap.add_argument("--fresh", action="store_true")
    a = ap.parse_args()
    qb = os.path.abspath(os.path.expanduser(a.qb64pe))
    git = lambda name: subprocess.run(["git", "show", f"{a.ref}^{{commit}}:{name}"], cwd=ROOT, check=True, capture_output=True).stdout.decode("latin1")
    here = lambda name: open(os.path.join(ROOT, name), encoding="latin1").read()
    with tempfile.TemporaryDirectory(delete=not a.keep) as work:
        old = expand(git, "shades.bas")
        if a.ref == REFERENCE and not a.no_fixes:
            for before, new in FIXES:
                if old.count(before) != 1: sys.exit("compare.py: a fix no longer applies: " + before)
                old = old.replace(before, new, 1)
        new = expand(here, "shadyblocks.bas")
        for before, after in NEW_RULES:
            if new.count(before) != 1: sys.exit("compare.py: this is not in the source any more: " + before)
            new = new.replace(before, after)
        def build(which):
            name, text = which
            source = os.path.join(work, name + ".bas")
            open(source, "w", encoding="latin1").write(testable(text))
            r = subprocess.run([qb, "-q", "-x", source, "-o", os.path.join(work, name)], cwd=os.path.dirname(qb), capture_output=True, text=True)
            if not os.path.exists(os.path.join(work, name)): sys.exit(name + " doesn't compile:\n" + r.stdout + r.stderr)
        key = hashlib.sha256(testable(old).encode("latin1") + str(a.frames).encode())
        for f in [qb]: key.update(open(f, "rb").read())
        kept = os.path.join(tempfile.gettempdir(), f"cloned-shades-compare-{os.getuid()}-{key.hexdigest()[:24]}.pickle")
        runs = {} if a.fresh or not os.path.exists(kept) else pickle.load(open(kept, "rb"))
        jobs = [(n, s) for s in range(1, a.seeds + 1) for n in ("old", "new") if (n, s) not in runs]
        with ThreadPoolExecutor(2) as pool: list(pool.map(build, [p for p in (("old", old), ("new", new)) if any(n == p[0] for n, _ in jobs)]))

        def play(job):
            name, seed = job
            folder = os.path.join(work, f"{name}{seed}"); os.makedirs(folder)
            shutil.copy(os.path.join(work, name), os.path.join(folder, "game"))
            os.symlink(os.path.join(ROOT, "assets"), os.path.join(folder, "assets"))
            r = subprocess.run([os.path.join(folder, "game"), str(seed), str(a.frames)], cwd=folder, capture_output=True, text=True, timeout=60, stdin=subprocess.DEVNULL)
            saved = os.path.join(folder, "shades.dat")
            return open(os.path.join(folder, "trace.txt")).read().splitlines(), open(saved, "rb").read() if os.path.exists(saved) else b"", r.stdout + r.stderr
        with ThreadPoolExecutor(max(2, (os.cpu_count() or 4) // 2)) as pool: runs.update(zip(jobs, pool.map(play, jobs)))
        good = {k: v for k, v in runs.items() if k[0] == "old" and v[0] and not v[2]}
        pickle.dump(good, open(kept + str(os.getpid()), "wb")); os.replace(kept + str(os.getpid()), kept)
        bad = 0
        for s in range(1, a.seeds + 1):
            (t1, f1, e1), (t2, f2, e2) = runs["old", s], runs["new", s]
            t1, t2, f2 = same_names(t1), same_names(t2), old_file(f2)
            frames = [l.split() for l in t2 if l[:1] == " "]
            what = f"{len(frames)} frames, best score {max([int(l[1]) for l in frames] or [0])}, {max([int(l[2]) for l in frames] or [0])} merges, {max([int(l[3]) for l in frames] or [0])} lines, {len(t2) - len(frames)} sounds"
            if t1 == t2 and f1 == f2 and frames and not e1 + e2: print(f"PASS  seed {s}: {what}"); continue
            bad += 1
            print(f"FAIL  seed {s}: {what} {e1} {e2}" + ("" if f1 == f2 else " (the saved files differ)"))
            for i in range(max(len(t1), len(t2))):
                l1, l2 = (t[i] if i < len(t) else "(ended)" for t in (t1, t2))
                if l1 != l2: print("      old " + l1 + "\n      new " + l2); break
        heard = {l.split()[1].split("/")[2] for (n, _), run in runs.items() if n == "new" for l in run[0] if l[:1] != " "}
        missing = sorted({f for d in ("music", "sounds") for f in os.listdir(os.path.join(ROOT, "assets", d))} - heard - {"level.flac"})
        print("Every sound and song was played" if not missing else "Never played, so less well covered: " + ", ".join(missing))
        sys.exit(1 if bad else 0)
main()
