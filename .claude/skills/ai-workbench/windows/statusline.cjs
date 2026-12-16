// Claude supplies session metrics on stdin. Never read credentials or make network calls.
const fs = require("node:fs");
const path = require("node:path");
const s = JSON.parse(fs.readFileSync(0, "utf8") || "{}");
const clean = v => String(v).replace(/[\x00-\x1f\x7f-\x9f]/g, "");
const color = (rgb, text) => "\x1b[38;2;" + rgb + "m" + clean(text) + "\x1b[0m";
const parts = [
  color("57;255;20", path.basename(s.workspace?.current_dir || s.cwd || process.cwd())),
  color("180;140;255", s.model?.display_name || "Claude")
];
for (const [label, value] of [["ctx", s.context_window?.used_percentage], ["5h", s.rate_limits?.five_hour?.used_percentage]]) {
  if (!Number.isFinite(value)) continue;
  const n = Math.max(0, Math.min(100, Math.round(value)));
  const filled = Math.round(n / 10);
  parts.push(color(n >= 85 ? "255;77;109" : "0;255;249",
    label + " " + "█".repeat(filled) + "░".repeat(10 - filled) + " " + n + "%"));
}
console.log(parts.join("  "));
