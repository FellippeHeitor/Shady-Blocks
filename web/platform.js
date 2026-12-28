// What the game needs from the browser and QBJS doesn't provide.
"use strict";
const Platform = window.ShadesPlatform || (function () { // only once, even if the program is run again
    // Files the game saves. QBJS keeps files in memory only, so they are copied to
    // localStorage whenever one is closed, and restored before the program starts.
    const SAVED = ["shades.dat"];
    const vfs = GX.vfs();
    const find = name => vfs.getNode(name, GX.vfsCwd());

    for (const name of SAVED) {
        try {
            const text = localStorage.getItem("clonedshades/" + name);
            if (text) vfs.writeData(vfs.createFile(name, vfs.rootDirectory()), Uint8Array.from(atob(text), c => c.charCodeAt(0)).buffer);
        } catch (e) { console.warn("Can't read saved " + name + ": " + e.message); }
    }

    const close = QB.sub_Close;
    QB.sub_Close = function () {
        const result = close.apply(QB, arguments);
        for (const name of SAVED) {
            const file = find(name);
            if (!file) continue;
            try { localStorage.setItem("clonedshades/" + name, btoa(String.fromCharCode(...new Uint8Array(file.data)))); }
            catch (e) { console.warn("Can't save " + name + ": " + e.message); } // private window or storage full
        }
        return result;
    };

    // Don't ask the server for them, and don't create an empty one by looking
    const exists = QB.func__FileExists;
    QB.func__FileExists = async function (name) {
        return SAVED.includes(name) ? (find(name) ? -1 : 0) : exists.apply(QB, arguments);
    };

    // QBJS only knows where the mouse or finger is now, in page pixels, so a tap can come
    // and go between two frames. Keep every press and release in a queue, as QB64 does,
    // with positions in the game's pixels.
    let queue = [], now = { x: 0, y: 0, down: 0 }, last = now;
    function pointer(event, down) {
        const canvas = GX.canvas(), at = event.changedTouches ? event.changedTouches[0] : event;
        if (!canvas || (event.target !== canvas && down === -1)) return;
        const area = canvas.getBoundingClientRect();
        const next = {
            x: Math.floor((at.clientX - area.left) * canvas.width / area.width),
            y: Math.floor((at.clientY - area.top) * canvas.height / area.height),
            down: down === undefined ? last.down : down
        };
        // Moves in a row count as one
        if (queue.length > 1 && down === undefined && queue[queue.length - 1].move) queue.pop();
        next.move = down === undefined;
        queue.push(last = next);
    }
    for (const [type, down] of [["mousedown", -1], ["mousemove"], ["mouseup", 0], ["touchstart", -1], ["touchmove"], ["touchend", 0], ["touchcancel", 0]])
        addEventListener(type, event => { if (!event.button) pointer(event, down); }, { capture: true, passive: true });
    QB.func__MouseInput = () => { if (!queue.length) return 0; now = queue.shift(); return -1; };
    QB.func__MouseX = () => now.x;
    QB.func__MouseY = () => now.y;
    QB.func__MouseButton = button => button === 1 ? now.down : 0;

    // Stopping a song that is still starting is not a mistake
    const play = HTMLMediaElement.prototype.play;
    HTMLMediaElement.prototype.play = function () {
        return play.apply(this, arguments).catch(error => { if (error.name !== "AbortError") throw error; });
    };

    // Holding a finger down is a move in the game: no menu, magnifier or text selection
    addEventListener("contextmenu", event => event.preventDefault());
    const style = document.createElement("style");
    style.textContent = "html, body, #gx-canvas { -webkit-touch-callout: none; -webkit-user-select: none; user-select: none; }";
    document.head.appendChild(style);

    // Fits the game's screen to the window, keeping its shape
    function fitScreen() {
        const canvas = GX.canvas();
        if (!canvas) { requestAnimationFrame(fitScreen); return; }
        const scale = Math.min(innerWidth / canvas.width, innerHeight / canvas.height);
        canvas.style.width = Math.floor(canvas.width * scale) + "px";
        canvas.style.height = Math.floor(canvas.height * scale) + "px";
    }
    addEventListener("resize", fitScreen);
    const screen = QB.sub_Screen; // SCREEN can change the shape
    QB.sub_Screen = function () {
        const result = screen.apply(QB, arguments);
        fitScreen();
        return result;
    };
    // Text drawn before its font has arrived would use another one
    async function start() {
        fitScreen();
        await Promise.all(["16px dosvga", "8px dosvga8"].map(font => document.fonts.load(font).catch(() => {})));
    }
    return window.ShadesPlatform = { start };
})();
