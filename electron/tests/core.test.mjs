import { test } from "node:test";
import assert from "node:assert/strict";
import { pets, moves, gestures, gallery, Move as M } from "../app/catalog.js";
import { artist } from "../app/art.js";
import { samples } from "../app/voice.js";
import { Motion } from "../app/motion.js";
import { settings, fromWindows, preset } from "../app/settings.js";

test("catalogue has 33 distinct pets, 16 states, 11 gestures", () => {
  assert.deepEqual(
    gallery.map((p) => p.id).sort((a, b) => a - b),
    Array.from({ length: 33 }, (_, i) => i),
  );
  assert.equal(new Set(pets.map((p) => p.key)).size, 33);
  assert.equal(moves.length, 16);
  assert.equal(gestures.length, 11);
  assert.equal(pets[settings().pet].key, "cat");
});
test("finite canvas geometry at four phases of every pose for every pet", (t) => {
  let calls = 0,
    depth = 0;
  const fn = (...args) => {
    calls++;
    if (args.some((a) => typeof a === "number" && !Number.isFinite(a)))
      throw Error("invalid geometry " + args);
  };
  t.after(() => {
    delete globalThis.Path2D;
  });
  globalThis.Path2D = class {
    constructor() {
      return new Proxy({}, { get: () => fn });
    }
  };
  const c = new Proxy(
    {
      save: () => depth++,
      restore: () => depth--,
      createLinearGradient: () => ({ addColorStop: fn }),
    },
    { get: (t, k) => t[k] ?? fn },
  );
  for (const p of pets)
    for (const style of [
      undefined,
      { fur: 0xf3a185, outlined: false, shaded: false, eye: 0 },
    ]) {
      const draw = artist(c, p, style);
      for (const m of moves)
        for (const phase of [0, 0.25, 0.5, 0.9]) {
          calls = 0;
          draw(0, 0, 100, m, phase);
          assert.ok(calls > 5, p.key + " " + m.key);
          assert.equal(depth, 0);
        }
    }
});
test("each pet has non-silent, bounded PCM", () => {
  for (const p of pets) {
    const data = samples(p);
    assert.ok(data.some((n) => Math.abs(n) > 0.01));
    assert.ok(data.every((n) => Math.abs(n) <= 1));
  }
});
const tick = (m, input = {}, cfg = settings()) =>
  m.step(1 / 60, { x: m.tx, y: m.ty, ...input }, pets[cfg.pet], cfg, 1600, 900);
test("slow, fast, rest, sleep, wake", () => {
  for (const p of pets) {
    const cfg = settings({ pet: p.id });
    const m = new Motion(500, 500);
    for (let i = 0; i < 30; i++) tick(m, { x: m.tx + 1 }, cfg);
    assert.equal(m.move, M.walk);
    const stride = m.stride;
    for (let i = 0; i < 5; i++) tick(m, {}, cfg);
    assert.equal(m.move, M.walk);
    assert.notEqual(m.stride, stride);
    tick(m, { x: 800 }, cfg);
    assert.equal(m.move, M.run);
    for (let i = 0; i < 90; i++) tick(m, {}, cfg);
    assert.equal(m.move, M.sit);
    for (let i = 0; i < 140; i++) tick(m, {}, cfg);
    assert.equal(m.move, M.sleep);
    tick(m, { x: 801 }, cfg);
    assert.equal(m.move, M.wake);
  }
});
test("run preview stops after three cycles without moving the pointer", () => {
  const m = new Motion(500, 500);
  m.play(M.run, true);
  for (let i = 0; i < 42; i++) tick(m);
  assert.equal(m.move, M.run);
  for (let i = 0; i < 5; i++) tick(m);
  assert.notEqual(m.move, M.run);
});
test("button, drag, scroll and per-gesture opt out", () => {
  for (const [input, move] of [
    [{ press: 1 }, M.left],
    [{ press: 2 }, M.right],
    [{ press: 4 }, M.both],
    [{ buttons: 1, drag: true }, M.drag],
    [{ wheel: 3 }, M.roll],
    [{ wheel: -3 }, M.roll],
  ]) {
    const m = new Motion(400, 400);
    tick(m, input);
    assert.equal(m.move, move);
    if (input.wheel) assert.equal(m.reverse, input.wheel > 0);
    tick(m, input, settings({ disabled: [move.gesture] }));
    assert.notEqual(m.move, move);
  }
});
test("presets migrate from Windows and invalid presets are rejected", () => {
  const p = {
    species: 29,
    name: "Panda",
    size: 90,
    style: { eye: 0, fur: 1234 },
  };
  const cfg = fromWindows({
    Pet: 29,
    Pointer: 1,
    Presets: [p],
    Styles: { redPanda: p.style },
    Disabled: [15],
  });
  assert.deepEqual(cfg.presets, [preset(p)]);
  assert.equal(cfg.styles[29].eye, 0);
  assert.deepEqual(cfg.disabled, [15]);
  assert.equal(cfg.marker.kind, "Dấu chân");
  assert.deepEqual(settings(cfg), cfg);
  for (const invalid of [
    { size: 200 },
    { species: 33 },
    { name: " " },
    { style: { eye: -1 } },
  ])
    assert.equal(preset({ ...p, ...invalid }), null);
});
