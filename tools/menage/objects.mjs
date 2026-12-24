// Characters and objects of the Menage world: crisp ink outlines (they must
// stand out on the watercolour rooms), soft pigment inside. Everything that
// moves in pieces is exported piece by piece (cut-out skeleton, see
// docs/ANIMATION_SQUELETTE.md): one drawing, never several poses.
import { INK, svg, lin, rad, g, rect, el, p, line, ink, inkEl, inkRect, star, fluff, rng } from "./lib.mjs";

const t = (body, attrs = "") => `<g filter="url(#tint)" ${attrs}>${body}</g>`;
const eye = (x, y, r, look = -0.3, lid = "") => inkEl(x, y, r, r * 1.15, "#fff", 4) + el(x + r * look, y + r * 0.1, r * 0.52, r * 0.62, INK) + el(x + r * look - r * 0.16, y - r * 0.2, r * 0.18, r * 0.2, "#fff") + lid;

// --- Mouton de poussiere (dust sheep), 340 x 300, faces left ------------------
const SHEEP_DEFS = rad("wool", "#e9e4f2", "#b9b0cd", "#8b80a8") + rad("face", "#8a7d99", "#6a5d7c", "#4d4260");
const leg = (x, y, k = 1) => ink(`M${x - 13} ${y} v${40 * k} q-14 4 -14 18 h38 q4 -10 2 -58Z`, "#574a6c", 5);
const SHEEP = {
  leg_far_front: () => leg(122, 222, 0.9), leg_far_back: () => leg(250, 220, 0.9),
  leg_near_front: () => leg(152, 226), leg_near_back: () => leg(280, 226),
  body: () => t(ink(fluff(205, 158, 112, 80, 15, 0.58, 3), "url(#wool)", 6)) +
    line("M150 120 q14 -16 28 0 M210 98 q16 -14 30 2 M250 150 q16 -14 28 4 M180 180 q14 -14 28 2 M226 204 q14 -12 26 0", "#8277a0", 5, 'opacity=".75"') +
    // things caught in the dust: a button, a crumb, a paper clip
    inkEl(262, 118, 15, 15, "#ff8f7a", 4) + el(257, 116, 2.6, 2.6, INK) + el(267, 120, 2.6, 2.6, INK) + ink("M196 146 l16 -8 l9 13 l-16 9Z", "#f0c26a", 4) + line("M150 158 q-10 24 8 24 q14 -2 8 -24 q-10 -12 -10 6 q-2 12 6 10", "#6fb4d8", 4),
  head: () => t(inkEl(152, 112, 24, 13, "#6a5d7c", 5, 'transform="rotate(-24 152 112)"') + ink("M42 132 q-8 -58 46 -64 q56 -2 58 54 q0 52 -48 62 q-48 4 -56 -52Z", "url(#face)", 6)) +
    t(ink(fluff(104, 70, 44, 27, 9, 0.6, 5), "url(#wool)", 6)) + eye(72, 122, 14) + eye(108, 124, 15) +
    line("M54 101 l26 8 M126 103 l-24 8", INK, 6) + el(58, 152, 5, 4, "#2f2030") + line("M62 166 q12 8 26 -2", INK, 5) + el(120, 148, 10, 6, "#ff9db4", 'opacity=".55"'),
};
// --- Mite (moth), 320 x 280, faces left -----------------------------------------
const MOTH_DEFS = rad("wing", "#fff0c9", "#e9bd84", "#bf8353") + rad("fur", "#fff8ea", "#ead3b0", "#c9a67c");
const MOTH = {
  wing_far: () => t(ink("M168 128 q-10 -110 58 -116 q56 10 34 74 q-14 40 -92 42Z", "#d8a870", 6)) + inkEl(222, 58, 15, 15, "#fff0c9", 4),
  body: () => t(ink(fluff(178, 156, 74, 40, 13, 0.6, 9), "url(#fur)", 6)) + line("M190 128 q8 28 0 56 M216 134 q8 22 0 46", "#b98e60", 7, 'opacity=".7"'),
  wing_near: () => t(ink("M176 140 q40 -122 118 -98 q42 26 4 78 q26 30 -4 54 q-60 16 -118 -34Z", "url(#wing)", 6)) + inkEl(258, 84, 20, 19, "#ff9f86", 4) + el(258, 84, 8, 8, INK) + inkEl(262, 148, 12, 11, "#8fd0c4", 4) + line("M192 138 q24 -40 40 -46 M196 146 q24 0 44 0", "#a87246", 4, 'opacity=".7"'),
  legs_front: () => line("M138 184 q-6 18 -18 20 M166 192 q-2 18 -12 24", INK, 6), legs_back: () => line("M198 192 q2 18 -6 26 M222 186 q6 16 0 26", INK, 6),
  head: () => line("M96 104 q-14 -46 -48 -52 M112 100 q4 -50 -18 -72", INK, 6) + el(46, 52, 8, 8, "#ff9f86", `stroke="${INK}" stroke-width="4"`) + el(92, 28, 8, 8, "#ff9f86", `stroke="${INK}" stroke-width="4"`) + t(ink(fluff(104, 146, 48, 44, 12, 0.6, 2), "url(#fur)", 6)) + eye(80, 142, 17) + eye(116, 142, 17) + line("M80 172 q12 10 24 0", INK, 5) + el(134, 166, 9, 6, "#ff9db4", 'opacity=".7"'),
};
const all = (parts, w, h, defs) => svg(w, h, Object.values(parts).map((f) => f()).join(""), defs);

// --- Aspirosaure, 760 x 620: a vacuum cleaner dinosaur (faces left) --------------
const BOSS_DEFS = rad("shell", "#ff9c86", "#ee5a55", "#b9333f") + rad("shell2", "#ffa3c0", "#c95aa8", "#7d3a94") + rad("belly", "#fff8e6", "#ffe5b8", "#eec389") + lin("plate", "#ffd76a", "#f0953a") + rad("rub", "#6d6478", "#453c52", "#2f283b") + lin("glass", "#dff6ff", "#9ad4ea");
const wheel = (x, y, r) => t(inkEl(x, y, r, r, "url(#rub)", 8)) + inkEl(x, y, r * 0.55, r * 0.55, "#ffd76a", 6) + p(star(x, y, r * 0.36), "#fff6d8") + line(`M${x - r * 0.72} ${y - r * 0.3} q${r * 0.14} ${-r * 0.34} ${r * 0.4} ${-r * 0.46}`, "#fff", 7, 'opacity=".45"');
function boss(mood) {
  const shell = mood === "plugged" ? "url(#shell2)" : "url(#shell)";
  let b = "";
  // tail = the power cord with its plug
  b += line("M640 440 C740 440 700 300 650 330 C600 360 690 420 716 300", INK, 24) + line("M640 440 C740 440 700 300 650 330 C600 360 690 420 716 300", "#8a7fa0", 12);
  b += ink("M700 306 l-8 -46 q22 -22 48 -4 l0 48Z", "#ffe08a", 6) + line("M706 252 l-4 -32 M730 252 l2 -32", INK, 13) + line("M706 250 l-4 -28 M730 250 l2 -28", "#c9d3e0", 6);
  // back plates
  for (const [x, y, s, r] of [[300, 128, 1, -16], [388, 96, 1.25, -4], [486, 104, 1.3, 9], [574, 150, 1.1, 24], [634, 226, 0.9, 42]]) b += t(ink(`M${-36 * s} 26 Q${-22 * s} ${-44 * s} 0 ${-66 * s} Q${24 * s} ${-44 * s} ${38 * s} 26Z`, "url(#plate)", 7, `transform="translate(${x} ${y}) rotate(${r})"`));
  // body shell
  b += t(ink("M96 300 C92 170 210 104 380 100 C570 96 676 200 676 360 C676 480 620 520 520 524 H210 C130 520 98 430 96 300Z", shell, 9));
  b += t(ink("M112 392 C150 470 250 448 330 456 C440 466 560 470 668 420 C660 494 606 524 520 524 H210 C148 520 122 460 112 392Z", "url(#belly)", 6));
  b += p("M230 166 q90 -48 190 -44 q-120 12 -170 66 q-34 18 -20 -22Z", "#fff", 'opacity=".5"');
  // air grille + big button
  for (let i = 0; i < 4; i++) b += line(`M${520 + i * 26} ${250 + i * 5} v74`, "#7d2635", 11, 'opacity=".75"');
  b += inkEl(440, 200, 30, 25, mood === "happy" ? "#7fd68a" : "#ffe08a", 6) + line("M440 186 v14", INK, 6);
  b += wheel(540, 522, 86) + wheel(228, 548, 56);
  // little arms
  b += t(ink("M330 402 q-44 6 -58 40 q2 22 26 18 q30 -26 56 -30Z", shell, 7));
  // neck ring where the hose starts
  b += t(inkEl(112, 330, 40, 62, "#5c5268", 8)) + inkEl(100, 330, 24, 42, "#2f283b", 5);
  // face
  const brow = (d) => line(d, INK, 13);
  if (mood === "happy") {
    b += line("M186 250 q26 -40 54 0 M284 244 q28 -40 58 0", INK, 12) + line("M196 352 q54 54 118 -4", INK, 10) + ink("M222 370 q34 26 70 -4 q-6 34 -36 34 q-26 0 -34 -30Z", "#ff8fa8", 5);
  } else if (mood === "plugged") {
    b += eye(212, 236, 46, 0) + eye(312, 230, 50, 0) + brow("M160 176 q34 -26 66 -8") + brow("M290 158 q38 -18 70 10") + inkEl(262, 356, 24, 18, "#5a2436", 6);
    b += line("M360 140 q26 20 6 40", "#8fd4f0", 12) + line("M140 190 q-22 20 -4 36", "#8fd4f0", 12);
  } else if (mood === "angry") {
    b += eye(214, 240, 40, -0.35) + eye(312, 236, 44, -0.35) + brow("M156 186 L252 222") + brow("M372 176 L276 220") + line("M196 354 q52 -34 116 -6", INK, 10) + p("M222 340 l10 20 l12 -24Z M270 332 l8 22 l14 -20Z", "#fff", `stroke="${INK}" stroke-width="4"`);
  } else {
    b += eye(214, 240, 40, -0.3) + eye(312, 236, 44, -0.3) + brow("M166 190 q34 -20 62 2") + brow("M286 182 q36 -16 66 8") + line("M200 344 q50 30 108 -4", INK, 10) + p("M232 354 l8 20 l14 -18Z", "#fff", `stroke="${INK}" stroke-width="4"`);
  }
  b += el(176, 312, 24, 15, "#ffb9a8", 'opacity=".75"') + el(364, 308, 26, 16, "#ffb9a8", 'opacity=".75"');
  return svg(760, 620, b, BOSS_DEFS);
}
const nozzle = () => svg(300, 260, t(ink("M176 20 q74 -6 78 54 l6 90 h-104Z", "#5c5268", 8)) + t(ink("M30 236 q0 -78 90 -86 h128 q40 4 40 50 v36Z", "url(#shell)", 9)) + ink("M22 224 h270 q8 0 8 12 t-8 12 h-270 q-10 0 -10 -12 t10 -12Z", "url(#plate)", 6) + line("M70 190 q20 -20 56 -22", "#fff", 9, 'opacity=".6"'), BOSS_DEFS);

const DEFS = lin("wood", "#eebb7a", "#b97a42", 1, 0) + lin("straw", "#ffe08a", "#e0a03e") + rad("red", "#ff9c86", "#ee5a55", "#b9333f") + rad("blue", "#a9dcf7", "#5aa8de", "#3472b4") + rad("yel", "#fff0a0", "#ffd04a", "#e09a2c") + rad("gre", "#c0ecb0", "#74c47a", "#3f9058") + rad("pin", "#ffd0e0", "#ff94b4", "#d85f8c") + rad("whi", "#ffffff", "#f3f0f7", "#cfc9dd") + rad("pur", "#dcc4f7", "#a988dc", "#7455aa") + rad("mud", "#a5835a", "#7a5c3e", "#54402e") + rad("jam", "#d86a7c", "#a8384e", "#742438");
const shine = (d, w = 9) => line(d, "#fff", w, 'opacity=".6"');
const O = (w, h, b) => () => svg(w, h, b, DEFS + SHEEP_DEFS);

function sock(stripe1, stripe2) {
  return t(ink("M96 16 h118 q8 0 8 10 l-4 154 q6 40 -34 66 l-86 52 q-44 20 -68 -18 q-20 -40 20 -66 l48 -34 q12 -10 8 -30 l-20 -122 q0 -12 10 -12Z", stripe1, 8)) +
    ink("M88 62 l132 -2 l-1 34 l-125 4Z M98 128 l120 -4 l-1 34 l-114 4Z", stripe2, 4) + ink("M34 256 q-14 -8 6 -30 l22 -16 q30 18 22 62 l-22 14 q-22 2 -28 -30Z", stripe2, 5) + inkRect(84, 10, 142, 34, stripe2, 12, 7) + ink("M170 226 l36 -16 q14 -10 12 -26 q-26 -8 -52 14Z", stripe2, 4) +
    line("M128 190 q14 -10 26 2 M120 238 l16 -10 M110 226 l14 20", "#6b5a3a", 5, 'opacity=".7"') + el(150, 112, 11, 8, "#8a7a4a", 'opacity=".5"');
}
const goo = (seed, w = 192, h = 64) => {
  // a flat puddle on the floor, dripping over its edge
  const r = rng(seed), n = 5, step = (w - 24) / n;
  let d = `M12 30 Q10 ${r(8, 14).toFixed(0)} 34 ${r(8, 13).toFixed(0)} `;
  for (let i = 1; i <= 4; i++) d += `T${34 + i * 31} ${r(7, 14).toFixed(0)} `;
  d += `Q${w - 8} 12 ${w - 12} 30 `;
  for (let i = 0; i < n; i++) d += `q${(-step * 0.1).toFixed(1)} ${r(16, 40).toFixed(0)} ${(-step / 2).toFixed(1)} ${r(6, 12).toFixed(0)} q${(-step * 0.3).toFixed(1)} -14 ${(-step / 2).toFixed(1)} ${i === n - 1 ? 0 : -9} `;
  let b = t(ink(d + "Z", "url(#mud)", 4));
  for (let i = 0; i < 6; i++) b += el(r(26, w - 26), r(18, 30), r(4, 9), r(3, 6), ["#d8b478", "#5d4732", "#9fb06a"][i % 3], `stroke="${INK}" stroke-width="2.5"`);
  return svg(w, h, b + shine(`M${w * 0.22} 17 q14 -5 30 0`, 5), DEFS);
};
const bar = (c, extra = "") => O(512, 64, t(inkRect(3, 3, 506, 58, c, 14, 6)) + extra);
const book = (c) => bar(c, inkRect(452, 11, 57, 42, "#fff8e8", 4, 5) + line("M40 7 v50 M62 7 v50", "#fff3cc", 7) + line("M462 24 h44 M462 38 h44", "#cdbb98", 3) + shine("M90 16 h110", 6));
const plate = (c) => O(512, 64, t(ink("M4 6 h504 q-2 34 -78 40 h-60 v12 h-228 v-12 h-60 q-76 -6 -78 -40Z", c, 6)) + shine("M40 18 q20 12 60 14", 6));
const towel = (c) => O(512, 64, t(inkRect(3, 3, 506, 58, c, 28, 6)) + line("M30 32 h420 q30 0 30 -14", "#ffffff", 5, 'opacity=".7"') + line("M150 6 v52 M166 6 v52", "#ffffff", 5, 'opacity=".7"'));
const cube = (c, k) => O(128, 128, t(inkRect(3, 3, 122, 122, c, 16, 7)) + inkRect(22, 22, 84, 84, "#fff6e3", 10, 4) + (k === "tri" ? p("M64 34 l30 56 h-60Z", c) : k === "star" ? p(star(64, 68, 36), c) : k === "dot" ? el(64, 64, 28, 28, c) : p("M64 98 C16 70 32 28 64 50 C96 28 112 70 64 98Z", c)));

export const ART = {
  "dust_sheep": () => all(SHEEP, 340, 300, SHEEP_DEFS), "moth": () => all(MOTH, 320, 280, MOTH_DEFS),
  ...Object.fromEntries(Object.entries(SHEEP).map(([k, f]) => ["dust_sheep-" + k, () => svg(340, 300, f(), SHEEP_DEFS)])),
  ...Object.fromEntries(Object.entries(MOTH).map(([k, f]) => ["moth-" + k, () => svg(320, 280, f(), MOTH_DEFS)])),
  "boss_idle": () => boss("idle"), "boss_angry": () => boss("angry"), "boss_plugged": () => boss("plugged"), "boss_happy": () => boss("happy"),
  "boss_nozzle": nozzle,
  "sock": O(250, 310, sock("url(#gre)", "#fff3cc")),
  "sponge": O(480, 116, t(inkRect(6, 8, 468, 70, "url(#yel)", 22, 7)) + t(inkRect(6, 70, 468, 38, "url(#gre)", 14, 7)) + [[50, 34, 13], [96, 54, 8], [140, 30, 10], [196, 50, 14], [250, 30, 8], [296, 52, 11], [346, 32, 13], [396, 54, 8], [436, 32, 10]].map(([x, y, r]) => el(x, y, r, r * 0.8, "#d99a26", 'opacity=".8"')).join("") + shine("M40 20 h120", 6)),
  "tube_mouth": O(200, 210, t(ink("M58 208 v-96 h84 v96Z", "#5c5268", 7)) + t(ink("M12 60 q-4 58 52 62 h72 q56 -4 52 -62Z", "url(#red)", 8)) + inkEl(100, 58, 90, 32, "#ffd76a", 8) + inkEl(100, 58, 66, 20, "#2f283b", 6) + shine("M34 90 q6 16 20 20", 8)),
  "tube_exit": O(200, 150, t(ink("M50 4 h100 v52 l30 40 q6 40 -80 42 q-86 -2 -80 -42 l30 -40Z", "url(#blue)", 8)) + inkEl(100, 112, 78, 28, "#ffd76a", 8) + inkEl(100, 114, 56, 16, "#2f283b", 5) + shine("M66 18 v32", 8)),
  "goo1": () => goo(3), "goo2": () => goo(11), "goo3": () => goo(29),
  "stain1": O(170, 170, t(ink("M84 10 q26 -8 34 20 q38 -8 36 26 q-22 24 4 48 q-4 36 -40 24 q-14 40 -44 18 q-36 14 -40 -22 q-34 -14 -14 -46 q-20 -36 18 -40 q8 -30 46 -28Z", "url(#jam)", 5)) + shine("M56 46 q12 -14 30 -14", 8) + el(116, 104, 9, 7, "#e8909c")),
  "stain2": O(170, 170, t(ink("M84 82 q42 -6 46 34 q-6 34 -46 28 q-44 4 -46 -30 q4 -32 46 -32Z", "url(#mud)", 5) + inkEl(38, 74, 16, 21, "#7a5c3e", 5) + inkEl(68, 40, 17, 23, "#7a5c3e", 5) + inkEl(108, 40, 17, 23, "#7a5c3e", 5) + inkEl(138, 74, 16, 21, "#7a5c3e", 5)) + shine("M58 104 q8 -8 22 -8", 7)),
  "house_book1": book("url(#red)"), "house_book2": book("url(#blue)"), "house_book3": book("url(#yel)"), "house_book4": book("url(#pur)"),
  "house_plate1": plate("url(#whi)"), "house_plate2": plate("url(#blue)"), "house_plate3": plate("url(#pin)"),
  "house_towel1": towel("url(#blue)"), "house_towel2": towel("url(#pin)"), "house_towel3": towel("url(#yel)"),
  "house_cube1": cube("url(#red)", "star"), "house_cube2": cube("url(#blue)", "dot"), "house_cube3": cube("url(#yel)", "heart"), "house_cube4": cube("url(#gre)", "tri"), "house_cube5": cube("url(#pur)", "star"),
  // wall between two rooms, seen edge on, with the door opening at the bottom
  "doorway": O(220, 1208, t(inkRect(40, -20, 140, 830, "#f0dcc0", 0, 9)) + line("M66 -10 v790 M154 -10 v790", "#d8bd98", 7) + t(inkRect(14, 780, 192, 60, "url(#wood)", 12, 9)) + t(inkRect(30, 836, 34, 380, "url(#wood)", 6, 8)) + t(inkRect(156, 836, 34, 380, "url(#wood)", 6, 8))),
  // four floors (512 x 128 each) and their edges, tiled by painted_ground.gdshader
  "floor": () => { let b = ""; const r = rng(5);
    const cols = ["#d89a58", "#cf8c4c", "#e0a666", "#c98546"];
    for (let y = 0; y < 4; y++) { const off = [0, 170, 80, 240][y]; for (let i = -1; i < 3; i++) { const x = off + i * 256; b += rect(x, y * 32, 256, 32, cols[(y * 3 + ((i + 2) % 2)) % 4], 0, 'stroke="#9a6030" stroke-width="3"') + line(`M${x + 20} ${y * 32 + 12} q60 ${r(-6, 8).toFixed(0)} 130 2`, "#b37740", 3, 'opacity=".6"'); } }
    for (let y = 0; y < 2; y++) for (let x = 0; x < 8; x++) b += rect(x * 64, 128 + y * 64, 64, 64, (x + y) % 2 ? "#fff3dc" : "#f2a65a", 0, 'stroke="#d8b48a" stroke-width="4"') + line(`M${x * 64 + 10} ${140 + y * 64} h20`, "#fff", 5, 'opacity=".6"');
    for (let y = 0; y < 4; y++) for (let x = 0; x < 16; x++) b += rect(x * 32 + 1.5, 256 + y * 32 + 1.5, 29, 29, ["#a5dce8", "#8accdf", "#c4ecf2", "#79bdd6"][(x * 7 + y * 5 + ((x * y) % 3)) % 4], 5) ;
    b = rect(0, 256, 512, 128, "#eefafa") + b;
    b += rect(0, 384, 512, 128, "#c795dc"); for (let y = 0; y < 2; y++) for (let x = 0; x < 8; x++) b += p(star(32 + x * 64 , 384 + 32 + y * 64, (x + y) % 2 ? 15 : 9), (x + y) % 2 ? "#f3d9ff" : "#ffe9a8");
    return svg(512, 512, b, DEFS); },
  "trim": () => { let b = ""; const c = [["#f2bf80", "#8a5328"], ["#fffaf0", "#c4793a"], ["#ffffff", "#4e9ab8"], ["#f0d0ff", "#8a58a8"]];
    c.forEach(([hi, lo], i) => { b += rect(0, i * 18, 512, 18, hi) + rect(0, i * 18, 512, 3, "#4a3040") + rect(0, i * 18 + 12, 512, 6, lo); });
    return svg(512, 72, b); },
  // big decor standing behind the path
  "m_broom": O(260, 900, t(inkRect(112, 10, 36, 600, "url(#wood)", 16, 8)) + t(ink("M70 600 h120 l54 270 q-114 30 -228 0Z", "url(#straw)", 9)) + ink("M64 596 h132 l10 54 h-152Z", "url(#red)", 8) + [60, 95, 130, 165, 200].map((x) => line(`M${100 + (x - 60) * 0.42} 670 L${x} 868`, "#a8702a", 6)).join("")),
  "m_bucket": O(560, 520, line("M70 210 q210 -330 420 0", INK, 20) + line("M70 210 q210 -330 420 0", "#c9d3e0", 9) + t(ink("M56 210 h448 l-52 290 h-344Z", "url(#blue)", 10)) + t(inkRect(36, 184, 488, 54, "url(#blue)", 20, 9)) + [[120, 176, 50], [196, 150, 64], [290, 146, 72], [380, 158, 58], [446, 180, 40]].map(([x, y, r]) => el(x, y, r, r * 0.86, "#ffffff", 'stroke="#9fcfe8" stroke-width="6"')).join("") + shine("M112 280 l24 170", 18) + p(star(290, 370, 62), "#ffe08a", `stroke="${INK}" stroke-width="7"`)),
  "m_spray": O(380, 760, t(ink("M96 300 q-60 60 -60 140 v260 q0 40 44 40 h220 q44 0 44 -40 v-260 q0 -80 -80 -140Z", "url(#gre)", 10)) + t(inkRect(126, 200, 110, 110, "#fff6e3", 14, 8)) + t(ink("M40 90 h250 q50 6 54 70 l-60 10 q-10 -20 -34 -20 h-60 v56 h-100 v-56 h-50Z", "url(#red)", 9)) + inkRect(14, 84, 40, 48, "#ffe08a", 8, 7) + ink("M96 170 q-44 40 -30 96 l30 -10 q-6 -34 26 -62Z", "url(#red)", 7) + inkRect(84, 440, 212, 190, "#fff6e3", 20, 7) + p("M190 470 q58 74 54 100 q-4 42 -54 44 q-50 -2 -54 -44 q-4 -26 54 -100Z", "url(#blue)", `stroke="${INK}" stroke-width="7"`) + shine("M66 440 v200", 16)),
  "m_books": O(620, 470, [["url(#red)", 30, 350, 540, 100], ["url(#blue)", 80, 250, 500, 100], ["url(#yel)", 20, 160, 480, 90], ["url(#pur)", 110, 70, 430, 90]].map(([c, x, y, w, h]) => t(inkRect(x, y, w, h, c, 16, 9)) + inkRect(x + w - 46, y + 14, 46, h - 28, "#fff8e8", 4, 6) + line(`M${x + 50} ${y + 8} v${h - 16} M${x + 78} ${y + 8} v${h - 16}`, "#fff3cc", 9)).join("")),
  "m_mug": O(520, 480, line("M390 170 q130 -10 110 110 q-20 110 -140 100", INK, 48) + line("M390 170 q130 -10 110 110 q-20 110 -140 100", "#ffb27a", 30) + t(ink("M40 90 h370 l-20 330 q-6 44 -56 44 h-220 q-50 0 -56 -44Z", "#ffb27a", 10)) + inkEl(225, 90, 186, 40, "#fff0da", 9) + el(225, 96, 158, 26, "#8a5a3a") + p("M225 390 C100 320 130 210 225 256 C320 210 350 320 225 390Z", "#fff3cc", `stroke="${INK}" stroke-width="8"`) + shine("M84 160 l12 200", 16)),
  "m_plates": O(560, 520, [0, 1, 2, 3, 4, 5, 6].map((i) => { const x = 280 + [0, 22, -16, 30, -8, 18, -12][i], y = 480 - i * 62; return t(ink(`M${x - 210} ${y - 34} q210 56 420 0 q-40 70 -130 72 h-160 q-90 -2 -130 -72Z`, ["url(#whi)", "url(#blue)", "url(#whi)", "url(#pin)", "url(#whi)", "url(#yel)", "url(#whi)"][i], 8)); }).join("") + el(268, 74, 170, 26, "#fff", `stroke="${INK}" stroke-width="8"`) + el(250, 70, 60, 14, "#a96f3c") + line("M330 60 l90 -46", "#c9d3e0", 14)),
  "m_duck": O(560, 500, t(ink("M70 270 q-50 170 120 200 h200 q150 -20 140 -190 q-60 60 -140 20 q40 -90 0 -170 q-60 -100 -180 -70 q-110 40 -80 160 q-20 30 -60 50Z", "url(#yel)", 11)) + ink("M150 180 l-130 24 q-10 40 60 50 l90 -20Z", "url(#red)", 9) + eye(218, 150, 30, -0.3) + t(ink("M260 330 q120 -40 170 20 q-40 80 -130 70 q-50 -20 -40 -90Z", "#ffc13a", 8)) + shine("M280 86 q50 -6 80 40", 16)),
  "m_toothbrush": O(420, 760, line("M150 20 l96 480", INK, 58) + line("M150 20 l96 480", "#ff94b4", 40) + inkRect(56, 14, 74, 150, "#ffffff", 14, 8, 'transform="rotate(-11 93 90)"') + line("M66 60 l70 -14 M72 92 l70 -14 M78 126 l70 -14", "#7fc3e8", 10) + line("M300 60 l-50 440", INK, 54) + line("M300 60 l-50 440", "#7fd0a0", 36) + inkRect(312, 50, 66, 140, "#ffffff", 14, 8, 'transform="rotate(7 345 120)"') + t(ink("M70 380 h290 l-24 340 q-4 24 -30 24 h-184 q-26 0 -30 -24Z", "url(#blue)", 10)) + shine("M116 440 l14 220", 18) + [[215, 560, 44], [260, 640, 26], [180, 650, 20]].map(([x, y, r]) => el(x, y, r, r, "#fff", 'opacity=".55"')).join("")),
  "m_blocks": O(620, 600, [["url(#red)", 30, 390, "tri"], ["url(#blue)", 230, 390, "star"], ["url(#gre)", 420, 390, "dot"], ["url(#yel)", 130, 200, "heart"], ["url(#pin)", 330, 200, "tri"], ["url(#pur)", 226, 14, "star"]].map(([c, x, y, k]) => t(inkRect(x, y, 184, 184, c, 20, 10)) + inkRect(x + 28, y + 28, 128, 128, "#fff6e3", 12, 5) + (k === "tri" ? p(`M${x + 92} ${y + 50} l44 80 h-88Z`, c) : k === "star" ? p(star(x + 92, y + 96, 50), c) : k === "dot" ? el(x + 92, y + 92, 40, 40, c) : p(`M${x + 92} ${y + 142} C${x + 20} ${y + 100} ${x + 44} ${y + 40} ${x + 92} ${y + 70} C${x + 140} ${y + 40} ${x + 164} ${y + 100} ${x + 92} ${y + 142}Z`, c))).join("")),
  "m_basket": O(560, 460, t(ink("M50 170 h460 l-46 270 h-368Z", "url(#wood)", 10)) + [220, 275, 330, 385].map((y, i) => line(`M${62 + i * 9} ${y} q218 30 ${436 - i * 18} 0`, "#8a5a2c", 9, 'opacity=".6"')).join("") + t(ink("M40 180 q-10 -90 90 -80 q30 -90 130 -50 q80 -50 130 30 q120 -10 130 100 q-240 40 -480 0Z", "url(#pin)", 10)) + ink("M170 120 q60 -40 110 10 l-10 160 l-90 -4Z", "url(#blue)", 7) + t(inkRect(30, 160, 500, 50, "url(#wood)", 18, 9))),
};
