<p align="center"><img src="electron/app/icon.png" alt="PetMouse" width="90"></p>
<h1 align="center">PetMouse</h1>

<p align="center">
  <a href="README.md">English</a> · <a href="README.vi.md">Tiếng Việt</a>
</p>

[![MIT](https://img.shields.io/badge/license-MIT-318664)](LICENSE)
[![macOS & Windows](https://img.shields.io/badge/macOS%20arm64%20%7C%20Windows%20x64-302929)](https://github.com/tobiccino/petmouse/releases)
[![Version](https://img.shields.io/github/v/release/tobiccino/petmouse)](https://github.com/tobiccino/petmouse/releases/latest)
[![Downloads](https://img.shields.io/github/downloads/tobiccino/petmouse/total)](https://github.com/tobiccino/petmouse/releases)
[![Buy me a coffee on Ko-fi](https://img.shields.io/badge/Ko--fi-Buy_me_a_coffee-FF5E5B?logo=kofi&logoColor=white)](https://ko-fi.com/tobiccino)

Pick a pet to follow your cursor. Move slowly and it walks, flick the mouse and it sprints, scroll and it rolls. Leave it alone for a few seconds and it curls up for a nap.

![PetMouse walking and running](docs/assets/Run.gif)

## Download

[**macOS · Apple Silicon**](https://github.com/tobiccino/petmouse/releases/latest/download/PetMouse-macOS-arm64.zip) · [**Windows · x64**](https://github.com/tobiccino/petmouse/releases/latest/download/PetMouse-Windows-x64.zip) · [All releases](https://github.com/tobiccino/petmouse/releases)

Quit earlier versions from the menu bar or system tray first. No separate installation of Node.js or .NET is needed.

- **Mac:** unzip and move `PetMouse.app` to Applications. The app is ad hoc signed, not notarized by Apple.
- **Windows:** extract the **entire folder** and launch `PetMouse.exe` inside it. The executable is unsigned. The Windows build is cross-compiled on macOS and needs testing on Windows.

The interface is in Vietnamese. Closing the settings window keeps your pet running. Press **Option + Shift + P** on Mac or **Alt + Shift + P** on Windows to pause or resume. To quit, choose **Thoát PetMouse** from the tray menu.

![PetMouse dashboard](docs/assets/Home.png)

## Meet the pets

![The 33 pets](docs/assets/Pets.png)

- **Thú cưng** — Choose from 33 pets in six groups. Change fur, eyes, outline, shadow and size. Share looks as `.petmouse` presets.
- **Sân chơi** — Try left, right and middle clicks, scrolling, shaking, dragging yarn and simulated volume changes. The playground volume control doesn't change system volume.
- **Khung hình / Tỉ lệ 1:1** — Inspect 16 animation states frame by frame or at actual size.
- **Cài đặt** — Toggle 11 reactions, choose a dot, paw or system cursor, and keep the I-beam when selecting text. Set a shortcut, adjust sounds or launch at login.

## Privacy and platform limits

PetMouse uses local helpers to read pointer events and output volume changes. It stores settings locally and does not upload input data. The optional Ko-fi button opens your browser. Screen capture tools may still show the pet; pause it before sharing your screen. The custom cursor on Mac uses a private WindowServer feature that may change between OS versions.

## Build from source

Use Node.js 22.12+ with npm. The Mac helper needs an Apple Silicon Mac and Xcode Command Line Tools. The Windows helper needs .NET SDK 10. Keep the whole repository: the bridges reuse source files from both native editions.

```sh
cd electron
npm ci
npm test
npm start
```

Build with `npm run dist:mac` or `npm run dist:win` from `electron/`. For both targets on Mac, install both toolchains and use `npm run dist`. Archives go to `dist/Electron/`.

[Contributing](CONTRIBUTING.md) · [Changelog](CHANGELOG.md) · [Native 2.x guide (Vietnamese)](docs/native.vi.md)

## License and credits

[MIT](LICENSE) © 2026 [Tobiccino](https://github.com/tobiccino). Windows audio uses [NAudio](Windows/NAudio.LICENSE.txt). Third-party components retain their respective licenses.

If your pet makes work a little more fun, [buy me a coffee on Ko-fi](https://ko-fi.com/tobiccino).
