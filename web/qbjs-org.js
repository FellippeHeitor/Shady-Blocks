// Only for playing on qbjs.org (see project.sh), whose page is laid out for a desktop:
// covers it with the game, sized for the phone.
if (!window.ShadesPage) {
    window.ShadesPage = true;
    // Without a minimum scale, phones zoom out to show the whole desktop page
    document.querySelector("meta[name=viewport]").content = "width=device-width, initial-scale=1, minimum-scale=1, maximum-scale=1";
    const style = document.createElement("style");
    style.textContent = "html, body { overflow: hidden !important; overscroll-behavior: none; background: #222; }" +
        "#gx-canvas { position: fixed !important; inset: 0; margin: auto !important; border: 0 !important;" +
        " max-width: none !important; max-height: none !important; z-index: 1000; touch-action: none; }";
    document.head.appendChild(style);
    // Behind the game and over that page: platform.js paints it
    const page = document.body.appendChild(document.createElement("div"));
    page.id = "shades-page";
    page.style.cssText = "position: fixed; inset: 0; z-index: 999; background: #222;";
    // The songs are played while they download, from the commit that added them
    const SONGS = "https://raw.githubusercontent.com/FellippeHeitor/Cloned-Shades/ac0f2e4b286b95804225e145bc7d19d5e852d4b0/";
    const open = QB.func__SndOpen;
    QB.func__SndOpen = name => open.call(QB, /\/music\//.test(name) ? SONGS + name : name);
    // The game starts by itself there, but browsers only allow sound after a tap
    const blocked = new Set(), play = HTMLMediaElement.prototype.play;
    HTMLMediaElement.prototype.play = function () {
        return play.apply(this, arguments).catch(() => { if (this.loop) blocked.add(this); });
    };
    for (const type of ["touchend", "mouseup", "keydown"])
        addEventListener(type, () => { for (const sound of blocked) { blocked.delete(sound); sound.play(); } }, true);
}
