The Lost World VR @VERSION@ for Steam Frame
===========================================

The Lost World: Jurassic Park in VR on the Steam Frame. It's my native Frame
port of headsplosion's PC VR fork of the Supermodel arcade emulator.

You need your own ROM set: lostwsga.zip (The Lost World, Japan, Revision A).
No ROM or other game data is in here.

Install on the Frame from a Desktop Mode terminal or over SSH:

    bash install-lostworld.sh --rom /path/to/lostwsga.zip

or from a computer that can SSH to the Frame:

    bash install-lostworld.sh --frame steamos@<your Frame> --rom /path/to/lostwsga.zip

Steam restarts once while it adds The Lost World VR to the library. Then start
it from the library. The installer checks your ROM set and copies it to
~/.local/share/lost-world-supermodel-frame/ROMs on the Frame, where your
settings and saves live too. If you leave --rom out, put lostwsga.zip there
yourself.

Running the installer again upgrades it and keeps your ROM, settings and saves.
bash install-lostworld.sh --uninstall takes it back out (they stay).

If it doesn't start, look at lost-world-vr.log and Supermodel.log in
~/.local/share/lost-world-supermodel-frame.

Controls: trigger fires, the gun hand's grip reloads, A or Y starts, B or X
inserts a coin, right Menu opens the options. Hold View for a second to recentre.

Source: https://github.com/astromaddie/lost-world-supermodel-frame
(steam-frame branch, built from @REVISION@)
GPL-3.0, like Supermodel. LostWorldVR/LICENSE.txt is the licence and
LostWorldVR/THIRD-PARTY-NOTICES has the other notices. The arcade gun model is
Martoscar's, CC BY 4.0 (LostWorldVR/Assets/FrameArcadeGun-NOTICE.txt).
