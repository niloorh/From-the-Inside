save('emblem', emblemCanvas);
function asset(name, w, h, fn) {
  const cv = createCanvas(w, h),
    q = cv.getContext('2d');
  q.lineJoin = q.lineCap = 'round';
  fn(q);
  save(name, cv);
}
buildFrame({ n: 5 });
save('frame', frame);
for (let [key, d] of Object.entries(icons)) {
  asset(key, 144, 144, (c) => {
    c.scale(5.8, 5.8);
    c.translate(0.4, 0.4);
    pen(c, d, 'white', key === 'pause' ? 2.65 : 1.6);
  });
}
asset('icon', 256, 256, (c) => {
  dot(c, 128, 128, 127, '#2d1843');
  dot(c, 128, 128, 121, '#ffda99');
  dot(c, 128, 128, 118, '#261632');
  heart(c, 128, 127, 89);
  leaf(c, 48, 175, 0.6, 81, true);
  leaf(c, 208, 175, 2.54, 81, true);
});
asset('slab', 400, 400, (c) => block(c, 200, 200, 400, 0, 0));
asset('tower', 400, 400, (c) => block(c, 200, 200, 400, 0, 2));
asset('glow', 200, 200, (c) => glow(c, 100, 100, 100, 'white'));
asset('leaf', 212, 180, (c) => {
  c.scale(2, 2);
  leaf(c, 4, 90 / 2, 0, 100, true);
});
asset('leaf2', 212, 180, (c) => {
  c.scale(2, 2);
  leaf(c, 4, 90 / 2, 0, 100, false);
});
asset('flower', 160, 160, (c) => flower(c, 80, 80, 72));
asset('spark', 144, 144, (c) => star(c, 72, 72, 71, 'white'));
for (let i = 0; i < 4; i++)
  asset('garden' + i, 400, 400, (c) => opening(c, 200, 200, 400, i, 11));
for (let n = 3; n <= 5; n++)
  for (let o = 0; o < 4; o++) {
    let l = 816 / (n - 1);
    asset('edge' + n + o, l * 2, 160, (c) => {
      c.scale(2, 2);
      c.translate(-92, -52);
      drawEdge(
        c,
        { x: 0, y: 0, dy: 0, owner: o === 3 ? 0 : o },
        l,
        1,
        o === 3,
        o === 3,
      );
    });
  }
