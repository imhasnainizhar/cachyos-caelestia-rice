#!/usr/bin/env node
// Recolor the running Spotify client instantly (no restart) by setting the
// --spice-* CSS variables over Spotify's local remote-debugging port.
// Colours come from ~/.config/spicetify/Themes/caelestia/color.ini (written by the Caelestia CLI).
const fs = require("fs");
const os = require("os");
const PORT = process.env.SPOTIFY_DEBUG_PORT || 9222;
const ini = fs.readFileSync(`${os.homedir()}/.config/spicetify/Themes/caelestia/color.ini`, "utf8");

// take the first [section]
const vars = {};
let inSection = false;
for (const raw of ini.split("\n")) {
  const line = raw.replace(/[;#].*$/, "").trim();
  if (!line) continue;
  if (line.startsWith("[")) { if (inSection) break; inSection = true; continue; }
  const m = line.match(/^([\w-]+)\s*=\s*([0-9a-fA-F]{6})/);
  if (m) vars[m[1]] = m[2];
}
if (!Object.keys(vars).length) { console.error("no colours in color.ini"); process.exit(1); }

const css = [];
for (const [k, hex] of Object.entries(vars)) {
  const r = parseInt(hex.slice(0, 2), 16), g = parseInt(hex.slice(2, 4), 16), b = parseInt(hex.slice(4, 6), 16);
  css.push([`--spice-${k}`, `#${hex}`], [`--spice-rgb-${k}`, `${r},${g},${b}`]);
}
const expr = `(() => { const s = document.documentElement.style; ${css
  .map(([k, v]) => `s.setProperty(${JSON.stringify(k)}, ${JSON.stringify(v)});`).join(" ")} return ${css.length}; })()`;

(async () => {
  const ctl = new AbortController();
  setTimeout(() => ctl.abort(), 4000);
  const targets = await (await fetch(`http://127.0.0.1:${PORT}/json`, { signal: ctl.signal })).json();
  const pages = targets.filter(t => t.type === "page" && t.webSocketDebuggerUrl);
  if (!pages.length) throw new Error("no Spotify page target");
  for (const page of pages) {
    await new Promise((resolve) => {
      const ws = new WebSocket(page.webSocketDebuggerUrl);
      const done = () => { try { ws.close(); } catch {} resolve(); };
      const t = setTimeout(done, 3000);
      ws.onopen = () => ws.send(JSON.stringify({ id: 1, method: "Runtime.evaluate", params: { expression: expr } }));
      ws.onmessage = (ev) => { const m = JSON.parse(ev.data); if (m.id === 1) { clearTimeout(t); console.log("recolored", page.url, m.result?.result?.value); done(); } };
      ws.onerror = () => { clearTimeout(t); done(); };
    });
  }
})().catch(e => { console.error("spotify live recolor:", e.message); process.exit(1); });
