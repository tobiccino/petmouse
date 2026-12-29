import { artist, volumeCall } from "./art.js";
import { Motion } from "./motion.js";
import { pets, moves, Move as M } from "./catalog.js";
const api = window.petmouse,
  canvas = document.querySelector("canvas"),
  ctx = canvas.getContext("2d"),
  gauge = document.querySelector("#gauge");
let { config } = await api.initial(),
  pet = pets[config.pet],
  draw = artist(ctx, pet, config.styles[pet.id]);
let motion,
  input,
  lastTime,
  frameID,
  timer,
  lastMove,
  press = 0,
  wheel = 0,
  loaded = false;
let start = -10,
  last = -10,
  level = 0.5,
  demo = 0.5,
  restore = Infinity,
  until = 0,
  held = false,
  desktop = false,
  gaugeValue = null;
const now = () => performance.now() / 1000;
function stop() {
  clearTimeout(timer);
  cancelAnimationFrame(frameID);
  frameID = timer = null;
  motion = input = null;
  lastMove = null;
  lastTime = 0;
  press = wheel = 0;
  loaded = false;
  endVolume();
  canvas.hidden = true;
}
function endVolume() {
  held = false;
  restore = Infinity;
  last = -10;
  until = 0;
  gauge.hidden = true;
  if (gaugeValue !== null) {
    gaugeValue = null;
    api.send("gauge", null);
  }
}
function call(v, real = false) {
  const t = now();
  if (t - last >= 1.1) start = t;
  level = v;
  last = t;
  until = t + 1.5;
  desktop = real && !input?.play;
  restore = Infinity;
  if (motion && !motion.move.walking && motion.move !== M.idle)
    motion.play(M.idle);
  api.send("sound", real && v > 0 ? 1 : v);
}
function volume(t) {
  if (t >= restore) {
    level = demo;
    restore = Infinity;
    until = t + 1.5;
    api.send("sound", level);
  }
  const visible = t < until || held;
  const shown = visible && !desktop ? level : null;
  if (shown !== gaugeValue) {
    gaugeValue = shown;
    api.send("gauge", shown);
  }
  gauge.hidden = !visible || !desktop;
  if (!gauge.hidden) {
    const fade = Math.min(1, (t - start) / 0.16, (until - t) / 0.16);
    gauge.style.opacity = fade;
    gauge.style.transform = "translateX(" + -16 * (1 - fade) + "px)";
    gauge.firstElementChild.style.height = level * 100 + "%";
    gauge.lastElementChild.textContent = level ? "◀))" : "×";
  }
  return t - last < 1.1 ? volumeCall(t - start, 1.1 - t + last, level) : null;
}
function wake() {
  if (!motion || frameID) return;
  clearTimeout(timer);
  timer = null;
  frameID = requestAnimationFrame(tick);
}
function tick() {
  frameID = null;
  if (!motion) return;
  const t = now(),
    dt = Math.max(0.001, Math.min(0.08, t - (lastTime || t - 0.016)));
  lastTime = t;
  const voice = volume(t);
  motion.step(
    dt,
    { ...input, press, wheel },
    pet,
    config,
    innerWidth,
    innerHeight,
    !!voice,
  );
  press = wheel = 0;
  const move = voice ? M.call : motion.move;
  if (lastMove !== move) {
    lastMove = move;
    api.send("action", move.id);
  }
  const size = config.size,
    side = Math.ceil(size * 1.8),
    pixels = Math.ceil(side * devicePixelRatio);
  if (canvas.width !== pixels) {
    canvas.width = canvas.height = pixels;
    canvas.style.width = canvas.style.height = side + "px";
  }
  ctx.setTransform(pixels / side, 0, 0, pixels / side, 0, 0);
  ctx.clearRect(0, 0, side, side);
  draw(side / 2, side / 2, size, motion.pose, motion.phase, {
    voice,
    look: motion.look,
    roll: motion.roll,
    effort: motion.effort,
  });
  canvas.style.transform =
    "translate3d(" +
    (motion.x - side / 2) +
    "px," +
    (motion.y - side / 2) +
    "px,0)";
  canvas.hidden = false;
  // No continuous redraw while paused. Pointer packets bypass the idle timer.
  if (
    !motion.moving &&
    !voice &&
    t >= until &&
    [M.sleep, M.idle, M.sit].includes(move)
  )
    timer = setTimeout(wake, move === M.sleep ? 145 : 55);
  else wake();
}
api.state((s) => {
  config = s.config;
  pet = pets[config.pet];
  draw = artist(ctx, pet, config.styles[pet.id]);
  if (config.disabled.includes(M.call.id)) endVolume();
  if (s.paused) stop();
  else wake();
});
api.packet((p) => {
  input = p;
  if (!motion) motion = new Motion(p.x, p.y);
  if (p.press) {
    press = p.press;
    loaded = motion.move === M.load ? now() : false;
  }
  if (p.wheel) wheel = p.wheel;
  if (p.level >= 0 && !config.disabled.includes(M.call.id)) {
    held = false;
    call(p.level, true);
  }
  wake();
});
api.command(({ type, value }) => {
  if (type === "stop" || type === "reset") {
    stop();
    return;
  }
  if (!motion) return;
  press = 0;
  input.buttons = 0;
  if (type === "preview") {
    let m = moves[value];
    if (!m || config.disabled.includes(m.gesture)) return;
    if (m === M.call) {
      held = false;
      call(demo + (demo <= 0.8 ? 0.2 : -0.2));
      restore = now() + 0.55;
    } else {
      endVolume();
      if (
        m === M.load &&
        (motion.move === M.load || (loaded && now() - loaded < 0.5))
      )
        m = M.idle;
      motion.play(m === M.walk ? M.run : m, m !== M.idle);
    }
    loaded = false;
  }
  if (type === "demo") {
    held = value.dragging;
    demo = Math.max(0, Math.min(1, value.level));
    call(demo);
  }
  if (type === "release") {
    held = false;
    until = now() + 1.5;
  }
  wake();
});
api.send("ready");
