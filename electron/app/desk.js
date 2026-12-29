export function desk(root, api, icon, paused) {
  root.innerHTML =
    '<canvas id="yarn" width="184" height="184"></canvas><button id="file"><svg viewBox="0 0 42 52"><path d="M1 1H30L41 12V51H1Z" fill="white" stroke="#bbb"/><path d="M30 1V12H41M8 18H34M8 23H34M8 28H34" fill="none" stroke="#ccc"/><text x="21" y="43" font-size="9" text-anchor="middle" fill="#777">TXT</text></svg>2027.txt</button><div class="note" hidden><div class="row">2027.txt<button class="close">×</button></div><p>PetMouse · Sân chơi<br><br>Rê chuột để đi hoặc chạy. Nhấp trái, phải hoặc nút giữa để vồ. Cuộn để lăn. Kéo và thả cuộn len để ném.<br><br>Lắc chuột để xoay hoặc ngã. Nhấn L để bật/tắt tư thế chờ tải. Đổi âm lượng để nghe tiếng kêu.</p></div><div id="gauge" role="slider" aria-label="Âm lượng thử" aria-valuemin="0" aria-valuemax="100" tabindex="0" hidden><i></i>' +
    icon("volume") +
    "</div>" +
    (paused
      ? '<button class="gold" data-action="pause">Tiếp tục theo chuột</button>'
      : "");
  const ball = root.querySelector("#yarn"),
    ctx = ball.getContext("2d"),
    gauge = root.querySelector("#gauge"),
    file = root.querySelector("#file"),
    note = root.querySelector(".note");
  let x = root.clientWidth * 0.54,
    y = root.clientHeight * 0.36,
    vx = 0,
    vy = 0,
    angle = 0,
    raf,
    last,
    level = 0.5;
  function paint() {
    ctx.setTransform(2, 0, 0, 2, 92, 92);
    ctx.clearRect(-46, -46, 92, 92);
    ctx.beginPath();
    ctx.moveTo(-41, 25);
    ctx.quadraticCurveTo(-36, 17, -29, 20);
    ctx.quadraticCurveTo(-20, 24, -9, 13);
    ctx.strokeStyle = "#e7a020";
    ctx.lineWidth = 2;
    ctx.stroke();
    ctx.rotate(angle);
    ctx.beginPath();
    ctx.arc(0, 0, 18, 0, 2 * Math.PI);
    ctx.fillStyle = "#ffc636";
    ctx.fill();
    ctx.strokeStyle = "#fff3cc";
    ctx.stroke();
    ctx.save();
    ctx.clip();
    ctx.lineWidth = 1.6;
    for (let i = -18; i <= 18; i += 4) {
      ctx.beginPath();
      ctx.moveTo(i, -18);
      ctx.quadraticCurveTo(i - 9, 0, i, 18);
      ctx.strokeStyle = "#d88910";
      ctx.stroke();
    }
    for (let i = -5; i <= 8; i += 4) {
      ctx.beginPath();
      ctx.moveTo(-18, i - 7);
      ctx.quadraticCurveTo(0, i + 13, 18, i + 1);
      ctx.strokeStyle = "#ffcd40";
      ctx.lineWidth = 4;
      ctx.stroke();
      ctx.strokeStyle = "#d88910";
      ctx.lineWidth = 1.5;
      ctx.stroke();
    }
    ctx.restore();
    ball.style.left = x + "px";
    ball.style.top = y + "px";
  }
  const clamp = (v, a, b) => Math.min(Math.max(v, a), b);
  function step(now) {
    const dt = Math.min(0.05, (now - last) / 1000);
    last = now;
    const nx = x + vx * dt,
      ny = y + vy * dt;
    x = clamp(nx, 30, root.clientWidth - 30);
    y = clamp(ny, 30, root.clientHeight - 30);
    if (x !== nx) vx *= -0.68;
    if (y !== ny) vy *= -0.68;
    angle += (vx * dt) / 17;
    vx *= Math.exp(-3.2 * dt);
    vy *= Math.exp(-3.2 * dt);
    paint();
    if (Math.hypot(vx, vy) > 2) raf = requestAnimationFrame(step);
  }
  function draggable(el, handle = el) {
    handle.onpointerdown = (e) => {
      if (e.button || e.target.closest(".close")) return;
      handle.setPointerCapture(e.pointerId);
      const t = performance.now(),
        ox = el.offsetLeft,
        oy = el.offsetTop;
      if (el === ball) cancelAnimationFrame(raf);
      handle.onpointermove = (p) => {
        api.send("drag", true);
        const a = ox + p.clientX - e.clientX,
          b = oy + p.clientY - e.clientY;
        if (el === ball) {
          x = clamp(a, 30, root.clientWidth - 30);
          y = clamp(b, 30, root.clientHeight - 30);
          paint();
        } else {
          el.style.left = clamp(a, 20, root.clientWidth - 50) + "px";
          el.style.top = clamp(b, 10, root.clientHeight - 42) + "px";
        }
      };
      handle.onlostpointercapture = () => {
        api.send("drag", false);
        handle.onpointermove = null;
        if (el === ball) {
          last = performance.now();
          const dt = Math.max(0.08, (last - t) / 1000);
          vx = (x - ox) / dt;
          vy = (y - oy) / dt;
          if (Math.hypot(vx, vy) < 20) {
            vx = -410;
            vy = 230;
          }
          raf = requestAnimationFrame(step);
        }
      };
    };
  }
  function positionFile() {
    file.style.left = root.clientWidth - 60 + "px";
    file.style.top = "55px";
  }
  positionFile();
  paint();
  draggable(ball);
  draggable(file);
  draggable(note, note.firstElementChild);
  file.ondblclick = () => (note.hidden = false);
  file.oncontextmenu = (e) => {
    e.preventDefault();
    api.send("fileMenu");
  };
  note.querySelector("button").onclick = () => (note.hidden = true);
  gauge.onpointerdown = (e) => {
    gauge.setPointerCapture(e.pointerId);
    gauge.focus();
    gauge.onpointermove = (p) =>
      api.send("demo", {
        level: clamp(
          1 - (p.clientY - gauge.getBoundingClientRect().top) / 230,
          0,
          1,
        ),
        dragging: true,
      });
    gauge.onpointermove(e);
  };
  gauge.onlostpointercapture = () => {
    gauge.onpointermove = null;
    api.send("release");
  };
  gauge.onkeydown = (e) => {
    if (e.key.startsWith("Arrow")) {
      e.preventDefault();
      api.send("demo", {
        level:
          level + (["ArrowUp", "ArrowRight"].includes(e.key) ? 0.02 : -0.02),
        dragging: false,
      });
    }
  };
  const stop = () => {
    cancelAnimationFrame(raf);
    api.send("drag", false);
  };
  stop.gauge = (value) => {
    gauge.hidden = value === null;
    if (value != null) {
      level = value;
      gauge.firstChild.style.height = value * 100 + "%";
      gauge.setAttribute("aria-valuenow", Math.round(value * 100));
    }
  };
  stop.file = (value) => {
    if (value === "open") note.hidden = false;
    else positionFile();
  };
  return stop;
}
