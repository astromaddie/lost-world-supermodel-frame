#!/usr/bin/env bash
# Installs The Lost World VR on a Steam Frame as an ordinary Steam library entry.
#
#   bash install-lostworld.sh [--rom /path/to/lostwsga.zip]
#                         on the Frame itself (Desktop Mode terminal or SSH)
#   bash install-lostworld.sh --frame steamos@<your Frame> [--rom /path/to/lostwsga.zip]
#                         from a computer that can SSH to the Frame: copies this folder (and
#                         your ROM, if you give one) over and runs it there
#   bash install-lostworld.sh --uninstall [--frame steamos@<your Frame>]
#                         takes the library entry and ~/Games/LostWorldVR away again (your
#                         ROM, settings and saves stay)
#
# What it does on the Frame:
#   - puts the game in ~/Games/LostWorldVR (running it again upgrades it in place)
#   - keeps your ROM, settings and saves in ~/.local/share/lost-world-supermodel-frame
#   - adds "The Lost World VR" to the Steam library as a VR app, run in Steam Linux
#     Runtime 4 (arm64), with SteamVR set to 72 Hz and 2160 pixels an eye for it.
#     Steam restarts once for this, so don't run it while you're playing.
#
# You need your own ROM set: lostwsga.zip (The Lost World, Japan, Revision A).
# Nothing from the game is in this download.
set -euo pipefail

here="$(cd "$(dirname "$0")" && pwd)"
folder="${LOSTWORLD_FOLDER:-LostWorldVR}"
name="${LOSTWORLD_NAME:-The Lost World VR}"
# LOSTWORLD_DATA moves the ROM/settings folder (used for side-by-side test installs).
custom_data="${LOSTWORLD_DATA:-}"
install_dir="$HOME/Games/$folder"
data_dir="${custom_data:-${XDG_DATA_HOME:-$HOME/.local/share}/lost-world-supermodel-frame}"
steam_root="$HOME/.local/share/Steam"
launcher="lost-world-vr.sh"

say() { printf '%s\n' "$*"; }
die() { printf 'install-lostworld: %s\n' "$*" >&2; exit 1; }

# Supermodel finds the ROM by its files' CRCs, so check those against its own game list.
check_rom() {
    local rom="$1" games="$2"
    python3 - "$rom" "$games" <<'EOF'
import re, sys, zipfile
rom, games = sys.argv[1], sys.argv[2]
text = open(games, encoding="utf-8").read()
start = text.index('<game name="lostwsga">')
block = text[start:text.index("</game>", start)]
block = re.sub(r"<!--.*?-->", "", block, flags=re.S)
want = {int(c, 16) for c in re.findall(r'crc32="(0x[0-9A-Fa-f]+)"', block)}
try:
    have = {i.CRC for i in zipfile.ZipFile(rom).infolist()}
except (OSError, zipfile.BadZipFile) as exc:
    sys.exit("  %s isn't a readable zip (%s)" % (rom, exc))
missing = want - have
if missing:
    sys.exit("  %d of the %d ROM files The Lost World needs aren't in %s. It has to be lostwsga (Japan, Revision A)." % (len(missing), len(want), rom))
print("  The ROM set has all %d files The Lost World needs." % len(want))
EOF
}

rom=""
mode="install"
target=""
while [[ $# -gt 0 ]]; do
    case "$1" in
        --frame) target="${2:-}"; [[ -n "$target" ]] || die "--frame needs the Frame's SSH address, like steamos@steamframe.local"; shift 2 ;;
        --rom) rom="${2:-}"; [[ -f "$rom" ]] || die "--rom needs your lostwsga.zip, and $rom isn't a file"; shift 2 ;;
        --uninstall) mode="uninstall"; shift ;;
        -h|--help) sed -n '2,21p' "$0"; exit 0 ;;
        *) die "I don't know $1 (try --help)" ;;
    esac
done

# ---- from a computer: run it on the Frame ------------------------------------
if [[ -n "$target" ]]; then
    tty=(-n)
    [[ -t 0 ]] && tty=(-t)
    tmp="/tmp/lostworld-vr-install-$$"
    remote_rom_arg=""
    if [[ -n "$rom" ]]; then
        check_rom "$rom" "$here/LostWorldVR/Config/Games.xml" || die "that ROM set won't work"
        say "Copying your ROM to $target ..."
        ssh -n "$target" "mkdir -p $tmp"
        scp -q "$rom" "$target:$tmp/lostwsga.zip"
        remote_rom_arg="--rom $tmp/lostwsga.zip"
    fi
    say "Copying the installer to $target ..."
    ssh -n "$target" "mkdir -p $tmp"
    scp -q -r "$here"/. "$target:$tmp/"
    args="$remote_rom_arg"
    [[ "$mode" == "uninstall" ]] && args="--uninstall"
    status=0
    ssh "${tty[@]}" "$target" "LOSTWORLD_FOLDER=$(printf %q "$folder") LOSTWORLD_NAME=$(printf %q "$name") LOSTWORLD_DATA=$(printf %q "$custom_data") bash $tmp/install-lostworld.sh $args" || status=$?
    ssh -n "$target" "rm -rf $tmp"
    exit $status
fi

[[ "$(uname -m)" == "aarch64" && -d "$steam_root" ]] \
    || die "run this on the Steam Frame (or use --frame steamos@<your Frame> from a computer)"
[[ "$folder" =~ ^[A-Za-z0-9._-]+$ ]] || die "the install folder's name can only have letters, digits, dots, dashes and underscores"

game_running() { pgrep -f '[r]eaper SteamLaunch' >/dev/null 2>&1; }

# ---- uninstall ---------------------------------------------------------------
if [[ "$mode" == "uninstall" ]]; then
    game_running && die "a game is running; quit it first (Steam restarts to drop the entry)"
    shortcut="$install_dir/steam/steam_shortcut.py"
    [[ -f "$shortcut" ]] || shortcut="$here/steam/steam_shortcut.py"
    python3 "$shortcut" remove "$name"
    if [[ -f "$install_dir/BUILD-METADATA.json" ]]; then
        rm -rf -- "$install_dir"
    fi
    say "The Lost World VR is gone from the library. Your ROM, settings and saves are still in $data_dir."
    exit 0
fi

[[ -f "$here/LostWorldVR/supermodel" && -f "$here/LostWorldVR/BUILD-METADATA.json" ]] || die "no LostWorldVR folder next to this script"
game_running && die "a game is running; quit it first (Steam restarts once during the install)"
[[ -d "$steam_root/steamapps/common/SteamLinuxRuntime_4-arm64" ]] \
    || say "Heads up: Steam Linux Runtime 4 (arm64) isn't in steamapps/common yet. Steam fetches it the first time you start the game."
if [[ -e "$install_dir" && ! -f "$install_dir/BUILD-METADATA.json" ]]; then
    die "$install_dir is there already and isn't a Lost World VR install; move it out of the way first"
fi

# ---- files -------------------------------------------------------------------
say "Installing to $install_dir ..."
mkdir -p "$HOME/Games"
rm -rf -- "$install_dir.new"
cp -r "$here/LostWorldVR" "$install_dir.new"
mkdir -p "$install_dir.new/steam"
cp "$here/steam/steam_shortcut.py" "$install_dir.new/steam/"
chmod +x "$install_dir.new/supermodel" "$install_dir.new/$launcher" "$install_dir.new/run-frame.sh"
(cd "$install_dir.new" && sha256sum --quiet -c SHA256SUMS) || die "the files didn't copy right"
say "Checked $(wc -l < "$install_dir.new/SHA256SUMS") files."
rm -rf -- "$install_dir"
mv "$install_dir.new" "$install_dir"

# ---- the data folder: your ROM, settings and saves --------------------------------
mkdir -p "$data_dir/ROMs"
if [[ -n "$rom" ]]; then
    check_rom "$rom" "$install_dir/Config/Games.xml" || die "that ROM set won't work"
    if [[ "$(readlink -f "$rom")" != "$(readlink -f "$data_dir/ROMs/lostwsga.zip" 2>/dev/null || true)" ]]; then
        say "Copying your ROM ..."
        cp "$rom" "$data_dir/ROMs/lostwsga.zip.part"
        mv -f "$data_dir/ROMs/lostwsga.zip.part" "$data_dir/ROMs/lostwsga.zip"
    fi
fi

# ---- the library entry -----------------------------------------------------------
launch_options=""
[[ -n "$custom_data" ]] && launch_options="LOST_WORLD_DATA_DIR=$(printf %q "$custom_data") %command%"
say "Adding $name to the Steam library (Steam restarts for a moment) ..."
python3 "$install_dir/steam/steam_shortcut.py" add "$name" "$install_dir/$launcher" "$install_dir" \
    --vr --compat SteamLinuxRuntime_4-arm64 --refresh 72 --eye 2160 --launch-options "$launch_options"

say ""
say "Done. Start $name from your Steam library."
if [[ -f "$data_dir/ROMs/lostwsga.zip" ]]; then
    check_rom "$data_dir/ROMs/lostwsga.zip" "$install_dir/Config/Games.xml" \
        || say "That ROM won't start the game. Replace it with lostwsga.zip (The Lost World, Japan, Revision A)."
else
    cat <<EOF

One more thing: the game needs your ROM set (lostwsga.zip, The Lost World,
Japan, Revision A) at

    $data_dir/ROMs/lostwsga.zip

Copy it there yourself, or run this again with --rom /path/to/lostwsga.zip
(from a computer: --frame steamos@<your Frame> --rom /path/to/lostwsga.zip).
EOF
fi
say ""
say "ROM, settings, saves and logs: $data_dir"
