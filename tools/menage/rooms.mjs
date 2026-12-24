// The four giant rooms: a wall (far layer, opaque) and furniture (near layer, 1920 wide).
// 2160 x 1400: 1920 + 240 px of overlap that build.py cross-fades (seamless).
import { wc, rect, el, p, line, star, svg, lin, rad, g, rng, fluff } from "./lib.mjs";

const W = 2160, H = 1400, FLOOR = 1205;
const NEAR = `transform="translate(0 ${(FLOOR * 0.08).toFixed(1)}) scale(.92)"`;
const pattern = (id, w, h, body) => `<pattern id="${id}" width="${w}" height="${h}" patternUnits="userSpaceOnUse">${body}</pattern>`;
const skirting = (y, col, dark) => rect(0, y, W, FLOOR - y, col) + rect(0, y, W, 10, "#ffffff", 0, 'opacity=".5"') + rect(0, FLOOR - 14, W, 14, dark);

function windowFrame(x, y, w, h, sky, frame, view = "") {
  return wc(rect(x - 26, y - 26, w + 52, h + 52, frame, 14)) + `<svg x="${x}" y="${y}" width="${w}" height="${h}" viewBox="0 0 ${w} ${h}">${rect(0, 0, w, h, sky)}${view}</svg>` +
    wc(rect(x + w / 2 - 9, y, 18, h, frame) + rect(x, y + h * 0.45, w, 16, frame) + rect(x - 50, y + h + 20, w + 100, 34, frame, 8));
}
const clouds = (w) => el(w * 0.25, 120, 90, 34, "#fff", 'opacity=".85"') + el(w * 0.38, 100, 70, 40, "#fff", 'opacity=".85"') + el(w * 0.8, 260, 100, 34, "#fff", 'opacity=".8"');

function frame(x, y, w, h, col, inner) {
  return wc(rect(x, y, w, h, col, 10)) + wc(rect(x + 20, y + 20, w - 40, h - 40, "#fff6e3", 4)) + g(inner, `transform="translate(${x + 20} ${y + 20})"`);
}

export function salonWall() {
  const defs = pattern("s", 96, 160, rect(0, 0, 96, 160, "#a9d0bd") + rect(0, 0, 48, 160, "#b9dcc9") +
    p("M24 40q14 -22 0 -40q-14 18 0 40M24 46q18 -4 22 -20M24 46q-18 -4 -22 -20", "#8fc0a9") + el(72, 110, 5, 5, "#f3c98b")) +
    lin("sky", "#8fd3f5", "#fdf3cf") + lin("cur", "#f08a72", "#d8604f", 1, 0);
  const view = clouds(620) + el(120, 640, 260, 130, "#8ccf83") + el(500, 660, 280, 150, "#6fbd78") + el(470, 130, 50, 50, "#ffe9a0");
  const curtain = (x, s) => wc(p(`M${x} 170 q${s * 90} 60 ${s * 150} 0 l${s * -20} 420 q${s * -60} 90 ${s * -130} 110 Z`, "url(#cur)")) +
    [0.3, 0.55, 0.8].map((k) => line(`M${x + s * 150 * k} 195 q${s * -14} 220 ${s * -30 * k} 430`, "#b84a42", 5, 'opacity=".45"')).join("");
  let b = g(rect(0, 0, W, H, "url(#s)"), 'filter="url(#wash)"');
  b += windowFrame(420, 200, 620, 560, "url(#sky)", "#fdf6e8", view);
  b += wc(rect(330, 138, 800, 22, "#a9743f", 11) + el(326, 149, 22, 22, "#a9743f") + el(1134, 149, 22, 22, "#a9743f"));
  b += curtain(350, 1) + curtain(1110, -1);
  b += frame(1290, 210, 300, 360, "#c98d4b", rect(0, 0, 260, 320, "#cfe9f5") + p("M50 270 q-6 -90 60 -100 q0 -70 60 -70 q46 4 44 40 q-20 22 -56 20 q50 20 44 110 Z", "#5fae7a") + el(180, 122, 7, 7, "#2f2030") + rect(0, 268, 260, 52, "#9ad08a"));
  b += frame(1660, 330, 210, 210, "#7d5a8c", rect(0, 0, 170, 170, "#ffe2d2") + p("M85 140 C10 90 30 30 85 60 C140 30 160 90 85 140Z", "#ee6a7c"));
  b += frame(1650, 130, 170, 150, "#e0a94e", rect(0, 0, 130, 110, "#d8ecff") + p(star(65, 58, 42), "#ffd257"));
  b += wc(rect(0, 890, W, 20, "#e9d3ac")) + g(rect(0, 910, W, 200, "#f6e8cd"), 'filter="url(#wash)"');
  for (let x = 40; x < W; x += 240) b += wc(rect(x, 945, 160, 130, "#eddbb8", 8));
  b += g(skirting(1110, "#fbf1dd", "#cdb389"), 'filter="url(#wash)"') + rect(0, FLOOR, W, H - FLOOR, "#b98350");
  return svg(W, H, b, defs);
}

export function salonFurniture() {
  const defs = lin("sofa", "#ee7f86", "#c9536a") + lin("cush", "#ffd98a", "#f0a84c") + rad("shade", "#fff6cf", "#ffd97e", "#f0ae55") + lin("pot", "#7fa8d8", "#4f77b4");
  let b = "";
  b += wc(rect(150, 1130, 50, 80, "#8a5a34", 8) + rect(1010, 1130, 50, 80, "#8a5a34", 8));
  b += wc(p("M170 700 q0 -130 130 -130 h640 q130 0 130 130 v360 h-900Z", "url(#sofa)"));
  b += wc(rect(230, 900, 380, 150, "#f28f95", 40)) + wc(rect(620, 900, 380, 150, "#f28f95", 40));
  b += wc(p("M100 840 q0 -80 80 -80 q80 0 80 80 v310 h-160Z", "#dd6a78") + p("M980 840 q0 -80 80 -80 q80 0 80 80 v310 h-160Z", "#dd6a78") + rect(100, 1040, 1040, 110, "#cf5a6c", 24));
  b += wc(rect(300, 740, 220, 190, "url(#cush)", 40, 'transform="rotate(-9 410 835)"')) + wc(p(star(410, 832, 58), "#fff3cc")) + wc(rect(740, 750, 210, 180, "#8fcfc4", 40, 'transform="rotate(8 845 840)"'));
  for (const [x, y] of [[420, 660], [620, 660], [820, 660]]) b += el(x, y, 13, 11, "#b0465c");
  b += wc(rect(1318, 520, 26, 660, "#a9743f", 10) + p("M1220 1210 q110 -60 222 0Z", "#8a5a34")) + wc(p("M1240 230 h180 l90 300 h-360Z", "url(#shade)")) + wc(rect(1150, 520, 360, 20, "#d98f45", 8));
  b += line("M1420 540 v110", "#a9743f", 6) + el(1420, 662, 13, 13, "#e0607a");
  const leaf = (x, y, r, l, c) => wc(p(`M0 0 q${l * 0.28} ${-l * 0.45} 0 ${-l} q${-l * 0.28} ${l * 0.55} 0 ${l}Z`, c, `transform="translate(${x} ${y}) rotate(${r})"`));
  [[-62, 400, "#4f9d68"], [-34, 500, "#6cbb7a"], [-8, 560, "#58ab70"], [20, 520, "#7cc886"], [46, 440, "#4f9d68"], [70, 330, "#6cbb7a"]].forEach(([r, l, c]) => (b += leaf(1740, 1000, r, l, c)));
  b += wc(p("M1610 960 h260 l-34 250 h-192Z", "url(#pot)")) + wc(rect(1594, 930, 292, 56, "#8fb6e2", 14));
  return svg(1920, H, g(b, NEAR), defs);
}

export function cuisineWall() {
  const defs = pattern("t", 192, 192, [0, 1, 2, 3].map((i) => rect((i % 2) * 96 + 3, (i >> 1) * 96 + 3, 90, 90, ["#fff3cf", "#fdeab8", "#ffeec4", "#bfe3d8"][i], 8)).join("") +
    p("M144 118 q20 26 0 52 q-20 -26 0 -52M118 144 q26 -20 52 0 q-26 20 -52 0", "#7dbfae"));
  const D = defs + lin("sky", "#9adcf7", "#eefbff") + lin("cop", "#f2a56b", "#c8693d", 1, 0) + lin("wood", "#d9a062", "#b97a42");
  let b = rect(0, 0, W, H, "#e9d09a") + g(rect(0, 0, W, H, "url(#t)"), 'filter="url(#wash)"');
  b += windowFrame(1230, 190, 460, 480, "url(#sky)", "#fffaf0", clouds(460) + el(230, 540, 330, 130, "#93d38a"));
  b += wc(p("M1200 160 h520 v90 q-32 44 -65 0 q-32 44 -65 0 q-32 44 -65 0 q-32 44 -65 0 q-32 44 -65 0 q-32 44 -65 0 q-32 44 -65 0 q-32 44 -65 0Z", "#ee7a6e")) ;
  for (const x of [1330, 1450, 1570]) b += wc(p(`M${x - 34} 625 h68 l-10 60 h-48Z`, "#e08a55")) + [[-24, 0], [0, -26], [24, 0], [0, 6]].map(([dx, dy]) => wc(el(x + dx, 600 + dy, 26, 24, "#67b873"))).join("");
  // rail with pans
  b += wc(rect(150, 210, 880, 18, "#8d6b52", 9));
  const pan = (x, r, c) => line(`M${x} 226 v${26}`, "#6b5242", 8) + wc(rect(x - 11, 250, 22, 130, "#6b5242", 9)) + wc(el(x, 380 + r, r, r, c)) + wc(el(x, 380 + r, r * 0.72, r * 0.72, "#ffffff", 'opacity=".22"'));
  b += pan(240, 92, "url(#cop)") + pan(450, 72, "#8fa9bd") + pan(620, 56, "url(#cop)");
  b += line("M770 226 v230", "#a9743f", 14) + wc(el(770, 500, 34, 50, "#d9a062")) + line("M880 226 v180", "#8fa9bd", 12) + wc(p("M845 400 h70 v110 q-35 24 -70 0Z", "#8fa9bd")) + line("M970 226 v240", "#a9743f", 12) + [-24, -8, 8, 24].map((d) => line(`M970 440 q${d} 30 ${d} 90`, "#8fa9bd", 7)).join("");
  // shelf with jars
  b += wc(rect(180, 800, 860, 28, "url(#wood)", 8)) + wc(p("M260 828 l0 60 l50 -60Z", "#a96f3c") + p("M960 828 l0 60 l-50 -60Z", "#a96f3c"));
  [["#ffcf6b", 230, 130], ["#ef7d7d", 370, 170], ["#8ed0a0", 510, 120], ["#c9a0e0", 650, 160], ["#7fc3e8", 800, 140], ["#ffb27a", 920, 110]].forEach(([c, x, h]) => (b += wc(rect(x, 800 - h, 100, h, c, 18)) + wc(rect(x + 8, 800 - h - 24, 84, 32, "#a96f3c", 8)) + rect(x + 16, 800 - h + 22, 14, h - 50, "#fff", 7, 'opacity=".5"')));
  b += g(skirting(1090, "#7fc0b2", "#4e8f86"), 'filter="url(#wash)"') + rect(0, FLOOR, W, H - FLOOR, "#e9dcc0");
  return svg(W, H, b, D);
}

export function cuisineFurniture() {
  const defs = lin("fr", "#9fe0dc", "#5fb3b8", 1, 0) + lin("ov", "#fdf6ea", "#dccfbd", 1, 0) + lin("cl", "#ff8d86", "#e0605f") + lin("pt", "#f3c04e", "#d88f2e", 1, 0);
  let b = wc(rect(170, 1170, 50, 44, "#4b6d73", 6) + rect(500, 1170, 50, 44, "#4b6d73", 6));
  b += wc(rect(130, 170, 460, 1010, "url(#fr)", 60)) + wc(rect(130, 520, 460, 14, "#3f8a90")) + wc(rect(520, 340, 26, 140, "#fff6e8", 13)) + wc(rect(520, 580, 26, 230, "#fff6e8", 13));
  b += rect(168, 220, 26, 240, "#fff", 13, 'opacity=".45"') + wc(p(star(300, 700, 44), "#ffd257")) + wc(p("M400 640 C360 610 372 580 400 596 C428 580 440 610 400 640Z", "#ee6a7c")) + wc(rect(250, 780, 150, 120, "#fff8e8", 6, 'transform="rotate(-6 325 840)"')) + line("M280 860 q20 -50 40 0 q20 -50 46 -6", "#5aa0d8", 7);
  b += wc(rect(690, 660, 440, 530, "url(#ov)", 24)) + wc(rect(740, 830, 340, 250, "#5b4a5e", 26)) + wc(rect(765, 855, 290, 200, "#ffb65c", 18)) + wc(el(910, 990, 100, 46, "#b9683a") + el(910, 960, 88, 44, "#e29a54")) + wc(rect(740, 780, 340, 22, "#a99a8c", 11));
  for (const x of [760, 850, 970, 1060]) b += wc(el(x, 720, 25, 25, "#e0605f"));
  b += wc(rect(676, 632, 468, 40, "#6b5a63", 12)) + wc(p("M740 440 h260 v160 q0 34 -34 34 h-192 q-34 0 -34 -34Z", "url(#pt)")) + wc(rect(720, 420, 300, 34, "#ffdb7e", 14) + el(870, 405, 26, 20, "#d88f2e") + rect(1000, 480, 60, 24, "#d88f2e", 12) + rect(680, 480, 60, 24, "#d88f2e", 12));
  for (const [x, y, r] of [[820, 330, 34], [890, 260, 46], [850, 170, 38]]) b += el(x, y, r, r * 0.8, "#fff", 'opacity=".45"');
  b += wc(rect(1320, 640, 54, 570, "#b97a42", 10) + rect(1840, 640, 54, 570, "#b97a42", 10));
  b += wc(p("M1260 560 h690 v170 l-58 90 l-58 -90 l-57 90 l-58 -90 l-57 90 l-58 -90 l-57 90 l-58 -90 l-57 90 l-58 -90 l-57 90 l-58 -90Z", "url(#cl)"));
  for (let i = 0; i < 12; i++) b += el(1290 + i * 57, 640 + (i % 2) * 56, 15, 15, "#fff4e0");
  b += wc(rect(1470, 930, 270, 34, "#8d5a34", 12) + rect(1490, 960, 30, 250, "#a96f3c", 8) + rect(1690, 960, 30, 250, "#a96f3c", 8) + rect(1500, 1090, 210, 20, "#a96f3c", 8));
  b += wc(el(1590, 500, 150, 60, "#fff") + p("M1450 500 q140 110 280 0 l-40 62 h-200Z", "#8fc3ea")) + wc(el(1540, 470, 48, 46, "#ef6a5a") + el(1620, 462, 50, 48, "#f3c04e") + el(1580, 440, 44, 42, "#8ed06a"));
  return svg(1920, H, g(b, NEAR), defs);
}

export function bainWall() {
  const defs = pattern("t", 160, 160, [0, 1, 2, 3].map((i) => rect((i % 2) * 80 + 2, (i >> 1) * 80 + 2, 76, 76, ["#c4ecf3", "#aee0ec", "#b8e6f0", "#d6f3f6"][i], 6)).join("")) + rad("mir", "#ffffff", "#dff5ff", "#a9d8ea") + lin("tow", "#ff9db4", "#ee6e93");
  let b = rect(0, 0, W, H, "#8ecbdc") + g(rect(0, 0, W, H, "url(#t)"), 'filter="url(#wash)"');
  for (let x = 0; x < W; x += 80) b += rect(x + 2, 722, 76, 36, (x / 80) % 2 ? "#ffd873" : "#5fb8d8", 6);
  b += wc(el(560, 400, 230, 230, "#f3c04e")) + wc(el(560, 400, 196, 196, "url(#mir)")) + line("M440 400 q20 -110 120 -130", "#fff", 18, 'opacity=".9"') + line("M460 470 q-4 -12 -4 -24", "#fff", 16, 'opacity=".9"');
  b += wc(rect(940, 330, 420, 18, "#d8a84e", 9) + el(940, 339, 18, 18, "#d8a84e") + el(1360, 339, 18, 18, "#d8a84e"));
  b += wc(p("M980 340 h180 v330 q-30 16 -60 0 t-60 0 t-60 0Z", "url(#tow)") + rect(980, 590, 180, 20, "#ffe3ea") + rect(980, 620, 180, 10, "#ffe3ea")) + wc(p("M1190 340 h130 v230 q-20 14 -43 0 t-43 0 t-44 0Z", "#ffe08a"));
  b += wc(rect(1480, 520, 420, 26, "#fffaf0", 10));
  [["#7fd0a0", 1510, 70, 150], ["#ffb27a", 1600, 84, 110], ["#c9a0e0", 1705, 60, 170], ["#ff9db4", 1790, 86, 120]].forEach(([c, x, w, h]) => (b += wc(rect(x, 520 - h, w, h, c, 18)) + wc(rect(x + w / 2 - 14, 520 - h - 34, 28, 40, "#fffaf0", 6)) + rect(x + 12, 520 - h + 20, 10, h - 46, "#fff", 5, 'opacity=".6"')));
  const r = rng(5);
  for (let i = 0; i < 26; i++) { const x = r(120, 1880), y = r(60, 1050), s = r(12, 44); b += el(x, y, s, s, "#ffffff", 'opacity=".2" stroke="#fff" stroke-width="4"') + el(x - s * 0.35, y - s * 0.4, s * 0.22, s * 0.16, "#fff", 'opacity=".95"'); }
  b += g(skirting(1110, "#5fb8d8", "#3b8cb0"), 'filter="url(#wash)"') + rect(0, FLOOR, W, H - FLOOR, "#dff1f5");
  return svg(W, H, b, defs);
}

export function bainFurniture() {
  const defs = lin("tub", "#fffdf8", "#d5dbe8") + lin("ba", "#e2b46e", "#b98242") + lin("wt", "#ffffff", "#ccd9ea", 1, 0);
  let b = wc(p("M260 1110 q-60 40 -40 100 h70 q-6 -50 40 -90Z", "#e6b04a") + p("M1010 1110 q60 40 40 100 h-70 q6 -50 -40 -90Z", "#e6b04a"));
  b += wc(p("M140 760 h990 q-10 390 -250 390 h-500 q-230 0 -240 -390Z", "url(#tub)")) + wc(rect(100, 720, 1070, 60, "#ffffff", 30));
  b += wc(p("M1010 720 v-190 q0 -60 60 -60 h20 v50 q-22 0 -22 30 v170Z", "#e6b04a") + el(1040, 640, 60, 14, "#e6b04a"));
  const r = rng(8);
  for (let i = 0; i < 24; i++) b += el(r(190, 950), r(640, 725), r(36, 70), r(30, 54), "#ffffff", `opacity="${r(0.75, 0.97).toFixed(2)}" stroke="#bfe3f3" stroke-width="4"`);
  b += wc(p("M470 640 q-70 0 -70 -60 q60 16 80 -10 q-14 -80 60 -86 q70 4 66 80 q40 40 -10 76Z", "#ffd34f") + p("M596 530 l52 14 l-50 22Z", "#ff9340")) + el(560, 530, 8, 9, "#2f2030");
  b += wc(p("M1330 760 h330 q0 150 -110 160 l14 290 h-140 l14 -290 q-108 -10 -108 -160Z", "url(#wt)")) + wc(rect(1300, 726, 390, 50, "#fff", 24)) + wc(p("M1480 728 v-90 q0 -40 44 -40 h40 v34 h-32 q-14 0 -14 16 v80Z", "#e6b04a"));
  b += wc(p("M1770 800 h230 l-30 410 h-170Z", "url(#ba)"));
  for (let y = 840; y < 1190; y += 44) b += line(`M1782 ${y} q100 18 206 0`, "#8f5f2c", 7, 'opacity=".55"');
  b += wc(p("M1760 800 q30 -90 90 -50 q30 -70 90 -10 q70 -10 70 60Z", "#ff9db4")) + wc(p("M1800 780 q40 60 20 150 l60 -6 q10 -90 -10 -150Z", "#8fc3ea")) + wc(rect(1752, 790, 266, 34, "#c99350", 14));
  return svg(1920, H, g(b, NEAR), defs);
}

export function chambreWall() {
  const defs = pattern("s", 240, 240, rect(0, 0, 240, 240, "#cbb8ee") + p(star(60, 60, 20), "#e6d9fb") + p(star(180, 180, 14), "#ffe9b0") + el(180, 50, 5, 5, "#efe6ff") + el(60, 190, 7, 7, "#b8a2e4")) + lin("sky", "#4d5bb0", "#f2a7c3") + lin("wood", "#f0c48a", "#cf9355");
  const view = el(330, 150, 62, 62, "#fff3c0") + el(358, 132, 54, 54, "#5f68b8") + [[80, 90], [150, 200], [470, 90], [520, 260], [240, 60]].map(([x, y]) => p(star(x, y, 13), "#fff3c0")).join("") + el(150, 640, 260, 120, "#6f62ab") + el(480, 660, 250, 130, "#5d5299");
  let b = g(rect(0, 0, W, H, "url(#s)"), 'filter="url(#wash)"');
  b += windowFrame(260, 240, 580, 520, "url(#sky)", "#fffaf2", view);
  let d = "M60 120";
  b += line("M0 90 q240 90 480 0 t480 0 t480 0 t480 0 t480 0", "#8a6fb8", 7);
  for (let i = 0; i < 27; i++) { const x = 40 + i * 80, y = 92 + Math.abs(Math.sin((x / 480) * Math.PI)) * (Math.floor(x / 480) % 2 ? -42 : 44); if (x < W) b += wc(p(`M${x - 28} ${y} h56 l-28 62Z`, ["#ff8fa8", "#ffd166", "#7fd0c0", "#8fb8f0"][i % 4])); }
  const shelf = (x, y, w) => wc(rect(x, y, w, 26, "url(#wood)", 8));
  b += shelf(1080, 470, 520) + shelf(1300, 780, 560);
  [["#ee6a7c", 1100, 150], ["#5fb3e0", 1145, 180], ["#ffd166", 1190, 130], ["#7fcf9a", 1235, 165], ["#c98be0", 1280, 145]].forEach(([c, x, h]) => (b += wc(rect(x, 470 - h, 42, h, c, 6)) + rect(x + 8, 470 - h + 20, 26, 10, "#fff", 4, 'opacity=".7"')));
  b += wc(p("M1400 470 q-8 -60 30 -80 q-10 -70 50 -66 q50 4 44 60 q50 20 40 86Z", "#8fd08a") + p("M1430 400 l-16 -30 l30 8 l4 -30 l24 22", "#5fae6a")) + el(1505, 362, 7, 8, "#2f2030");
  b += wc(rect(1340, 640, 130, 140, "#ff9db4", 10) + p("M1325 645 l80 -90 l80 90Z", "#a070c0")) + rect(1385, 705, 40, 75, "#7a4f94", 6) + wc(el(1620, 710, 70, 70, "#5fb3e0")) + wc(p("M1585 660 q60 20 90 100 M1555 730 q60 -10 100 40", "none", 'stroke="#7fcf9a" stroke-width="22"')) + wc(rect(1740, 660, 90, 120, "#ffd166", 14));
  b += g(skirting(1100, "#fbeaf5", "#c9a0cc"), 'filter="url(#wash)"') + rect(0, FLOOR, W, H - FLOOR, "#e7a6c2");
  return svg(W, H, b, defs);
}

export function chambreFurniture() {
  const defs = lin("bd", "#f3c98f", "#cb8f52") + lin("bl", "#7fb6ee", "#4f86cc") + lin("ch", "#ff9a76", "#e06a58") + rad("te", "#e0ae78", "#c48a52", "#a06a3a");
  let b = wc(rect(110, 640, 60, 570, "url(#bd)", 20) + rect(1060, 860, 60, 350, "url(#bd)", 20) + el(140, 630, 44, 44, "#f3c98f") + el(1090, 850, 40, 40, "#f3c98f"));
  b += wc(p("M150 740 q140 -120 200 0 v300 h-200Z", "url(#bd)")) + wc(rect(150, 1000, 940, 110, "url(#bd)", 14)) + wc(rect(160, 920, 920, 110, "#fffaf2", 30));
  b += wc(rect(180, 820, 270, 140, "#ffffff", 60)) + wc(p("M420 900 q330 -110 670 0 v170 q-60 30 -120 0 t-120 0 t-120 0 t-120 0 t-190 0Z", "url(#bl)"));
  for (const [x, y] of [[520, 960], [640, 920], [770, 980], [890, 920], [1010, 980]]) b += p(star(x, y, 25), "#ffe08a");
  b += wc(rect(1210, 900, 380, 310, "url(#ch)", 20)) + wc(rect(1190, 860, 420, 70, "#ffb89a", 26)) + wc(rect(1370, 910, 60, 60, "#ffd86f", 10)) + wc(p("M1260 860 q-10 -100 70 -110 q60 10 60 110Z", "#8fd0c4") + rect(1430, 760, 34, 110, "#f0c04e", 8) + el(1447, 750, 40, 40, "#ee6a7c") + p("M1500 862 l30 -120 l50 20 l-20 100Z", "#b48ae0"));
  b += wc(el(1700, 800, 46, 46, "url(#te)") + el(1900, 800, 46, 46, "url(#te)")) + wc(el(1800, 1080, 150, 150, "url(#te)")) + wc(el(1690, 1180, 64, 48, "#d09a62") + el(1910, 1180, 64, 48, "#d09a62")) + wc(el(1800, 880, 130, 118, "url(#te)")) + wc(el(1800, 925, 58, 44, "#f0d2a4") + el(1800, 1100, 84, 86, "#f0d2a4"));
  b += el(1756, 872, 11, 13, "#2f2030") + el(1844, 872, 11, 13, "#2f2030") + el(1800, 908, 16, 11, "#5a3a2a") + line("M1800 920 q-16 24 -34 10 M1800 920 q16 24 34 10", "#5a3a2a", 5) + wc(p("M1800 1000 l-60 -34 v68Z M1800 1000 l60 -34 v68Z", "#ee6a7c") + el(1800, 1000, 17, 17, "#ffd86f"));
  return svg(1920, H, g(b, NEAR), defs);
}

// Dust and cobwebs over a room that is still dirty (faded out as she cleans).
export function dust() {
  const r = rng(77);
  let b = "";
  for (let i = 0; i < 46; i++) {
    const x = r(0, 1920), y = r(0, 1240), rx = r(90, 260), ry = r(40, 120), o = r(0.1, 0.3).toFixed(2);
    for (const dx of [-1920, 0, 1920]) b += el(x + dx, y, rx, ry, ["#6b5b4a", "#574a44", "#7a6a50"][i % 3], `opacity="${o}"`);
  }
  b = `<g filter="url(#smear)">${b}</g>`;
  const web = (x, y, s, sx) => {
    let d = "";
    const rays = [0, 18, 38, 58, 76, 90].map((a) => [Math.cos((a * Math.PI) / 180), Math.sin((a * Math.PI) / 180)]);
    for (const [c, q] of rays) d += `M0 0L${c * 260} ${q * 260}`;
    for (const k of [70, 125, 180, 235]) rays.slice(1).forEach(([c, q], i) => { const [c0, q0] = rays[i]; d += `M${c0 * k} ${q0 * k}Q${(c0 + c) * k * 0.42} ${(q0 + q) * k * 0.42} ${c * k} ${q * k}`; });
    return `<g transform="translate(${x} ${y}) scale(${sx * s} ${s})">${line(d, "#fff", 3, 'opacity=".55"')}</g>`;
  };
  b += web(60, 330, 1.1, 1) + web(1180, 470, 0.8, -1) + web(1500, 250, 1.0, 1);
  const spider = (x, y, l) => line(`M${x} ${y - l} V${y}`, "#fff", 3, 'opacity=".6"') + line(`M${x - 34} ${y - 6} q12 -22 34 6 q22 -28 34 -6 M${x - 36} ${y + 18} q10 -16 36 -6 q26 -10 36 6 M${x - 28} ${y + 38} q6 -22 28 -24 q22 2 28 24`, "#4a3b4c", 5) + el(x, y + 10, 22, 21, "#5c4a60") + el(x - 8, y + 8, 7, 8, "#fff") + el(x + 8, y + 8, 7, 8, "#fff") + el(x - 7, y + 10, 3, 4, "#2f2030") + el(x + 7, y + 10, 3, 4, "#2f2030") + line(`M${x - 6} ${y + 20} q6 6 12 0`, "#2f2030", 3);
  b += spider(980, 420, 420) + spider(1640, 610, 610);
  return svg(1920, H, b, `<filter id="smear" x="-10%" y="-10%" width="120%" height="120%"><feTurbulence type="fractalNoise" baseFrequency=".011" numOctaves="4" seed="3"/><feDisplacementMap in="SourceGraphic" scale="120" xChannelSelector="R" yChannelSelector="G"/><feGaussianBlur stdDeviation="9"/></filter>`);
}
