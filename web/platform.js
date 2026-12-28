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

    // QBJS makes a new audio player for every sound effect, and phones struggle as they pile
    // up. Effects are decoded once and played from memory instead. Songs stay as they are.
    const audio = new (window.AudioContext || window.webkitAudioContext)();
    if (navigator.audioSession) navigator.audioSession.type = "playback"; // iPhone: as loud as the songs, silent switch or not
    for (const type of ["touchend", "mouseup", "keydown"]) // sound is only allowed after one of these
        addEventListener(type, () => { if (audio.state !== "running") audio.resume().catch(() => {}); }, true);
    const effects = new Map(), volumes = new Map();
    async function decode(name) {
        const file = vfs.getNode(name, GX.vfsCwd());
        const bytes = file && file.type === vfs.FILE ? new Uint8Array(file.data).slice().buffer : await (await fetch(name)).arrayBuffer();
        return audio.decodeAudioData(bytes);
    }
    const openSound = QB.func__SndOpen, playCopy = QB.sub__SndPlayCopy, setVolume = QB.sub__SndVol;
    QB.func__SndOpen = async function (name) {
        const sound = await openSound.apply(QB, arguments);
        if (!/Water_Prelude|Crowd_Hammer|Upbeat_Forever|quick/.test(name)) decode(name).then(effect => effects.set(sound, effect), e => console.warn(name + ": " + e.message));
        return sound;
    };
    QB.sub__SndVol = function (sound, volume) { volumes.set(sound, volume); return setVolume.apply(QB, arguments); };
    QB.sub__SndPlayCopy = function (sound) {
        if (!effects.has(sound)) return playCopy.apply(QB, arguments);
        const source = audio.createBufferSource(), gain = audio.createGain();
        source.buffer = effects.get(sound);
        gain.gain.value = volumes.has(sound) ? volumes.get(sound) : 1;
        source.connect(gain).connect(audio.destination);
        source.start();
        Platform.effectsPlayed++;
    };

    // Wait for the screen instead of a timer, so that every frame is shown once
    let shown = 0;
    QB.sub__Limit = async function (rate) {
        do { await new Promise(requestAnimationFrame); } while (performance.now() - shown < 1000 / rate - 5);
        shown = performance.now();
        meter(shown);
    };

    // Add &fps to the address to see how fast it goes: frames per second, the longest wait
    // between two in the last second, and the longest since it started
    let label = null, since = 0, frames = 0, before = 0, longest = 0, record = 0;
    function meter(time) {
        if (!/[?&]fps\b/.test(location.search)) return;
        if (!label) {
            label = document.body.appendChild(document.createElement("div"));
            label.style.cssText = "position: fixed; left: 0; bottom: 0; z-index: 2000; padding: 8px; font: 16px monospace; background: #000; color: #fff; pointer-events: none;";
            since = before = time;
        }
        frames++;
        longest = Math.max(longest, time - before);
        before = time;
        if (time - since < 1000) return;
        record = Math.max(record, longest);
        label.textContent = `${Math.round(frames * 1000 / (time - since))} fps, longest ${Math.round(longest)} ms, record ${Math.round(record)} ms, ${Platform.effectsPlayed} sounds`;
        since = time; frames = 0; longest = 0;
    }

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
        paintPage();
    }
    addEventListener("resize", fitScreen);
    const screen = QB.sub_Screen; // SCREEN can change the shape
    QB.sub_Screen = function () {
        const result = screen.apply(QB, arguments);
        fitScreen();
        return result;
    };
    // The page around the game: the sky above it, the ground below, and whatever covers the
    // whole screen, such as the shadow behind a menu
    const css = color => `rgba(${QB.func__Red32(color)}, ${QB.func__Green32(color)}, ${QB.func__Blue32(color)}, ${QB.func__Alpha32(color) / 255})`;
    let colors = null, covers = [], painted = "";
    const cover = color => { covers.push(css(color)); };
    function paintCovers() {
        if (covers.join() !== painted) { painted = covers.join(); paintPage(); }
        covers = [];
    }
    function paintPage(newColors) {
        if (newColors) colors = newColors.map(css);
        const canvas = GX.canvas();
        if (!colors || !canvas) return;
        const { top, height } = canvas.getBoundingClientRect(), [high, low, ground] = colors;
        const layers = painted ? painted.match(/rgba\(.*?\)/g).reverse().map(c => `linear-gradient(${c}, ${c})`) : [];
        layers.push(`linear-gradient(${high} ${top}px, ${low} ${top + height * .8}px, ${ground} ${top + height * .97}px)`);
        document.documentElement.style.background = ground;
        (document.getElementById("shades-page") || document.body).style.background = layers.join(", ");
    }
    return window.ShadesPlatform = { start: fitScreen, paintPage, cover, paintCovers, effectsPlayed: 0 };
})();
