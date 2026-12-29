#!/usr/bin/env node
// Plays the browser build in headless Chrome and reports what works. Takes about 40 seconds.
//   node web/check.js <folder made by build.js> [screenshot folder]
// Set CHROME to the browser if it isn't found.
"use strict";
const http = require("http"), fs = require("fs"), path = require("path"), os = require("os");
const { spawn } = require("child_process");
const [dir, shots] = process.argv.slice(2);
const chromePath = [process.env.CHROME, "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome",
    "/usr/bin/google-chrome", "/usr/bin/chromium"].find(p => p && fs.existsSync(p));
const TYPES = { ".html": "text/html", ".js": "text/javascript", ".css": "text/css", ".png": "image/png", ".woff2": "font/woff2", ".ttf": "font/ttf", ".ogg": "audio/ogg", ".mp3": "audio/mpeg", ".flac": "audio/flac" };
const S = { INMENU: 1, COUNTDOWN: 2, SPAWNING: 3, FALLING: 4, MERGING: 5, CLEARING: 6, ENDSCREEN: 7 }; // as in src/types.bi
const wait = ms => new Promise(r => setTimeout(r, ms));
let failed = 0;
function report(ok, name, detail) { if (!ok) failed++; console.log((ok ? "PASS  " : "FAIL  ") + name + (detail === undefined ? "" : "  (" + detail + ")")); }

// One page in its own Chrome, with a server for the build
async function openPage(name, width, height, mobile) {
    const server = http.createServer((req, res) => {
        const file = path.join(dir, decodeURIComponent(req.url.split("?")[0]).slice(1) || "index.html");
        if (!fs.existsSync(file) || fs.statSync(file).isDirectory()) { res.writeHead(404); res.end(); return; }
        res.writeHead(200, { "Content-Type": TYPES[path.extname(file)] || "application/octet-stream" });
        // The program's variables are private: let the check read and change them
        if (path.basename(file) === "program.js") res.end(fs.readFileSync(file, "utf8").replace(/^(.*shared variables:.*)$/m, "$1 window.__in = code => eval(code);"));
        else fs.createReadStream(file).pipe(res);
    });
    await new Promise(r => server.listen(0, "127.0.0.1", r));
    const profile = fs.mkdtempSync(path.join(os.tmpdir(), "shades-web-"));
    // The normal autoplay rule stays on: sound must work from the first click alone
    const chrome = spawn(chromePath, ["--headless=new", "--remote-debugging-port=0", "--user-data-dir=" + profile, "--mute-audio", "--no-first-run", "about:blank"], { stdio: ["ignore", "ignore", "pipe"] });
    process.on("exit", () => { chrome.kill(); fs.rmSync(profile, { recursive: true, force: true }); }); // also after a failure
    const wsUrl = await new Promise(r => { let b = ""; chrome.stderr.on("data", d => { b += d; const m = b.match(/listening on (ws:\S+)/); if (m) r(m[1]); }); });
    const list = await (await fetch("http://127.0.0.1:" + new URL(wsUrl).port + "/json/list")).json();
    const ws = new WebSocket(list.find(t => t.type === "page").webSocketDebuggerUrl);
    await new Promise(r => ws.onopen = r);
    let id = 0; const pending = new Map(), errors = [];
    ws.onmessage = ev => {
        const m = JSON.parse(ev.data);
        if (m.id) { pending.get(m.id)(m.result || {}); pending.delete(m.id); }
        if (m.method === "Runtime.exceptionThrown") { const d = m.params.exceptionDetails; errors.push((d.exception && d.exception.description) || d.text); }
        if (m.method === "Runtime.consoleAPICalled" && m.params.type === "error") errors.push(m.params.args.map(a => a.value || a.description).join(" "));
    };
    const send = (method, params = {}) => new Promise(r => { pending.set(++id, r); ws.send(JSON.stringify({ id, method, params })); });
    const run = async e => { const r = await send("Runtime.evaluate", { expression: e, awaitPromise: true, returnByValue: true }); if (r.exceptionDetails) throw new Error((r.exceptionDetails.exception || {}).description || r.exceptionDetails.text); return r.result.value; };
    const mouse = (type, x, y) => send("Input.dispatchMouseEvent", { type, x, y, button: type === "mouseMoved" ? "none" : "left", buttons: type === "mousePressed" ? 1 : 0, clickCount: 1 });
    const page = {
        errors, send, run,
        inside: code => run(`__in(${JSON.stringify(code)})`),
        // Waits for a condition inside the program, and tells if it came true
        until: async (code, ms = 4000) => { for (const end = Date.now() + ms; Date.now() < end; await wait(20)) if (await run(`window.__in ? __in(${JSON.stringify(code)}) : false`)) return true; return false; },
        click: async (x, y) => { await mouse("mouseMoved", x, y); await wait(80); await mouse("mousePressed", x, y); await wait(80); await mouse("mouseReleased", x, y); await wait(80); },
        // Slides with the button down through these points, in small steps
        drag: async (...points) => {
            let [x, y] = points[0]; await mouse("mouseMoved", x, y); await mouse("mousePressed", x, y);
            for (const [toX, toY] of points.slice(1)) { for (let i = 1; i <= 8; i++) { await mouse("mouseMoved", x + (toX - x) * i / 8, y + (toY - y) * i / 8); await wait(10); } [x, y] = [toX, toY]; }
            await mouse("mouseReleased", x, y);
        },
        move: (x, y) => mouse("mouseMoved", x, y),
        touch: (type, x, y) => send("Input.dispatchTouchEvent", { type, touchPoints: type === "touchEnd" ? [] : [{ x, y }] }),
        key: async (k, code) => { for (const type of ["keyDown", "keyUp"]) await send("Input.dispatchKeyEvent", { type, key: k, code: k, windowsVirtualKeyCode: code }); await wait(80); },
        shot: async n => { if (!shots) return; fs.mkdirSync(shots, { recursive: true }); const r = await send("Page.captureScreenshot"); fs.writeFileSync(path.join(shots, n + ".png"), Buffer.from(r.data, "base64")); },
        open: async () => { await send("Page.navigate", { url: "http://127.0.0.1:" + server.address().port + "/index.html" }); await wait(600); },
        // An item's middle, in page pixels
        item: async i => run(`(() => { const c = GX.canvas(), r = c.getBoundingClientRect(); return [r.left + r.width / 2, r.top + r.height * (400 + 84 * (${i} - 1) + 34) / 1040]; })()`),
        close: async () => { chrome.kill(); server.close(); await wait(300); fs.rmSync(profile, { recursive: true, force: true, maxRetries: 5 }); }
    };
    await send("Runtime.enable"); await send("Page.enable");
    await send("Page.addScriptToEvaluateOnNewDocument", { source: "window.__played = []; window.__heard = {}; const p = HTMLMediaElement.prototype.play; HTMLMediaElement.prototype.play = function () { __played.push(this); this.addEventListener('playing', () => __heard[this.src.split('/').pop()] = 1); return p.apply(this, arguments); };" });
    await send("Emulation.setDeviceMetricsOverride", { width, height, mobile, deviceScaleFactor: mobile ? 3 : 1 });
    if (mobile) await send("Emulation.setTouchEmulationEnabled", { enabled: true, maxTouchPoints: 1 });
    return page;
}
const played = page => page.run("__played.map(a => ({ name: a.src.split('/').pop(), at: a.currentTime, loop: a.loop, paused: a.paused, error: a.error && a.error.message }))");

async function desktop() {
    const p = await openPage("desktop", 600, 800, false);
    try {
        await p.open(); await p.click(300, 400);
        report(await p.until("State === " + S.MERGING), "the intro plays after a click");
        report(await p.until("State === " + S.INMENU, 8000), "and the main menu opens"); await wait(300); await p.shot("menu");
        report(await p.run("[...document.fonts].filter(f => /Font-/.test(f.family) && f.status === 'loaded').length") === 6, "the fonts are loaded in all sizes");
        report(await p.inside("MenuSize") === 3, "there is no Quit in the browser");
        await p.key("Escape", 27); report(await p.inside("CurrentMenu") === 1 && await p.inside("MenuChoice") === 1, "ESC does nothing in the main menu");
        // Mouse in the menus
        await p.move(...await p.item(3)); await wait(150); report(await p.inside("MenuChoice") === 3, "pointing at an item selects it");
        await p.click(...await p.item(3)); report(await p.until("CurrentMenu === 3"), "clicking opens the settings"); await p.shot("settings");
        await p.click(...await p.item(3)); await p.key("ArrowDown", 40);
        report(await p.inside("Settings.ColorMode") === 1 && await p.inside("MenuChoice") === 5, "settings change, and unavailable items are skipped", `color ${await p.inside("Settings.ColorMode")}, item ${await p.inside("MenuChoice")}`);
        await p.key("Enter", 13); await wait(100); await p.key("Enter", 13); await p.key("ArrowDown", 40); await p.key("Enter", 13);
        report(await p.until("State === " + S.COUNTDOWN), "a game starts with the keyboard"); await wait(200); await p.shot("countdown");
        const began = Date.now(); await p.until("State === " + S.FALLING); report(await p.inside("GameMode") === 2, "in the chosen mode");
        // Normal: 5 pixels per tick, but stopping at each row makes that 65 pixels in 14 ticks, 60 a second
        await p.inside("CurrentColumn = 1; 0"); const y1 = await p.inside("[Y, performance.now()]"); await wait(1000); const y2 = await p.inside("[Y, performance.now()]"); const speed = (y2[0] - y1[0]) / (y2[1] - y1[1]) * 1000;
        report(speed > 260 && speed < 300, "the block falls at the right speed", Math.round(speed) + " pixels per second, wanted 279"); await p.shot("falling");
        await p.until("State === " + S.FALLING + " && Y < 200"); await p.inside("CurrentColumn = 2; 0");
        await p.key("ArrowLeft", 37); const left = await p.inside("CurrentColumn"); await p.key("ArrowRight", 39); await p.key("ArrowRight", 39);
        report(left === 1 && await p.inside("CurrentColumn") === 3, "arrow keys move it", `column ${left}, then ${await p.inside("CurrentColumn")}`);
        const score = await p.inside("Score"); await p.key("ArrowDown", 40); report(await p.until("Score > " + score, 700), "Down drops it");
        await p.until("State === " + S.FALLING + " && !BlockPut && Y < 100"); const dropped = await p.inside("BlocksLanded"); await p.drag([300, 300], [300, 420]);
        report(await p.until("BlocksLanded > " + dropped, 700), "and so does swiping down with the mouse");
        // Pause
        await p.until("State === " + S.FALLING + " && !BlockPut && Y < 200"); await p.key("Escape", 27); await p.until("CurrentMenu === 5"); const yp = await p.inside("Y"); await wait(400);
        report(await p.inside("CurrentMenu") === 5 && await p.inside("Y") === yp && !(await played(p)).some(a => a.loop && !a.paused), "ESC pauses the game and the song"); await p.shot("pause");
        await p.key("Escape", 27); report(await p.until(`State === ${S.FALLING} && Y > ${yp}`), "and it can go on");
        // Merges and lines, with a board made for them
        await p.until("State === " + S.FALLING + " && Y < 300");
        const cell = "((r, c, s) => { const b = QB.arrayValue(Board, [r, c]).value; b.State = s ? -1 : 0; b.Shade = s; })";
        await p.inside(`for (let r = 1; r <= 12; r++) for (let c = 1; c <= 4; c++) ${cell}(r, c, 0); for (const [c, s] of [[1, 3], [2, 3], [3, 3], [4, 2]]) ${cell}(1, c, s); CurrentColumn = 4; CurrentShade = 2; FallSpeed = 64; 0`);
        const lines = await p.inside("TotalLines"); report(await p.until("State === " + S.MERGING), "blocks merge"); await wait(200); await p.shot("merging");
        await p.key("Escape", 27); report(await p.until("CurrentMenu === 5 && State === 1", 300), "ESC pauses a merge"); await wait(300);
        await p.key("Escape", 27); report(await p.inside("State") === S.MERGING && await p.inside("StateTicks") > 5, "which goes on where it was", "tick " + await p.inside("StateTicks"));
        report(await p.until("State === " + S.CLEARING), "into a full line"); await wait(200); await p.shot("clearing");
        report(await p.until("TotalLines > " + lines) && await p.inside("QB.arrayValue(Board, [1, 1]).value.State") === 0, "which is cleared");
        await p.until("State === " + S.FALLING); await p.inside("LevelBlocks = 59; FallSpeed = 64; 0");
        report(await p.until("Level === 2") && await p.until(`State === ${S.FALLING} && Math.abs(FallSpeed - 5.75) < .01`), "60 blocks make a new level, which is faster", await p.inside("FallSpeed")); await p.shot("level");
        // Danger, game over and the saved score
        await p.until("State === " + S.FALLING);
        await p.inside(`for (let r = 1; r <= 11; r++) ${cell}(r, 1, r % 2 + 3); CurrentColumn = 2; FallSpeed = 64; 0`);
        report(await p.until("InDanger !== 0"), "a high pile is dangerous"); await wait(250); await p.shot("danger");
        await p.until("State === " + S.FALLING + " && !BlockPut"); await p.inside("Y = -48; CurrentRow = 12; AlignedWithRow = 0; CurrentShade = 1; CurrentColumn = 1; 0");
        report(await p.until("State === " + S.ENDSCREEN, 8000), "the game ends when it reaches the top"); await wait(500); await p.shot("end");
        const best = await p.inside("Score"); await p.click(300, 400); report(await p.until("State === " + S.INMENU), "a click leaves the end screen");
        const sounds = await played(p), names = await p.run("Object.keys(__heard)"), effects = await p.run("Platform.effectsPlayed"), heard = n => names.some(a => a.startsWith(n));
        for (const n of ["Double_Drift", "Crowd_Hammer", "Monkoto"]) if (!heard(n)) report(false, n + " was played");
        report(sounds.every(a => !a.error), "songs play", names.join(" "));
        report(effects > 10 && sounds.length < 12, "effects play from memory, without new players", `${effects} effects, ${sounds.length} players`);
        await p.open(); await p.click(300, 400); await p.until("State === " + S.INMENU, 9000);
        report(best > 0 && await p.inside("Settings.HighscoreNORMAL") === best && await p.inside("Settings.ColorMode") === 1, "score and settings survive a reload", best);
        report(!p.errors.length, "no page errors on the desktop", p.errors.length ? p.errors.join(" | ").slice(0, 500) : undefined);
    } finally { await p.close(); }
}

// The phone checks are two pages, so that they can run at the same time
async function openPhone(name) {
    const p = await openPage(name, 390, 844, true);
    p.tap = async (x, y) => { await p.touch("touchStart", x, y); await wait(70); await p.touch("touchEnd"); await wait(120); };
    // Swipes and holds. Distances in page pixels: 58.5 of them are one column.
    p.at = () => p.inside("({ col: CurrentColumn, y: Y, score: Score, state: State })");
    // A block at the top of an empty board
    p.start = async col => { await p.until("State === 4 && !BlockPut", 15000); await p.inside(`Y = -48; CurrentRow = 12; AlignedWithRow = 0; for (let r = 1; r <= 12; r++) for (let c = 1; c <= 4; c++) { const b = QB.arrayValue(Board, [r, c]).value; b.State = 0; b.Shade = 0; } CurrentColumn = ${col}; 0`); };
    // Slides the finger in small steps, as a real one does
    p.slide = async (from, to, ms = 160) => { for (let i = 1; i <= 10; i++) { await p.touch("touchMove", from + (to - from) * i / 10, 300); await wait(ms / 10); } await wait(60); };
    p.down = x => p.touch("touchStart", x, 300);
    p.up = async () => { await p.touch("touchEnd"); await wait(60); };
    return p;
}

async function swipes() {
    const p = await openPhone("swipes"), { at, start, slide, down, up, tap } = p;
    try {
        await p.open(); await p.touch("touchStart", 195, 400); await p.touch("touchEnd");
        report(await p.until("State === " + S.INMENU, 9000), "phone: starts from a tap");
        const size = await p.run("[GX.canvas().clientWidth, GX.canvas().clientHeight].join('x')"); report(size === "390x633", "phone: the screen fits", size);
        await wait(300); await p.shot("phone-menu");
        await tap(...await p.item(1)); report(await p.until("CurrentMenu === 2"), "phone: a tap chooses a menu item");
        await tap(...await p.item(1)); report(await p.until("State === " + S.FALLING, 5000), "phone: and starts a game", await p.inside("[State, CurrentMenu, MenuChoice].join()")); await p.shot("phone-game");
        await start(1); let a = await at(); await down(340); await wait(80); await up(); await wait(300); let b = await at();
        report(b.col === 1 && b.y - a.y < 60, "phone: a tap does nothing", `column ${b.col}, moved ${b.y - a.y}`);
        await start(1); const cols = []; await down(100);
        for (const [from, to] of [[100, 165], [165, 290], [290, 380], [380, 315]]) { await slide(from, to); cols.push((await at()).col); } await up();
        report(cols.join() === "2,4,4,3", "phone: swiping moves the block, and back at once from the edge", "wanted 2,4,4,3, got " + cols);
        await start(1); await down(100); a = await at(); await slide(100, 220, 600); b = await at(); await up();
        report(b.col === 3 && b.y - a.y < 90, "phone: a slow swipe doesn't speed up the block", `column ${b.col}, moved ${b.y - a.y}`);
        await start(1); await down(100); await slide(100, 165, 100); a = await at(); await wait(600); b = await at(); await up();
        report(b.col === 2 && b.y - a.y < 60, "phone: nor does holding still after a swipe", `moved ${b.y - a.y}`);
        await start(1); await down(50); await wait(330); await p.touch("touchMove", 80, 330); await wait(150); a = await at(); await up(); b = await at(); await wait(300); const c = await at();
        report(a.col === 1 && a.y > 150, "phone: holding speeds up the block, even if the finger drifts", `y ${a.y}`);
        report(c.y - b.y < 40 && c.score === b.score, "phone: letting go slows it down", `moved ${c.y - b.y}`);
        await start(3); const before = (await at()).score; await down(240); await p.until("Score > " + before, 3000); await p.until("State === 4 && !BlockPut"); await wait(600); b = await at(); await up();
        report(b.score > before && b.y < 60, "phone: the next block waits for a new press", `y ${b.y}`);
        // Down, in steps like slide
        p.path = async (...points) => { let [x, y] = points[0]; await p.touch("touchStart", x, y); for (const [toX, toY] of points.slice(1)) { for (let i = 1; i <= 8; i++) { await p.touch("touchMove", x + (toX - x) * i / 8, y + (toY - y) * i / 8); await wait(12); } [x, y] = [toX, toY]; } };
        const landed = () => p.inside("BlocksLanded");
        await start(2); let n = await landed(); await p.path([200, 300], [205, 400]); report(await p.until("BlocksLanded > " + n, 700), "phone: swiping down drops the block");
        await p.until("State === 4 && !BlockPut"); await p.path([205, 400], [205, 401]); await up(); await start(2);
        n = await landed(); await p.path([200, 300], [205, 400]); await p.until("BlocksLanded > " + n, 700); await p.until("State === 4 && !BlockPut");
        for (let y = 410; y <= 560; y += 15) { await p.touch("touchMove", 205, y); await wait(12); } await wait(500); b = await at(); await up();
        report(b.y < 60 && await landed() === n + 1, "phone: but not the next one, until a new press", `y ${b.y}`);
        await start(1); n = await landed(); await p.path([100, 300], [165, 305], [165, 400]); await wait(30); const turned = await p.inside("[CurrentColumn, FallSpeed].join()"); await up();
        report(turned === "2,64", "phone: sideways and then down, without lifting the finger", turned);
        await p.until("BlocksLanded > " + n); await start(1); await p.path([60, 300], [360, 375]); await wait(60); const slanted = await p.inside("[CurrentColumn, FallSpeed < 64].join()"); await up();
        report(slanted === "4,true", "phone: a slanted swipe sideways doesn't drop it", slanted);
        await start(1); await p.inside("{ const b = QB.arrayValue(Board, [1, 1]).value; b.State = -1; b.Shade = 1; } CurrentShade = 1; FallSpeed = 64; 0"); await p.until("State === " + S.MERGING);
        await p.path([200, 300], [200, 400]); await up(); const merging = await p.inside("State"); await p.until("State === 4 && !BlockPut"); await wait(400); b = await at();
        report(merging === S.MERGING && b.y < 60, "phone: a swipe down during a merge doesn't drop the next block", `y ${b.y}`);
        await start(2); await p.inside("sub_SetState(3); 0"); await down(100); await slide(100, 165, 50); await up(); await p.until("State === 4"); await wait(100);
        report((await at()).col === 3, "phone: a swipe while a block appears counts", "column " + (await at()).col);
        report(!p.errors.length, "no page errors while swiping", p.errors.length ? p.errors.join(" | ").slice(0, 500) : undefined);
    } finally { await p.close(); }
}

async function phone(alone) {
    const p = await openPhone("phone"), { start, down, up, tap } = p;
    try {
        await p.open(); await tap(195, 400); await p.until("State === " + S.INMENU, 9000); await p.inside("sub_StartGame(1); 0");
        // Pause button, and the end of Fill mode
        await start(1); await tap(357, 143); report(await p.until("CurrentMenu === 5 && State === 1"), "phone: the button pauses the game"); await p.shot("phone-pause");
        await tap(...await p.item(1)); report(await p.until("State === 4"), "phone: a tap resumes it");
        // The same during a merge, and a swipe then is for the next block
        const merge = async () => { await start(1); await p.inside("{ const b = QB.arrayValue(Board, [1, 1]).value; b.State = -1; b.Shade = 1; } CurrentShade = 1; FallSpeed = 64; 0"); await p.until("State === " + S.MERGING); };
        await merge(); await tap(357, 143); report(await p.until("CurrentMenu === 5 && State === 1", 300), "phone: the button pauses a merge");
        await tap(...await p.item(1)); report(await p.until("State === " + S.MERGING, 300), "phone: and a tap resumes it");
        await merge(); await down(100); await p.slide(100, 165, 100); await up(); const during = await p.inside("State"); await p.inside("QB.func_Rnd = () => 0; 0"); await p.until("State === 4 && !BlockPut"); await wait(150);
        report(during === S.MERGING && await p.inside("CurrentColumn") === 2, "phone: a swipe during a merge moves the next block", "column " + await p.inside("CurrentColumn"));
        await start(1); await down(361); await up(); report(await p.inside("State") === 4, "phone: a tap below the button doesn't pause");
        await start(1); await tap(357, 143); await p.until("State === 1"); await tap(...await p.item(2)); report(await p.until("CurrentMenu === 1 && !InGame"), "phone: a tap quits it");
        await p.inside("sub_StartGame(4); 0"); await start(1);
        await p.inside("for (let r = 1; r <= 11; r++) { const b = QB.arrayValue(Board, [r, 1]).value; b.State = -1; b.Shade = r % 2 + 3; } Score = 7; 0");
        report(await p.until("State === 7", 6000), "phone: Fill mode ends at the top"); await wait(500); await p.shot("phone-fill");
        report(await p.inside("Score") === 7 + 5 + 120 && await p.inside("Settings.HighscoreFILL") === 132, "phone: with a bonus for 12 filled cells", "score " + await p.inside("Score"));
        await tap(195, 400); await p.until("State === 1"); await p.inside("sub_StartGame(1); 0"); await p.until("State === 4");
        // How fast it goes is measured alone, once the desktop checks are over
        await alone;
        await p.inside("BlocksLanded = 70; 0"); await start(1); // with a high board, which is when there is most to draw
        await p.inside("for (let r = 1; r <= 9; r++) for (let c = 1; c <= 4; c++) { const b = QB.arrayValue(Board, [r, c]).value; b.State = -1; b.Shade = (r + c) % 2 + 4; } 0"); await wait(400); await p.shot("phone-full");
        await p.inside("BlocksLanded = 200; Night = 1; 0"); await wait(200); await p.shot("phone-night");
        for (const rate of [1, 4, 6]) {
            await p.send("Emulation.setCPUThrottlingRate", { rate }); await wait(200);
            const fps = await p.run("new Promise(r => { let n = 0; const o = QB.sub__Display; QB.sub__Display = function () { n++; return o.apply(QB, arguments); }; setTimeout(() => { QB.sub__Display = o; r(n / 2); }, 2000); })");
            report(fps > 40, `phone: speed with the processor ${rate}x slower`, fps.toFixed(0) + " frames per second");
        }
        report(!p.errors.length, "no page errors on the phone", p.errors.length ? p.errors.join(" | ").slice(0, 500) : undefined);
    } finally { await p.close(); }
}

setTimeout(() => { console.log("FAIL  timed out"); process.exit(1); }, 100000).unref();
const desk = desktop();
const swiping = swipes();
Promise.all([desk, swiping, phone(Promise.allSettled([desk, swiping]))]).then(() => process.exit(failed ? 1 : 0), e => { console.log("FAIL  " + e.stack); process.exit(1); });
