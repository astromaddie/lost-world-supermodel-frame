#!/usr/bin/env bash
# Puts the Steam Frame release together from a package Scripts/frame/package.sh made:
#
#   Scripts/frame/installer/make_release.sh VERSION PACKAGE_DIR OUT_DIR
#
# OUT_DIR gets LostWorldVR-v<VERSION>-SteamFrame-install.zip (the package as LostWorldVR/,
# the installer, steam_shortcut.py and README.txt) and SHA256SUMS. The package has no ROM
# or anything else from the game, and this adds nothing from it either.
set -euo pipefail

version="${1:?version, like 0.2.1}"
package="$(cd -- "${2:?package dir}" && pwd)"
out="${3:?output dir}"
here="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
[[ -f "$package/supermodel" && -f "$package/BUILD-METADATA.json" && -f "$package/lost-world-vr.sh" ]] \
    || { echo "not a Lost World package: $package" >&2; exit 2; }
(cd "$package" && sha256sum --quiet -c SHA256SUMS)
revision=$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["source_revision"])' "$package/BUILD-METADATA.json")

name="LostWorldVR-v$version-SteamFrame"
mkdir -p -- "$out"
out="$(cd -- "$out" && pwd)"
stage="$out/stage"
rm -rf -- "$stage"
mkdir -p -- "$stage/$name/steam"
cp -r -- "$package" "$stage/$name/LostWorldVR"
cp -- "$here/install-lostworld.sh" "$stage/$name/"
cp -- "$here/steam_shortcut.py" "$stage/$name/steam/"
sed -e "s/@VERSION@/$version/" -e "s/@REVISION@/$revision/" "$here/README.txt" > "$stage/$name/README.txt"
chmod +x "$stage/$name/install-lostworld.sh" "$stage/$name/LostWorldVR/supermodel" \
    "$stage/$name/LostWorldVR/lost-world-vr.sh" "$stage/$name/LostWorldVR/run-frame.sh"
bash -n "$stage/$name/install-lostworld.sh"

# Nothing from the game: no ROM, NVRAM, saves or private assets.
if find "$stage" -iname '*.zip' -o -iname 'lostwsga*' -o -iname '*.nv' -o -iname '*.nvram' -o -iname '*.st?' \
        -o -iname 'VRGameGun*' -o -iname 'VRGunModel*' -o -iname 'Supermodel.ini' | grep -q .; then
    echo "something from the game or a personal file is in the release" >&2; exit 1
fi

zip="$out/$name-install.zip"
rm -f -- "$zip"
(cd "$stage" && python3 - "$zip" "$name" <<'PY'
import os, sys, zipfile
zip_path, top = sys.argv[1], sys.argv[2]
with zipfile.ZipFile(zip_path, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as z:
    for directory, dirs, files in os.walk(top):
        dirs.sort()
        for f in sorted(files):
            z.write(os.path.join(directory, f))   # keeps the unix modes (exec bits)
PY
)
rm -rf -- "$stage"
(cd "$out" && sha256sum -- "$name-install.zip" > SHA256SUMS)
ls -la -- "$out"
cat -- "$out/SHA256SUMS"
