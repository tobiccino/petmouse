const { contextBridge, ipcRenderer } = require("electron");
const on = (name, fn) => {
  ipcRenderer.on(name, (_, data) => fn(data));
};
contextBridge.exposeInMainWorld("petmouse", {
  platform: process.platform,
  initial: () => ipcRenderer.invoke("initial"),
  support: () => ipcRenderer.invoke("support"),
  state: (fn) => on("state", fn),
  packet: (fn) => on("packet", fn),
  command: (fn) => on("command", fn),
  send: (type, value) => ipcRenderer.send("command", { type, value }),
  change: (value) => ipcRenderer.send("settings", value),
  open: () => ipcRenderer.invoke("open"),
  save: (value) => ipcRenderer.invoke("save", value),
});
