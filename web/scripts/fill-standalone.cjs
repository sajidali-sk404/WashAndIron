/* eslint-disable @typescript-eslint/no-require-imports -- preload scripts must be CommonJS */
// Run by build-windows.mjs after `next build`: add the files Next's tracing leaves out, and stub the image library Workers cannot run.
const fs = require("node:fs"), path = require("node:path");
const store = "node_modules/.pnpm", out = ".next/standalone/node_modules/.pnpm";
for (const dir of fs.readdirSync(out)) {
  if (dir.startsWith("next@")) {
    const lib = "node_modules/next/dist/server/lib";
    for (const f of fs.readdirSync(path.join(store, dir, lib))) if (f.startsWith("native-route") && f.endsWith(".js"))
      fs.copyFileSync(path.join(store, dir, lib, f), path.join(out, dir, lib, f)), console.log("added", f);
  }
  if (dir.startsWith("sharp@")) {
    fs.writeFileSync(path.join(out, dir, "node_modules/sharp/dist/sharp.cjs"), "module.exports = null;\n");
    console.log("stubbed sharp");
  }
}
