# The Lost World VR on Steam Frame

<p align="center"><img src="Docs/Images/title-screen.jpg" width="620" alt="The Lost World: Jurassic Park title screen running in Supermodel" /></p>

This is my native Steam Frame port of [headsplosion's Lost World PC VR fork](https://github.com/headsplosion/lost-world-supermodel-pcvr) of [Supermodel](https://github.com/trzy/Supermodel). It runs Sega's 1997 light-gun game The Lost World: Jurassic Park on the headset as a Linux ARM64 app, using OpenGL and SteamVR's OpenXR runtime. No streaming PC is needed.

The `steam-frame` branch adds Frame controller bindings, standalone display defaults, a bundled arcade gun, renderer fixes and a ROM-free build/package path. The upstream Windows and Linux PC VR paths are still here. [Build and install instructions](Docs/STEAM_FRAME.md) cover the Frame; [renderer notes and measurements](Docs/VR_ARCHITECTURE.md) explain the current limits.

## Features

- **Stereo 3D with head tracking.** The game's 3D world is drawn around you, beyond the edges of the original 4:3 screen.
- **The controller is the gun.** You can aim and shoot anywhere in the headset's view, up to a screen-width past each edge of the original screen. The game has no crosshair during play, so a red ring shows where your gun hand points. The game's own cutscene sight is hidden, so there is only ever one.
- **A gun in your hand.** The Frame package includes Martoscar's CC BY 4.0 arcade gun with blue/red options. You can still use your own model (see below).
- **Recoil.** The controller vibrates while you fire.
- **Separate game and headset timing.** Emulation targets 60 Hz, with retained scenes redrawn for newer head poses. Actual frame rate depends on scene and eye resolution; see the Frame measurements below.
- **Cinema mode.** Play on a big screen in a dark room, flat or in 3D. The screen keeps its size when the game's camera zooms, can sit in a TV-cabinet frame whose inner walls softly reflect the picture, and an optional glow lets the picture's colours light up the room. The aiming ring is shown on the screen.
- **Comfort options.** A vignette darkens the edges of your view during fast camera turns.
- **Clean overlay.** The cutscene letterbox bars are removed, in the headset and on the cinema screen. The hit "static" and full-screen fades, like the CONTINUE screen's veil, fill your whole view. Score and text follow your head during play or stay fixed in the room.
- **In-headset options menu** in the colours of the game's InGen screens. Every setting can be changed from the headset and is saved straight away.
- **Fast start.** After the first run, the game opens at the start of its attract demo; the start-up screens are skipped.

The upstream PC VR port was developed with Quest 3 and Virtual Desktop (VDXR). Steam Frame uses the native Linux build described here.

> **No game files are included.** You need your own `lostwsga.zip` ROM set (The Lost World, Japan, Revision A), dumped from hardware you own. Please don't open issues or pull requests asking for ROMs.

## Install on the Steam Frame

1. Download `LostWorldVR-v0.2.1-SteamFrame-install.zip` from the [Releases](../../releases) page and unzip it.
2. You need your own `lostwsga.zip` ROM set (The Lost World, Japan, Revision A).
3. From a PC that can SSH to the Frame, run this inside the unzipped folder:

```sh
bash install-lostworld.sh --frame steamos@<your Frame> --rom /path/to/lostwsga.zip
```

Or copy the folder to the Frame and run `bash install-lostworld.sh --rom /path/to/lostwsga.zip` in a Desktop Mode terminal. Steam restarts once, then "The Lost World VR" is in your library.

The installer puts the game in `~/Games/LostWorldVR` and checks your ROM set against the files the game needs. It adds a normal library entry set up as a VR app in Steam Linux Runtime 4 (arm64), with SteamVR at 72 Hz and 2160 pixels an eye for it. Your ROM, settings and saves live in `~/.local/share/lost-world-supermodel-frame`. Running it again upgrades in place and keeps them. `bash install-lostworld.sh --uninstall` takes the game back out and leaves your data alone.

If it won't start from the library, look at `lost-world-vr.log` and `Supermodel.log` in that data folder.

### Adding It to Steam by Hand

If you'd rather build it yourself and skip the installer, point a non-Steam game at `lost-world-vr.sh` in the package, not `run-frame.sh` (that old name still works, but it's the same name as other ports' launchers). In its Properties set Compatibility to Steam Linux Runtime 4.0 (arm64) and turn on Include in VR Library. Without a per-app setting SteamVR may not offer the game 72 Hz, so set the app's refresh rate in SteamVR's per-app video settings too.

### Known Issues

- The game's 2D background only covers the original 4:3 screen, so it's black around it. The 3D world still draws past the edges, and if you turn your head 90 degrees in the storm intro you'll see black with the score text and your gun.
- `VRBackdropFill = 1` in `Config/Supermodel.ini` mirrors the background past the screen to fill your view. That works with a plain sky, but clouds and storms repeat like a kaleidoscope, with dark bands where the original has dark rows. It's also one flat panel that stops about 65 degrees to each side. It was on by default before v0.2.1. If you added that line yourself, take it out or set it to 0.

## Frame Controls

| Frame Control | Action |
| --- | --- |
| Gun-hand trigger / squeeze | Fire / reload |
| Right A or Y | Start |
| Right B or X | Insert coin |
| Right Menu | Open or close the options panel |
| Left View, tap | Close an open panel |
| Left View, hold one second | Recentre, with a pulse in both hands |

The defaults are 1080 × 1080 per eye, a 72 Hz request and no desktop mirror. The
render-resolution option reaches 2160 × 2160 at 1.0× on the next launch. A refresh
request isn't a frame-rate guarantee: the latest matched opening-scene measurement
at 2160 × 2160 was about 32 app submissions/s with the optimized transparency path,
compared with 27 for the legacy path. See [the conditions and results](Docs/VR_ARCHITECTURE.md#transparency-optimization-validation-2026-10-24)
before comparing those numbers with other scenes or settings.

[The Frame guide](Docs/STEAM_FRAME.md) covers the package, persistent data, flat
mode, diagnostics and build troubleshooting. The options below are shared with the
PC port, apart from the Frame control map above.

## Quick start (Windows)

1. Download `LostWorldVR-windows.zip` from the [Releases](../../releases) page, or from the artifacts of the latest successful [Actions](../../actions) run, and unzip it.
2. Put `lostwsga.zip` in the `ROMs` folder.
3. Make your streaming app the active OpenXR runtime:
   - **Virtual Desktop:** in the Streamer app on the PC, set *OpenXR Runtime* to **VDXR**.
   - **Quest Link:** in the Meta Quest Link app, go to Settings › General › OpenXR Runtime.
   - **SteamVR:** in SteamVR's settings, go to OpenXR.
4. Connect the headset, then double-click **`Play The Lost World VR.bat`**. The game waits until the headset is in use, so you can start it from the PC first.

### Controls

| Controller | Action |
|---|---|
| Trigger (gun hand) | Fire. The gun is in the hand chosen in the options: right or left. |
| Grip (gun hand) | Reload: the side button of the hand that holds the gun refills all five shells. |
| A or Y | Start |
| B or X | Coin |
| Left menu button | Open / close the options menu (the game pauses) |
| Grip (side button) on the menu | Hold to pick the menu up and move it; let go to drop it |
| Either stick click | Re-centre the view |
| Left grip + left stick click | Operator (test) menu |
| Esc (PC keyboard) | Quit |

In the options menu, point at an option and pull the trigger.

### Options menu

| Tab | Option | Choices |
|---|---|---|
| **Comfort** | Vignette during fast camera turns | Off / Light / Medium / Strong |
| | Cinema mode | Off / On: the game on a big screen in a dark room, no camera motion around you |
| | Cinema screen size | Small / Medium / Large |
| | Cinema 3D depth | Flat / Shallow / Full |
| | Screen bezel | Off / On: the cinema screen sits in a TV-cabinet frame that reflects the picture |
| | Screen glow | Off / Subtle / Strong: the picture lights up the room around the cinema screen |
| **Gun** | Gun hand | Right / Left |
| | Gun model in your hand | Off / Game (bundled on Frame, or `Assets/VRGameGun.obj`) / Custom (`Assets/VRGunModel.obj`) |
| | Gun colour | Blue / Red, for the bundled Frame Game model or your `VRGameGun.obj` |
| | Recoil vibration | Off / Light / Strong |
| | Aim fine-tune | Nudge the aim left/right and up/down in 0.1° steps |
| **Screen** | Score / timer / text | Fixed in the room / Follow head / Auto (head during play) |
| | 2D graphics scaling | Soft / Sharp / Smooth edges |
| | Hide player 2's PRESS START | On / Off (no effect in The Lost World) |
| | Hit static over the whole view | On / Off (also full-screen fades) |
| | Render resolution | 0.5× to 1.5× (applies on the next start) |

The buttons at the bottom resume the game, re-centre the view or quit. Settings are saved to `Config/Supermodel.ini`. The menu's typeface is [Russo One](https://fonts.google.com/specimen/Russo+One) by Jovanny Lemonad (SIL Open Font License; the included Latin subset is renamed "LW Menu"). You can frame the menu with your own artwork, see `Assets/VR-MENU.txt`.

**Gun models.** Both slots take a Wavefront OBJ (with an optional `.mtl`): `Assets/VRGameGun.obj` for *Game*, drawn in the blue or red chosen in the menu, and `Assets/VRGunModel.obj` for *Custom*, in its own material colours. Units are metres, the hand / grip at the origin, the barrel pointing along −Z and +Y up. The material's `Ks` (0–1) sets the strength of the sheen and `Ns` its sharpness (about 10 for matte plastic, 100 for glossy); `Kd` sets the colour of a Custom model.

For the smoothest play in Virtual Desktop, set Synchronous Spacewarp to **Disabled** and the frame rate to 72, 90 or 120 Hz. All VR settings are in `Config/Supermodel.ini`, documented in [`Docs/PCVR.txt`](Docs/PCVR.txt).

## Building

### Steam Frame (Linux ARM64)

Use Git and a running Docker engine that can execute Linux ARM64 containers. Apple
Silicon macOS and ARM64 Linux can run them natively. An x86-64 Linux, Intel Mac or
Windows/WSL host needs ARM64 emulation in Docker; this isn't a native Windows or
macOS application build.

```sh
git clone -b steam-frame https://github.com/astromaddie/lost-world-supermodel-frame.git
cd lost-world-supermodel-frame
./Scripts/frame/build.sh
```

The script builds the pinned Ubuntu 22.04 ARM64 toolchain image, compiles with two
jobs, packages `dist/lost-world-supermodel-frame-linux-arm64.tar.gz`, then runs the
host checks. On a Windows PC under WSL2 with qemu emulation it took me about 4 minutes
for the image and 4.5 minutes to compile with 12 jobs, plus 5 minutes of checks; two
jobs is a lot slower there. `Scripts/frame/installer/make_release.sh` turns the
package into the installer zip. No ROM is needed. It rebuilds `objframe/` and `binframe/`; keep your
personal data outside generated output directories. See [the full build guide](Docs/STEAM_FRAME.md#building-from-source)
for prerequisites, exact outputs and what the checks cover.

### Upstream PC Builds

Windows uses MSYS2 with `make`, `mingw-w64-x86_64-gcc`,
`mingw-w64-x86_64-SDL2` and `mingw-w64-x86_64-SDL2_net`:

```sh
make -j2 -f Makefiles/Makefile.Win32 release
```

Add `openxr_loader.dll` from the Khronos OpenXR SDK. The
[Windows workflow](.github/workflows/pcvr-windows.yml) has the packaging steps. It
runs on pushes to `main`, `v*` tags, pull requests and manual dispatch, not ordinary
pushes to `steam-frame`. It doesn't build the Frame archive.

For a desktop Linux build, install the SDL2 and SDL2_net development packages,
OpenGL/GLU, X11 and zlib headers, a C++ toolchain and Make, then run:

```sh
make -j2 -f Makefiles/Makefile.UNIX NET_BOARD=0
```

Use `supermodel <rom.zip> -vr -window -res=992,768 -no-wide-screen` with an active
OpenXR runtime. The headers are vendored in `Src/Pkgs/openxr`; the loader is loaded
at runtime, so non-VR use doesn't need it. Use `Makefile.Frame` through the Docker
script for the Frame-specific defaults and portable ARM64 package.

## How it works

The VR code is small and mostly self-contained:

| Where | What |
|---|---|
| `Src/OSD/VR/DesktopXR.*` | OpenXR session, swapchains, controller input, `xrWaitFrame` on its own thread, the 2D layers drawn into each eye (room-fixed or head-locked), backdrop, cinema mode, guns, pointer ring |
| `Src/OSD/VR/VRMenu.*` | The in-headset options menu (Dear ImGui) |
| `Src/Graphics/New3D/VRHooks.h` | Interface between the New3D renderer and the VR layer |
| `Src/Graphics/New3D/New3D.cpp`, `R3DShader.*` | The scene is built once per frame. It is drawn flat (for the PC window and the light-gun reads), then once per eye with the eye's view and field of view. Culling is off, so the world beyond the 4:3 frame is drawn. |
| `Src/Model3/Model3.*` | Non-blocking emulator frames (post / poll / collect), so the headset never waits for the PowerPC thread |
| `Src/OSD/SDL/Main.cpp` | The VR main loop, controller-to-light-gun mapping, quick boot, hold-until-headset, gun calibration |

Some findings about The Lost World that may help with other Model 3 games:

- **The game doesn't clamp the aim.** It maps the gun linearly through its GUN ADJUSTMENT values, which live in EEPROM and are copied to RAM at boot (`0x123C` for player 1: centre X, centre Y, right, left, bottom, top; player 2 follows at `0x1242`). The VR build sets them to the middle half of the gun's travel, so the game aims a screen-width past each edge. No NVRAM has to ship.
- **No crosshair during play.** The red "X" sight is only drawn in cutscenes (VROM model `0x8A7B0C`); during play the game parks its sight markers (`0x8D836A`) outside the screen, where a VR view would see them. The VR build leaves them out of the headset image.
- **The letterbox bars are models.** One black model (`0x8D8398`), drawn at the top and the bottom in a full-screen overlay viewport (tan ±0.352 × ±0.268). The 3D view itself stays full-screen in cutscenes.
- **The camera zooms.** The main view's field of view changes during play and between cutscenes (half-width tangent 0.384 to 0.564), so anything sized from it, like a cinema screen, has to be decoupled.
- **No SEGA logo at start-up.** After the warning and copyright screens the attract demo starts (around frame 924), or "Push Start" screens when credits are left; that is where the quick-boot snapshot is taken.

More details and measurements are in [`Docs/PCVR.txt`](Docs/PCVR.txt).

## Credits and licence

- **Emulator:** [Supermodel](https://github.com/trzy/Supermodel) by Bart Trzynadlowski and the Supermodel Team. The original README is in [`Docs/Supermodel-README.md`](Docs/Supermodel-README.md).
- **OpenXR headers and loader:** The Khronos Group (Apache-2.0).
- **Menu typeface:** Russo One by Jovanny Lemonad (SIL Open Font License 1.1), see `Assets/VRMenuFont-OFL.txt`.

This project is licensed under the **GNU General Public License v3.0**, like Supermodel. See [`LICENSE`](LICENSE). Any changes you distribute must stay under the GPL, with their source available.

The Lost World: Jurassic Park, Model 3 and SEGA are trademarks of their respective owners. This project is not affiliated with or endorsed by SEGA, Universal Pictures or Amblin Entertainment.
