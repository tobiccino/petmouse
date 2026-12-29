// Same 22.05 kHz PCM envelopes as PetMouse 2.x, including MeowCursor yips and squeaks.
const { sin, PI, exp, min } = Math;
export function samples(p) {
  const rate = 22050,
    data = new Float32Array(rate * 0.4);
  let phase = 0;
  const yip = p.family === "dogs" || p.key === "fox";
  const pitch =
    { fox: 380, shiba: 345, redPanda: 1150, hamster: 1300, bunny: 1220 }[
      p.key
    ] ?? 360;
  for (let i = 0; i < data.length; i++) {
    if (p.meow) {
      const time = i / rate,
        duration = yip ? 0.15 : 0.12;
      if (time >= duration) break;
      const peak = yip ? 0.045 : 0.05,
        rise = yip ? 1.48 : 1.38,
        end = yip ? 0.65 : 0.95;
      const ratio =
        time < peak
          ? 0.85 * (rise / 0.85) ** (time / peak)
          : rise * (end / rise) ** ((time - peak) / (duration - peak - 0.01));
      phase += (2 * PI * pitch * ratio) / rate;
      const gain =
        time < 0.015
          ? time / 0.015
          : exp((-7 * (time - 0.015)) / (duration - 0.015));
      data[i] =
        (13000 / 32768) *
        gain *
        (yip
          ? sin(phase) - 0.48 * sin(2 * phase) + 0.24 * sin(3 * phase)
          : sin(phase) * 0.72);
      continue;
    }
    const u = i / data.length;
    const f =
      p.family === "cats"
        ? 445 + 255 * sin(4.4 * u) + 12 * sin(36 * u)
        : p.family === "dogs"
          ? 290 + 115 * sin(11 * u) + 24 * sin(64 * u)
          : p.family === "wild"
            ? 245 + 170 * sin(4.1 * u) + 10 * sin(60 * u)
            : p.family === "farm"
              ? 365 + 55 * sin(4 * u) + 28 * sin(32 * u)
              : 520 + 108 * sin(17 * u);
    phase += (2 * PI * f) / rate;
    data[i] =
      (14000 / 32768) *
      min(1, u * 24) *
      min(1, (1 - u) * 5) *
      (p.key === "sheep"
        ? 0.76 + 0.22 * sin(u * 32)
        : 0.9 + 0.08 * sin(u * 90)) *
      (sin(phase) +
        0.44 * sin(phase * 2) +
        0.23 * sin(phase * 3) +
        0.18 * sin(phase * 5));
  }
  return data;
}
let audio,
  gain,
  source,
  started = -1;
const cache = new Map();
export function sound(p, strength) {
  if (!strength) {
    source?.stop();
    source = null;
    return;
  }
  audio ??= new AudioContext();
  if (audio.state === "suspended") audio.resume();
  if (!gain) {
    gain = audio.createGain();
    gain.connect(audio.destination);
  }
  gain.gain.value = strength;
  if (source && audio.currentTime - started < 0.42) return;
  if (!cache.has(p.id)) {
    const data = samples(p),
      b = audio.createBuffer(1, data.length, 22050);
    b.copyToChannel(data, 0);
    cache.set(p.id, b);
  }
  source = audio.createBufferSource();
  source.buffer = cache.get(p.id);
  source.connect(gain);
  source.start();
  started = audio.currentTime;
}
