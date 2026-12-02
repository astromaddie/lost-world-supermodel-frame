# Steam Frame VR architecture

This port reuses the upstream Linux ARM64/OpenGL/OpenXR path on SteamOS. Frame-only build, display and input behavior is gated by `SUPERMODEL_FRAME`; the PC build keeps its existing defaults.

## Current renderer inventory

| Draw path | Current VR rule |
| --- | --- |
| New3D scene | Retained scene is drawn once per eye. Runtime eye FOV and pose drive the asymmetric projection. |
| Main-only views | Viewports marked main-only keep their existing per-eye visibility rules. |
| Spotlight ellipse | Its pixel-space ellipse is remapped for each eye viewport. |
| Lighting | The New3D VR shader applies each eye camera transform and the existing lighting inputs. |
| Flat/menu viewports | Small flat viewports use `DrawVRSubViewports`; they are not treated as stereo world geometry. |
| HUD | Top-layer alpha is derived in the shader; parked/hidden model rules remove letterbox and cutscene sight. |
| Backdrop | The 4:3 background stays on the original screen by default (`VRBackdropFill = 0`). With `VRBackdropFill = 1` it's mirrored beyond both axes at infinity, with rotation only. Its uploaded texture persists across retained-scene redraws. |
| Light-gun hit test | The existing flat pass remains authoritative. VR aim uses a one-frame PBO result collected in `CollectLos`. |
| Menu and gun overlays | Existing OpenXR paths draw them after the game scene; the colour probe bypasses these paths. |

The ROM-free probe creates the production OpenXR instance, session, stereo OpenGL swapchains and frame loop before any ROM or Model 3 initialization. It clears the left swapchain red and the right blue, samples each FBO center pixel, submits a two-view projection layer and records `xrEndFrame` results. `-vr-probe-force-render` is probe-only: when runtime `shouldRender` is false it records that original state, uses a symmetric local-space diagnostic pose only when runtime view pose validity is incomplete, and submits a diagnostic projection. It does not modify normal gameplay rendering.

Steam Frame input is enabled when the runtime advertises `XR_VALVE_frame_controller_interaction`. The first suggested interaction profile is `/interaction_profiles/valve/frame_controller_valve`: right trigger fires, the gun-hand squeeze reloads, right A/Y starts, right B/X inserts a coin, right Menu toggles the existing options/pause panel, and left View closes an already-open panel on a short release. Holding left View for one second recentres once and pulses both controllers at amplitude 0.6 for 80 ms. The selected Frame profile uses View for recentering; the Valve Index and Touch fallback profiles retain stick-click recentering. The existing left squeeze plus left stick-click operator shortcut remains available. Index and Touch suggestions remain present if the optional Frame profile cannot be used.

Frame uses an absolute 2160x2160 target at resolution scale 1.0, bounded by each runtime's maximum image dimensions. The existing resolution-scale setting multiplies that target without multiplying SteamVR's recommendation again. Standalone defaults are scale 0.5 (1080x1080), a 72 Hz request and desktop mirroring off, based on the gameplay measurements below. Saved resolution, refresh and mirror settings take precedence. The PC defaults remain unchanged.

The opt-in `-vr-game-diagnostic` mode requires a ROM and has a finite timeout. It lets simulation and rendering continue while the runtime reports standby, uses one fixed synthetic head/hand pose source for each requested yaw (`0`, `90`, or `180` degrees), and leaves normal focus-gated gameplay unchanged. It captures both actual final eye FBOs only from a game frame at or above the configured frame (`-vr-game-diagnostic-frame=1500` by default) with at least 48 main-view models. It writes `FrameDiagnostics/eye-left-...ppm`, `eye-right-...ppm`, and a sidecar containing source game frame, model count, predicted display timestamp, eye dimensions, original `shouldRender`, whether the frame was forced, submitted layer count and successful `xrEndFrame`. The run exits unsuccessfully if it times out, submits no stereo projection, misses either eye, or records any XR/OpenGL error. Outputs go to the launcher's persistent data directory.

The ROM-free probe is bounded by `-vr-probe-seconds=1..300` and fails when no projection is submitted, a sampled eye colour is wrong, or an OpenXR/OpenGL operation reports an error. A host build or probe without an active runtime does not establish Frame display output.

## Aim, held gun, and submission

The runtime's `aim/pose` supplies local -Z forward and +Y up. One controller-local
fine-adjustment quaternion drives both the held model and menu/game rays; there is
no borrowed grip-axis pitch correction. Head and hands are located at the same
predicted display time, and rotation-only mode subtracts the same head position
from the game ray and held model. Frame keeps the configured gun hand when its
tracking is unavailable and suppresses firing at a stale target. Pointer rendering
reprojects the stored predicted ray against the current frustum and panel depth/size,
including its visibility bounds. This keeps the pointer on the barrel axis through
camera zooms while leaving the emulator's already-consumed input snapshot unchanged.

Lost World's wide calibration and input conversion are paired in code, including
on installations without the old PC settings file. With wide calibration enabled,
default X scale/offset are `0.5497 / 0.22515`, centering the horizontal screen input
at the game's `0x80` ADC value; Y remains `0.5507 / 0.2155`. Explicit settings still
override them. With calibration disabled, defaults are identity. The measured X
gain is retained, with its fallback offset anchored at center; this corrects the
observed center sample without guessing the full calibration span. `test-controller-aim.cpp`
covers production quaternion/ray math, rolled hands, screen center/edges, depth,
translation modes, and calibration values. `test-lost-world-input-path.cpp` drives
the actual SDL virtual mouse, a neutral joystick source, and analog-gun input classes
to check the center ADC and horizontal direction through the production mapping path.

The Game gun slot loads a private `VRGameGun.obj` first. If absent, the Frame Lost
World build loads `FrameArcadeGun.obj`: the approved 17,108-triangle Namco Arcade
Gun by Martoscar, CC-BY-4.0. The importer retains topology, normals, scale and
orientation, samples its TC2 atlas into face materials, and translates its optical
emitter center onto the OpenXR aim ray. The physical muzzle and ray now share
local X/Y zero; the optical lens geometry itself is checked by
`test-arcade-gun.py`. Blue retains the asset's material colors; Red recolors only
blue plastic. Custom models and saved model/off choices remain supported.

On Frame, every eye is flushed after drawing; all acquired images remain owned
until one `glFinish` in `EndFrame`, followed by the swapchain releases. This protects
the GL producer/compositor handoff without serializing each eye separately.
Retained-scene redraws no longer advance the gameplay/HUD debounce counters.
Submission correctness, GPU cost, and visible flicker must be checked separately.

### Focused diagnostics

Only `-vr-game-diagnostic` reads these environment controls:

- `SM_FRAME_DIAG_SEQUENCE=1..16`: capture this many qualified display frames.
- `SM_FRAME_DIAG_HOLD_SCENE=1`: after the first capture, drain pending CPU work and
  redraw the same scene/textures for the remaining samples.
- `SM_FRAME_DIAG_HAND_YAW`, `SM_FRAME_DIAG_HAND_PITCH`, `SM_FRAME_DIAG_HAND_ROLL`:
  rotate synthetic hands relative to the head, in degrees. Defaults are zero.

Every sample writes each eye immediately after the backdrop and at final output,
with an ordinal, source frame, new/redraw flag, pose/ray, gun vertex counts, and
submission metadata. The first sample reads each unchanged FBO twice and fails
on disagreement. The default remains one sample. These readbacks force GPU work
and alter scheduling; they do not establish that ordinary presentation is free of
flicker. Use the hold control to distinguish retained-state changes from animation.
Requested eye captures also record actual viewport remaps and submitted mesh counts
after the production visibility/material filters. Metadata includes original viewport
rectangles/frusta, shader remap matrices, model addresses and material flags; detailed
remapped draws are capped at 4096 per eye with an explicit omitted count, while summary
counts remain complete. `remap_observed=0` means the observer did not run, not that no
remaps occurred. This CPU-only observer adds no further GL readbacks and does not run
on ordinary frames or in the authoritative flat pass. Submitted draws do not prove
pixel visibility; correlate them with coverage captures before attributing holes.

The triangle path corrects face normals only for the additional affine viewport
remap: `C = R * inverse(A)^T * inverse(A) * R^T`, where `R` is eye rotation and
`A` is the viewport remap. Applied to the existing face normal, this preserves
the original Model 3 transform and cinema scale while keeping the remapped plane's
culling/LOD value consistent across its interior. Lighting normals are unchanged;
flat and unremapped views retain their original shader path. The real-GL
`Scripts/frame/test-r3d-remap.sh` regression uses production `R3DShader` setters,
requires the legacy path to lose plane interiors, and checks corrected asymmetric
eyes, flat-state reset and cinema LOD scaling. Source correctness does not establish
that a particular game's affected geometry uses remapping or resolve worn flicker.

`SM_FRAME_DIAG_SKIP_GPU_WAIT=1` disables completion only in the color probe or game
diagnostic. For matched no-readback timing, set the capture frame to `1000000000`
and a bounded timeout, hold resolution/mirror/refresh/input stimulus constant,
and compare wait on/off in the same binary. Timeout is the expected exit in that
case. A color-probe A/B isolates submission from the game's backdrop. Normal
launches always keep the completion wait, even if that environment key is present.

For eye captures use the existing Steam-launched diagnostic at the selected game
frame with `SM_FRAME_DIAG_SEQUENCE=8`, first with a live scene, then with
`SM_FRAME_DIAG_HOLD_SCENE=1`. Repeat at the existing 0/90/180 head yaws and use hand
yaw/pitch/roll combinations for the visible gun. Inspect paired backdrop/final
stages, check unchanged-source readbacks, and keep captured correctness runs
separate from timing and physical controller acceptance. Reduce images to compact
evidence grids and remove full-resolution development captures after review.

## Backdrop limits (captured 2026-12-02)

Eye captures through the Steam library at frame 1500 (the storm intro) and 4201 (the jungle attract demo), compared with a flat x86 build of the same source under Xvfb, showed two artifacts with the fill on, which was the default then. Both come from `DrawBackdrop`, not from a regression.

- With `VRBackdropFill` on and a 3D scene showing, the 4:3 background is drawn with `GL_MIRRORED_REPEAT` across a quad 2.5 screen-widths past each edge. A 90-degree-wide eye at 1080 pixels holds about three mirrored copies across and four down, so cloud and storm backdrops read as a kaleidoscope, and dark rows in the source become dark bands.
- The quad is a plane at the near distance, rotation only. Its edge sits about 66 degrees off the game's forward axis (tan 0.384 + 5 x 0.384 = 2.3), so at 90 degrees of head yaw half the eye is black with the plane's edge in view.

The 3D world itself filled the eye in the jungle capture (coverage mask nonzero almost everywhere). A sky that fades, or a cube or sphere for the backdrop, would change the look, so it's left for a deliberate change.

Because of the tiling, `VRBackdropFill` now defaults to 0 (`DesktopXR.h` `backdropFill = false` and `Config/Supermodel.ini`). The same storm-intro captures at frame 1500 with fill off show only the 4:3 picture with black around it at yaw 0, plus the 3D T. rex and rain past its edges. At yaw 90 the eye is black apart from the head-locked score text and the gun, so there's no panel edge to see. The Frame package doesn't ship `Supermodel.ini` and the in-headset menu doesn't write `VRBackdropFill`, so existing installs only keep the fill if the player set it by hand.

## Reproduction

The native target builds from the ARM64 `ubuntu:22.04` base image. `Scripts/frame/Dockerfile` installs the pinned Jammy compiler, OpenGL, SDL2, SDL2_net and OpenXR development packages plus host verification tools; it does not depend on another repository's image:

```sh
Scripts/frame/build.sh
```

The build uses two jobs, creates separate `objframe/` and `binframe/` outputs, and writes the portable archive under `dist/`. Re-running the packaging step stages and verifies both outputs before replacing the previous generated package. No ROM, NVRAM, private gun model or menu artwork is included. The independently created CC-BY-4.0 Namco Arcade Gun by Martoscar is included with its attribution and conversion manifest. `lost-world-vr.sh --probe 30 --force-render` runs the bounded ROM-free diagnostic. Normal launch selects `ROMs/lostwsga.zip` in the persistent data tree or accepts a ROM path explicitly, resolved against the launcher's caller directory. `--flat` provides the same persistent-data launcher with the Frame-only `-no-vr` config override.

## Frame-rate target and renderer cost

The game simulation defaults to 60 Hz. A 120 Hz VR target requires a new head-pose render every 8.33 ms while keeping emulation at its intended speed; retained-scene redraws already support this separation.

Each new emulated scene runs one flat render for authoritative light-gun LOS, followed by both eye renders. Turning off the desktop mirror suppresses the window swap, while the LOS render remains necessary. Every scene uses three RGBA8 color attachments plus depth/stencil and a depth/stencil copy buffer. The legacy path traverses opaque and two transparency layers for each present priority/overlay group, with full-size depth/stencil copies around the first transparency layer, then composites its base and transparency buffers. Textured fragments emulate the arcade filtering with manual texel fetches. These are source-confirmed costs in `New3D.cpp`, `R3DFrameBuffers.cpp`, and `R3DShaderCommon.h`; their individual contributions require measurement.

Frame also flushes each eye and performs a whole-context GPU completion wait before releasing the acquired images. This handoff behavior is an independent performance variable. The diagnostic-only completion-wait switch allows matched measurement without changing normal gameplay's synchronization policy. Whole-frame timings establish the cost of the current implementation, rather than a hardware limit on rendering this scene.

Frame's transparency optimization classifies eligible transparent draws during the existing opaque traversal, using the same viewport, model, alpha and overlay predicates as actual drawing. It skips an empty transparent traversal. When trans1 is empty it also skips both depth/stencil blits, since no intervening draw can change those buffers. For occupied trans1, it copies opaque depth/stencil into the existing scratch renderbuffer and attaches that scratch buffer while drawing trans1. Reattaching the untouched original buffer before trans2 preserves final depth/stencil semantics without the legacy restore blit, including trans1-only groups. Opaque passes, clears, LOS processing and compositing remain in place. Desktop builds retain the legacy pass sequence.

For a bounded `-vr-game-diagnostic`, `SM_FRAME_DIAG_LEGACY_TRANSLUCENCY=1` selects the legacy sequence in the same binary. Normal Frame runs use the optimization. CPU-only `[vr-perf] translucency` records summarize source-frame ranges, eye/flat/subview groups, actual transparent draws/vertices, skipped traversals and issued/avoided depth blits every five seconds; they add no readbacks or GPU timing commands.

## Evidence scope

| Gate | Evidence |
| --- | --- |
| Source and package | Frame-only build target, explicit package allowlist, ABI/dependency checks, checksums and build metadata. |
| Host behavior | Full ARM64 build, command-line checks, Xvfb OpenGL information and launcher tests. |
| Initial OpenXR probe | On the Frame with the installed baseline build: 1664x1664 per eye, `GL_SRGB8_ALPHA8`, 847 submitted projection frames (1 `shouldRender=true`, 846 explicitly forced), left sample `(230,10,20,255)`, right `(10,31,235,255)`, and zero XR/OpenGL errors. The probe confirms the OpenXR eye path on that build. |
| Initial flat game | On the Frame with the installed baseline build, `-no-vr -no-throttle -no-vsync` ran for 32 seconds with 16 one-second title samples from 71.873 to 72.155 FPS, at the 72 Hz display limit; shutdown saved NVRAM normally. A separately paced run sampled about 60 FPS. |
| Baseline stereo game | Steam launches on the Frame captured both production eye FBOs at yaw 0, 90 and 180 degrees, each at game frame 2267 with 181 main-view models and 2160x2160 eyes. The paired images show upright scenery, distinct eye views and world geometry changing with the requested yaw. All three runs submitted stereo projection layers, returned success and recorded zero XR/OpenGL errors. |

The three stereo runs used fixed synthetic head/hand poses and explicitly forced rendering during standby. Their projection-frame counts were 4529, 4535 and 4530 respectively; each included one original `shouldRender=true` frame. This verifies the native game/render/submission path. Physical aiming, control ergonomics and optical stereo require separate interactive checks.

### Earlier stereo timing

Separate 90-second runs of the initial stereo implementation used the same bounded Coin/Start stimulus and no eye readback (capture frame set to 1000000000). At 2160x2160 and a 120 Hz preference, sustained gameplay fell to roughly 33-37 display/emulation FPS with about 27-30 ms GPU time. At 1080x1080 with the mirror enabled, gameplay held 60 emulation FPS but display cadence settled near 60 FPS. With 1080x1080, the mirror disabled and SteamVR set to 72 Hz, eight five-second gameplay intervals measured 71.9-72.2 display FPS and 59.8-60.2 emulation FPS. These are opening-gameplay samples rather than a full-game performance survey. The no-capture runs intentionally reached the diagnostic timeout; all recorded zero XR/OpenGL errors.

The runtime's `predictedDisplayPeriod` sometimes continued to report 120 Hz during the 72 Hz run, while the compositor logged its 72 Hz mode selection and the app submitted about 72 frames per second. The timing log therefore labels this field `runtimePeriod`, separately from measured display and emulation cadence.

The rebuilt default profile was then launched with the original configuration restored: it selected 1080x1080 eyes, 72 Hz and no mirror without test-setting overrides. It captured game frame 4000 with 281 models, submitted 4797 stereo projection frames and exited successfully with zero XR/OpenGL errors. Before the final capture, gameplay samples remained near 72 display FPS and 60 emulation FPS.

On Mesa/Zink, querying freshly generated GPU timer-query names produced four startup `GL_INVALID_OPERATION` errors. The timer now polls only slots containing a previously ended query and consumes each available result before reuse. The same diagnostic runs with `MESA_DEBUG=context` confirmed the startup errors were eliminated.

No new menu layout is introduced. The existing upstream PC input and display behavior remains available outside the Frame build.

### Resolution comparison on 89f72bf (2026-10-24)

Six 115-second Steam launches alternated 1080x1080 and 2160x2160 eyes, three runs each. Every run loaded the same attract snapshot and baseline NVRAM, with Coin at 12 seconds and Start at 13.5 seconds. Desktop mirroring remained off, the app requested 72 Hz, and the normal GPU completion wait remained enabled. The SteamVR refresh preference was unchanged; its reported display period varied under load.

The diagnostic forced rendering during standby with fixed synthetic poses. Timed runs set the capture frame to 1000000000, avoiding eye readbacks and deliberately ending at the timeout. A separate capture at game frame 2000 verified the opening jungle/jeep scene. Approximate cumulative emulation progress selected the first 3D sequence near frames 2000-3000: windows 8-10 at 1080 and 8-12 at 2160. The alignment uses rounded five-second telemetry rather than an exact frame replay.

Values below are medians of the three run medians; parentheses show the range across those run medians. GPU times summarize five-second averages, rather than individual-frame percentiles.

The logged `gpu` field is a broad `GL_TIME_ELAPSED` interval from before input/menu/simulation collection to the end of app rendering. CPU command-production gaps, swapchain waits inside that scope, and other GPU scheduling can contribute to elapsed time; this is not a hardware busy-time counter. The final `glFinish` and OpenXR submission are outside the query's command bracket. The CPU `worstFrame` field also ends before those calls, so it cannot measure their wait cost. The [OpenGL timer-query specification](https://registry.khronos.org/OpenGL/extensions/ARB/ARB_timer_query.txt) defines the completion interval and warns about timing on tiled renderers. These whole-frame measurements do not establish a hardware frame-rate limit.

| Per-eye resolution | App submissions/s | Emulation frames/s | GPU time (ms) |
| --- | --- | --- | --- |
| 1080x1080 (0.5x) | 42.9 (42.9-43.5) | 59.2 (58.3-59.7) | 11.4 (11.4-11.5) |
| 2160x2160 (1.0x) | 25.6 (25.3-25.8) | 34.7 (34.5-36.0) | 25.3 (25.3-25.6) |

Full resolution used about 2.22 times the GPU time and reduced app submission rate by 40.3% in this sequence. Both settings fell below 72 submissions/s. All six runs recorded zero OpenXR/OpenGL errors. Temperature samples were partial and GPU clocks were not recorded, so these measurements establish repeatability of the observed sequence without establishing sustained thermal behavior or temporal rendering correctness. The local `dist/device-evidence/RESOLUTION-BENCHMARK.json` retains all 132 timing windows, selection rules, source/binary identity, and restoration checks.

### Completion-wait control at 120 Hz (2026-10-24)

Six further 115-second runs kept 2160x2160 eyes and temporarily set both the app request and SteamVR's live per-app preference to 120 Hz. Three interleaved pairs changed only the diagnostic completion-wait switch. Each run selected its own complete five-second windows within approximate emulation frames 2000-3000; these were windows 9-14 with the wait and 8-12 without it. Startup and later overlay samples were excluded. Values are medians of the three run medians.

| Completion wait | App submissions/s | Emulation frames/s | Worker frame (ms) | Completed frame waiting for collection (ms) | GL completion interval (ms) |
| --- | --- | --- | --- | --- | --- |
| On (normal policy) | 25.7 | 25.85 | 11.95 | 26.6 | 29.55 |
| Off (diagnostic only) | 33.5 | 33.7 | 11.5 | 18.0 | 29.7 |

Skipping the wait raised app cadence by about 30% and reduced time between emulator completion and collection. The similar worker and GL completion intervals show that the explicit wait explains only part of the observed cost. All six valid runs recorded zero XR/GL errors; an initial launch missing the input feeder was excluded. Active 3D samples ran the GPU at 903 MHz with recorded temperatures of 57.8-64.1 C. The device exposed no busy-time counter. Normal synchronization, the user's 1.0 render scale, original 72 Hz preference, persistent state, launcher and audio were restored afterward. The local report retains every raw timing line and the exact selection/restoration evidence. This experiment measures scheduling response, without establishing temporal image correctness or completed 120 FPS output.

### Transparency optimization validation (2026-10-24)

The regression fixture uses the production framebuffer, triangle shader and composite shader, with shared draw-eligibility predicates. Seven scenes cover empty layers, either transparency layer, overlapping layers, priorities/overlays, VR visibility filters, node alpha and textured partial-alpha foliage. Each scene runs in desktop, eye and cinema modes. Comparisons require identical composite and all three color attachments, depth and nonzero stencil data; stencil sentinels explicitly check restoration after trans1. The attachment-swap variant passes all 21 comparisons at 128 and 2160 in the ARM64 Mesa build environment, retaining one copy for occupied trans1 and none for empty trans1, against two legacy copies per group.

The initial empty-pass-only variant also passed all 21 comparisons on the Frame's Zink/Turnip Adreno 750 at both sizes. One matched pair of 115-second game runs kept 2160x2160 eyes, 120 Hz preference and the normal completion wait. Six complete windows per run within source frames 2000-3000 measured 25.65 submissions/s with empty-pass skipping and 26.05 with the legacy sequence. Counters confirmed fewer copies, but this pair showed no material frame-rate gain. The prior installed build and persistent state, audio and 72 Hz preference were restored. The local report retains the selected raw timing/counter pairs; this result must not be treated as a performance win for empty-pass skipping alone.

The combined empty-pass and attachment-swap path subsequently passed all 21 framebuffer comparisons on the Frame GPU at 2160x2160. Six 115-second game runs alternated optimized and legacy modes in the same binary, retaining full eye resolution, the 120 Hz app preference/request, normal GPU completion wait, fixed starting state/input and disabled desktop mirror. Each run selected six complete five-second eye-counter intervals within approximate source frames 2000-3000, paired with their following timing records. Optimized source-frame coverage was approximately 2017-2979 and legacy coverage 2134-2943. These windows cover the opening 3D sequence; startup, later overlays and captures are excluded.

| Transparency path | App submissions/s: median of three run medians | Range of run medians |
| --- | --- | --- |
| Legacy | 26.8 | 26.75-26.9 |
| Empty-pass skipping plus attachment swap | 31.95 | 31.8-32.0 |

The combined path improved measured app cadence by 19.2%. Per-run median GL completion intervals were 22.7-22.8 ms, compared with 27.95-28.1 ms for legacy; these retain the broad timing semantics described above. Counters confirmed one issued depth/stencil blit per occupied trans1 group and none for empty groups, versus two per candidate group in the legacy traversal. All six timed runs had zero XR/GL, wait, view-count and frame-submission errors and ended at their intentional no-capture timeouts. Sampled GPU clocks were 903 MHz, with GPUSS temperatures of 52.4-61.4 C; point samples do not constitute a hardware utilization trace.

The requested/offered display mode was 120 Hz, while the logged predicted application period commonly corresponded to 20 or 40 Hz. OpenXR permits `predictedDisplayPeriod` to differ from the hardware refresh cycle, as specified by [XrFrameState](https://registry.khronos.org/OpenXR/specs/1.1/man/html/XrFrameState.html). Neither the display-mode setting nor the observed speedup establishes 120 new game frames per second. The local report retains all selected raw timing/counter records and the distinct build-time source, committed code and binary identities.
