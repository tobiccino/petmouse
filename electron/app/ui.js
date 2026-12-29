import {
  pets,
  gallery,
  moves,
  Move as M,
  gestures,
  actions,
  hex,
  styleFor,
  families,
} from "./catalog.js";
import { artist } from "./art.js";
import { keys, pointerTypes, preset, settings } from "./settings.js";
import { sound } from "./voice.js";
import { desk } from "./desk.js";

const api = window.petmouse,
  $ = (s) => document.querySelector(s),
  mac = api.platform === "darwin";
const clock = () => performance.now() / 1000;
const tabs = {
  home: "Tổng quan",
  pets: "Thú cưng",
  play: "Sân chơi",
  frames: "Khung hình",
  actual: "Tỉ lệ 1:1",
};
let state = await api.initial(),
  cfg = state.config,
  pet = pets[cfg.pet],
  page = "home",
  drawer = "",
  section = 0,
  family = pet.family,
  filter = "",
  selected = M.walk,
  playing = true,
  index = 0,
  current = M.idle,
  example = M.sit,
  since = -10;
let cleanup, hovered, timer;
document.body.classList.toggle("mac", mac);
const svg = {
  palette:
    '<path d="M12 2a10 10 0 0 0 0 20c4 0-1-6 4-6 9 0 7-14-4-14Z"/><path stroke-width="3" d="M6 11h.1M10 7h.1M15 7h.1M18 11h.1"/>',
  sliders:
    '<path d="M3 6h3m5 0h10M3 12h10m5 0h3M3 18h5m5 0h8"/><circle cx="8.5" cy="6" r="2"/><circle cx="15.5" cy="12" r="2"/><circle cx="10.5" cy="18" r="2"/>',
  down: '<path d="m6 9 6 6 6-6"/>',
  paw: '<g fill="currentColor" stroke="none"><ellipse cx="4" cy="10" rx="2.6" ry="3.6"/><ellipse cx="9" cy="5" rx="2.6" ry="3.6"/><ellipse cx="15" cy="5" rx="2.6" ry="3.6"/><ellipse cx="20" cy="10" rx="2.6" ry="3.6"/><path d="M6 15Q12 6 18 15C25 25 14 21 12 21S-1 25 6 15"/></g>',
  dot: '<circle fill="currentColor" cx="12" cy="12" r="4"/>',
  native: '<path fill="currentColor" d="m5 2 14 12-7 .2-4.5 6Z"/>',
  volume:
    '<path fill="currentColor" d="M3 10h3l6-5v14l-6-5H3Z"/><path d="M16 8q4 4 0 8m3-11q7 7 0 14"/>',
  mute: '<path d="M2 2l20 20M6 9H3v6h4l5 4v-6m0-5V5l-2 1"/>',
  play: '<path fill="currentColor" d="M7 4v16l12-8Z"/>',
  pause: '<path stroke-width="4" d="M8 5v14m8-14v14"/>',
};
function icon(k) {
  return `<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">${svg[k]}</svg>`;
}
const btn = (key, label, cls = "", attr = "") =>
  `<button data-action="${key}" class="${cls}" ${attr}>${label}</button>`;
const toggle = (key, name, on) =>
  btn(
    key,
    `<span>${name}</span><i></i>`,
    "switch",
    `role="switch" aria-checked="${on}"`,
  );
const row = (a, b) => `<div class="row">${a}${b}</div>`;
const slider = (k, v, min, max) =>
  `<input aria-label="${k}" type="range" min="${min}" max="${max}" value="${v}" data-input="${k}">`;
const color = (k, v) =>
  `<input type="color" aria-label="${k}" value="${hex(v)}" data-input="${k}">`;
function cv(p, pose = p.pose, phase = "") {
  return `<canvas data-pet="${p.id}" data-pose="${pose}" data-phase="${phase}"></canvas>`;
}
const petTile = (p) =>
  btn("choose:" + p.id, cv(p) + p.name, "tile " + (pet === p ? "chosen" : ""));
function header() {
  $("nav").innerHTML = Object.entries(tabs)
    .map(([k, n]) => btn(k, n, k === page ? "on" : ""))
    .join("");
  $("#tools").innerHTML =
    btn("sound", icon(cfg.sound ? "volume" : "mute"), "", 'title="Âm thanh"') +
    btn(
      "look",
      cv(pet, "portrait") + icon("down"),
      "avatar",
      'title="Tùy chỉnh thú cưng"',
    ) +
    btn(
      "options",
      icon("sliders"),
      drawer === "options" ? "on" : "",
      'title="Cài đặt"',
    );
}
function looks() {
  const s = styleFor(pet, cfg.styles[pet.id]);
  return `<div class="scroll">
 ${row(
   '<select data-input="family">' +
     Object.entries(families)
       .map(
         ([k, n]) =>
           `<option value="${k}" ${k === family ? "selected" : ""}>${n}</option>`,
       )
       .join("") +
     "</select>",
   btn("pets", "Xem tất cả · " + pets.length),
 )}
 <div class="rail">${gallery
   .filter((p) => p.family === family)
   .map(petTile)
   .join("")}</div>
 <div class="block">${row("Kích thước", '<output id="size">' + cfg.size + " pt</output>")}${slider("size", cfg.size, 44, 144)}${toggle("shaded", "Đổ bóng", s.shaded)}</div>
 <div class="block">${row("Màu lông", color("fur", s.coat))}
 <div class="row swatches">${[0x171619, 0xf5eee2, 0x898ca1, 0xa66344, 0xed923a, 0xe987a8, 0x4fa5a3].map((n) => btn("fur:" + n, "", s.coat === n ? "chosen" : "", `style="--tone:${hex(n)}" aria-label="${hex(n)}"`)).join("")}</div>
 ${row("Viền mắt", color("eye", s.eye))}${row(toggle("outlined", "Viền ngoài", s.outlined), color("border", s.border))}</div>
 ${row(btn("reset", "Màu mặc định", "soft"), btn("save", "Xuất mẫu…", "soft"))}
 ${btn("open", "⊕  Thêm hoặc thả tệp .petmouse", "add")}
 ${cfg.presets.map((p, i) => row(btn("use:" + i, "", "preset"), btn("remove:" + i, "−", "soft", 'title="Bỏ khỏi danh sách"'))).join("")}
 </div>`;
}
function options() {
  const m = cfg.marker;
  const sections = ["Con trỏ", "Hành động", "Chung"];
  const content = [
    `<div class="types">${["dot", "paw", "native"].map((type, i) => btn("kind:" + i, icon(type) + (i === 2 && !mac ? "Windows" : pointerTypes[i]), m.kind === pointerTypes[i] ? "on" : "")).join("")}</div>
 ${
   m.kind === pointerTypes[2]
     ? "<p>Giữ con trỏ hệ thống và để thú cưng đi bên cạnh.</p>"
     : `<div class="block">
 ${row("Màu con trỏ", color("color", m.color))}${row("Kích thước", '<output id="diameter">' + m.diameter + " pt</output>")}
 ${slider("diameter", m.diameter, 5, 30)}${toggle("inFront", "Luôn nằm trên thú cưng", m.inFront)}
 ${toggle("overText", "Dùng con trỏ chữ I trên văn bản", !m.overText)}</div>`
 }
 <div class="block">${toggle("capture", "Hiện trong ảnh chụp", m.capture)}<p>Một số công cụ chia sẻ màn hình vẫn có thể hiển thị pet. Tạm dừng để ẩn hoàn toàn.</p></div>
 <div>${btn("resetMarker", "Đặt lại con trỏ", "soft")}</div>`,
    `<p>Tắt các phản ứng tự động không cần dùng. Bạn vẫn có thể xem thử ở Tổng quan.</p><div class="block actions">${gestures.map((m, i) => toggle("allow:" + m.id, cv(pet, m.id) + actions[i], !cfg.disabled.includes(m.id))).join("")}</div><div>${btn("allowAll", "Bật tất cả", "soft")}</div>`,
    `<div class="block">${toggle("sound", "Tiếng kêu", cfg.sound)}${row("Âm lượng", '<output id="level">' + Math.round(cfg.level * 100) + "%</output>")}
 ${row(slider("level", Math.round(cfg.level * 100), 0, 100), btn("sample", icon("volume"), "soft", 'title="Nghe thử"'))}</div>
 <div class="block">${toggle("desktop", "Theo chuột ngoài sân chơi", cfg.desktop)}
 ${toggle("pause", "Tạm dừng", state.paused)}${toggle("login", "Mở khi đăng nhập", state.login)}
 ${row("Phím tạm dừng", '<select data-input="shortcut">' + keys.map((k) => `<option value="${k}" ${cfg.shortcut === k ? "selected" : ""}>${(mac ? k.replace("Alt", "⌥").replace("Shift", "⇧").replace("Control", "⌃").replaceAll("+", "") : k) || "Tắt"}</option>`).join("") + "</select>")}
 ${state.shortcutOK ? "" : '<small class="warn">Phím tắt đang bận. Hãy chọn tổ hợp khác.</small>'}</div>
 <div class="block support">
 ${row(`<b>PetMouse ${state.version}</b>`, "<small>© Tobiccino · MIT</small>")}
 ${btn("support", "☕ Buy me a coffee", "coffee", 'title="Ủng hộ Tobiccino trên Ko-fi · Mở trình duyệt"')}
 </div>`,
  ];
  return `<div class="tabs">${sections.map((s, i) => btn("section:" + i, s, i === section ? "on" : "")).join("")}</div><div class="scroll">${content[section]}</div>`;
}
function home() {
  const intro = `<div class="intro"><section>
 <div class="status ${state.paused ? "off" : ""}">${state.paused ? "Tạm dừng" : cfg.desktop ? "Đang theo chuột" : "Chỉ trong sân chơi"}</div>
 <h1>${pet.name}</h1><p>Chọn một động tác để xem thử, hoặc vào Sân chơi để tương tác trực tiếp.</p>
 ${toggle("pause", "Bật PetMouse", !state.paused)}
 ${btn("look", icon("palette") + "Tùy chỉnh thú cưng", "gold")}
 ${btn("options", icon("sliders") + "Cài đặt con trỏ và hành động", "plain")}
 </section><footer>${row(icon("paw"), "Đóng cửa sổ để chạy nền. Mở lại từ biểu tượng cạnh đồng hồ.")}${btn("quit", "Thoát PetMouse")}</footer></div>`;
  const examples = [1, 8, 15, 11, 6, 14]
    .map((id, i) =>
      btn(
        "example:" + id,
        cv(pet, id) +
          [
            "Di chuyển",
            "Nhấp chuột",
            "Cuộn",
            "Lắc chuột",
            "Nghỉ ngơi",
            "Âm lượng",
          ][i] +
          (cfg.disabled.includes(id) ? "<em>Ⅱ</em>" : ""),
        "tile",
      ),
    )
    .join("");
  return `<div class="home">${drawer ? "" : intro}<div class="stage"><canvas id="hero"></canvas><div class="examples">${examples}</div></div>
 ${drawer ? `<aside>${row("<b>" + (drawer === "look" ? "Thú cưng" : "Cài đặt") + "</b>", btn("close", "×", "close"))}${drawer === "look" ? looks() : options()}</aside>` : ""}</div>`;
}
function galleryPage() {
  return `<div class="filters">${Object.entries({
    "": "Tất cả · " + pets.length,
    ...families,
  })
    .map(([k, v]) => btn("filter:" + k, v, filter === k ? "on" : ""))
    .join("")}</div>
 <div class="gallery">${gallery
   .filter((p) => !filter || p.family === filter)
   .map(petTile)
   .join("")}</div>`;
}
function work() {
  const content =
    page === "play"
      ? ""
      : `<select data-input="move" aria-label="Hoạt ảnh">${moves.map((m) => `<option value="${m.id}" ${m === selected ? "selected" : ""}>${m.name}</option>`).join("")}</select>
 ${
   page === "frames"
     ? `<h2>${pet.name} / ${selected.name}</h2><div class="frames">${Array.from({ length: 12 }, (_, i) => btn("frame:" + i, cv(pet, selected.id, i / 12) + "<em>" + String(i + 1).padStart(2, "0") + "</em>", "tile")).join("")}</div><p>Chọn một khung để xem ở kích thước thật</p>`
     : `<canvas id="actual"></canvas><div class="combo">${btn("playback", icon(playing ? "pause" : "play"))}<b>${selected.name}</b>${slider("size", cfg.size, 44, 144)}<span id="size">${cfg.size} pt</span></div>`
 }`;
  return `<div class="work">${content}</div><div class="actionbar">${gestures.map((m, i) => btn("gesture:" + m.id, cv(pet, m.id) + actions[i], "tile", page === "play" && cfg.disabled.includes(m.id) ? "disabled" : "")).join("")}</div>`;
}
function context(canvas) {
  const ratio = devicePixelRatio,
    w = canvas.clientWidth,
    h = canvas.clientHeight;
  if (!w || !h) return null;
  if (
    canvas.width !== Math.round(w * ratio) ||
    canvas.height !== Math.round(h * ratio)
  ) {
    canvas.width = Math.round(w * ratio);
    canvas.height = Math.round(h * ratio);
  }
  const c = canvas.getContext("2d");
  c.setTransform(ratio, 0, 0, ratio, 0, 0);
  c.clearRect(0, 0, w, h);
  return { c, w, h };
}
function paint(canvas, walk = false) {
  const box = context(canvas);
  if (!box) return;
  const { c, w, h } = box;
  const { pet: id, pose, phase } = canvas.dataset;
  const p = pets[id],
    m = walk ? M.walk : (moves[pose] ?? M.idle);
  const portrait = pose === "portrait",
    on =
      canvas.closest(".actionbar") &&
      (page === "play" ? current : selected).gesture === m.id;
  canvas.parentElement.classList.toggle("active", !!on);
  const sz = Math.min(h, w / (m.walking ? 1.34 : 1));
  artist(c, p, canvas.closest("#brand") ? {} : cfg.styles[id])(
    w / 2,
    h * (m === M.call ? 0.65 : 0.5),
    sz * (m === M.call ? 0.76 : 1),
    m,
    walk ? clock() / m.duration : phase === "" ? m.pose : +phase,
    { portrait, selected: on },
  );
}
function stage() {
  const canvas = $("#hero") ?? $("#actual");
  if (!canvas) return;
  const box = context(canvas);
  if (!box) return;
  const { c, w, h } = box,
    draw = artist(c, pet, cfg.styles[pet.id]);
  if (page === "actual") {
    draw(
      w / 2,
      h / 2 + (selected === M.call ? cfg.size * 0.19 : 0),
      cfg.size,
      selected,
      playing ? clock() / selected.duration : index / 12,
    );
    return;
  }
  const t = clock() - since,
    active = t < example.duration * (example.walking ? 3 : 1),
    m = active ? example : M.sit;
  const side = Math.min(w * 0.52, h * 0.81),
    size = side * (0.65 + cfg.size * 0.0035);
  c.fillStyle = "#efb739";
  c.beginPath();
  c.ellipse(
    w / 2,
    h / 2 + side * 0.24,
    side * 0.66,
    side * 0.215,
    0,
    0,
    Math.PI * 2,
  );
  c.fill();
  const marker = () => {
    const { kind, color, diameter } = cfg.marker;
    c.save();
    c.translate(w / 2 - side * 0.3, h / 2 + side * 0.34);
    const r = diameter * 0.78;
    c.fillStyle = hex(color);
    c.strokeStyle = "white";
    c.lineWidth = 5;
    c.beginPath();
    if (kind === pointerTypes[2]) {
      c.fillStyle = "#252126";
      c.moveTo(-5, -14);
      c.lineTo(11, 3);
      c.lineTo(2, 3);
      c.lineTo(-5, 10);
      c.closePath();
    } else if (kind === pointerTypes[1]) {
      for (const [x, y, d] of [
        [0, 0.38, 0.75],
        [-1, -0.25, 0.32],
        [1, -0.25, 0.32],
        [-0.38, -0.87, 0.36],
        [0.38, -0.87, 0.36],
      ]) {
        c.moveTo((x + d) * r, y * r);
        c.arc(x * r, y * r, r * d, 0, Math.PI * 2);
      }
    } else c.arc(0, 0, r, 0, Math.PI * 2);
    c.stroke();
    c.fill();
    c.restore();
  };
  if (!cfg.marker.inFront) marker();
  draw(
    w / 2,
    h / 2 + (m === M.call ? size * 0.17 : 0),
    m === M.call ? Math.min(h * 0.74, size) : size,
    m,
    active ? t / m.duration : clock() / m.duration,
  );
  if (cfg.marker.inFront) marker();
}
function redraw() {
  document.querySelectorAll("canvas[data-pet]").forEach((c) => paint(c));
  stage();
}
function render() {
  cleanup?.();
  cleanup = null;
  hovered = null;
  const old = $(".scroll")?.scrollTop ?? 0;
  header();
  $("main").innerHTML =
    page === "home" ? home() : page === "pets" ? galleryPage() : work();
  document
    .querySelectorAll(".preset")
    .forEach((b, i) => (b.textContent = cfg.presets[i].name));
  if ($(".scroll")) $(".scroll").scrollTop = old;
  const chosen = $(".rail .chosen");
  if (chosen)
    chosen.parentElement.scrollLeft =
      chosen.offsetLeft - chosen.parentElement.offsetLeft - 90;
  if (page === "play") cleanup = desk($(".work"), api, icon, state.paused);
  redraw();
}
function animate() {
  if (!document.hidden) {
    if (page === "home" || (page === "actual" && playing)) stage();
    if (hovered) paint(hovered, true);
  }
  const moving =
    hovered ||
    (page === "actual" && playing) ||
    clock() - since < example.duration * 3;
  setTimeout(() => requestAnimationFrame(animate), moving ? 10 : 80);
}
function message(text) {
  clearTimeout(timer);
  $("#toast").hidden = false;
  $("#toast").textContent = text;
  timer = setTimeout(() => ($("#toast").hidden = true), 3400);
}
function go(next, panel = "") {
  page = next;
  drawer = panel;
  family = pet.family;
  api.send("page", next);
  render();
}
function use(p) {
  cfg.pet = p.id;
  pet = p;
  family = p.family;
  example = M.sit;
  since = -10;
}
function commit(rebuild = true) {
  if (!cfg.sound) sound(pet, 0);
  api.change(cfg);
  if (rebuild) render();
  else redraw();
}
function addPreset(p) {
  if (p === undefined) return;
  if (!p) {
    message("Tệp .petmouse không hợp lệ.");
    return;
  }
  if (!cfg.presets.some((x) => JSON.stringify(x) === JSON.stringify(p)))
    cfg.presets.push(p);
  use(pets[p.species]);
  cfg.styles[cfg.pet] = p.style;
  cfg.size = p.size;
  go("home", "look");
  commit();
}
document.addEventListener("click", async (e) => {
  const b = e.target.closest("[data-action]");
  if (!b) return;
  const [key, a] = b.dataset.action.split(":"),
    n = Number(a),
    s = cfg.styles[pet.id] ?? {};
  if (key in tabs) {
    filter = "";
    go(key);
    return;
  }
  switch (key) {
    case "support":
      if (!(await api.support()))
        message("Không mở được trình duyệt. Truy cập ko-fi.com/tobiccino");
      return;
    case "quit":
      api.send("quit");
      return;
    case "pause":
      api.send("pause");
      return;
    case "options":
    case "look":
      go("home", drawer === key ? "" : key);
      return;
    case "close":
      go("home");
      return;
    case "section":
      section = n;
      render();
      return;
    case "filter":
      filter = a;
      render();
      return;
    case "choose":
      use(pets[n]);
      if (page === "pets") go("home", "look");
      break;
    case "example":
      example = moves[n];
      since = clock();
      if (n === 14 && cfg.sound) sound(pet, cfg.level);
      return;
    case "sample":
      if (cfg.sound) sound(pet, cfg.level);
      return;
    case "reset":
      delete cfg.styles[cfg.pet];
      break;
    case "resetMarker":
      cfg.marker = settings().marker;
      break;
    case "fur":
      cfg.styles[pet.id] = { ...s, fur: n };
      break;
    case "shaded":
    case "outlined":
      cfg.styles[pet.id] = { ...s, [key]: s[key] === false };
      break;
    case "sound":
    case "desktop":
      cfg[key] = !cfg[key];
      break;
    case "kind":
      cfg.marker.kind = pointerTypes[n];
      break;
    case "inFront":
    case "overText":
    case "capture":
      cfg.marker[key] = !cfg.marker[key];
      break;
    case "login":
      api.send("login", !state.login);
      return;
    case "allow":
      cfg.disabled = cfg.disabled.includes(n)
        ? cfg.disabled.filter((v) => v !== n)
        : [...cfg.disabled, n];
      break;
    case "allowAll":
      cfg.disabled = [];
      break;
    case "gesture":
      selected = moves[n];
      index = 0;
      if (page === "play") api.send("preview", n);
      else render();
      return;
    case "frame":
      index = n;
      playing = false;
      go("actual");
      return;
    case "playback":
      if (playing) index = Math.floor((clock() / selected.duration) * 12) % 12;
      playing = !playing;
      render();
      return;
    case "open":
      try {
        addPreset(await api.open());
      } catch {
        message("Không thể mở tệp");
      }
      return;
    case "save":
      try {
        if (
          await api.save({
            species: pet.id,
            name: pet.name,
            size: cfg.size,
            style: s,
          })
        )
          message("Đã xuất mẫu thú cưng.");
      } catch {
        message("Không thể lưu tệp");
      }
      return;
    case "use":
      addPreset(cfg.presets[n]);
      return;
    case "remove":
      cfg.presets.splice(n, 1);
      break;
    default:
      return;
  }
  commit();
});
document.addEventListener("input", (e) => {
  const k = e.target.dataset.input,
    v = e.target.value;
  if (!k) return;
  switch (k) {
    case "family":
      family = v;
      render();
      return;
    case "move":
      selected = moves[v];
      index = 0;
      render();
      return;
    case "shortcut":
      cfg.shortcut = v;
      commit();
      return;
    case "size":
      cfg.size = +v;
      break;
    case "diameter":
      cfg.marker.diameter = +v;
      break;
    case "level":
      cfg.level = v / 100;
      break;
    case "color":
      cfg.marker.color = parseInt(v.slice(1), 16);
      break;
    default:
      cfg.styles[pet.id] = {
        ...cfg.styles[pet.id],
        [k]: parseInt(v.slice(1), 16),
      };
  }
  if ($("#" + k)) $("#" + k).textContent = v + (k === "level" ? "%" : " pt");
  commit(false);
});
document.addEventListener("change", (e) => {
  if (e.target.type === "color") render();
});
document.addEventListener("keydown", (e) => {
  if (e.key === "Escape") go("home");
  if (
    page === "play" &&
    e.code === "KeyL" &&
    !e.repeat &&
    !e.ctrlKey &&
    !e.metaKey
  )
    api.send("preview", M.load.id);
});
document.addEventListener("pointerover", (e) => {
  const next = e.target
    .closest(".rail .tile,.gallery .tile")
    ?.querySelector("canvas");
  if (next !== hovered && hovered) paint(hovered);
  hovered = next;
});
document.addEventListener("dragover", (e) => e.preventDefault());
document.addEventListener("drop", async (e) => {
  e.preventDefault();
  const f = e.dataTransfer.files[0];
  try {
    if (!f || !f.name.toLowerCase().endsWith(".petmouse") || f.size > 16384)
      throw Error();
    addPreset(preset(JSON.parse(await f.text())));
  } catch {
    message("Chỉ hỗ trợ mẫu .petmouse hợp lệ.");
  }
});
window.addEventListener("resize", redraw);
api.command(({ type, value }) => {
  if (type === "action") {
    current = moves[value];
    document.querySelectorAll(".actionbar canvas").forEach((el) => paint(el));
  }
  if (type === "sound" && cfg.sound && !state.preview)
    sound(pet, cfg.level * value);
  if (type === "gauge") cleanup?.gauge?.(value);
  if (type === "file") cleanup?.file?.(value);
});
api.state((next) => {
  const changed =
    next.paused !== state.paused ||
    next.login !== state.login ||
    next.shortcutOK !== state.shortcutOK ||
    JSON.stringify(cfg) !== JSON.stringify(next.config);
  if (next.bridgeError && !state.bridgeError)
    message(
      "Không kết nối được bộ điều khiển con trỏ. Đang dùng con trỏ hệ thống.",
    );
  state = next;
  if (!next.config.sound || next.paused) sound(pet, 0);
  if (changed) {
    cfg = next.config;
    pet = pets[cfg.pet];
    render();
  }
});
render();
animate();
