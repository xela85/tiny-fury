// Draws the three fruits of the T-Rex fight (outlined like him) to PNG.
// usage: node tools/jungle/fruits.mjs   -> assets/ai/objets/fruit_*.png (CC0, made for Tiny Fury)
import { createRequire } from "module";
const require = createRequire(import.meta.url);
let playwright;
try { playwright = require("playwright"); } catch { playwright = require("/opt/node-tools/node_modules/playwright"); }
const INK = "#1d2416";
const svg = (w, h, body) => `<svg xmlns="http://www.w3.org/2000/svg" width="${w}" height="${h}" viewBox="0 0 ${w} ${h}" stroke-linejoin="round" stroke-linecap="round">${body}</svg>`;

function banana() {
  const one = (a, k) => `<g transform="translate(120 34) rotate(${a}) scale(${k})">
    <path d="M-13 0 C-34 40 -30 96 6 126 C14 130 20 122 14 114 C2 86 6 40 14 2 Z" fill="url(#b)" stroke="${INK}" stroke-width="6"/>
    <path d="M-2 14 C-14 52 -10 88 6 112" fill="none" stroke="#c98a12" stroke-width="4" opacity=".7"/>
    <path d="M-17 28 C-24 52 -21 76 -12 92" fill="none" stroke="#fff6b8" stroke-width="6" opacity=".9"/>
    <path d="M4 124 C10 131 20 124 14 114 Z" fill="#5b3a14" stroke="${INK}" stroke-width="4"/></g>`;
  return svg(240, 180, `<defs><linearGradient id="b" x1="0" x2="1"><stop offset="0" stop-color="#ffe95c"/><stop offset=".55" stop-color="#ffcf2e"/><stop offset="1" stop-color="#e79c17"/></linearGradient></defs>
    ${one(62, .95)}${one(-62, .95)}${one(34, 1.02)}${one(-34, 1.02)}${one(0, 1.08)}
    <path d="M102 40 C100 24 108 8 116 6 L130 8 C134 20 138 28 138 42 C128 52 112 52 102 40 Z" fill="#8a9a2c" stroke="${INK}" stroke-width="6"/>`);
}
function pineapple() {
  let grid = "";
  for (let i = -6; i < 9; i++) grid += `<path d="M${i * 30 - 60} 330 L${i * 30 + 140} 110 M${i * 30 + 140} 330 L${i * 30 - 60} 110" stroke="#a85a10" stroke-width="5" opacity=".75"/>`;
  let eyes = "";
  for (let r = 0; r < 6; r++) for (let c = 0; c < 6; c++) eyes += `<circle cx="${c * 30 + (r % 2) * 15 + 6}" cy="${r * 33 + 137}" r="4.5" fill="#ffe27a"/>`;
  const leaf = (a, l, f) => `<path transform="translate(90 122) rotate(${a})" d="M-15 0 C-20 ${-l * .5} -8 ${-l * .8} 0 ${-l} C8 ${-l * .8} 20 ${-l * .5} 15 0 Z" fill="${f}" stroke="${INK}" stroke-width="6"/>`;
  return svg(180, 310, `<defs><radialGradient id="p" cx=".35" cy=".3" r=".9"><stop offset="0" stop-color="#ffd24a"/><stop offset=".6" stop-color="#f2a01f"/><stop offset="1" stop-color="#c76a12"/></radialGradient><clipPath id="c"><rect x="16" y="112" width="148" height="190" rx="70"/></clipPath></defs>
    ${leaf(-58, 82, "#3f8a34")}${leaf(58, 82, "#3f8a34")}${leaf(-32, 104, "#58a83e")}${leaf(32, 104, "#58a83e")}${leaf(0, 114, "#7cc843")}
    <rect x="16" y="112" width="148" height="190" rx="70" fill="url(#p)"/><g clip-path="url(#c)">${grid}${eyes}</g>
    <path d="M36 172 C32 190 32 214 38 236" fill="none" stroke="#fff3b0" stroke-width="9" opacity=".8"/>
    <rect x="16" y="112" width="148" height="190" rx="70" fill="none" stroke="${INK}" stroke-width="7"/>`);
}
function melon() {
  let s = "";
  for (const [x, w] of [[36, 15], [82, 20], [140, 24], [198, 20], [244, 15]]) {
    const b = (x - 140) * .5;
    s += `<path d="M140 16 C${x + b * .9} 50 ${x + b * .9} 180 140 214" fill="none" stroke="#1f6b2c" stroke-width="${w}" stroke-dasharray="26 5" stroke-linejoin="bevel"/>`;
  }
  return svg(280, 232, `<defs><radialGradient id="m" cx=".36" cy=".28" r=".9"><stop offset="0" stop-color="#a6e067"/><stop offset=".6" stop-color="#5fb545"/><stop offset="1" stop-color="#2f7d34"/></radialGradient><clipPath id="c"><ellipse cx="140" cy="120" rx="130" ry="104"/></clipPath></defs>
    <path d="M140 20 C136 8 144 4 156 5" fill="none" stroke="${INK}" stroke-width="13"/><path d="M140 20 C136 8 144 4 156 5" fill="none" stroke="#8a9a2c" stroke-width="6"/>
    <ellipse cx="140" cy="120" rx="130" ry="104" fill="url(#m)"/><g clip-path="url(#c)">${s}</g>
    <path d="M42 92 C54 62 76 46 98 40" fill="none" stroke="#f1ffd0" stroke-width="12" opacity=".85"/>
    <ellipse cx="140" cy="120" rx="130" ry="104" fill="none" stroke="${INK}" stroke-width="8"/>`);
}
const browser = await playwright.chromium.launch();
const page = await browser.newPage();
for (const [name, s] of Object.entries({ banana: banana(), pineapple: pineapple(), melon: melon() })) {
  const [, w, h] = s.match(/width="(\d+)" height="(\d+)"/).map(Number);
  await page.setViewportSize({ width: w, height: h });
  await page.setContent(`<style>*{margin:0}svg{display:block}</style>${s}`);
  await page.screenshot({ path: `assets/ai/objets/fruit_${name}.png`, omitBackground: true });
}
await browser.close();
