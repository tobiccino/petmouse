#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
out="dist/PetMouse-Windows-x64"
dotnet publish Windows/PetMouse.csproj -c Release -r win-x64 --self-contained true -o "$out"

# Ship the exact runtime notices that accompany this SDK's runtime packs.
node - "$out" <<'JS'
const fs = require('node:fs')
const path = require('node:path')
const assets = require('./Windows/obj/project.assets.json')
const packs = Object.values(assets.project.frameworks).flatMap(f => f.downloadDependencies)
function notice(id, file, name) {
  const version = packs.find(p => p.name.toLowerCase() === id)?.version.match(/[\d.]+/)?.[0]
  if (!version) throw new Error('Runtime version missing for '+id)
  const source = Object.keys(assets.packageFolders).map(folder => path.join(folder,id,version,file)).find(f => fs.existsSync(f))
  if (!source) throw new Error('License missing for '+id)
  fs.copyFileSync(source,path.join(process.argv[2],name))
}
notice('microsoft.netcore.app.runtime.win-x64','LICENSE.TXT','NET-LICENSE.txt')
notice('microsoft.netcore.app.runtime.win-x64','THIRD-PARTY-NOTICES.TXT','NET-NOTICES.txt')
notice('microsoft.windowsdesktop.app.runtime.win-x64','LICENSE','Desktop-LICENSE.txt')
JS

cd "$out"
zip -q -j ../PetMouse-Windows-x64.zip PetMouse.exe README.md NAudio.LICENSE.txt MeowCursor.LICENSE.txt NET-LICENSE.txt NET-NOTICES.txt Desktop-LICENSE.txt
