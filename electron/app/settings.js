import { pets, gestures } from "./catalog.js";
export const pointerTypes = ["Chấm tròn", "Dấu chân", "macOS"];
export const keys = ["Alt+Shift+P", "Alt+Shift+C", "Control+Alt+P", ""];
const number = (v, lo, hi, fallback) =>
  Number.isFinite(v) && v >= lo && v <= hi ? v : fallback;
const rgb = (v, fallback) =>
  Number.isInteger(v) ? number(v, 0, 0xffffff, fallback) : fallback;
const validID = (id) => Number.isInteger(id) && !!pets[id];
export function petStyle(s) {
  return {
    fur: rgb(s?.fur, null),
    eye: rgb(s?.eye, null),
    border: rgb(s?.border, 0xffffff),
    outlined: s?.outlined !== false,
    shaded: s?.shaded !== false,
  };
}
export function preset(p) {
  if (
    !validID(p?.species) ||
    !p.style ||
    typeof p.style !== "object" ||
    typeof p.name !== "string" ||
    p.name.length > 48 ||
    !p.name.trim() ||
    !number(p.size, 44, 144)
  )
    return null;
  for (const k of ["eye", "fur", "border"])
    if (p.style[k] != null && rgb(p.style[k]) == null) return null;
  return {
    species: p.species,
    size: Math.round(p.size),
    name: p.name.trim(),
    style: petStyle(p.style),
  };
}
export function settings(value = {}) {
  const {
    pet,
    size,
    sound,
    level,
    desktop,
    styles,
    marker = {},
    disabled,
    shortcut,
    presets,
  } = value ?? {};
  const kind = pointerTypes.includes(marker?.kind)
    ? marker.kind
    : pointerTypes[0];
  return {
    pet: validID(pet) ? pet : 2,
    size: Math.round(number(size, 44, 144, 100)),
    sound: sound !== false,
    level: number(level, 0, 1, 0.32),
    desktop: desktop !== false,
    styles: Object.fromEntries(
      pets
        .filter((p) => styles?.[p.id])
        .map((p) => [p.id, petStyle(styles[p.id])]),
    ),
    marker: {
      kind,
      color: rgb(marker?.color, 0),
      diameter: Math.round(number(marker?.diameter, 5, 30, 8)),
      overText: marker?.overText === true,
      capture: marker?.capture === true,
      inFront: marker?.inFront !== false,
    },
    disabled: gestures
      .filter((m) => Array.isArray(disabled) && disabled.includes(m.id))
      .map((m) => m.id),
    shortcut: keys.includes(shortcut)
      ? shortcut
      : (keys[["⌥⇧P", "⌥⇧C", "⌃⌥P", "Tắt"].indexOf(shortcut)] ?? keys[0]),
    presets: Array.isArray(presets) ? presets.map(preset).filter(Boolean) : [],
  };
}
export function fromWindows(s) {
  return settings({
    pet: s.Pet,
    size: s.Size,
    sound: s.Sound,
    level: s.Level,
    desktop: s.Desktop,
    shortcut: keys[s.Shortcut],
    presets: s.Presets,
    disabled: s.Disabled,
    styles: Object.fromEntries(pets.map((p) => [p.id, s.Styles?.[p.key]])),
    marker: {
      kind: pointerTypes[s.Pointer],
      inFront: s.Above,
      overText: s.OverText,
      capture: s.Capture,
      diameter: s.Diameter,
      color: s.Color,
    },
  });
}
