#!/usr/bin/env node
// Builds a QB64 program for the browser with QBJS, without changing its source.
//   node trial/build.js <program.bas> <output folder> [path to qbjs]
"use strict";
const fs = require("fs"), path = require("path"), os = require("os");

async function build(program, out, qbjs) {
    const compiler = await require(path.join(qbjs, "qb2js.js")).QBCompiler();
    const js = await compiler.compile(fs.readFileSync(program, "utf8"));
    const problems = compiler.getWarnings().map(w => (w.mtype ? "error" : "warning") + " line " + w.line + ": " + w.text);
    new (require("vm").Script)("async function f() {\n" + js + "\n}", { filename: "program.js" }); // valid JavaScript?
    fs.rmSync(out, { recursive: true, force: true });
    for (const [from, to] of [["qb.js"], ["vfs.js"], ["gx/gx.js"], ["gx/__gx_font_default.png"],
        ["gx/__gx_font_default_black.png"], ["util/pako.2.1.0.min.js", "pako.2.1.0.min.js"], ["qbjs.woff2"],
        ["export/qbjs.css", "qbjs.css"], ["LICENSE", "QBJS-LICENSE.txt"]]) {
        const target = path.join(out, to || from);
        fs.mkdirSync(path.dirname(target), { recursive: true });
        fs.copyFileSync(path.join(qbjs, from), target);
    }
    for (const f of ["index.html", "platform.js"]) fs.copyFileSync(path.join(__dirname, "web", f), path.join(out, f));
    fs.writeFileSync(path.join(out, "program.js"), "async function __qbjs_run() {\n" + js + "\n}\n");
    fs.cpSync(path.join(__dirname, "..", "assets"), path.join(out, "assets"), { recursive: true });
    return problems;
}
module.exports = build;

if (require.main === module) {
    const [program, out, qbjs] = process.argv.slice(2);
    if (!out) { console.log("Usage: node trial/build.js <program.bas> <output folder> [path to qbjs]"); process.exit(1); }
    build(program, out, path.resolve(qbjs || path.join(os.homedir(), "git", "qbjs")))
        .then(p => { p.forEach(x => console.log(x)); console.log("Built " + out); process.exit(p.some(x => x.startsWith("error")) ? 1 : 0); })
        .catch(e => { console.error(e); process.exit(1); });
}
