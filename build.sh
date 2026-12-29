#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"

swift build -c release
bin_dir="$(swift build -c release --show-bin-path)"
app="dist/PetMouse.app"
icons=".build/PetMouse.iconset"
mkdir -p "$icons" "$app/Contents/MacOS" "$app/Contents/Resources"
"$bin_dir/PetMouse" --art .build
for n in 16 32 128 256 512; do
    sips -z "$n" "$n" .build/Icon.png --out "$icons/icon_${n}x${n}.png" >/dev/null
    sips -z "$((n*2))" "$((n*2))" .build/Icon.png --out "$icons/icon_${n}x${n}@2x.png" >/dev/null
done
iconutil -c icns "$icons" -o "$app/Contents/Resources/PetMouse.icns"
cp ThirdParty/MeowCursor.LICENSE.txt "$app/Contents/Resources/"
cp Info.plist "$app/Contents/"
cp "$bin_dir/PetMouse" "$app/Contents/MacOS/"
cp .build/MeowPets.png .build/Moves.png .build/Pets.png .build/Cat.png dist/
codesign --force --sign - "$app"
codesign --verify --strict "$app"
ditto -c -k --keepParent "$app" dist/PetMouse.zip
echo "Built $app"
