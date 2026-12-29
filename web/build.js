#!/usr/bin/env node
// Builds the game for the browser with QBJS, from the same source as the desktop version.
//   node web/build.js <output folder> [path to qbjs]
//   node web/build.js --source [file]    only prints the source as a single file
"use strict";
const fs = require("fs"), path = require("path"), os = require("os");
const ROOT = path.dirname(__dirname);

// QBJS takes a single file: put the $INCLUDE files in place
function source(file = path.join(ROOT, "shadyblocks.bas")) {
    return fs.readFileSync(file, "latin1").replace(/^\s*'\$INCLUDE:\s*'(.+?)'.*$/gim, (_, name) => source(path.join(path.dirname(file), name)));
}

async function build(out, qbjs) {
    const compiler = await require(path.join(qbjs, "qb2js.js")).QBCompiler();
    const js = await compiler.compile(source());
    // QBJS leaves out what it doesn't know and only warns, so every warning counts
    const problems = compiler.getWarnings().map(w => "line " + w.line + " (see --source): " + w.text);
    if (problems.length) throw new Error(problems.join("\n"));
    new (require("vm").Script)("async function f() {\n" + js + "\n}", { filename: "program.js" }); // valid JavaScript?
    fs.mkdirSync(out, { recursive: true });
    for (const [from, to] of [["qb.js"], ["vfs.js"], ["gx/gx.js"], ["gx/__gx_font_default.png"],
        ["gx/__gx_font_default_black.png"], ["util/pako.2.1.0.min.js", "pako.2.1.0.min.js"], ["qbjs.woff2"],
        ["export/qbjs.css", "qbjs.css"], ["LICENSE", "QBJS-LICENSE.txt"], ["3rd-party-licenses.html", "QBJS-3rd-party-licenses.html"]]) {
        const target = path.join(out, to || from);
        fs.mkdirSync(path.dirname(target), { recursive: true });
        fs.copyFileSync(path.join(qbjs, from), target);
    }
    for (const f of ["index.html", "platform.js", "icon.png"]) fs.copyFileSync(path.join(__dirname, f), path.join(out, f));
    for (const f of ["LICENSE", "credits.txt"]) fs.copyFileSync(path.join(ROOT, f), path.join(out, f));
    fs.writeFileSync(path.join(out, "program.js"), "async function __qbjs_run() {\n" + js + "\n}\n");
    fs.cpSync(path.join(ROOT, "assets"), path.join(out, "assets"), { recursive: true, filter: f => !/\.ico$|icon\.png$/.test(f) });
}

const [out, qbjs] = process.argv.slice(2);
if (out === "--source") process.stdout.write(source(qbjs && path.resolve(qbjs)), "latin1");
else if (!out) { console.log("Usage: node web/build.js <output folder> [path to qbjs]"); process.exit(1); }
else build(path.resolve(out), path.resolve(qbjs || path.join(os.homedir(), "git", "qbjs")))
    .then(() => { console.log("Built " + out); process.exit(0); })
    .catch(e => { console.error(e.message); process.exit(1); });
