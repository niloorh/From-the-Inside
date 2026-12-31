// Animation cels. Lengths are fixed for each bone and angles are measured from
// the negative x axis. The back of the hand faces the viewer at a slight tilt.
// Wrist travel and the attachment of the shoot are animated by ending.gd.
const { createCanvas, Path2D } = require('@napi-rs/canvas');
const fs = require('node:fs');
const out = __dirname + '/../game/assets/hand/';
let ctx;
const add = ([x, y], [a, b]) => [x + a, y + b];
const mul = ([a, b], s) => [a * s, b * s];
const sub = (a, b) => add(a, mul(b, -1));
const mix = (a, b, t) => add(mul(a, 1 - t), mul(b, t));
const vec = (a) => [
  -Math.cos((a * Math.PI) / 180),
  Math.sin((a * Math.PI) / 180),
];
const norm = ([a, b]) => [-b, a];
const unit = (v) => mul(v, 1 / Math.hypot(...v));
const fmt = (p) => p.join(' ');
const off = (p, dir, r) => add(p, mul(dir, r));
const named = (t) => String(t).padStart(2, '0');
function path(d, fill, stroke, w = 1) {
  const p = new Path2D(d);
  if (fill) {
    ctx.fillStyle = fill;
    ctx.fill(p);
  }
  if (stroke) {
    ctx.lineWidth = w;
    ctx.strokeStyle = stroke;
    ctx.stroke(p);
  }
  return p;
}
const line = (d, col, w = 1.3) => path(d, null, col, w);
function grad(a, b, ...c) {
  let g = ctx.createLinearGradient(...a, ...b);
  c.forEach((v, i) => g.addColorStop(i / (c.length - 1), v));
  return g;
}
function light(x, y, r, c) {
  let g = ctx.createRadialGradient(x, y, 0, x, y, r);
  g.addColorStop(0, c);
  g.addColorStop(1, c.slice(0, 7) + '00');
  ctx.fillStyle = g;
  ctx.fillRect(x - r, y - r, r * 2, r * 2);
}
function sheet(w, h, x, y) {
  const cv = createCanvas(w, h);
  ctx = cv.getContext('2d');
  ctx.translate(x, y);
  ctx.lineJoin = ctx.lineCap = 'round';
  return cv;
}
const save = (cv, name) =>
  fs.writeFileSync(out + name + '.png', cv.toBuffer('image/png'));
const gold = '#ffe3a6',
  linecol = '#68324d',
  rose = '#ffa67b';
function chain(root, lengths, angles) {
  const pts = [root];
  angles.forEach((a, i) => pts.push(off(pts.at(-1), vec(a), lengths[i])));
  return pts;
}
// Construct the silhouette around a joint chain, rounding the joint pads and fingertip.
function contour(points, radii) {
  const n = points.length;
  const tangents = points.map((p, i) =>
    i === 0
      ? unit(sub(points[1], p))
      : i === n - 1
        ? unit(sub(p, points[i - 1]))
        : unit(sub(points[i + 1], points[i - 1])),
  );
  const left = points.map((p, i) => off(p, norm(tangents[i]), radii[i]));
  const right = points.map((p, i) => off(p, norm(tangents[i]), -radii[i]));
  function side(a, t) {
    let s = 'M' + fmt(a[0]);
    for (let i = 1; i < n; i++) {
      const d = Math.hypot(...sub(a[i - 1], a[i]));
      const mid = mix(a[i - 1], a[i], 0.48);
      const a1 = off(a[i - 1], t[i - 1], 0.23 * d),
        a2 = off(a[i], t[i], -0.25 * d);
      s += 'C' + fmt(a1) + ' ' + fmt(a2) + ' ' + fmt(a[i]);
    }
    return s;
  }
  const outer = side(left, tangents),
    inner = side(
      right.slice().reverse(),
      tangents
        .slice()
        .reverse()
        .map((t) => mul(t, -1)),
    );
  const v = tangents.at(-1),
    u = norm(v),
    r = radii.at(-1);
  const p = points.at(-1);
  const cap =
    'C' +
    fmt(off(left.at(-1), v, 1.32 * r)) +
    ' ' +
    fmt(off(right.at(-1), v, 1.32 * r)) +
    ' ' +
    fmt(right.at(-1));
  return {
    d: outer + cap + inner.slice(inner.indexOf('C')) + 'Z',
    outer,
    cap,
    inner,
    v,
    u,
    p,
    r,
  };
}
function finger(points, radii, i) {
  const f = contour(points, radii);
  const tip = points.at(-1),
    base = points[0];
  const g = grad(
    tip,
    base,
    ...[
      ['#ffca97', '#f3a184', '#d57a78', '#d67f7c'],
      ['#f2a77a', '#d87868', '#ac5867', '#9e5060'],
      ['#e7956e', '#c86f69', '#9d5166', '#844861'],
      ['#d77866', '#b16161', '#7d425a', '#713450'],
    ][i],
  );
  ctx.save();
  const p = path(f.d, g, linecol, 1.6);
  ctx.clip(p);
  line(f.inner, '#6e34564a', 10);
  line(f.outer, rose, 7);
  line(f.outer + f.cap, i === 0 ? '#fff0ba' : '#fed499', 3.1);
  if (i === 0) {
    light(tip[0] - 4, tip[1] + 9, 69, '#ffe584ab');
    light(points[2][0] + 14, points[2][1] + 12, 40, '#ffc3977e');
    for (let j of [1, 2]) {
      let d = unit(sub(points[j + 1], points[j - 1])),
        a = points[j],
        b = norm(d);
      line(
        'M' +
          fmt(off(a, b, -6)) +
          ' Q' +
          fmt(off(a, d, 3)) +
          ' ' +
          fmt(off(a, b, 5)),
        '#9c435445',
        1.25,
      );
    }
  }
  ctx.restore();
  return f;
}
const bones = [82, 53, 40],
  closed = [16, 51, 77],
  spread = [10, 29, 47];
const knuckle = chain(
  [0, -18],
  bones.map((n) => -n),
  closed,
)[3];
function pose(t, index, relax) {
  const amount = t + (index > 0 ? -0.13 : 0) * Math.sin(Math.PI * t);
  const rows = [
    [knuckle, bones, spread, closed],
    [
      [knuckle[0] + 4, -125],
      [90, 62, 43],
      [7, 23, 35],
      [10, 30, 44],
    ],
    [
      [131, -132],
      [86, 56, 40],
      [2, 14, 25],
      [2, 21, 40],
    ],
    [
      [146, -135],
      [70, 51, 36],
      [-6, 8, 27],
      [-5, 12, 29],
    ],
  ];
  const [p, l, a, b] = rows[index];
  return chain(
    p,
    l,
    a.map(
      (v, k) =>
        v +
        (b[k] - v) * amount -
        relax *
          [
            [4, 6, 10],
            [3, 5, 10],
            [2, 4, 9],
            [1, 3, 6],
          ][index][k],
    ),
  );
}
function assemble(t, relax) {
  const cv = sheet(600, 390, 144, 235);
  // Fingers on the far side flex together slightly, with the third digit
  // remaining extended when the pad of the index reaches the stem.
  for (let j = 3; j > 0; j--)
    finger(pose(t, j, relax), [22 - j, 20 - j, 17 - j, 15 - j * 0.8], j);
  const index = pose(t, 0, relax),
    f = contour(index, [26, 20.8, 17, 14]);

  const lower = off(knuckle, norm(unit(sub(index[1], knuckle))), -26);
  const start = off(knuckle, norm(unit(sub(index[1], knuckle))), 26);
  // During the reach the thumb abducts, then opposes the index.
  const a = 1 - t;
  const fingerRoot = chain([0, 22], [-80, -60], [6, 9]).at(-1);
  const thumb = chain(
    add(fingerRoot, [32 * relax, -21 * relax]),
    [80, 60],
    [6 + a * 8 + relax * 25, 9 + a * 7 + relax * 14],
  );
  const distal = thumb[2],
    mid = thumb[1];
  const h = contour(thumb, [33, 23, 19.6]);
  const near = off(distal, h.u, -h.r);
  const top = off(distal, h.u, h.r);
  const pad =
    ' Q' +
    fmt(add(mix(mid, distal, 0.48), [0, -22])) +
    ' ' +
    fmt(add(mid, [-1, -22])) +
    ' C' +
    (102 + 22 * relax) +
    ' ' +
    (-19 + 14 * a + relax * 6) +
    ' 122 ' +
    (-21 + 11 * a + relax * 7) +
    ' 135 ' +
    (-34 + 6 * a + relax * 6) +
    ' C160 -53 154 -98 ' +
    fmt(lower);
  const curve = f.outer + f.cap + f.inner.slice(f.inner.indexOf('C'));

  const reverse =
    'M' +
    fmt(start) +
    ' C151 -164 177 -166 206 -149 C247 -138 304 -113 350 -119';
  const d =
    curve +
    ' C154 -98 160 -53 135 ' +
    (-34 + 6 * a + relax * 6) +
    ' C122 ' +
    (-21 + 11 * a + relax * 7) +
    ' ' +
    (102 + 22 * relax) +
    ' ' +
    (-19 + 14 * a + relax * 6) +
    ' ' +
    fmt(add(mid, [-1, -22])) +
    ' Q' +
    fmt(add(mix(mid, distal, 0.48), [0, -22])) +
    ' ' +
    fmt(top) +
    ' C' +
    fmt(off(top, h.v, 25.85)) +
    ' ' +
    fmt(off(near, h.v, 25.85)) +
    ' ' +
    fmt(near) +
    ' Q' +
    fmt(add(mix(mid, distal, 0.45), [0, 22.2])) +
    ' ' +
    fmt(off(mid, [0, 1], 23)) +
    ' C' +
    (106 + 22 * relax) +
    ' ' +
    (36 + 14 * a + relax * 3) +
    ' ' +
    (131 + 21 * relax) +
    ' ' +
    (35 + 11 * a + relax * 9) +
    ' ' +
    (180 + 6 * relax) +
    ' ' +
    (29 + 5 * a + relax * 7) +
    ' C216 23 242 16 280 9 C335 -6 361 7 445 8 L444 -116 L350 -119 C304 -113 247 -138 206 -149 C177 -166 151 -164 ' +
    fmt(start) +
    'Z';
  const mat = grad(
    [241, -156],
    [194, 41],
    '#f8bf9c',
    '#e59d89',
    '#ce7d7c',
    '#b5626e',
    '#843e5b',
  );
  const palm = path(d, mat, linecol, 1.55);
  ctx.save();
  ctx.clip(palm);
  light(372, -50, 206, '#5f325d84');
  light(129, -125, 111, '#f8a58379');
  light(37, -60, 144, '#ff986e95');
  light(5, -23, 97, '#ffcb8bf6');
  light(distal[0] - 4, distal[1] - 4, 135, '#ffbd7eff');
  light(distal[0] - 10, distal[1] - 11, 55, '#ffefaede');
  light(81, mid[1] - 6, 99, '#ffa278b6');
  path('M138 -136 Q182 -150 285 -83 Q192 -133 138 -136', '#ffceab52');
  path('M107 -108 Q179 -121 309 -52 Q181 -109 107 -108', '#ffd3a526');
  path('M151 -79 Q233 -75 287 -54 Q218 -67 151 -79', '#93465c21');
  path('M170 -13 Q184 -27 258 -33 Q184 -35 170 -13', '#93465c30');
  line(reverse, gold, 3.55);
  line(f.outer + f.cap, '#fff1b6', 4.5);
  line(f.inner, '#aa485752', 5);
  line(
    'M' + fmt(top) + pad,
    grad([20, 12], [145, -24], gold, '#ffa586', '#9c4763'),
    3.3,
  );
  for (let j of [1, 2]) {
    let d = unit(sub(index[j + 1], index[j - 1])),
      u = index[j],
      r = norm(d);
    line(
      'M' +
        fmt(off(u, r, -6)) +
        ' Q' +
        fmt(off(u, d, 3)) +
        ' ' +
        fmt(off(u, r, 5)),
      '#9c43544e',
      1.4,
    );
  }
  ctx.save();
  ctx.translate(...distal);
  ctx.rotate(Math.atan2(-h.v[1], -h.v[0]));
  path(
    'M-15 2 Q-13 -11 -3 -12 Q7 -13 14 -10 Q18 -6 16 2 Q14 9 11 10 Q-8 10 -15 6Z',
    grad([-9, -8], [12, 13], '#ffe5cc', '#f4ad9e', '#e78c86'),
    '#ffe0b2',
    1.12,
  );
  line('M-12 -3Q-9 -10 4 -10', '#fff0ce', 1.9);
  ctx.restore();
  line('M' + fmt(add(mid, [4, -6])) + 'q-3 3 0 11', '#82335447', 1.4);
  ctx.restore();
  // Separate, occluding foreground matte. Only the thumb crosses the vine.
  const front = sheet(205, 205, 62, 39);
  ctx.clip(
    new Path2D(
      'M' +
        fmt(near) +
        ' C' +
        fmt(off(near, h.v, 25.85)) +
        ' ' +
        fmt(off(top, h.v, 25.85)) +
        ' ' +
        fmt(top) +
        pad +
        ' L146 155 L-50 155 Z',
    ),
  );
  ctx.drawImage(cv, -144, -235);
  return [cv, front];
}
function coat() {
  const cv = sheet(1280, 510, -297, 260);
  let d =
    'M348 -128Q386 -129 441 -147 C459 -151 500 -161 537 -151 C598 -152 709 -160 859 -179 L1568 -281 L1568 241 Q1088 112 873 114 C775 111 716 113 645 91 C566 98 484 81 424 59 Q376 40 349 22 Q334 -38 348 -128Z';
  ctx.save();
  ctx.clip(
    path(
      d,
      grad(
        [468, -135],
        [431, 78],
        '#a991b5',
        '#806698',
        '#5a4479',
        '#3b315c',
        '#261e44',
      ),
      '#362546',
      2.2,
    ),
  );
  path('M357 -108Q563 -76 829 -171Q577 -105 357 -130', '#dac0c546');
  path('M377 -70Q577 -28 822 -130Q536 17 377 -47', '#3223525e');
  path('M431 32 Q765 -57 1033 -155 Q725 -95 431 32', '#9985b955');
  path('M722 144Q670 83 1102 -82Q837 -28 605 130', '#261f4759');
  path('M361 52Q425 -35 468 -47L469 -167L320 -153L316 24', '#9170a574');
  path(
    'M460 -171Q434 -68 477 84L326 56L310 -143',
    grad(
      [401, -127],
      [359, 60],
      '#ae90b2',
      '#6b4e86',
      '#594477',
      '#322350',
      '#261d43',
    ),
    '#35274b',
  );
  line('M363 -136Q347 -35 366 40M446 -174 Q420 -83 463 97', '#f7c088', 3);
  line('M434 -163Q414 -59 451 96', '#f4b694', 1.4);
  for (let i = 0; i < 18; i++) {
    let y = -149 + i * 11,
      x = 391 + Math.pow((y + 69) / 81, 2) * 11;
    path(
      'M' + x + ' ' + y + 'q-10 -2 -12 -10q10 0 12 10q10 -6 11 -13q-9 0 -11 13',
      '#ffe0a6b4',
    );
  }
  line(d, '#eac796b9', 3);
  ctx.restore();
  return cv;
}
const cuff = coat();
save(cuff, 'sleeve');
// First 24 cels move the relaxed hand into position. The next
// 49 include the ready position and end on the stem.
for (let i = 0; i <= 72; i++) {
  let t = Math.max(0, (i - 24) / 48),
    relax = Math.max(0, 1 - i / 24);
  const [a, b] = assemble(t, relax);
  save(a, 'p' + named(i));
  save(b, 't' + named(i));
}
