#!/usr/bin/env node
// Makes the sound effects in assets/sounds, from nothing: no recordings are used.
//   node tools/make_sounds.js [folder]        needs ffmpeg
// They sound like the instruments in the songs (kalimba, plucked guitar, hand drum, wood,
// shaker), and use only the notes A C D E G, which fit all of them.
"use strict";
const fs = require("fs"), path = require("path"), { execFileSync } = require("child_process");
const OUT = path.resolve(process.argv[2] || path.join(__dirname, "../assets/sounds")), RATE = 44100;
const NOTES = { C: 0, D: 2, E: 4, G: 7, A: 9, Bb: 10 };
const pitch = name => { const [, note, octave] = name.match(/^([A-G]b?)(\d)$/); return 440 * 2 ** ((NOTES[note] - 9) / 12 + (octave - 4)); };

// The same "random" numbers every time, so the files only change when this one does
let seed = 1;
const random = () => { seed = (seed * 16807) % 2147483647; return seed / 1073741823.5 - 1; };

// A sound is a list of samples; add(...) mixes an instrument into it
class Sound {
    constructor(seconds) { this.dry = new Float64Array(Math.ceil(seconds * RATE)); }
    add(at, length, volume, wave) {
        const start = Math.round(at * RATE), end = Math.min(this.dry.length, start + Math.round(length * RATE));
        for (let i = start; i < end; i++) this.dry[i] += volume * wave((i - start) / RATE);
        return this;
    }
    // A metal tongue: a pure note, a bright click of overtones, and the thumb leaving it
    kalimba(at, note, volume = 1, ring = .5) {
        const w = 2 * Math.PI * pitch(note);
        return this.add(at, ring * 5, volume, t => Math.min(1, t / .002) * (Math.sin(w * t) * Math.exp(-t / ring) + .22 * Math.sin(2 * w * t) * Math.exp(-t / ring * 2.5)
            + .16 * Math.sin(5.4 * w * t) * Math.exp(-t / .035))).noise(at, .02, volume * .12, 2500, .004);
    }
    // A plucked string: noise going round a loop that gets duller (Karplus-Strong)
    guitar(at, note, volume = 1, ring = .996, seconds = 3) {
        const period = RATE / pitch(note) - .5, size = Math.ceil(period) + 2, loop = new Float64Array(Math.ceil(seconds * RATE) + size);
        let soft = 0;
        for (let i = 0; i < Math.floor(period); i++) loop[i] = soft += (random() - soft) * .45;
        for (let i = size; i < loop.length; i++) {
            const from = i - period, whole = Math.floor(from), part = from - whole;
            const a = loop[whole] * (1 - part) + loop[whole + 1] * part, b = loop[whole - 1] * (1 - part) + loop[whole] * part;
            loop[i] += ring * (a + b) / 2;
        }
        return this.add(at, seconds, volume * 1.6, t => loop[Math.round(t * RATE)] * Math.min(1, (seconds - t) * 8));
    }
    // Skin: the note falls as it is hit
    drum(at, from, to, volume = 1, ring = .12) {
        let phase = 0;
        return this.add(at, ring * 6, volume, t => { phase += 2 * Math.PI * (to + (from - to) * Math.exp(-t / .025)) / RATE; return Math.sin(phase) * Math.min(1, t / .001) * Math.exp(-t / ring); })
            .noise(at, .03, volume * .3, 1200, .006);
    }
    wood(at, frequency, volume = 1) {
        const w = 2 * Math.PI * frequency;
        return this.add(at, .12, volume, t => Math.min(1, t / .0007) * (Math.sin(w * t) * Math.exp(-t / .016) + .5 * Math.sin(2.57 * w * t) * Math.exp(-t / .007)));
    }
    // Noise around a frequency; rise makes it a swish instead of a hit
    noise(at, length, volume, frequency, ring, rise = .0005) {
        const f = 2 * Math.sin(Math.PI * frequency / RATE); let low = 0, band = 0;
        return this.add(at, length, volume, t => { const high = random() - low - .7 * band; band += f * high; low += f * band; return band * Math.min(1, t / rise) * Math.exp(-Math.max(0, t - rise) / ring); });
    }
    // Puts it in a small room, sets its peak in decibels, and saves it
    save(name, peak, room = .16) {
        const n = this.dry.length, sides = [0, 23].map(spread => {
            const wet = new Float64Array(n);
            for (const [delay, back] of [[1116, .74], [1188, .73], [1277, .72], [1356, .71]]) {
                const size = delay + spread, line = new Float64Array(size); let dull = 0;
                for (let i = 0; i < n; i++) { const o = line[i % size]; dull += (o - dull) * .6; line[i % size] = this.dry[i] + dull * back; wet[i] += o / 4; }
            }
            for (const size of [556 + spread, 225 + spread]) {
                const line = new Float64Array(size);
                for (let i = 0; i < n; i++) { const o = line[i % size], x = wet[i]; line[i % size] = x + o * .5; wet[i] = o - x * .5; }
            }
            return wet.map((v, i) => (this.dry[i] + v * room * 2) * Math.min(1, (n - i) / (RATE * .05)));
        });
        let top = 0; for (const side of sides) for (const v of side) top = Math.max(top, Math.abs(v));
        const scale = 10 ** (peak / 20) / top, pcm = Buffer.alloc(n * 4);
        for (let i = 0; i < n; i++) sides.forEach((side, s) => pcm.writeInt16LE(Math.round(side[i] * scale * 32767), i * 4 + s * 2));
        const raw = path.join(OUT, name + ".raw");
        fs.writeFileSync(raw, pcm);
        execFileSync("ffmpeg", ["-nostdin", "-v", "error", "-y", "-f", "s16le", "-ar", RATE, "-ac", 2, "-i", raw, "-map_metadata", -1, "-fflags", "+bitexact", "-flags:a", "+bitexact", path.join(OUT, name + ".flac")], { stdio: ["ignore", "inherit", "inherit"], timeout: 20000 });
        fs.unlinkSync(raw);
        console.log(name, (n / RATE).toFixed(2) + " s");
    }
}
fs.mkdirSync(OUT, { recursive: true });

// A block lands, or a number of the countdown: three takes of a hand on a drum
new Sound(.55).drum(0, 210, 88, 1, .075).wood(.001, 520, .35).save("drop1", -7);
new Sound(.55).drum(0, 235, 98, 1, .07).wood(.001, 610, .35).save("drop2", -7);
new Sound(.55).drum(0, 190, 78, 1, .08).wood(.001, 450, .35).save("drop3", -7);

// Merges climb a scale, so that a chain of them plays a tune: A C, C E, E G, G A
[["A4", "C5"], ["C5", "E5"], ["E5", "G5"], ["G5", "A5"]].forEach(([a, b], i) => {
    const s = new Sound(1.3 + i * .15).drum(0, 180, 110, .3, .06).kalimba(0, a, .8, .28).kalimba(.11, b, 1, .4);
    if (i === 3) s.kalimba(.22, "E6", .45, .35).kalimba(.31, "A6", .3, .3); // the darkest shade
    s.save("merge" + (i + 1), -10);
});

// A row: a strummed chord, and sparks above it
{
    const s = new Sound(2.8).drum(0, 170, 82, .8, .14);
    ["A2", "E3", "A3", "C4", "E4", "A4"].forEach((n, i) => s.guitar(i * .022, n, .5, .997, 2.6));
    ["A5", "C6", "E6", "G6", "A6"].forEach((n, i) => s.kalimba(.2 + i * .075, n, .36 - i * .03, .32));
    s.noise(.18, .5, .1, 6000, .15, .1).save("row", -8, .22);
}

// The board is nearly full: fast low drums, and two strings that clash
{
    const s = new Sound(1.5);
    [0, .14, .28, .56, .7, .84].forEach((t, i) => s.drum(t, 190, i % 3 === 2 ? 70 : 92, i % 3 === 2 ? 1 : .7, .1));
    [.28, .84].forEach(t => s.guitar(t, "E3", .5, .99, .6).guitar(t + .008, "Bb3", .4, .99, .6));
    s.save("danger", -5);
}

// A merge or a row in Fill mode, which is a mistake: a string slapped and choked
new Sound(.8).drum(0, 260, 58, 1, .13).guitar(0, "A2", .8, .975, .5).guitar(0, "Bb2", .8, .975, .5).noise(0, .1, .35, 900, .03).save("mistake", -5);

// The end: a tune that walks down to a last low chord
{
    const s = new Sound(4);
    [["E4", 0], ["D4", .24], ["C4", .48], ["A3", .72], ["G3", .96]].forEach(([n, t]) => s.guitar(t, n, .6, .994, 1.4));
    ["A2", "E3", "A3", "C4"].forEach((n, i) => s.guitar(1.36 + i * .035, n, .6, .9975, 2.5));
    s.drum(1.36, 150, 62, 1, .2).drum(1.9, 130, 58, .4, .2).kalimba(1.75, "E5", .2, .6).save("gameover", -7, .22);
}

// Small ones, barely heard: a new block, moving in a menu, choosing in a menu
new Sound(.25).noise(0, .2, 1, 5200, .035, .045).save("appear", -27);
new Sound(.2).wood(0, 880, 1).save("tick", -20, .08);
new Sound(.8).wood(0, 660, .5).kalimba(0, "E5", .7, .16).kalimba(.07, "A5", .8, .2).save("choose", -15);

// New sounds go last: the random numbers of the ones above stay the same

// A new level: three steps up, with a drum pushing on
{
    const s = new Sound(2).drum(0, 190, 90, .6, .09).drum(.14, 190, 90, .6, .09).drum(.28, 170, 78, 1, .13);
    [["E5", 0], ["G5", .14], ["A5", .28], ["E6", .28]].forEach(([n, t]) => s.kalimba(t, n, .7, .4));
    s.guitar(.28, "A2", .5, .997, 1.6).guitar(.29, "E3", .5, .997, 1.6).save("level", -9);
}
