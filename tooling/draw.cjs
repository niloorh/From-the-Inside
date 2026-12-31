const { createCanvas, loadImage, Path2D, Image } = require('@napi-rs/canvas');
const fs = require('fs');
const output = __dirname + '/../game/assets/';
const save = (name, c) =>
  fs.writeFileSync(output + name + '.png', c.toBuffer('image/png'));
const emblemCanvas = createCanvas(560, 268);
const document = {
  getElementById: (id) =>
    id === 'emblem' ? emblemCanvas : createCanvas(1000, 1000),
  createElement: () => createCanvas(1000, 1000),
  querySelectorAll: () => [],
};
const matchMedia = () => ({ matches: false });
async function bake() {
  const rock = await loadImage(__dirname + '/stone.png');
  const code = fs
    .readFileSync(__dirname + '/illustration.js', 'utf8')
    .replace('const slab = new Image();', 'const slab=rock;')
    .replace("slab.src = 'stone.png';", '');
  eval(code + '\n' + fs.readFileSync(__dirname + '/bake.js', 'utf8'));
}
bake();
