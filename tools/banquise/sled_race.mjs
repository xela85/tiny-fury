// Draws the props of the sled race (Yéti fight, banquise) to PNG, outlined like him.
// usage: node tools/banquise/sled_race.mjs   -> assets/ai/glacier/race/*.png (CC0, made for Tiny Fury)
import { createRequire } from "module";
import { mkdirSync } from "fs";
const require = createRequire(import.meta.url);
let playwright;
try { playwright = require("playwright"); } catch { playwright = require("/opt/node-tools/node_modules/playwright"); }
const INK = "#1c2740";
const OUT = "assets/ai/glacier/race";
const svg = (w, h, body) => `<svg xmlns="http://www.w3.org/2000/svg" width="${w}" height="${h}" viewBox="0 0 ${w} ${h}" stroke-linejoin="round" stroke-linecap="round">${body}</svg>`;

// The sled goes to the right (nose curled up on the right). Bottom = runners.
const WOOD = `<linearGradient id="w" x1="0" x2="0" y1="0" y2="1"><stop offset="0" stop-color="#6fa8f0"/><stop offset=".5" stop-color="#3f74cf"/><stop offset="1" stop-color="#27509c"/></linearGradient>`;
function sledBack() {
  return svg(560, 180, `<defs>${WOOD}</defs>
    <path d="M44 62 L420 62 C470 62 500 40 506 14" fill="none" stroke="${INK}" stroke-width="26"/>
    <path d="M44 62 L420 62 C470 62 500 40 506 14" fill="none" stroke="#2f5cae" stroke-width="14"/>`);
}
function sledFront() {
  let posts = "";
  for (const x of [96, 236, 376]) posts += `<path d="M${x} 104 L${x - 12} 152" stroke="${INK}" stroke-width="22"/><path d="M${x} 104 L${x - 12} 152" stroke="#f0b23c" stroke-width="11"/>`;
  return svg(560, 180, `<defs>${WOOD}</defs>
    ${posts}
    <path d="M30 158 L420 158 C492 158 532 120 528 70 C526 44 500 40 494 60" fill="none" stroke="${INK}" stroke-width="24"/>
    <path d="M30 158 L420 158 C492 158 532 120 528 70 C526 44 500 40 494 60" fill="none" stroke="#e9f3ff" stroke-width="12"/>
    <path d="M34 164 L420 164" stroke="#9db8dc" stroke-width="4"/>
    <path d="M26 74 L430 74 C470 74 496 56 506 30 C522 40 522 74 496 96 C478 110 456 114 430 114 L26 114 C14 114 14 74 26 74 Z" fill="url(#w)" stroke="${INK}" stroke-width="8"/>
    <path d="M40 86 L426 86 C454 86 474 78 488 66" fill="none" stroke="#bfe0ff" stroke-width="6" opacity=".9"/>
    <path d="M60 101 L200 101 M230 101 L400 101" stroke="#1f4587" stroke-width="4" opacity=".6"/>
    ${[70, 236, 400].map(x => `<circle cx="${x}" cy="95" r="8" fill="#ffd447" stroke="${INK}" stroke-width="4"/>`).join("")}`);
}
function pine() {
  const tier = (y, w, h, f) => `<path d="M160 ${y - h} C${160 + w * .35} ${y - h * .45} ${160 + w * .7} ${y - h * .2} ${160 + w} ${y} C${160 + w * .6} ${y + 16} ${160 + w * .4} ${y - 4} 160 ${y + 14} C${160 - w * .4} ${y - 4} ${160 - w * .6} ${y + 16} ${160 - w} ${y} C${160 - w * .7} ${y - h * .2} ${160 - w * .35} ${y - h * .45} 160 ${y - h} Z" fill="${f}" stroke="${INK}" stroke-width="7"/>
    <path d="M160 ${y - h + 4} C${160 - w * .3} ${y - h * .5} ${160 - w * .62} ${y - h * .22} ${160 - w * .9} ${y - 4} C${160 - w * .5} ${y - h * .12} ${160 - w * .3} ${y - h * .36} ${160 - w * .1} ${y - h * .4} C${160 + w * .1} ${y - h * .3} ${160 + w * .25} ${y - h * .36} ${160 + w * .34} ${y - h * .42} C${160 + w * .2} ${y - h * .6} 172 ${y - h * .8} 160 ${y - h + 4} Z" fill="#f7fcff"/>`;
  return svg(320, 440, `<defs><linearGradient id="g" x1="0" x2="1"><stop offset="0" stop-color="#4f9a86"/><stop offset="1" stop-color="#23594f"/></linearGradient></defs>
    <path d="M142 360 L138 432 L184 432 L178 360 Z" fill="#7a4d2c" stroke="${INK}" stroke-width="7"/>
    ${tier(372, 136, 160, "url(#g)")}${tier(272, 108, 150, "url(#g)")}${tier(170, 78, 150, "url(#g)")}`);
}
function snowman() {
  return svg(240, 270, `<defs><radialGradient id="s" cx=".35" cy=".28" r=".95"><stop offset="0" stop-color="#ffffff"/><stop offset=".62" stop-color="#e4f2fd"/><stop offset="1" stop-color="#9cc3e6"/></radialGradient></defs>
    <path d="M58 158 C34 146 22 130 12 104 M24 128 L6 128 M182 158 C206 146 218 130 228 104 M216 128 L234 128" fill="none" stroke="${INK}" stroke-width="12"/>
    <path d="M58 158 C34 146 22 130 12 104 M182 158 C206 146 218 130 228 104" fill="none" stroke="#8a5a30" stroke-width="5"/>
    <ellipse cx="120" cy="196" rx="82" ry="68" fill="url(#s)" stroke="${INK}" stroke-width="7"/>
    <circle cx="120" cy="92" r="56" fill="url(#s)" stroke="${INK}" stroke-width="7"/>
    <path d="M66 130 C98 152 142 152 174 130 L180 148 C142 172 98 172 60 148 Z" fill="#8a55d8" stroke="${INK}" stroke-width="6"/>
    <path d="M150 156 L176 206 L150 214 L132 162 Z" fill="#a673ee" stroke="${INK}" stroke-width="6"/>
    <path d="M76 52 C82 18 158 18 164 52 C140 62 100 62 76 52 Z" fill="#37b6a4" stroke="${INK}" stroke-width="6"/><circle cx="120" cy="20" r="14" fill="#fff" stroke="${INK}" stroke-width="5"/>
    <circle cx="98" cy="86" r="8" fill="${INK}"/><circle cx="140" cy="86" r="8" fill="${INK}"/><circle cx="101" cy="83" r="2.6" fill="#fff"/><circle cx="143" cy="83" r="2.6" fill="#fff"/>
    <path d="M118 98 L118 112 L66 110 Z" fill="#ff9430" stroke="${INK}" stroke-width="5"/>
    <path d="M102 122 C114 132 132 132 144 120" fill="none" stroke="${INK}" stroke-width="5"/>
    <circle cx="112" cy="192" r="7" fill="${INK}"/><circle cx="112" cy="222" r="7" fill="${INK}"/>`);
}
// Arrow flag planted at the lip of a ramp: "up and away!".
function flag() {
  return svg(170, 260, `<path d="M40 250 L40 20" stroke="${INK}" stroke-width="18"/><path d="M40 250 L40 20" stroke="#f0b23c" stroke-width="8"/>
    <path d="M46 24 C80 8 112 44 156 28 L150 112 C112 128 80 92 46 108 Z" fill="#ff5a4d" stroke="${INK}" stroke-width="7"/>
    <path d="M78 92 L104 44 L126 94 L102 82 Z" fill="#ffe45c" stroke="${INK}" stroke-width="5"/>`);
}
mkdirSync(OUT, { recursive: true });
const browser = await playwright.chromium.launch();
const page = await browser.newPage();
for (const [name, s] of Object.entries({ sled_back: sledBack(), sled_front: sledFront(), pine: pine(), snowman: snowman(), flag: flag() })) {
  const [, w, h] = s.match(/width="(\d+)" height="(\d+)"/).map(Number);
  await page.setViewportSize({ width: w, height: h });
  await page.setContent(`<style>*{margin:0}svg{display:block}</style>${s}`);
  await page.screenshot({ path: `${OUT}/${name}.png`, omitBackground: true });
}
await browser.close();
