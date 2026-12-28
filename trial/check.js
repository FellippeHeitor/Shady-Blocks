#!/usr/bin/env node
// Plays the built trial in headless Chrome and reports what works.
//   node trial/check.js <folder built from probe.bas> <folder built from trial.bas> <probe.txt from QB64pe> <probe.dat from QB64pe> [screenshot folder]
// Set CHROME to the browser if it isn't found.
"use strict";
const http = require("http"), fs = require("fs"), path = require("path"), os = require("os");
const { spawn } = require("child_process");
const [probeDir, trialDir, probeTxt, probeDat, shots] = process.argv.slice(2);
const chromePath = [process.env.CHROME, "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome",
    "/usr/bin/google-chrome", "/usr/bin/chromium"].find(p => p && fs.existsSync(p));
const TYPES = { ".html": "text/html", ".js": "text/javascript", ".css": "text/css", ".png": "image/png", ".woff2": "font/woff2", ".ogg": "audio/ogg" };
const wait = ms => new Promise(r => setTimeout(r, ms));
let failed = 0;
function report(ok, name, detail) { if (!ok) failed++; console.log((ok ? "PASS  " : "FAIL  ") + name + (detail === undefined ? "" : "  (" + detail + ")")); }

const server = http.createServer((req, res) => {
    const url = decodeURIComponent(req.url.split("?")[0]), root = url.startsWith("/probe/") ? probeDir : trialDir;
    const file = path.join(root, url.replace(/^\/(probe|trial)\//, "") || "index.html");
    if (!fs.existsSync(file) || fs.statSync(file).isDirectory()) { res.writeHead(404); res.end(); return; }
    res.writeHead(200, { "Content-Type": TYPES[path.extname(file)] || "application/octet-stream" });
    // The program's variables are private: let the check read them
    if (path.basename(file) === "program.js") res.end(fs.readFileSync(file, "utf8").replace(/^(.*shared variables:.*)$/m,
        "$1 window.__peek = () => ({ col: BlockCol, y: BlockY, score: Score, best: Settings.HighscoreZEN });"));
    else fs.createReadStream(file).pipe(res);
});

server.listen(0, "127.0.0.1", async () => {
    const base = "http://127.0.0.1:" + server.address().port;
    const profile = fs.mkdtempSync(path.join(os.tmpdir(), "shades-trial-"));
    // The normal autoplay rule stays on: sound must work from the click alone
    const chrome = spawn(chromePath, ["--headless=new", "--remote-debugging-port=0", "--user-data-dir=" + profile, "--mute-audio", "--no-first-run", "about:blank"], { stdio: ["ignore", "ignore", "pipe"] });
    const finish = code => { chrome.kill(); server.close(); setTimeout(() => { fs.rmSync(profile, { recursive: true, force: true, maxRetries: 5 }); process.exit(code); }, 500); };
    setTimeout(() => { console.log("FAIL  timed out"); finish(1); }, 90000);
    try {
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
        const run = async e => { const r = await send("Runtime.evaluate", { expression: e, awaitPromise: true, returnByValue: true }); return r.exceptionDetails ? "error: " + r.exceptionDetails.text : r.result.value; };
        const file = n => run(`(() => { const f = GX.vfs().getNode(${JSON.stringify(n)}, GX.vfsCwd()); return f ? Array.from(new Uint8Array(f.data)) : null; })()`);
        const shot = async n => { if (!shots) return; const r = await send("Page.captureScreenshot"); fs.writeFileSync(path.join(shots, n + ".png"), Buffer.from(r.data, "base64")); };
        const size = (width, height, mobile) => send("Emulation.setDeviceMetricsOverride", { width, height, mobile, deviceScaleFactor: mobile ? 3 : 1 });
        const open = async p => { await send("Page.navigate", { url: base + p }); await wait(800); };
        const click = async (x, y) => { for (const type of ["mousePressed", "mouseReleased"]) { await send("Input.dispatchMouseEvent", { type, x, y, button: "left", clickCount: 1 }); await wait(60); } };
        const key = async (k, code) => { for (const type of ["keyDown", "keyUp"]) await send("Input.dispatchKeyEvent", { type, key: k, code: k, windowsVirtualKeyCode: code }); await wait(80); };
        await send("Runtime.enable"); await send("Page.enable");
        await send("Page.addScriptToEvaluateOnNewDocument", { source: "window.__played = []; const p = HTMLMediaElement.prototype.play; HTMLMediaElement.prototype.play = function () { __played.push(this); return p.apply(this, arguments); };" });

        // Language: the same probe as QB64pe, compared line by line
        await size(600, 800, false); await open("/probe/index.html"); await click(300, 400); await wait(1500);
        const web = await file("probe.txt"), lines = t => t.replace(/\r/g, "").trimEnd().split("\n");
        const want = lines(fs.readFileSync(probeTxt, "latin1")), got = web ? lines(Buffer.from(web).toString("latin1")) : [];
        want.forEach((w, i) => report(w === got[i], "language: " + w.split(":")[0], w === got[i] ? undefined : `QB64pe "${w}", QBJS "${got[i]}"`));
        const dat = await file("probe.dat");
        report(dat && Buffer.from(dat).equals(fs.readFileSync(probeDat)), "save file has the same bytes as QB64pe's", dat && Buffer.from(dat).toString("hex"));
        if (errors.length) report(false, "probe page has no errors", errors.splice(0).join(" | ").slice(0, 400));

        // Desktop: draw, keys, sound, saving
        await open("/trial/index.html"); await click(300, 400); await wait(1500);
        await shot("desktop");
        const peek = () => run("typeof __peek === 'undefined' ? null : Object.assign(__peek(), { canvas: [GX.canvas().width, GX.canvas().clientWidth, GX.canvas().clientHeight] })");
        const ready = !!(await peek());
        report(ready, "game starts from a click");
        if (ready) {
            const a = await peek(); await wait(500); const b = await peek();
            report(b.y > a.y || b.score > a.score, "block falls", `y ${Math.round(a.y)} to ${Math.round(b.y)}`);
            await key("ArrowLeft", 37); await key("ArrowLeft", 37); await key("ArrowLeft", 37); const l = await peek(); await key("ArrowRight", 39); const r = await peek();
            report(l.col === 0 && r.col === 1, "arrow keys move the block", `column ${l.col}, then ${r.col}`);
            await key("ArrowDown", 40); await wait(700); const d = await peek();
            report(d.score > b.score, "Down drops and scores", `score ${b.score} to ${d.score}`);
            const played = await run("__played.map(a => [a.src.split('/').pop(), +a.currentTime.toFixed(2), a.loop, a.error && a.error.message])");
            report(played.some(p => /quick/.test(p[0]) && p[1] > 0 && p[2]), "music plays and loops"); report(played.some(p => /drop1/.test(p[0]) && p[1] > 0), "landing sound plays", JSON.stringify(played));
            const best = (await peek()).best;
            await open("/trial/index.html"); await click(300, 400); await wait(700);
            report(best > 0 && (await peek()).best >= best, "best score survives a reload", `${best}, then ${(await peek()).best}`);

            // Phone: smaller screen, touch, slow processor
            await send("Emulation.setTouchEmulationEnabled", { enabled: true, maxTouchPoints: 1 }); await size(390, 844, true);
            await open("/trial/index.html");
            const touch = (type, x, y) => send("Input.dispatchTouchEvent", { type, touchPoints: type === "touchEnd" ? [] : [{ x, y }] });
            await touch("touchStart", 195, 400); await touch("touchEnd"); await wait(1000);
            const s = await peek();
            if (s && s.canvas) {
                report(s.canvas[1] === 390 && s.canvas[2] === 520, "screen fits the phone", s.canvas.slice(1).join("x"));
                const newBlock = async () => { for (let i = 0; i < 400 && (await peek()).y > 40; i++) await wait(15); };
                // Slides the finger in small steps, as a real one does; distances in page pixels
                const slide = async (from, to, ms = 160) => { for (let i = 1; i <= 10; i++) { await touch("touchMove", from + (to - from) * i / 10, 300); await wait(ms / 10); } await wait(50); };
                const start = async col => { await newBlock(); const now = (await peek()).col; for (let i = now; i !== col; i += Math.sign(col - i)) await key(col > i ? "ArrowRight" : "ArrowLeft", col > i ? 39 : 37); };
                await start(0); await touch("touchStart", 340, 300); await wait(100); const t1 = (await peek()).col; await touch("touchEnd"); await wait(60);
                report(t1 === 0 && (await peek()).col === 0, "a tap elsewhere doesn't move the block", "column " + t1);
                await start(0); const cols = []; await touch("touchStart", 100, 300);
                for (const [a, b] of [[100, 165], [165, 290], [290, 380], [380, 315]]) { await slide(a, b); cols.push((await peek()).col); } await touch("touchEnd");
                report(cols.join() === "1,3,3,2", "swiping moves the block, and back at once from the edge", "wanted 1,3,3,2, got " + cols);
                await start(0); await touch("touchStart", 100, 300); const w = await peek(); await slide(100, 220, 600); const v = await peek(); await touch("touchEnd");
                report(v.col === 2 && v.y - w.y < 200, "a slow swipe doesn't speed up the block", `column ${v.col}, moved ${Math.round(v.y - w.y)}`);
                await shot("phone");
                // Holding speeds up the block, in its column, until the finger lifts or it lands
                await start(0); await touch("touchStart", 100, 300); await slide(100, 165, 100); const s1 = await peek(); await wait(700); const s2 = await peek(); await touch("touchEnd");
                report(s2.col === 1 && s2.y - s1.y < 200, "holding still after a swipe doesn't speed up the block", `moved ${Math.round(s2.y - s1.y)}`);
                await start(0); await touch("touchStart", 100, 300); await slide(100, 120, 100); const p1 = await peek(); await wait(700); const p2 = await peek(); await touch("touchEnd");
                report(p2.col === 0 && p2.y - p1.y < 200, "nor after a swipe too short to move it", `moved ${Math.round(p2.y - p1.y)}`);
                await start(0); const a = await peek(); await touch("touchStart", 50, 300); await touch("touchEnd"); await wait(300); const b = await peek();
                report(b.col === 0 && b.y - a.y < 120, "a tap doesn't speed up the block", `moved ${Math.round(b.y - a.y)}`);
                await start(0); await touch("touchStart", 50, 300); await wait(320); await touch("touchMove", 80, 330); await wait(200); const h = await peek();
                await touch("touchEnd"); await wait(60); const f = await peek(); await wait(300); const g = await peek();
                report(h.col === 0 && h.y > 180, "holding speeds up the block, even if the finger drifts", `column ${h.col}, y ${Math.round(h.y)}`);
                report(g.y - f.y < 120 && g.score === f.score, "letting go slows it down again", `moved ${Math.round(g.y - f.y)}`);
                await newBlock(); const c = await peek(); await touch("touchStart", 240, 300); let d = c; for (let i = 0; i < 100 && d.score === c.score; i++) { await wait(20); d = await peek(); }
                await wait(600); const e = await peek(); await touch("touchEnd");
                report(d.score > c.score && e.score === d.score && e.y < 200, "the next block waits for a new press", `y ${Math.round(e.y)}`);
                for (const rate of [1, 4, 6]) {
                    await send("Emulation.setCPUThrottlingRate", { rate }); await wait(300);
                    const fps = await run("new Promise(r => { let n = 0; const o = QB.sub__Display; QB.sub__Display = function () { n++; return o.apply(QB, arguments); }; setTimeout(() => { QB.sub__Display = o; r(n / 3); }, 3000); })");
                    report(fps > 40, `speed with the processor ${rate}x slower`, fps.toFixed(0) + " frames per second");
                }
            } else report(false, "starts from a tap on a phone");
        }
        report(!errors.length, "no page errors", errors.length ? errors.join(" | ").slice(0, 500) : undefined);
        finish(failed ? 1 : 0);
    } catch (e) { console.log("FAIL  " + e.stack); finish(1); }
});
