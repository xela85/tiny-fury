// Shared helpers of the hand-written SVG art of the "Menage" world (world 13).
export const INK = "#2f2030";

// Watercolour look: wobbly edges, pooled pigment, darker rim (backgrounds).
export const FILTERS = `
<filter id="wc" x="-4%" y="-4%" width="108%" height="108%" color-interpolation-filters="sRGB">
 <feTurbulence type="fractalNoise" baseFrequency=".014" numOctaves="3" seed="4" result="n1"/>
 <feDisplacementMap in="SourceGraphic" in2="n1" scale="13" xChannelSelector="R" yChannelSelector="G" result="d"/>
 <feTurbulence type="fractalNoise" baseFrequency=".005 .008" numOctaves="5" seed="9" result="n2"/>
 <feColorMatrix in="n2" type="matrix" values="0 .5 0 0 .75  0 .5 0 0 .73  0 .5 0 0 .75  0 0 0 0 1" result="g"/>
 <feBlend in="d" in2="g" mode="multiply" result="m"/>
 <feComposite in="m" in2="d" operator="in" result="body"/>
 <feGaussianBlur in="d" stdDeviation="7" result="bl"/>
 <feComposite in="d" in2="bl" operator="out" result="rim"/>
 <feColorMatrix in="rim" type="matrix" values=".45 0 0 0 0  0 .4 0 0 0  0 0 .5 0 0  0 0 0 .95 0" result="rimd"/>
 <feMerge><feMergeNode in="body"/><feMergeNode in="rimd"/></feMerge>
</filter>
<filter id="wash" x="0" y="0" width="100%" height="100%" color-interpolation-filters="sRGB">
 <feTurbulence type="fractalNoise" baseFrequency=".003 .005" numOctaves="6" seed="21" result="n2"/>
 <feColorMatrix in="n2" type="matrix" values="0 .5 0 0 .76  0 .5 0 0 .74  0 .5 0 0 .76  0 0 0 0 1" result="g"/>
 <feBlend in="SourceGraphic" in2="g" mode="multiply" result="m"/>
 <feComposite in="m" in2="SourceGraphic" operator="in"/>
</filter>
<filter id="tint" x="-5%" y="-5%" width="110%" height="110%" color-interpolation-filters="sRGB">
 <feTurbulence type="fractalNoise" baseFrequency=".018 .024" numOctaves="4" seed="7" result="n2"/>
 <feColorMatrix in="n2" type="matrix" values="0 .42 0 0 .79  0 .42 0 0 .78  0 .42 0 0 .8  0 0 0 0 1" result="g"/>
 <feBlend in="SourceGraphic" in2="g" mode="multiply" result="m"/>
 <feComposite in="m" in2="SourceGraphic" operator="in"/>
</filter>`;

export function svg(w, h, body, defs = "") {
  return `<svg xmlns="http://www.w3.org/2000/svg" width="${w}" height="${h}" viewBox="0 0 ${w} ${h}"><defs>${FILTERS}${defs}</defs>${body}</svg>`;
}

export const lin = (id, a, b, x2 = 0, y2 = 1) =>
  `<linearGradient id="${id}" x1="0" y1="0" x2="${x2}" y2="${y2}"><stop offset="0" stop-color="${a}"/><stop offset="1" stop-color="${b}"/></linearGradient>`;
export const rad = (id, a, b, c = b) =>
  `<radialGradient id="${id}" cx=".36" cy=".28" r=".85"><stop offset="0" stop-color="${a}"/><stop offset=".55" stop-color="${b}"/><stop offset="1" stop-color="${c}"/></radialGradient>`;

export const g = (body, attrs = "") => `<g ${attrs}>${body}</g>`;
export const wc = (body, attrs = "") => `<g filter="url(#wc)" ${attrs}>${body}</g>`;
export const rect = (x, y, w, h, fill, r = 0, extra = "") =>
  `<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="${r}" fill="${fill}" ${extra}/>`;
export const el = (cx, cy, rx, ry, fill, extra = "") => `<ellipse cx="${cx}" cy="${cy}" rx="${rx}" ry="${ry}" fill="${fill}" ${extra}/>`;
export const p = (d, fill = "none", extra = "") => `<path d="${d}" fill="${fill}" ${extra}/>`;
export const line = (d, c = INK, w = 6, extra = "") =>
  `<path d="${d}" fill="none" stroke="${c}" stroke-width="${w}" stroke-linecap="round" stroke-linejoin="round" ${extra}/>`;
// Inked shape (characters and objects: crisp outlines, they must stand out).
export const ink = (d, fill, w = 6, extra = "") =>
  `<path d="${d}" fill="${fill}" stroke="${INK}" stroke-width="${w}" stroke-linejoin="round" stroke-linecap="round" ${extra}/>`;
export const inkEl = (cx, cy, rx, ry, fill, w = 6, extra = "") =>
  `<ellipse cx="${cx}" cy="${cy}" rx="${rx}" ry="${ry}" fill="${fill}" stroke="${INK}" stroke-width="${w}" ${extra}/>`;
export const inkRect = (x, y, w, h, fill, r = 8, sw = 6, extra = "") =>
  `<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="${r}" fill="${fill}" stroke="${INK}" stroke-width="${sw}" ${extra}/>`;

export function star(cx, cy, r, inner = 0.45, n = 5, rot = -90) {
  let d = "";
  for (let i = 0; i < n * 2; i++) {
    const a = ((rot + (i * 180) / n) * Math.PI) / 180, rr = i % 2 ? r * inner : r;
    d += `${i ? "L" : "M"}${(cx + Math.cos(a) * rr).toFixed(1)} ${(cy + Math.sin(a) * rr).toFixed(1)}`;
  }
  return d + "Z";
}

export function rng(seed) {
  let s = seed >>> 0;
  return (a = 0, b = 1) => {
    s = (s * 1664525 + 1013904223) >>> 0;
    return a + (b - a) * (s / 4294967296);
  };
}

// Fluffy closed outline: lumps around an ellipse.
export function fluff(cx, cy, rx, ry, lumps, bump, seed = 1) {
  const r = rng(seed), pts = [];
  for (let i = 0; i < lumps; i++) {
    const a = (i / lumps) * Math.PI * 2, k = 1 + r(-0.035, 0.035);
    pts.push([cx + Math.cos(a) * rx * k, cy + Math.sin(a) * ry * k]);
  }
  let d = `M${pts[0][0].toFixed(1)} ${pts[0][1].toFixed(1)}`;
  for (let i = 0; i < lumps; i++) {
    const a = pts[i], b = pts[(i + 1) % lumps];
    const dist = Math.hypot(b[0] - a[0], b[1] - a[1]) * bump;
    d += `A${dist.toFixed(1)} ${dist.toFixed(1)} 0 0 1 ${b[0].toFixed(1)} ${b[1].toFixed(1)}`;
  }
  return d + "Z";
}
