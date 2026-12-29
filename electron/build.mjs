import { packager } from "@electron/packager";
import { execFileSync, spawn } from "node:child_process";
import { resolve, join, basename } from "node:path";
import {
  mkdirSync,
  readFileSync,
  existsSync,
  copyFileSync,
  renameSync,
  mkdtempSync,
} from "node:fs";
import { createRequire } from "node:module";
import { fileURLToPath } from "node:url";
const require = createRequire(import.meta.url);
process.chdir(fileURLToPath(new URL(".", import.meta.url)));
const out = resolve("../dist/Electron");
mkdirSync(out, { recursive: true });
const run = (tool, args, cwd = process.cwd()) =>
  execFileSync(tool, args, { stdio: "inherit", cwd });
const target = process.argv[2] || "dev";
const dev = target === "dev";
function notices() {
  const assets = JSON.parse(
    readFileSync("bridge/obj/project.assets.json", "utf8"),
  );
  const downloads = Object.values(assets.project.frameworks).flatMap(
    (f) => f.downloadDependencies,
  );
  return [
    ["microsoft.netcore.app.runtime.win-x64", "LICENSE.TXT"],
    ["microsoft.netcore.app.runtime.win-x64", "THIRD-PARTY-NOTICES.TXT"],
    ["microsoft.windowsdesktop.app.runtime.win-x64", "LICENSE"],
  ].map(([id, name]) => {
    const version = downloads
      .find((p) => p.name.toLowerCase() === id)
      .version.match(/[\d.]+/)[0];
    const source = Object.keys(assets.packageFolders)
      .map((folder) => join(folder, id, version, name))
      .find((f) => existsSync(f));
    const dest = resolve(
      ".native/win",
      name === "LICENSE" ? "Desktop-LICENSE.txt" : "NET-" + name,
    );
    copyFileSync(source, dest);
    return dest;
  });
}
async function build(platform) {
  const mac = platform === "darwin";
  if (!mac && platform !== "win32")
    throw Error("Supported targets: darwin, win32");
  const arch = mac ? "arm64" : "x64";
  const dir = resolve(".native", mac ? "mac" : "win");
  mkdirSync(dir, { recursive: true });
  let helper = join(dir, mac ? "Input" : "Input.exe");
  const resources = [helper, resolve("../ThirdParty/MeowCursor.LICENSE.txt")];
  const license = join(dir, "PetMouse.LICENSE.txt");
  copyFileSync(resolve("../LICENSE"), license);
  resources.push(license);
  if (mac) {
    // Electron 45 downloads its runtime (including Chromium notices) lazily.
    require("electron");
    resources.push(
      resolve("node_modules/electron/LICENSE"),
      resolve("node_modules/electron/dist/LICENSES.chromium.html"),
    );
    run("swiftc", [
      "-O",
      "-target",
      "arm64-apple-macosx13.0",
      "-D",
      "PETMOUSE_BRIDGE",
      ...["Audio", "Pointer", "Pets", "Motion", "Preferences"].map(
        (s) => "../Sources/PetMouse/" + s + ".swift",
      ),
      "bridge/main.swift",
      "-o",
      helper,
    ]);
  } else {
    run("dotnet", [
      "publish",
      "bridge/Input.csproj",
      "-c",
      "Release",
      "-o",
      dir,
    ]);
    resources.push(resolve("../Windows/NAudio.LICENSE.txt"), ...notices());
  }
  if (dev) {
    const child = spawn(require("electron"), ["app"], { stdio: "inherit" });
    child.on("exit", (code) => {
      process.exitCode = code ?? 1;
    });
    return;
  }
  const [folder] = await packager({
    dir: resolve("app"),
    out,
    platform,
    arch,
    name: "PetMouse",
    appBundleId: "local.petmouse.electron",
    electronVersion: require("electron/package.json").version,
    overwrite: true,
    asar: true,
    prune: false,
    extraResource: resources,
    icon: mac ? resolve("PetMouse.icns") : resolve("../Windows/PetMouse.ico"),
    ...(mac
      ? { extendInfo: { LSUIElement: true, NSHighResolutionCapable: true } }
      : {
          win32metadata: {
            ProductName: "PetMouse",
            FileDescription: "PetMouse",
          },
        }),
  });
  if (mac) {
    const bundle = join(folder, "PetMouse.app");
    run("codesign", ["--force", "--deep", "--sign", "-", bundle]);
    run("codesign", ["--verify", "--strict", "--deep", bundle]);
    run("ditto", [
      "-c",
      "-k",
      "--keepParent",
      bundle,
      join(out, "PetMouse-macOS-arm64.zip"),
    ]);
  } else if (process.platform === "win32") {
    run(
      "tar",
      ["-a", "-cf", join(out, "PetMouse-Windows-x64.zip"), basename(folder)],
      out,
    );
  } else {
    const zip = join(
      mkdtempSync(join(out, ".pack-")),
      "PetMouse-Windows-x64.zip",
    );
    run("zip", ["-q", "-r", zip, basename(folder)], out);
    renameSync(zip, join(out, basename(zip)));
  }
}
for (const platform of target === "all"
  ? ["darwin", "win32"]
  : [dev ? process.platform : target])
  await build(platform);
