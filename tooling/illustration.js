// Canvas illustration and effects. The board uses a 1000-unit square.
const $ = (id) => document.getElementById(id);
const motion = !matchMedia('(prefers-reduced-motion: reduce)').matches;
const slab = new Image();
slab.src = 'stone.png';
const tau = 2 * Math.PI,
  clamp = (x) => Math.min(1, Math.max(0, x));
const smooth = (x) => clamp(x) ** 2 * (3 - 2 * clamp(x));
const icons = {
  ivy: 'M4 21C8 16 14 11 19 5M11 14C4 13 4 8 5 4C10 6 14 8 11 14ZM13 11C11 5 16 2 22 2C22 8 20 13 13 11ZM7 18C12 12 18 15 20 17C16 22 11 22 7 18Z',
  stone: 'M2 4H7V8H10V4H14V8H17V4H22V11H2ZM4 11L3 21H9V18A3 3 0 0 1 15 18V21H21L20 11M2 21H22',
  help: 'M8 8C8 2 16 2 16 8C16 11 12 11 12 15M12 19V20',
  undo: 'M4 4V11H11M4 11C6 5 15 4 19 9C24 16 16 24 9 19',
  hint: 'M8 16C8 13 5 13 5 8A7 7 0 0 1 19 8C19 13 16 13 16 16ZM9 19H15M11 22H13',
  pause: 'M8 5V19M16 5V19',
  on: 'M3 9H7L12 5V19L7 15H3ZM16 9Q19 12 16 15M19 5Q25 12 19 19',
  off: 'M3 9H7L12 5V19L7 15H3ZM16 9L22 15M16 15L22 9',
  arrow: 'M4 12H20M14 6L20 12L14 18',
};
function icon(name) {
  return (
    '<svg aria-hidden="true" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="' +
    (name === 'pause' ? 2.8 : 1.6) +
    '" stroke-linecap="round" stroke-linejoin="round"><path d="' +
    icons[name] +
    '"/></svg>'
  );
}
document.querySelectorAll('[data-ico]').forEach((el) => (el.innerHTML = icon(el.dataset.ico)));
function pen(c, d, color, w, fill) {
  let p = new Path2D(d);
  if (fill) {
    c.fillStyle = fill;
    c.fill(p);
  }
  if (w) {
    c.strokeStyle = color;
    c.lineWidth = w;
    c.stroke(p);
  }
}
function dot(c, x, y, r, f) {
  c.fillStyle = f;
  c.beginPath();
  c.arc(x, y, r, 0, tau);
  c.fill();
}
function glow(c, x, y, r, col) {
  let g = c.createRadialGradient(x, y, 0, x, y, r);
  g.addColorStop(0, col);
  g.addColorStop(1, 'transparent');
  dot(c, x, y, r, g);
}
function star(c, x, y, r, color = '#ffe6a5') {
  c.save();
  c.translate(x, y);
  c.scale(r, r);
  pen(c, 'M0 -1Q.07 -.1 .73 0Q.07 .10 0 1Q-.07 .1 -.73 0Q-.07 -.1 0 -1Z', null, 0, color);
  c.restore();
}
function leaf(c, x, y, a, len, light = false) {
  c.save();
  c.translate(x, y);
  c.rotate(a);
  c.scale(len / 100, len / 100);
  let grad = c.createLinearGradient(0, 0, 100, 16);
  grad.addColorStop(0, light ? '#469771' : '#15473c');
  grad.addColorStop(0.55, light ? '#8ad597' : '#45976c');
  grad.addColorStop(1, light ? '#f4f6aa' : '#90d599');
  pen(
    c,
    'M0 0Q-11 -20 22 -42Q22 -31 39 -31L54 -33Q53 -20 100 0Q58 16 55 32L28 29L18 39Q-10 22 0 0Z',
    '#d0eba3',
    1.8,
    grad,
  );
  pen(c, 'M-4 0Q36 -3 94 0M12 0L22 -25M22 0L35 20M40 0L52 -19', '#e6f6b2aa', 2.3);
  c.restore();
}
function flower(c, x, y, r) {
  c.save();
  c.translate(x, y);
  for (let i = 0; i < 5; i++) {
    c.rotate(tau / 5);
    c.beginPath();
    c.ellipse(0, -r * 0.56, 0.34 * r, 0.5 * r, 0, 0, tau);
    c.fillStyle = i % 2 ? '#ffdcc7' : '#ffabae';
    c.fill();
  }
  dot(c, 0, 0, 0.27 * r, '#ffdc6e');
  c.restore();
}
function heart(c, x, y, size) {
  c.save();
  c.translate(x, y);
  c.scale(size / 100, size / 100);
  glow(c, 0, 0, 125, '#ffbc6966');
  pen(
    c,
    'M0 78C-18 54 -90 14 -89 -36C-86 -98 -20 -97 0 -48C20 -97 86 -98 89 -36C90 14 18 54 0 78Z',
    '#ffdf98',
    4,
    '#f9c17b2b',
  );
  star(c, 0, -4, 36);
  star(c, 26, -33, 9, 'white');
  star(c, -40, -18, 7, 'white');
  c.restore();
}
function emblem() {
  const c = $('emblem').getContext('2d');
  c.lineCap = 'round';
  for (let flip of [1, -1]) {
    c.save();
    c.translate(280, 217);
    c.scale(flip, 1);
    pen(
      c,
      'M-35 7C0 -10 132 18 210 -142M87 -15Q175 -30 214 -74M130 -51Q142 -91 131 -121',
      '#ffde94',
      2.6,
    );
    for (let [x, y, a, s, l] of [
      [42, -4, -0.74, 48, 0],
      [80, -15, 0.35, 53, 1],
      [100, -24, -1.36, 43, 1],
      [132, -41, 0.02, 56, 0],
      [159, -67, -1.6, 53, 0],
      [183, -98, -0.35, 39, 1],
      [199, -124, -1.28, 46, 1],
      [138, -93, -2, 37, 0],
      [200, -62, -0.2, 39, 0],
    ])
      leaf(c, x, y, a, s, l);
    star(c, 99, -159, 13);
    star(c, 238, -91, 9);
    star(c, 71, 14, 7);
    flower(c, 134, -41, 13);
    c.restore();
  }
  heart(c, 280, 119, 84);
  star(c, 280, 24, 18);
  star(c, 280, 241, 9);
}
emblem();
const sparks = Array.from({ length: 63 }, (_, i) => [
  Math.random(),
  Math.random(),
  1 + 1.3 * Math.random(),
  i * 0.3,
]);
function air(t) {
  let f = $('fire'),
    c = f.getContext('2d');
  if (f.width !== innerWidth || f.height !== innerHeight) {
    f.width = innerWidth;
    f.height = innerHeight;
  }
  c.clearRect(0, 0, f.width, f.height);
  for (let [u, v, r, a] of sparks) {
    let x = u * f.width + Math.sin(a + t / 5000) * 12,
      y = v * f.height + Math.sin(t / 3800 + a * 6) * 15;
    c.globalAlpha = 0.42 + 0.35 * Math.sin(t / 1800 + a * 5);
    glow(c, x, y, r * 6, '#ffbe4580');
    dot(c, x, y, 0.72 * r, '#fff7a6');
  }
  c.globalAlpha = 1;
}
// Cache the carved frame and randomized masonry for each grid size.
const field = $('board'),
  ink = field.getContext('2d');
const startAt = 92,
  span = 816,
  step = (b) => span / (b.n - 1);
let frame, cacheN, cacheSlab;
function block(c, x, y, size, k, owner) {
  c.save();
  c.translate(x, y);
  c.rotate((k * Math.PI) / 2);
  const s = size * 0.5;
  c.beginPath();
  c.roundRect(-s, -s, size, size, size * 0.042);
  c.clip();
  if (slab.naturalWidth) c.drawImage(slab, -s, -s, size, size);
  else {
    c.fillStyle = '#917b88';
    c.fillRect(-s, -s, size, size);
  }
  const tint = c.createLinearGradient(-s, -s, s, s);
  tint.addColorStop(0, owner ? '#fca45166' : '#483f7e38');
  tint.addColorStop(1, owner ? '#7c271eba' : '#16133877');
  c.fillStyle = tint;
  c.fillRect(-s, -s, size, size);
  if (owner) {
    c.strokeStyle = '#ffca91';
    c.lineWidth = 7;
    c.stroke();
    c.rotate((-k * Math.PI) / 2);
    c.scale(size / 59, size / 59);
    c.translate(-12, -12);
    c.lineJoin = 'round';
    pen(c, icons.stone, '#ffdb9e', 1.4, '#542330c9');
  }
  c.restore();
}
function buildFrame(b) {
  frame = document.createElement('canvas');
  frame.width = frame.height = 1000;
  let c = frame.getContext('2d');
  c.lineJoin = 'round';
  const g = c.createLinearGradient(0, 0, 0, 1000);
  g.addColorStop(0, '#30213c');
  g.addColorStop(0.58, '#1c182e');
  g.addColorStop(1, '#131726');
  for (let [pad, width, color, fill] of [
    [28, 6, '#724f52', g],
    [30, 2, '#ebc28e'],
    [43, 1.7, '#b38863'],
    [57, 2, '#ba8c6466', '#161323'],
  ]) {
    c.beginPath();
    c.roundRect(pad, pad, 1000 - 2 * pad, 1000 - 2 * pad, 65 - pad * 0.6);
    if (fill) {
      c.fillStyle = fill;
      c.fill();
    }
    c.lineWidth = width;
    c.strokeStyle = color;
    c.stroke();
  }
  for (let i = 0; i < 4; i++) {
    c.save();
    c.translate(500, 500);
    c.rotate((i * Math.PI) / 2);
    c.translate(-500, -500);
    pen(
      c,
      'M13 184Q55 129 40 62Q35 22 120 36Q187 44 235 16M40 63Q10 86 22 120M75 36Q114 65 163 32',
      '#e3bc71',
      3,
    );
    for (let [x, y, a, l, h] of [
      [40, 48, -0.98, 48, 0],
      [85, 35, 0.53, 45, 1],
      [112, 38, -0.51, 48, 0],
      [156, 35, 0.27, 53, 0],
      [216, 23, -0.1, 31, 1],
      [41, 78, 1.3, 56, 0],
      [38, 105, 2, 42, 1],
      [30, 147, 1.3, 55, 1],
    ])
      leaf(c, x, y, a, l, h);
    flower(c, 46, 50, 18);
    flower(c, 139, 36, 10);
    star(c, 502, 37, 26);
    star(c, 461, 36, 9);
    star(c, 543, 36, 9);
    c.restore();
  }
  cacheN = b.n;
  cacheSlab = slab.naturalWidth;
}
const masonry = new Map();
function getBlock(size, k, who = 0) {
  let key = [size, k, who].join('/');
  if (!masonry.has(key) || !slab.naturalWidth) {
    let tile = document.createElement('canvas');
    tile.width = tile.height = size;
    block(tile.getContext('2d'), size / 2, size / 2, size, k, who);
    masonry.set(key, tile);
  }
  return masonry.get(key);
}
slab.onload = () => masonry.clear();
function opening(c, x, y, size, k, t) {
  c.save();
  c.translate(x, y);
  c.scale(size / 200, size / 200);
  c.beginPath();
  c.roundRect(-100, -100, 200, 200, 9);
  c.clip();
  const g = c.createLinearGradient(0, -100, 50, 110);
  g.addColorStop(0, '#172341');
  g.addColorStop(0.6, '#275256');
  g.addColorStop(1, '#548968');
  c.fillStyle = g;
  c.fillRect(-101, -101, 202, 202);
  glow(c, 0, 0, 92, '#a2f8ac7a');
  for (let i = 1; i < 28; i++) {
    let sx = 95 * Math.sin(i * 3456 + k * 73),
      sy = 94 * Math.cos(i * 53 + k * 143);
    if (i % 7 === 0) star(c, sx, sy, 7);
    else dot(c, sx, sy, 1.5, '#dbffcdcc');
  }
  star(c, 0, 0, 34 + 3 * Math.sin(t / 500 + k), '#fffac5');
  star(c, 24, -27, 10, '#fff');
  for (let side of [-1, 1]) {
    c.save();
    c.scale(side, 1);
    pen(c, 'M-15 107Q64 99 100 23M44 84Q81 75 84 13', '#ccdb86', 2);
    leaf(c, 30, 94, -1.67, 36, true);
    leaf(c, 59, 81, -1.77, 49);
    leaf(c, 73, 62, 0.12, 38, true);
    leaf(c, 84, 34, -2, 31, true);
    if (side === 1 || k % 2) flower(c, 43, 88, 16);
    c.restore();
  }
  c.restore();
}
function drawEdge(c, e, space, part, lit, preview) {
  let s = space * part;
  c.save();
  c.translate(startAt + space * e.x, startAt + space * e.y);
  c.rotate((e.dy * Math.PI) / 2);
  c.lineCap = 'round';
  if (!e.owner && !preview) {
    c.setLineDash([5, 12]);
    c.lineWidth = 3.8;
    c.strokeStyle = '#d3b991af';
    c.beginPath();
    c.moveTo(15, 0);
    c.lineTo(space - 15, 0);
    c.stroke();
  } else if (e.owner === 2) {
    c.fillStyle = '#bd6f57';
    c.fillRect(0, -7, s, 14);
    c.fillStyle = '#ffcb94';
    c.fillRect(0, -5, s, 4);
    for (let i = space / 6; i < s; i += space / 6) {
      c.fillStyle = '#66353e';
      c.fillRect(i - 2, -7, 4, 14);
    }
  } else {
    if (preview) {
      c.globalAlpha = lit ? 0.98 : 0.72;
      c.shadowColor = lit ? '#ffce69' : '#6effb7';
      c.shadowBlur = 18;
    }
    const vine = () => {
      c.beginPath();
      c.moveTo(0, 0);
      c.bezierCurveTo(s * 0.33, -14, s * 0.67, 14, s, 0);
      c.stroke();
    };
    c.lineWidth = 12;
    c.strokeStyle = lit ? '#ffb948' : '#469059';
    vine();
    c.lineWidth = 5;
    c.strokeStyle = lit ? '#fffac0' : '#c7f8a4';
    vine();
    if (lit) star(c, s * 0.5, 0, 30, 'white');
    for (let i = 0; i < (space > 300 ? 5 : 3); i++) {
      let a = (space * (i + 1)) / (space > 300 ? 6 : 4);
      if (a + 9 < s)
        leaf(
          c,
          a,
          Math.sin((a / space) * tau) * -3,
          i % 2 ? 0.7 : -0.73,
          Math.min(40, space * 0.145),
          true,
        );
    }
  }
  c.restore();
}
