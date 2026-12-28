// What the game needs from the browser and QBJS doesn't provide.
"use strict";
const Platform = window.ShadesPlatform || (function () { // only once, even if the program is run again
    // Files the game saves. QBJS keeps files in memory only, so they are copied to
    // localStorage whenever one is closed, and restored before the program starts.
    const SAVED = ["trial.dat"];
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

    // QBJS gives mouse and finger positions in page pixels: convert them to the game's
    for (const [name, full, shown] of [["func__MouseX", "width", "clientWidth"], ["func__MouseY", "height", "clientHeight"]]) {
        const position = QB[name];
        QB[name] = () => Math.floor(position.call(QB) * GX.canvas()[full] / GX.canvas()[shown]);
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
    }
    addEventListener("resize", fitScreen);
    const screen = QB.sub_Screen; // SCREEN can change the shape
    QB.sub_Screen = function () {
        const result = screen.apply(QB, arguments);
        fitScreen();
        return result;
    };
    return window.ShadesPlatform = { fitScreen };
})();
