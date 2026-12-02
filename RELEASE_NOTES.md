## Steam Frame v0.2.1

This one's about getting the game into your Steam library without fuss. There's now an installer, and the launcher tells you what went wrong when something does.

You need your own `lostwsga.zip` ROM set (The Lost World, Japan, Revision A). Nothing from the game is in the zip.

Unzip `LostWorldVR-v0.2.1-SteamFrame-install.zip` and run this from a PC that can SSH to your Frame:

```sh
bash install-lostworld.sh --frame steamos@<your Frame> --rom /path/to/lostwsga.zip
```

Or run `bash install-lostworld.sh --rom /path/to/lostwsga.zip` on the Frame in a Desktop Mode terminal. Steam restarts once and The Lost World VR shows up in your library.

What changed:

- The installer puts the game in `~/Games/LostWorldVR`, checks your ROM set against the files the game needs and adds a normal library entry. It's marked as a VR app, runs in Steam Linux Runtime 4 (arm64), and gets SteamVR's per-app 72 Hz and 2160 pixel eye settings. Running it again upgrades in place. `--uninstall` takes it out and keeps your ROM, settings and saves.
- Steam now starts `lost-world-vr.sh`. The old `run-frame.sh` still works for existing shortcuts, but it's a name other ports use too, and a shared launcher name can make Steam stall at a controller prompt.
- When Steam starts the game, the launcher logs to `~/.local/share/lost-world-supermodel-frame/lost-world-vr.log`. Before, a missing ROM or a failed start from the library just did nothing.
- Building from source works again on an x86 PC with WSL2 or Linux. Three pinned Ubuntu packages had dropped out of the archive, `ldconfig` crashed under qemu while packaging, and git refused the mounted source tree.

Known issues:

- Past the edges of the original 4:3 screen the game's background is mirrored to fill your view. With cloud or storm backdrops it repeats like a kaleidoscope, with dark bands. `VRBackdropFill=0` in `Config/Supermodel.ini` turns it off.
- That background is one flat panel. Turn your head far enough to the side and you'll see where it ends.

If you added the game to Steam by hand and it won't start from the library, try the installer, or check that the entry has Include in VR Library on and Steam Linux Runtime 4.0 (arm64) as its compatibility tool. Then look at `lost-world-vr.log`.

Source is the `steam-frame` branch. It's GPL-3.0 like Supermodel, and the licence and notices are in the package.

Windows build of Supermodel with the OpenXR VR mode, set up for **The Lost World: Jurassic Park**.

**Download** `LostWorldVR-windows.zip` below and unzip it. Put your own `lostwsga.zip` ROM set in the `ROMs` folder. Connect the headset, with Virtual Desktop, Quest Link or SteamVR as the active OpenXR runtime, and run `Play The Lost World VR.bat`. Full instructions are in `README-VR.txt` inside the zip and in the README. No ROMs or other game files are included.

## v0.1.0 — first release

- **Stereo 3D with head tracking**, the world drawn beyond the original 4:3 screen and the sky carried on past its edges.
- **Aim anywhere in view**, up to a screen-width past each edge of the original screen, with a red ring where your gun hand points (the game has no crosshair during play). The game's own cutscene sight is hidden, so there is only one.
- **Gun in your hand** from your own model: *Game* (`Assets/VRGameGun.obj`) in blue or red, chosen in the menu, or *Custom* (`Assets/VRGunModel.obj`). No model is included.
- **Recoil vibration**, right or left gun hand.
- **Steady 60 fps** whatever the headset's refresh rate.
- **Cinema mode** with a screen that keeps its size when the game zooms, TV-cabinet bezel, screen glow, 3D depth and the aiming ring on the screen.
- **No cutscene letterbox bars**; hit static and full-screen fades fill the whole view.
- **Options menu** in the headset, in the colours of the game's InGen screens.
- **Fast start**: after the first run, the game opens at the start of its attract demo.

Tested on a Meta Quest 3 with Virtual Desktop at 90 Hz.
