const fs = require("fs");
const path = require("path");
const { Params, SoundEffect } = require("jsfxr");

const [, , listFile, outDir] = process.argv;
const layers = JSON.parse(fs.readFileSync(listFile, "utf8"));
fs.mkdirSync(outDir, { recursive: true });

for (const layer of layers) {
  const p = new Params();
  if (layer.preset) p[layer.preset]();
  Object.assign(p, layer.params || {});
  p.sample_rate = 44100;
  p.sample_size = 16;
  p.sound_vol = 0.5;
  const samples = new SoundEffect(p).getRawBuffer().normalized;
  const buf = Buffer.alloc(samples.length * 4);
  samples.forEach((s, i) => buf.writeFloatLE(s, i * 4));
  fs.writeFileSync(path.join(outDir, layer.name + ".f32"), buf);
}
console.log("rendered " + layers.length + " jsfxr layers");
