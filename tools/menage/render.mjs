// Renders the SVG art of the Menage world to PNG (Playwright's Chromium).
// usage: node tools/menage/render.mjs <outdir> [name ...]   then build.py
import { createRequire } from "module";
import fs from "fs";
import * as rooms from "./rooms.mjs";
const require = createRequire(import.meta.url);
let playwright;
try { playwright = require("playwright"); } catch { playwright = require("/opt/node-tools/node_modules/playwright"); }
const all = {};
for (const [k, f] of Object.entries(rooms)) all[k] = f;
try { const o = await import("./objects.mjs"); for (const [k, f] of Object.entries(o.ART)) all[k] = f; } catch (e) { if (e.code !== "ERR_MODULE_NOT_FOUND") throw e; }
const [out, ...names] = process.argv.slice(2);
fs.mkdirSync(out, { recursive: true });
const browser = await playwright.chromium.launch();
const page = await browser.newPage();
for (const name of names.length ? names : Object.keys(all)) {
  const s = all[name]();
  const [, w, h] = s.match(/width="(\d+)" height="(\d+)"/).map(Number);
  await page.setViewportSize({ width: w, height: h });
  await page.setContent(`<style>*{margin:0}svg{display:block}</style>${s}`);
  await page.screenshot({ path: `${out}/${name}.png`, omitBackground: true });
  console.log(name, w, h);
}
await browser.close();
