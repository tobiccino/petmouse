// IDs are stable across Swift, Windows and Electron presets.
export const families = {
  cats: "Mèo",
  dogs: "Chó",
  wild: "Hoang dã",
  small: "Bạn nhỏ",
  farm: "Nông trại",
  spiders: "Nhện",
};
export const pets = [
  ["sheep", "Cừu", "farm", 0xfffcf0, 0xe1d8c9, 0xb49b80, "Bee!"],
  ["tiger", "Hổ", "wild", 0xffa33e, 0xd96929, 0x973e1b, "Grr!"],
  ["cat", "Mèo mun", "cats", 0x000000, 0x000000, 0xffcc27, "Meo!"],
  ["fold", "Scottish Fold", "cats", 0xc0ccda, 0x8e9db0, 0x506278, "Meo!"],
  ["bobtail", "Japanese Bobtail", "cats", 0xfffbf1, 0xd8c0aa, 0xee8836, "Meo!"],
  [
    "british",
    "British Shorthair",
    "cats",
    0x8396b7,
    0x526386,
    0xffb336,
    "Meo!",
  ],
  ["munchkin", "Munchkin", "cats", 0x2e2935, 0x19151e, 0xfff7ee, "Meo!"],
  ["ragdoll", "Ragdoll", "cats", 0xffefd6, 0xcfab8e, 0x76503e, "Meo!"],
  ["bengal", "Bengal", "cats", 0xe9a352, 0xac6426, 0x5e351f, "Meo!"],
  ["sphynx", "Sphynx", "cats", 0xf2baa9, 0xcd8374, 0xab685e, "Meo!"],
  ["persian", "Persian", "cats", 0xfffdf9, 0xdfcfbf, 0x928179, "Meo!"],
  ["jack", "Jack Russell", "dogs", 0xfff6e6, 0xddba96, 0xb95b31, "Gâu!"],
  ["collie", "Border Collie", "dogs", 0x353649, 0x23212e, 0xfff8e5, "Gâu!"],
  ["spitz", "Spitz", "dogs", 0xfff7e6, 0xe6cfb2, 0xfff7e1, "Gâu!"],
  ["possum", "Possum", "wild", 0x938692, 0x675d69, 0xf5a3a8, "Chít!"],
  ["otter", "Rái cá", "wild", 0xaa6d4a, 0x714630, 0xfbd9a6, "Chíp!"],
  ["capybara", "Capybara", "wild", 0xc9925d, 0x9c623b, 0x71452f, "Khừ!"],
  ["penguin", "Cánh cụt", "wild", 0x323954, 0x202339, 0xffac35, "Éc!"],
  ["panda", "Gấu trúc", "wild", 0xfffdf4, 0xd8d5d2, 0x292734, "Ưm!"],
  ["wolf", "Sói", "wild", 0x8392a4, 0x495367, 0xe7ebf2, "Auu!"],
  ["lion", "Sư tử", "wild", 0xffbd50, 0xd97a21, 0xb64b20, "Gào!"],
  ["axolotl", "Axolotl", "small", 0xffb9c7, 0xe7779a, 0xe34676, "Bụp!"],
  ["frog", "Ếch", "small", 0x91cf61, 0x539946, 0xe9f5ab, "Ộp!"],
  ["duck", "Vịt", "small", 0xffde54, 0xecaa27, 0xff842c, "Cạp!"],
  ["hermit", "Cua ẩn sĩ", "small", 0xff7655, 0xdb4232, 0xeaa14f, "Tách!"],
  ["burger", "Bánh kẹp", "small", 0xffbd58, 0xc56c31, 0x74a836, "Măm!"],
  ["spider", "Nhện nhảy", "spiders", 0x4c405e, 0x312a43, 0xebaa87, "Tít!"],
  ["corgi", "Corgi", "dogs", 0xe59a45, 0xbc7e39, 0xfbf8f2, "Gâu!"],
  ["shiba", "Shiba Inu", "dogs", 0xde8336, 0xb66b2c, 0xfdf6ea, "Gâu!"],
  ["redPanda", "Gấu trúc đỏ", "wild", 0xc65c33, 0xa24b2a, 0x47251b, "Chíp!"],
  ["fox", "Cáo đỏ", "wild", 0xe8762c, 0xbe6124, 0xfbf7f0, "Gâu!"],
  ["hamster", "Hamster", "small", 0xe7a960, 0xbd8b4f, 0xfdf5e6, "Chít!"],
  ["bunny", "Thỏ bông", "small", 0xf6f3ee, 0xcac7c3, 0xf7b2c4, "Chíp!"],
].map(([key, name, family, coat, shade, accent, call], id) => {
  const bird = ["penguin", "duck"].includes(key);
  const slender =
    family === "cats" || family === "dogs" || (family === "wild" && !bird);
  const eye =
    {
      cat: 0xffce21,
      ragdoll: 0x64c6ff,
      panda: 0xffefdb,
      otter: 0xffefdb,
      possum: 0xffefdb,
      capybara: 0xffefdb,
      bengal: 0xc0e56e,
      fold: 0xc0e56e,
      munchkin: 0xc0e56e,
      sphynx: 0xc0e56e,
      sheep: 0xffc24a,
      corgi: 0x2d1c10,
      shiba: 0x261810,
      redPanda: 0xfdf8f2,
      fox: 0x261710,
      hamster: 0x261a14,
      bunny: 0x352229,
    }[key] ?? (slender ? 0xffb337 : 0xfff4d9);
  return {
    key,
    id,
    name,
    family,
    coat,
    shade,
    accent,
    call,
    eye,
    bird,
    slender,
    meow: id >= 27,
    round: family === "wild" && key !== "wolf",
    shortTail: ["bobtail", "capybara", "panda", "spitz"].includes(key),
    pose: slender && key !== "cat" ? 3 : 0,
  };
});
export const Pet = Object.fromEntries(pets.map((p) => [p.key, p]));
export const gallery = Object.keys(families).flatMap((family) =>
  pets
    .filter((p) => p.family === family)
    .sort((a, b) => (a.id === 1 ? 21 : a.id) - (b.id === 1 ? 21 : b.id)),
);
const durations = [
  2.4, 0.46, 0.24, 2.4, 0.85, 0.56, 2.4, 0.32, 0.37, 0.37, 0.45, 2.4, 1.4, 0.68,
  1.1, 0.44,
];
const names = [
  "Đứng yên",
  "Đi bộ",
  "Chạy",
  "Ngồi",
  "Đang tải",
  "Nằm xuống",
  "Ngủ",
  "Thức dậy",
  "Vồ trái",
  "Vồ phải",
  "Hai chân",
  "Lắc mạnh",
  "Lắc nhẹ",
  "Kéo vật",
  "Tiếng kêu",
  "Lăn tròn",
];
export const moves = [
  "idle",
  "walk",
  "run",
  "sit",
  "load",
  "lie",
  "sleep",
  "wake",
  "left",
  "right",
  "both",
  "dizzy",
  "dance",
  "drag",
  "call",
  "roll",
].map((key, id) => ({
  key,
  id,
  name: names[id],
  duration: durations[id],
  isStrike: id >= 8 && id <= 10,
  walking: id === 1 || id === 2,
  seated: id === 3 || id === 4,
  gesture: { 0: 1, 2: 1, 7: 1, 3: 6, 5: 6 }[id] ?? id,
  pose:
    {
      1: 0.17,
      12: 0.17,
      2: 0.25,
      8: 0.25,
      9: 0.25,
      10: 0.25,
      3: 0.25,
      15: 0.78,
      11: 0.72,
    }[id] ?? 0.5,
}));
export const Move = Object.fromEntries(moves.map((m) => [m.key, m]));
export const gestures = [
  Move.walk,
  Move.left,
  Move.right,
  Move.both,
  Move.drag,
  Move.load,
  Move.roll,
  Move.call,
  Move.dance,
  Move.dizzy,
  Move.sleep,
];
export const actions = [
  "Di chuyển",
  "Nhấp trái",
  "Nhấp phải",
  "Nút giữa",
  "Kéo vật",
  "Tải · L",
  "Cuộn",
  "Âm lượng",
  "Lắc nhẹ",
  "Lắc mạnh",
  "Nghỉ",
];
export const hex = (n) => "#" + n.toString(16).padStart(6, "0");
export function styleFor(p, style = {}) {
  const coat = style.fur ?? p.coat;
  return {
    coat,
    shade: !(style.shaded ?? true)
      ? coat
      : style.fur == null
        ? p.shade
        : ((coat & 0xfcfcfc) >> 2) * 3,
    eye: style.eye ?? p.eye,
    border: style.border ?? 0xffffff,
    outlined: style.outlined ?? true,
    shaded: style.shaded ?? true,
  };
}
