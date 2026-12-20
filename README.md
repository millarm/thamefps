# Thame • High Street

A native Mac first-person prototype in Swift, SceneKit and Metal. The display link requires macOS 14 or newer. Build with Xcode's command-line tools from this directory.

```sh
bash build.sh
open build/Thame.app
```

Press **E** or controller **Y** at the start screen to explore without a weapon, targets or time limit. The display shows the nearest named road within 45 m, compass heading and ground elevation in metres above Ordnance Datum. Pause before switching modes. Entering Explore from a challenge starts you at Cornmarket.

Press **M** or D-pad up in Explore to open the north-up map and release the mouse pointer. The orange arrow shows your location and heading. Click a numbered pin or destination row, or use the up and down arrows or D-pad, to preview a stop. The live view above the list looks out from the selected arrival point. Choose **Travel** with Return or A to go there. Close the map with M, Escape or B to stay where you are. The map is disabled during challenges.

To walk there, choose **Set waypoint** with P or controller X. The map closes and a direction arrow shows the straight-line distance in metres. Choose your own path around buildings and water. To remove the waypoint, reopen the map, select the marked stop and press P or X again. Selecting a different waypoint replaces the current one. The marker clears within 3 m of arrival or when you fast travel.

Use **← / →** or the **D-pad left and right** on the start, pause or result screen to browse five 90-second courses. The camera moves to the start and the map shows the route, with orange for the starting point and cyan for the drone positions. **Click, Return or A** commits the selection. **Escape or B** cancels a preview and restores the previous screen. A paused run keeps its current drone, armour damage, ammo and timer while you browse. Starting another course replaces that run.

| Course | Route length | Drones | Hits required | 60 Hz scripted time |
|---|---:|---:|---:|---:|
| 01 High Street | 126 m | 6 | 6 | 16.57 s |
| 02 Chinnor Road | 203 m | 8 | 12 | 27.23 s |
| 03 Museum Run | 210 m | 8 | 15 | 28.64 s |
| 04 Lea Park | 239 m | 10 | 19 | 33.76 s |
| 05 Business Park | 210 m | 9 | 20 | 28.06 s |

Destroy the drones in sequence. Aim at the orange core and hold the trigger to keep firing. Each blue ring takes one extra hit. A metallic sound and an extinguished ring confirm armour damage. The bars under the range indicator show the remaining hits. Armour damage leaves the drone’s attack charge intact. Within 32 m a visible drone charges a pulse and gives an audible warning. Break line of sight to drain its charge. Five incoming hits deplete your shield. The weapon carries 12 charges and recharges automatically when empty. On courses 3–5 you need at least one recharge. Press R or X between encounters to recharge early.

The result shows time, shots and accuracy. The game stores the fastest successful time per course in local Mac preferences. Automated profiles and replays never set personal records. Click, press Return or A to retry. Course length is the distance from the starting point through all drone anchors. You can move freely inside the playable town and take shots from a distance.

| Action | Keyboard and mouse | Extended gamepad |
|---|---|---|
| Move and look | WASD and mouse | Left and right sticks |
| Sprint | Shift | Press left stick |
| Aim and fire | Right and left mouse buttons | Left and right triggers |
| Reload | R | X |
| Start, resume or retry | Click or Return | A |
| Browse courses while paused | Left and right arrows | D-pad left and right |
| Cancel preview | Escape | B |
| Pause and release cursor | Escape | Menu |
| Switch modes while paused | E | Y |

The game uses the first connected controller with an extended gamepad profile. Menu actions respond once per press. Pause takes precedence over a simultaneous resume press. Holding D-pad up while opening the map leaves the selection where it was.

During combat, a quick right-trigger or X press can start and finish between two input polls. The game listens for these presses and carries one tap per action to the next physics step. Holding the trigger still gives continuous fire. Multiple taps of the same button within one poll interval merge. A shot denied by cover, cooldown or recharge expires on that step. Pausing discards pending combat actions and detaches the handlers. The map and menus retain their normal button polling.

## First-person animation and cover

The support glove moves from the foregrip to the power cell during a 1.1-second recharge. The cell pulls free and reseats in time with the latch sounds. Sprinting lowers the weapon, and aiming returns the optic to the centre of the view. The camera carries a scaled copy of the equipment to limit clipping against walls. The hands, fingers, cuffs and sleeves are original geometry. The support fingers uncurl, spread and close around the cell, then reverse the motion to regain the foregrip. The thumb pivots separately and the cuff tracks the rotating wrist. The trigger hand keeps a fixed grip. Contact is animated by hand, so the glove surfaces can overlap the equipment slightly.

When the weapon meets cover, it lowers and an orange **OBSTRUCTED** cue replaces the reticle. Step sideways, back up or turn away to raise it. Holding aim brings the sight back automatically. A blocked tap consumes no charge and is discarded. Holding fire resumes automatic pulses as soon as the weapon clears. Recharging still works against cover.

[Clearance.swift](Clearance.swift) checks three short rays from the eye at each simulation step. They approximate the unscaled weapon’s centre, right edge and lower grip. The probes extend 1.18 m to anticipate contact. A surface within 0.92 m of forward travel blocks firing. The weapon must clear 0.97 m and start lifting before the block releases. This small margin reduces flicker during footsteps. The envelope stays fixed as the optic moves, so it can err on the side of blocking very tight shots. Farther shots use the sightline. The equipment itself still uses a scaled camera model.

Blue pulses show your shots. A missed shot scatters particles at the first contact within 150 m, with a separate sound within 45 m. Orange pulses indicate incoming shield damage. Visibility and shot traces use terrain, building walls, the fitted roof triangles, parked vehicle meshes, the kiosk frame and glazing, and approximate cylinders for substantial tree trunks. The Town Hall uses its structural mesh. The museum and High Street infill use wall collision only above ground. St Mary’s uses its structural triangles, including the porch vault and crossing tower. The churchyard wall and markers use approximate cylinders. Decorative details, crowns and most street furniture can still be shot through.

### Footsteps and pulse impacts

In Explore, walk away from the jeweller’s windows over the edge of the flagstones, or follow the wooden deck across Watkins Bridge. [Simulation.swift](Simulation.swift) samples the ground 10.5 cm either side of the player at each 1.58 m step. Each foot has three takes per surface. Speed at footfall sets the volume. Repeated positions at rest and the interpolated display pose cannot produce extra steps. The simulation tests the same walks with display updates grouped at 4, 30, 60, 120 and 144 Hz.

[Surfaces.swift](Surfaces.swift) distinguishes asphalt, flags and masonry, setts, vegetation, timber, metal and glass. The street polygons and bridge models take precedence over a one-bit copy of the ground cover mask at 50 cm resolution. Where no material is mapped, exposed ground defaults to asphalt if the grass mask is empty. Thin path edges can sound paved outside their visual boundary. The Phoenix Trail stair sound approximates the whole flight as timber. A footfall on a bridge uses the upper deck, while projectile hits still use the separate structural triangles.

The first impact supplies the fragment colour, shape, launch speed and sound. Timber creates splinters, metal throws bright sparks, and grass produces a shorter spray. The pitch and decay of each impact are synthesized. The volume falls with distance out to the 45 m cutoff. These are authored effects. Windows remain intact. The game identifies shelter glass, the display cases and glazed entrance panels at 110–112, parked vehicle bodies, tree trunks, the market seats, sign and basket stand. Many untagged structures still use masonry, including most shop windows. Water has no dedicated splash response.

Use `--test --render` to capture `build/strike-wood.png`, `strike-metal.png`, `strike-glass.png` and `strike-setts.png` from four reachable firing positions in Buttermarket. The test verifies the actual ray contact, matching mixer cue and active burst after the beam disappears. Listen to `build/surfaces.wav` for six steps each on asphalt, flags, setts, grass and timber, then seven impacts covering those same five surfaces followed by metal and glass. The 14.8-second file comes from the same AVAudioEngine graph in offline mode. Run `build/geo/bin/python -B check_surfaces.py` to audit stereo balance, clipping, separation between takes and the dominant ringing frequencies. After rendering the default course with `--replay`, add `--high-street` to the Python check to match all six asphalt steps to the stereo gameplay recording. No microphone, external samples or recordings of real weapons are used.

## Playtests and performance

The simulation advances in 1/120 s increments. The game and replay share movement, collision, aiming, charge, reload, shield and scoring logic. The build tests fingertip clearance against the cell and cap, the sequence of grips, wrist alignment, sprint recovery, sight centring, muzzle clearance, clear paths and shots, first contacts on terrain, roofs, a car and the telephone box, Town Hall occlusion, missed shots, automatic recharging, defeat, timeout and untimed exploration. The map tests sample both sides of each perimeter segment at three points, check six exterior locations and verify all eleven travel destinations and the challenge lock. The 30, 60, 120 and 144 Hz tests feed a scripted player into the simulation. The original script tracks the exact target and fires inside 11 m. The second driver in [Controller.swift](Controller.swift) writes to an Apple extended gamepad snapshot. It starts 0.71 radians off heading and 0.22 radians below level. It steers through the same stick curves, dead zones, sprint button and triggers used during play. It has access to target coordinates and cannot set the camera pose or bypass turn speed. Both drivers cleared High Street in six shots at all four rates. For the other four routes the gamepad driver starts on the normal spawn heading and closes to 17 m. Each run must finish with the minimum shot count, the expected number of armour hits and full recharges, and legal player positions. Each route segment also gets 101 player clearance checks and 101 drone position and sightline checks over a 16-second sample. The test checks browsing, cancellation during a charged attack, a fresh start, replaying a completed course and score comparisons in memory. Separate snapshot tests cover reload, the dead zone, diagonal movement, mode switching, map navigation, pause, resume and held buttons. These checks do not measure human difficulty, hardware connections, controller transport latency or physical feel.

```sh
build/Thame.app/Contents/MacOS/Thame --test --render --profile --replay
```

- `--render` writes the opening scene, menu, gameplay, aimed and architectural views, the town map and sixteen numbered exploration views under `build/`. The `charge-*.png`, `pulse-*.png` and `sprint.png` frames cover weapon transitions. The matching `grip-*.png` frames show the hand from below. At frames 14 and 52 the renderer repeats the shot with the four moving fingers hidden and checks that their removal changes the image. The elevated inspection views are `roofs.png`, `terraces.png`, `estate.png` and `business-park.png`. The HUD samples use the same AppKit drawing code as the live view.
- The `cover-blocked.png`, `cover-lift.png`, `cover-ready.png` and `cover-pulse.png` captures follow a sidestep past the projecting pier at 13–14 Cornmarket. The test verifies an open sightline, an off-axis pier contact, a blocked trigger, recovery and a hit on the rear gate. It also checks a sprint into the façade, a recharge and a turn away at four input rates.
- `--profile` measures 60 synchronous 1280 × 720 snapshots after 12 warm-up frames. It includes image readback and excludes the HUD.
- `--replay` renders the entire challenge at 1920 × 1080 with a simulated 60 Hz input stream, the HUD and a 48 kHz stereo mix drawn from 46 synthesized clips. It saves `profile.csv`, `replay.wav`, `warning.png`, `impact.png` and `clear.png`. The timing columns separate simulation and audio, scene updates and readback, and HUD composition. The synchronous work includes copying images into CPU memory. Physical input, output-device latency and live display pacing require separate verification.
- Optional `bash replay.sh` exports `build/Thame-Replay.mp4` from the same run with a 1.2 s hold for the result. It uses FFmpeg from PATH or installs imageio-ffmpeg in the build environment. The encoder runs concurrently and can affect timing. No encoder is needed to play. Pass a number from 2 to 5 to export another course. For example, `bash replay.sh 5` uses the gamepad driver and writes `build/Thame-Course-5.mp4`. Replays share a temporary audio and profiling output, so run one at a time.

### Live display test

Run this from the repository root with a display attached. A temporary window plays the challenge with scripted controls and audio, then exits. It leaves the mouse free. Keep the window visible during the test.

```sh
build/Thame.app/Contents/MacOS/Thame --live-profile --full-hd
```

The HUD and map cache immutable Core Text lines and draw the text and shadow from the same layout. The cache is capped at 512 entries. This avoids the AppKit string drawing path that failed while preparing font attributes during a live profile.

The game uses an AppKit display link to acquire each Metal drawable before polling controls and advancing the simulation. The renderer uses two drawables and 2× MSAA where supported. It schedules the Metal buffer, then presents the drawable in the same Core Animation transaction as the HUD. The live test uses the same scene, simulation, sound engine and HUD as play. It substitutes scripted controls for human input. The first second and at least 35 frames warm up the renderer.

- `--full-hd` requests a 1920 × 1080 render target inside the test window. Omit it for the window's native backing dimensions. The profiler enforces the requested size on the Metal layer and checks every measured drawable. A mismatch stops the run before it exports misleading timings.
- Add `--controller-replay` to `--live-profile --full-hd` to run the live challenge with a writable extended gamepad snapshot. Use `--course 1` through `--course 5` to choose the course. The tour option takes precedence if both are set.
- Add `--tour` to `--live-profile --full-hd` to turn through a full circle over 2.4 simulation seconds at each Explore stop, then on Old Union Way, in the brook woodland, inside the play area, along the Elms Park path and inside a court. The test writes `build/tour.csv`. The per-site rates exclude the jump into each location. The aggregate includes jumps, which can redraw both sunlight maps.
- Add `--map-tour` to `--live-profile --full-hd` to open the map, browse all sixteen destinations, confirm each trip, cancel a final selection and toggle a waypoint. It writes `build/map-tour.csv`. Use this separately from `--tour`, which measures direct jumps without a preview.
- Add `--verify-frame` to copy one warm-up frame (the Cuttle Brook preview during a map tour) to `build/live-frame.png`. This checks the 3D rendering before AppKit adds the HUD. The test also counts HUD draw calls. Leave this option off for routine profiling because it changes how Metal allocates the drawable.
- `build/live.csv` records callback start, CPU encoding duration, GPU execution time, presentation timestamp, frame interval and cumulative light-map redraws. A change in `sunlight_updates` identifies a frame that updated one or both static sunlight textures. Draw-to-presentation starts at the display callback, before drawable acquisition. It excludes time waiting for the callback, physical input and panel response. The test reports unavailable drawables or command buffers, skipped frames, pending callbacks and Metal errors.
- `acquire_ms` measures time from callback entry until just before reading controls, including drawable acquisition and render pass setup. `encode_ms` includes that wait. `sample_interval_ms` measures the time between input polls. `sample_to_present_ms` measures time from starting the input poll to the drawable’s reported presentation. Neither measurement includes the delay before the poll, device transport or panel response. A zero interval on the first frame means there is no previous sample.

Run `bash check_courses.sh` after building to exercise all five courses consecutively with the controller driver. It saves each course’s log and CSV separately. Run `python3 check_frames.py` after profiling both combat and the tour. It checks the raw timestamps against the recorded intervals and detects skipped, failed or out-of-order presentations. Pass specific CSV paths to compare saved runs. Both combat drivers write `build/live.csv`, so preserve that file before switching drivers.

### Short controller presses

The built-in tests use a writable Apple extended gamepad snapshot. They check a shot across two half steps, an early reload, a held trigger with delayed callbacks, a blocked muzzle and detaching the handlers with callbacks still queued. To test the complete input path from a snapshot through the simulation and live renderer, run the following commands.

```sh
app=build/Thame.app/Contents/MacOS/Thame
"$app" --live-profile --full-hd --controller-replay --tap-replay --course 5 --event-probe
python3 -B check_events.py
```

With `--tap-replay`, the test driver presses and releases the trigger after reading the controls. Every poll must see a released trigger. Only the GameController callback can carry a shot to the next poll. The run checks the number of taps against the number of shots and requires a clear with the minimum shot count. The probe messages measure main-queue responsiveness separately from these taps.

The M4 tap tests at 1920 × 1080 cleared High Street in six taps and six shots with 60 shield remaining, and Business Park in 20 taps and 20 shots with 40 shield remaining. The renderer presented all 880 and 1,506 frames at 52.35 and 52.46 fps respectively. Six and seven intervals exceeded 25 ms. These are software snapshots. Wireless delivery, physical trigger sensitivity and display response remain untested.

### Input delivery during drawable waits

[Game.swift](Game.swift) requests a drawable on a serial queue. When the display server still owns both textures, AppKit can process mouse movement, buttons and keys during the wait. There is at most one outstanding request. Additional display ticks during that request are counted in live profiles. A resize that changes the backing dimensions discards the old request, and shutdown suppresses late rendering. The main thread still samples controls, advances play, encodes the frame and presents it with the HUD.

To compare the two paths, run each pair of commands from the repository root after building. Save both CSV files together if you want to keep a run. Another live test can overwrite the frame trace.

```sh
app=build/Thame.app/Contents/MacOS/Thame
"$app" --live-profile --full-hd --controller-replay --course 5 --event-probe --inline-wait
python3 -B check_events.py
"$app" --live-profile --full-hd --controller-replay --course 5 --event-probe
python3 -B check_events.py
```

Both switches only affect live profiling. `--inline-wait` restores the former main-thread wait. `--event-probe` sends timestamped messages to the main queue every 4 ms and records receipt times in `build/events.csv`. The probe does not inject controls. The reported delay to display estimates when an event could first influence a frame. It includes the time to receive the message, reach the next poll and display that frame. It excludes device latency, AppKit event coalescing, simulation ticks required by a particular action and panel response. A physical mouse or gamepad can behave differently.

[check_events.py](check_events.py) first audits every presentation using [check_frames.py](check_frames.py). It then finds the earliest poll after each message was sent and the first one after receipt. A message misses a poll when those indices differ. It also checks the delivery rate, timestamps and receiving frame indices. Pass the matching frame and event CSV paths in that order to check a saved run.

Two 1080p Business Park pairs on the M4 ran in opposite orders. The first pair used the initial implementation. The repeat added a resize guard and a count of busy display ticks. Every submitted frame was presented in these four runs.

| Run | Missed poll | Delay to poll, p95 | Delay to display, median / p95 | Display intervals over 25 ms |
|---|---:|---:|---:|---:|
| Main thread 1 | 551 / 7,030 | 24.83 ms | 62.32 / 81.18 ms | 9 |
| Serial queue 1 | 16 / 7,044 | 18.10 ms | 65.27 / 73.81 ms | 4 |
| Serial queue 2 | 20 / 7,030 | 18.10 ms | 46.28 / 54.84 ms | 3 |
| Main thread 2 | 332 / 7,030 | 18.99 ms | 62.17 / 73.73 ms | 4 |

Of the messages sent during drawable setup lasting at least 5 ms, all 779 missed the next poll on the main thread. The serial queue missed 35 of 11,055 during those waits. Across all messages the missed share fell from 6.28% to 0.26%. The main benefit is more consistent input delivery. Median GPU completion to display varied from 29.58 to 48.57 ms between the serial queue runs, so the shorter median delay to display on the second run is unreliable as a prediction.

A separate High Street repeat with the probe hit a 220.63 ms GPU stall at 10.46 s and skipped two presentations. The frame audit rejected it. Forcing a Core Animation flush after painting the HUD in an experimental build also skipped two presentations during a 211.89 ms GPU stall. That change was discarded. These stalls remain unresolved.

With the probe off, the 1080p controller replays before the native resize fix cleared 41 drones in 72 shots and presented all 7,081 submitted frames at 52.31–52.64 fps. Across the five courses, median sampling to presentation was 36.70 ms. There were 21 intervals over 25 ms with a 56.92 ms maximum. The 16-stop tour presented 2,020 frames at 52.39 fps, including six arrivals over 25 ms. All eleven map confirmations took 18.97 ms from the preceding presentation. These tests used a simulated gamepad on one M4 Mac.

### Frames awaiting presentation

The frame audit counts earlier recorded frames whose presentation timestamps are still in the future at each input poll. It excludes polls before the first measured presentation, since warm-up submissions are outside the trace. This counts images awaiting display, including any held by the compositor. It does not measure the number of Metal textures or GPU jobs.

On the M4, two 1080p Business Park replays both took a median 8.48 ms from input sampling to GPU completion. In the first replay, two earlier images were still awaiting presentation at 1,467 of 1,473 eligible polls. The median time from GPU completion to presentation was 46.89 ms. In the repeat, one earlier image was pending at 1,478 of 1,479 polls and the median was 27.87 ms. The difference was close to one display interval. These observations locate the variation after GPU completion but do not identify its cause.

An experimental build waited for presentation callbacks before allowing more than two outstanding submissions. Three High Street trials achieved 51.68–52.22 fps and a median of 36.50–36.72 ms from sampling to presentation. Two uncapped trials achieved 52.16–52.40 fps and 36.67–36.68 ms. Neither control reproduced the longer queue. A one-submission limit dropped to 26.23 fps. The packaged game keeps the original scheduling policy.

### Recovery from sustained half-rate presentation

On one M4 display session the nominal refresh interval was 18.97 ms. The two-drawable layer began taking about 20.2 ms to return a texture. With presentation tied to the AppKit transaction, every second display callback found a request outstanding. The 1080p High Street run delivered all 447 frames at 26.35 fps, with 55.62 ms median sampling to presentation. The 16-stop tour and map test both ran at the same half rate. Simply remembering the last missed tick still yielded 26.35 fps twice. Using three textures in a shared transaction raised the rate but skipped presentations on two trials.

[Game.swift](Game.swift) now counts distinct drawable waits that span a display callback. After eight consecutive such waits, it switches to command-buffer presentation for the rest of that session. The layer retains two textures and display synchronisation. One prolonged stall counts once. A timely acquisition resets the streak. The built-in tests cover these cases and the one-way switch. Add `--shared-transaction` to a live profile to disable recovery for comparison. The switch runs between acquisitions. It does not synchronise the AppKit overlay to the same transaction as the Metal image, so the two layers can differ by a frame. The profiler verifies Metal presentation, HUD draw activity and the live preview image. It cannot independently verify the composite on the physical display.

| High Street trial at 1080p | Frames presented / submitted | Presented fps | Median sample to presentation | Intervals over 25 ms |
|---|---:|---:|---:|---:|
| Shared transaction, two textures | 447 / 447 | 26.35 | 55.62 ms | 446 |
| Shared transaction, repeat | 446 / 446 | 26.32 | 55.66 ms | 444 |
| Direct fallback, three textures | 868 / 868 | 52.10 | 74.58 ms | 6 |
| Direct fallback, three textures, event probe | 873 / 873 | 52.40 | 74.62 ms | 4 |
| Direct fallback, two textures, event probe | 869 / 869 | 52.16 | 36.71 ms | 6 |
| Direct fallback, two textures | 874 / 874 | 52.46 | 36.60 ms | 4 |
| Direct fallback, two textures, repeat | 871 / 871 | 52.28 | 36.65 ms | 7 |

The two-texture probe sent 4,160 main-queue messages. The median estimated time from sending to the first visible frame was 46.36 ms and the 95th percentile was 55.00 ms. The longest interval between presentations was 94.87 ms. These timings describe one display session. In earlier sessions the same shared transaction path already sustained about 52 fps.

In the packaged build all three fixed-size tests triggered direct presentation. High Street presented 871 of 871 frames at 52.28 fps, with a 36.76 ms median from sample to presentation. The 16-stop tour presented 1,988 of 1,988 at 51.54 fps, including a 151.79 ms interval while turning at the play area. The map test presented all 576 frames at 51.89 fps. All eleven travel confirmations took 18.97 ms and four browse actions took longer than 25 ms.

### Native rendering during a resize

The custom render loop converts the view bounds to backing pixels before acquiring a texture and checks them again when it returns. Automatic sizing previously left the 3D image at 1200 × 720 through 18 changes of the window dimensions on this Mac. The fixed 1080p profiling option still takes precedence.

Changing the Metal layer’s texture dimensions while old frames were waiting for display discarded both pending images at each step. An earlier run presented 831 of 867 submitted frames. The 36 missing images had already finished on the GPU. [Game.swift](Game.swift) now lets the compositor finish presenting those images before requesting the latest backing size. AppKit continues to process events during the wait. The last callback can start the deferred frame immediately. If a display stops returning callbacks, the next display tick after 125 ms can retire the old pool and ignore its late callbacks.

Run each checker before starting another profile, which overwrites the trace. Use the default window size on a display large enough for 1200 × 720 points. The profiles compare every submitted texture with the actual view backing. [check_resize.py](check_resize.py) independently verifies the size schedule and presentation times.

```sh
app=build/Thame.app/Contents/MacOS/Thame
"$app" --live-profile --controller-replay --resize-test --event-probe
python3 -B check_resize.py build/live.csv
python3 -B check_events.py build/live.csv build/events.csv
"$app" --live-profile --controller-replay --resize-sweep --event-probe
python3 -B check_resize.py --sweep build/live.csv
python3 -B check_events.py build/live.csv build/events.csv
```

The stepped test changes size every 28 submitted frames through four sizes. The sweep changes the requested dimensions on 120 successive display callbacks, twice shrinking to 900 × 570 points and returning to the starting size. Rendering can combine several requests into one update. The checker requires multiple intermediate frames on each of the four legs.

| High Street on M4, 1× display | Presented / submitted | Whole run fps | Texture size changes | Median / longest interval at a change |
|---|---:|---:|---:|---:|
| Stepped | 704 / 704 | 41.87 | 18 | 56.92 / 75.89 ms |
| Continuous | 768 / 768 | 45.88 | 37 | 56.92 / 75.89 ms |
| Fixed 1920 × 1080 | 871 / 871 | 52.22 | 0 | — |

The sweep itself took 2.28 seconds at 16.25 fps. The scene still judders during resizing. The stepped run included intermittent waits for a texture before switching to direct presentation. The fixed-size control stayed in the shared transaction, with a median 36.74 ms from sampling to presentation. These tests use programmatic window changes and a simulated gamepad. They do not measure physical dragging or a move between different display scales.

The same build presented all 2,014 frames in the 16-stop tour at 52.24 fps. Eight arrivals took longer than 25 ms, with a maximum of 94.87 ms. The map test presented all 576 frames at 50.59 fps and passed the preview image check. Each of the eleven confirmations took one 18.97 ms display interval.

### Camera motion between simulation ticks

At 52.7 Hz, a display frame spans about 2.28 simulation ticks. Showing only completed ticks makes a constant turn advance by two ticks on some frames and three on others. [Simulation.swift](Simulation.swift) now previews one movement step in a copy of the current run. It blends position, turn, zoom, sprint, foot motion and floor clearance by the remaining fraction. The preview checks the interpolated position and weapon clearance again. It can show an obstruction early. Only a completed step can clear a blocked weapon, spend ammunition, score a hit, play audio or change the challenge clock. The camera, hands, drone animation, HUD and shadows use the same pose. The mouse still contributes its measured deltas directly.

The build checks a constant pan at 52.7, 60, 90, 120, 144 and 240 Hz and tests half-tick firing, aim, movement and clearance at the bank. Run `bash motion.sh` after building to compare a 52.7 Hz turn at half speed in `build/Thame-Motion.mp4`. This silent split-screen capture uses the same scene, input and frame times on both sides at Town Hall, Phoenix Trail and Bell Lane. It isolates the camera change and excludes actual display timing. Use an installed ffmpeg or the imageio-ffmpeg environment prepared by `replay.sh`.

Run `build/geo/bin/python check_motion.py` with NumPy and the encoder available to check the exported pixels. The checker compares central strips in successive frames and searches for the integer horizontal displacement with the smallest mean absolute brightness difference. Across 131 transitions at each location, the new camera produced a consistent 11 px shift to the nearest pixel. The fixed-step side showed standard deviations of 1.99, 2.12 and 2.19 px respectively. This test measures central motion under steady input at the configured field of view.

For live measurements, run the 1080p tour and `python3 check_frames.py build/tour.csv`. The CSV includes the fixed-step yaw, SceneKit camera yaw, site, GPU end and presentation notification time. The checker compares both angles with the commanded turn of 150° per second at each sampling interval and again at each presentation interval. It excludes jumps between sites. The latter comparison includes real frame pacing variation. Sites are numbered from zero in tour order. Combat uses −1 and has no constant turn requirement.

On the M4, all 2,032 frames in the 16-site test presented at 52.70 fps with no interval over 25 ms. Across 2,016 within-site steps, the RMS angular error relative to sampling fell from 0.56024° to 0.00001°. Against the presentation clock, it fell from 0.56188° to 0.06357°. Both columns come from the same run. The worst camera step still missed by 2.80° when the first two samples were 37.64 ms apart and presented 18.97 ms apart. Median sample to presentation was 55.63 ms, with 6.22 ms from sampling to GPU completion and 49.43 ms from GPU completion to presentation. The callback arrived another 0.32 ms later. These stages are separate medians.

The five 1080p controller snapshot courses cleared 41 drones in 72 shots. All 7,091 frames presented, with 11 intervals over 25 ms and a 37.95 ms maximum. Per-course rates were 52.58–52.65 fps and median sample-to-presentation times were 55.60–55.61 ms. No physical gamepad was connected.

A High Street trial with direct Metal presentation and display sync disabled reduced median sampling to presentation to 13.58 ms but ran at 47.17 fps with 242 intervals over 25 ms. Waiting 6 ms after acquiring a drawable with direct synchronized presentation gave 48.36 ms and 79 intervals over 25 ms. Deferring acquisition in the shared transaction also caused missing presentations. Those experimental modes were removed. The game starts with the synchronized HUD transaction and can switch to the fallback described above. Input latency remains variable.

### Live destination previews

Stops 12–16 look towards the memorial in Pearce Gardens, the street frontage of The Thatch, the entrance to Greyhound Walk, the garages at Ireton Court and the railings by Southern Road Recreation Ground. The image audit compares these previews with their arrival views and checks the waypoint dots in `build/map-marked.png` and the walking arrow in `build/waypoint.png`. The simulation checks bearings, arrival, travel and pin and row selection at four window sizes. The live map test calls the same actions as the mouse handler. It does not test physical devices or system cursor capture.

The map uses the same camera and renderer as play. Selecting a destination positions a copy of the Explore state there, with the player’s actual position, orientation and elapsed time preserved. Metal renders into the preview rectangle. AppKit draws the map around that opening. A separate AppKit layer holds buildings, greens, streets, water, the playable perimeter and fixed text at the current window size. Browsing updates the markers, destination list and Metal preview without repainting the base layer. The map follows the surveyed Cuttle Brook bends. Labels move away from the player arrow and show a line back to the stop.

Before adding Ireton Court, the 1080p map test on the M4 presented all 720 frames at 52.56 fps. Two display intervals exceeded 25 ms, including one when browsing. All 14 travel confirmations and both waypoint changes took one 18.97 ms display interval each. The 19-location camera tour presented all 2,408 frames at 52.60 fps, with five intervals over 25 ms. These timings describe the attached display and automated runs.

For a map check, run the following commands after building. The last command requires the local terrain tools environment. Compare `build/map.png`, `build/map-brook.png`, `build/map-compact.png` and `build/map-centre.png`. The two compact captures use the minimum 800 × 540 window size.

```sh
app=build/Thame.app/Contents/MacOS/Thame
"$app" --test --render
"$app" --live-profile --full-hd --map-tour --verify-overlay
build/geo/bin/python -B check_map.py --overlay
```

The test drives the normal map actions directly. It checks the player and camera positions while browsing, on arrival and after cancellation. It records every frame, including the first time the map opens. Each of the 16 visits takes 48 frames. The map opens on frame 5, changes selection on frame 12 and confirms or cancels on frame 28. The last visit also sets and removes a waypoint on frames 36 and 45. The first visit also moves back up on frame 18. The image check reads the live 1080p Metal attachment, checks the preview bounds and compares the brook with two independently rendered map captures. With `--verify-overlay`, the fourth visit also captures both AppKit layers in `build/map-overlay.png`. The app combines them with the Metal frame in `build/map-composite.png` after profiling. The audit checks the preview opening, the player arrow at the museum, all 15 list rows, the Cuttle Brook highlight and the visible preview. These images show the app’s layers before desktop composition. Use `--verify-frame` and omit `--overlay` from the Python command for timing runs to avoid reading the layers during the tour.

Three fresh 1080p launches per version on the M4 used the same map actions and timing harness with frame capture off. The baseline was `22a20ad` with that harness added. The new build prepares the base image during setup, outside the measured frames. Each version presented all 1,728 submitted frames. The table counts display intervals longer than 25 ms.

| Action | Previous map | Live preview |
|---|---:|---:|
| Open map | 35 of 36 | 2 of 36 |
| Change selection | 36 of 39 | 12 of 39 |
| Confirm travel | 13 of 33 | 0 of 33 |
| Cancel | 0 of 3 | 0 of 3 |
| Whole run | 84 of 1,725 | 14 of 1,725 |

All 33 confirmations reused the preview’s two sunlight maps. Each confirmation frame arrived 18.97 ms after the preceding frame. This measures presentation spacing, not button latency. Selection can still stall. The worst gap increased from 113.84 ms opening the old map to 151.79 ms while previewing Cornmarket and Bell Lane on the first new run. Confirming immediately before a preview renders can still require a full redraw. Direct jumps without a map retain the earlier rendering path.

#### Separate map layer on the M4

In a later 1080p comparison with `--verify-frame`, three launches of `d05ac50` had 25 presentation gaps over 25 ms in 1,725 intervals. The separate layer had 12 in 1,725, then 17 in 1,722 on a repeat. Slow map openings fell from 15 of 36 to 5 of 36 and 4 of 36 respectively. All 72 exits with the separate layer stayed under 25 ms.

The second repeat launch **failed** the strict presentation audit. Frame 348 selected Cornmarket and updated both sunlight maps. Its GPU time was 215 ms. Frames 348–350 were never displayed and the next presentation came 284.61 ms after frame 347. The worst gaps in the baseline and initial comparison were 37.95 and 56.92 ms. Opening the map was smoother in these samples, but a destination change can still interrupt play. The profiler now labels undisplayed actions and measures the next interval from the preceding displayed frame, matching the CSV.

### Reflection textures on Apple silicon

When Xcode provides `textureconverter`, [build.sh](build.sh) also packages the four reflection atlases as sRGB ASTC 4 × 4 textures in KTX files. The first conversion takes extra time and adds about 130 MiB to the app. Later builds reuse those files until the corresponding JPEG or build script changes. The original JPEGs remain in the bundle for Macs without ASTC support and as a fallback if a compressed texture fails to load. Rebuilding with no converter removes stale KTX files from the app. The JPEG sources and the bake commands are unchanged.

[ReflectionAtlas.swift](ReflectionAtlas.swift) loads the same number of texels across each image at full resolution. The shaders explicitly clamp the mip level to 2 for windows, shopfronts and water and 3 for cars, so the compressed files store three or four levels respectively. The 96 × 96 and 256 × 256 source tiles are multiples of a 4 × 4 block even at level 2, as are 128 × 128 vehicle faces at level 3. This keeps block boundaries aligned with the individual camera views.

To compare both encodings after a build on Apple silicon, run the following from the repository root.

```sh
swiftc -O check_atlases.swift -o build/check-atlases
build/check-atlases
build/Thame.app/Contents/MacOS/Thame --test --render
for name in windows water cars; do build/geo/bin/python -B "check_$name.py"; done
```

On the M4, [check_atlases.swift](check_atlases.swift) read every texel at all 13 sampled levels across the four pairs. It decoded sRGB to linear RGB with Metal and compared against the JPEGs with Metal-generated mipmaps. The largest per-level channel mean absolute error was 0.00990 on a 0–1 scale. The largest per-level RGB root mean square error was 0.01536. The Metal allocations fell from 561,872,896 to 140,099,584 bytes. This figure covers the four textures only.

The render checks passed for the shopfronts, window parallax, car glass and moving water. Across 34 fixed views compared with `3f7f4d5`, the largest whole-image mean absolute difference was 0.261 on a 0–255 scale for the empty shop. Individual channels changed by up to 26 levels on the rear hatchback view. The window’s reflected blue minus red correlation against the source captures measured 0.948, 0.816 and 0.886 at the three camera positions. Compression is lossy.

For a matched live test, two signed bundles used the same executable. One omitted all four KTX files. Six launches used `/usr/bin/time -l` with `--live-profile --full-hd --map-tour --verify-frame` in JPEG, ASTC, ASTC, JPEG, JPEG, ASTC order. All six passed `check_map.py`.

| M4, three tours per encoding | JPEG fallback | ASTC |
|---|---:|---:|
| Peak process footprint, decimal GB | 2.625, 2.795, 2.801 | 2.378, 2.377, 2.401 |
| Displayed frames | 1,728 / 1,728 | 1,728 / 1,728 |
| Gaps above 25 ms | 13 / 1,725 | 8 / 1,725 |
| Selection gaps above 25 ms | 8 / 39 | 3 / 39 |
| Longest gap | 56.92 ms | 56.92 ms |

All six Cornmarket selections took one 18.97 ms display interval. Three earlier ASTC trials saw ten gaps over 25 ms and a maximum of 75.89 ms. The reduced memory requirement is repeatable here. Neither encoding reproduced the 285 ms gap, so its cause remains uncertain.

### Texture memory and fast travel after the town-centre window update

[Ground.swift](Ground.swift) keeps only the two slope channels that the surface shaders sample. On unified-memory devices the loader requests shared storage for normal maps. When the source is shared RGBA8 or BGRA8, each of the 12 mip levels is copied to RG8. Other formats and devices keep the source texture. On the M4, Metal reported 180,486,144 bytes for the eight original textures and 90,963,968 bytes for their replacements. Each input is released after conversion. The source JPEGs, resolution and colour maps are unchanged.

The build test reads back every packed level and checks both channels against the corresponding source bytes. To compare captures after a renderer change, save the old PNGs before running the new build with `--test --render`. Run `build/geo/bin/python check_mesh_views.py --surfaces path/to/old/captures`. Against commit `4649049`, two pixels changed by one level across 21,233,862 pixels in 27 views. Both were in the bank view.

On supported Macs, the queue's Metal residency set in that build included 16 surface textures, both sunlight projections and the residential reflection atlas alongside the static geometry. The M4 reported 12,350 allocations totalling 1,122,140,160 bytes in this set. This figure covers the registered resources only. Peak process footprint on two fresh launches including startup was 2.37 and 2.35 GB.

Three 16-stop, 1080p M4 tours per build gave the following results. Each trip includes a 360° turn. The Cuttle Brook column includes both arrival and the turn. All submitted frames reached the display on these six tours.

| Build | Presented frames | FPS range | Intervals over 25 ms | Arrivals over 25 ms | Longest Cuttle Brook interval per run |
|---|---:|---:|---:|---:|---|
| 4649049 | 6,046 | 52.11–52.32 | 36 | 25 of 45 | 132.82, 75.89, 113.84 ms |
| Packed slopes and expanded residency | 6,057 | 52.26–52.32 | 33 | 25 of 45 | 18.97, 18.97, 75.89 ms |

Travel stalls persist. The largest revised gap was 113.84 ms at Cornmarket. The M4 presentation queue also varied between sessions. These short runs establish memory savings and show the range of stalls, but cannot attribute timing changes to a specific allocation. Trials with private GPU storage and shared heaps each skipped two presentations and were reverted. Preparing the entire scene before play also failed to remove the stalls.

`python3 check_frames.py build/tour.csv` checks the stop sequence, distinguishes the arrival from the subsequent rotation and breaks down the longest gap over 25 ms at each stop. The display interval equals the sample interval plus the change in sample-to-GPU-completion latency plus the change in GPU-completion-to-display latency. A negative change means the current frame spent less time in that phase than the preceding frame. GPU completion includes the wait for submitted work, so it cannot identify a shader or resource as the cause.

The two 1080p live combat replays used simulated gamepad input. High Street cleared six drones in six shots at 52.28 fps. Museum Run cleared eight in 15 shots at 52.53 fps. All 2,380 frames presented, 12 intervals exceeded 25 ms and the longest was 37.95 ms. Median sampling to presentation was 55.62 and 55.63 ms respectively.

### Static geometry and fast travel before the turf update

[StaticMesh.swift](StaticMesh.swift) stores 7,145,941 vertices for 9,445,809 triangle corners, including alternate tree meshes. The 44-byte vertex keeps all 11 original Float32 components. Adjacent triangles share corners only if position, normal, colour and texture coordinates match. The colour buffers and 16- or 32-bit indices total 334,892,234 bytes. The original source array alone used 604,531,776 bytes. The app releases temporary construction data as each batch finishes. The sunlight passes reuse the vertices. Separate index lists omit paving and group dense shadow casters by location.

On supported Apple GPUs running macOS 15 or newer, the live command queue uses a [Metal residency set](https://developer.apple.com/documentation/metal/simplifying-gpu-resource-management-with-residency-sets) for static buffers. The M4 reported 12,025 allocations totalling 371.7 MB, including the additional shadow indices and allocation overhead. Other devices use Metal's ordinary resource management. The minimum runtime remains macOS 14. Building requires an SDK with the residency APIs.

The build test reconstructs every indexed corner from Metal memory and compares all attributes with the input. Sixteen fixed camera views were compared with the previous build. The mean absolute channel difference was below 0.001 on the 0–255 scale for each image. Ten pixels across all views changed by more than six levels in any channel. The largest difference was 16. Foliage shadow coordinates now make a round trip through local coordinates.

To repeat the comparison, save the previous build’s `--test --render` PNG files in a separate directory before rendering the new build. Run `build/geo/bin/python check_mesh_views.py path/to/saved/images`. It compares the new files under `build/` against that directory. Use matching hardware, resolution and game content for this check. Deliberate art changes require visual review.

Use `/usr/bin/time -l build/Thame.app/Contents/MacOS/Thame --live-profile --full-hd --tour` to measure a fresh process. Peak footprint includes startup. The earlier 14-site sweep measured presentation after warm-up. On this M4 with a roughly 53 Hz display, each of the 13 jumps coincided with a sunlight refresh. The frame checker separates those intervals from frames that reuse static sunlight. This grouping shows timing, without isolating the cost of the shadow pass.

| Build | Peak footprint | FPS | GPU median | Median jump interval | Worst jump interval | All intervals over 25 ms |
|---|---:|---:|---:|---:|---:|---:|
| Previous, 46915ea | 3.84 GB | 50.27 | 4.75 ms | 56.92 ms | 132.82 ms | 47 |
| Indexed meshes | 2.21 GB | 52.08 | 3.39 ms | 37.95 ms | 94.87 ms | 13 |
| Shared shadow buffers and materials, first run | 1.83 GB | 52.29 | 3.38 ms | 18.97 ms | 132.82 ms | 9 |
| Shared shadow buffers and materials, repeat | 1.98 GB | 52.17 | 3.42 ms | 37.95 ms | 132.82 ms | 10 |
| With residency, first run | 1.98 GB | 52.47 | 3.42 ms | 18.97 ms | 75.89 ms | 5 |
| With residency, repeat | 1.97 GB | 51.94 | 3.47 ms | 18.97 ms | 94.87 ms | 10 |

Both final tours entered Chinnor Road and Lea Park in 18.97 ms each. All 3,529 submitted frames were presented. The repeat still had a 132.82 ms interval while turning in the games area. Short runs on one machine cannot rule out intermittent stalls.

The five live controller replays completed all 41 drone encounters with 72 hits in 72 shots. All 7,058 submitted frames reached the display, with zero missing callbacks or Metal errors. The High Street run had a 170.76 ms interval at simulation time 10.84 s despite reusing both sunlight maps. That frame reported 148.89 ms of GPU time. The cause remains unresolved.

| Course | Frames | FPS | Sample to presentation, median / p95 | Intervals over 25 ms |
|---|---:|---:|---:|---:|
| High Street | 865 | 51.98 | 36.69 / 36.88 ms | 5 |
| Chinnor Road | 1,432 | 52.41 | 36.71 / 36.91 ms | 7 |
| Museum Run | 1,505 | 52.36 | 36.69 / 36.89 ms | 8 |
| Lea Park | 1,781 | 52.53 | 36.72 / 36.92 ms | 6 |
| Business Park | 1,475 | 52.42 | 36.74 / 36.91 ms | 4 |

### Earlier street material performance on Apple M4

The 1080p High Street controller replay presented all 869 frames at 52.22 fps on the approximately 53 Hz display. It finished with six hits from six shots and 60 shield. Median time from sampling to presentation was 36.72 ms, p95 was 36.89 ms and eight presentation intervals exceeded 25 ms.

The first tour of the revised shopfronts presented 1,691 of 1,695 frames. On entry to Lea Park the GPU reported 541 ms on frame 1,238 and four consecutive presentations were skipped. The gap between displayed frames was 1,176 ms. The frame audit caught this failure. A repeat on the same build presented all 1,691 frames at 50.18 fps with 53 intervals over 25 ms. Entry to Lea Park took 75.89 ms and entry to Chinnor Road took 170.76 ms. Neither run reported Metal errors. Travel hitches remain unresolved. These tests use scripted inputs and include jumps between distant views.

### Earlier five-course live test

On the Apple M4 with the approximately 53 Hz display, the 1080p gamepad driver finished all five courses without missing a shot. The five runs presented all 7,047 submitted frames, with zero missing callbacks or Metal errors. One run per course gives a snapshot of performance. The controller had access to target coordinates and no physical controller was connected.

| Course | Frames | FPS | Sample to presentation, median / p95 | Intervals over 25 ms |
|---|---:|---:|---:|---:|
| High Street | 874 | 52.34 | 36.67 / 36.91 ms | 6 |
| Chinnor Road | 1,431 | 52.48 | 36.68 / 36.91 ms | 6 |
| Museum Run | 1,506 | 52.39 | 36.67 / 36.91 ms | 9 |
| Lea Park | 1,771 | 52.29 | 36.71 / 36.91 ms | 13 |
| Business Park | 1,465 | 52.17 | 55.50 / 55.88 ms | 14 |

The profiler warms up in Cornmarket before moving to the selected starting point on frame zero. The first Chinnor Road frame took 155.03 ms from sampling to presentation. This includes first use of scenery after the jump. The higher sustained latency at Business Park and occasional long frames warrant further investigation. In interactive play the player can view a course before starting its timer.

### Earlier display comparisons

The presentation settings were compared on the same Apple M4 with a roughly 53 Hz display. At 1920 × 1080 the original scripted challenge measured 30.92 ms median from control sampling to presentation with two drawables, 50.16 ms with three, and 56.72 ms using a Metal display link configured for one frame. These short runs include window compositor latency. A separate pair of controller snapshot runs compared two drawables with asynchronous presentation and shared HUD transactions. Median times were 31.42 and 31.38 ms respectively, with nine and four intervals over 25 ms. The latter is the current setting. Single-run differences can vary with display timing and system load.

The residential build presented every submitted drawable in both 1080p runs with no Metal errors. The controller snapshot finished with six drones, six shots and 60 shield.

| Live test | Frames | FPS | Sample to presentation, median / p95 | Intervals over 25 ms |
|---|---:|---:|---:|---:|
| Controller snapshot combat | 875 | 52.58 | 36.79 / 36.93 ms | 2 |
| Explore tour | 1,775 | 52.62 | 36.76 / 36.94 ms | 3 |

Both Chinnor Road and Lea Park sustained 52.70 fps during their sweeps. Entering each view took 18.97 ms between presentations. Across the tour the longest observed delay from sampling to presentation was 59.11 ms. The longest interval between input polls was 41.31 ms.

The housing material uses a Metal texture uploaded with its mip chain during level loading. With deferred image loading, frame 134 during the turn near St Mary’s took 113.84 ms between presentations on the first run and 37.95 ms on the repeat. Preparing the material alone or rendering a small offscreen view still left a hitch. With direct texture upload, that interval was 18.97 ms in both final runs. These are short observations on one Mac. The benchmark excludes startup.

The current 16-view tour rotates in place and jumps between stops. It does not cover every walking route. No physical gamepad was connected. These measurements do not establish hardware input latency or sustained 60 fps.

## Geography and provenance

[town.json](town.json) is a derived database © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright), available under [ODbL 1.0](https://opendatacommons.org/licenses/odbl/1-0/). The app bundles the same database. To regenerate from a fresh extract, save [the source bounding box](https://api.openstreetmap.org/api/0.6/map?bbox=-1.017,51.733,-0.947,51.767) as thame.osm and run `python3 map.py`. Changing OSM way IDs can require updating the boundary chain. The checked-in data allows offline builds.

Local metres run east and south from the mean of the six Town Hall footprint vertices. The playable area covers approximately 3.55 km². The cyan boundary follows the Western Bypass, Tythrop Way, Howland Road and Wenman Road centrelines, including town-facing roundabout arcs. [Figure 12 of the town design code](https://www.thametowncouncil.gov.uk/wp-content/uploads/2024/05/8c.-Thame-Detailed-Design-Codes-LR-Publication-06032023.pdf#page=35) and the street network show that the bypass does not form a complete loop. The dashed orange southwest section is a gameplay choice. It uses Thame Park Road, Jane Morbey Road, the verge and track toward Windmill Road, Phoenix Trail, the playing field edge and Rycote Lane. The largest permitted join between these features is 45 m. This leaves Henry Blyth Gardens and Massey Road outside play. Scenery can extend beyond the player boundary.

The [Historic England listing](https://historicengland.org.uk/listing/the-list/list-entry/1368763) informed the Town Hall's brickwork, mullions and clock turret. Dimensions above the footprint, the placement of details and the treatment of the rear are approximations. Most other buildings use procedural façades and fitted roof planes. Footprint coverage is incomplete. Roads have estimated widths and markings. The central paving is approximate. The app bundles generic road, vegetation and building material scans. Thame street photographs and aerial images are reference material only.

### Brickwork and painted render

The app includes unmodified 2K diffuse and DirectX normal maps from Poly Haven under [CC0](https://polyhaven.com/license). [Red Bricks 04](https://polyhaven.com/a/red_bricks_04) by Rob Tuytel supplies weathered brick for landmarks including the Town Hall and bank. [Brick Wall 09](https://polyhaven.com/a/brick_wall_09), processed by Rob Tuytel and Matterfield, supplies residential brick. [White Stucco](https://polyhaven.com/a/white_stucco) by Amal Kumar supplies painted render, including No. 24 High Street.

The shader projects each scan along the wall and up the façade. The two brick repeats span 42 and 30 courses respectively at an estimated 78 mm per course. Shallow relief catches the sun, with darker staining near the foot of the wall. The fine detail fades between 29 and 72 m. Material choices follow the model’s colour palette. Brick bonds, mortar, weathering and colours are illustrative. Some shaded brick still looks more saturated than in the street photographs.

Run `build/geo/bin/python check_walls.py` after `--test --render`. Each camera pair moves sideways by about 4 cm at a distance of 1.1 m from the wall. The test checks that surface detail shifts by 32 pixels at the Town Hall, a Chinnor Road house and No. 24. It also checks local contrast so a flat colour cannot pass.

With these finishes and the rebuilt window reflections, one 1080p run on the M4 with 2× MSAA presented all 2,032 frames on the 16-stop tour at 52.70 fps. The 95th percentile GPU time was 6.24 ms. A separate Museum Run using simulated gamepad input cleared eight drones in 15 shots and presented all 1,514 frames at 52.64 fps. Two display intervals exceeded 25 ms, with a maximum of 37.95 ms. Median input sampling to presentation was 55.60 ms during combat. These measurements cover this display and session only.

## Elevation and building coverage

[survey.json](survey.json), [woodland.json](woodland.json), [trail.json](trail.json), [homes.json](homes.json), [gardens.json](gardens.json) and [roofs.json](roofs.json) are packaged alongside town.json. Run `bash fetch-survey.sh` to refresh them using Python 3 and the public source services. A normal build needs no Python packages or network. Source editions can change, so the checked-in JSON is the reproducible game input.

- The [Environment Agency ground model](https://www.data.gov.uk/dataset/01b3ee39-da3f-47b6-83da-dc98e73a461f/lidar-composite-dtm-2022-1m) and [surface model](https://www.data.gov.uk/dataset/cf3f1137-c12b-44a1-a835-e80fe4a60b92/lidar-composite-dsm-2022-1m) are 2022 one-metre composites. © Environment Agency copyright and/or database right 2022. All rights reserved.
- [OS OpenMap Local](https://api.os.uk/downloads/v1/products/OpenMapLocal) grid SP, October 2026 edition. Contains Ordnance Survey data © Crown copyright and database right 2026. See the [Open Government Licence](https://www.nationalarchives.gov.uk/doc/open-government-licence/version/3/).
- [OS Open UPRN](https://api.os.uk/downloads/v1/products/OpenUPRN/downloads), December 2026 CSV edition. Contains Ordnance Survey data © Crown copyright and database right 2026. See the [feature specification](https://docs.os.uk/os-downloads/products/addresses-and-names-portfolio/os-open-uprn/os-open-uprn-technical-specification/feature-type/os-open-uprn) and [Open Government Licence](https://www.nationalarchives.gov.uk/doc/open-government-licence/version/3/).
- The combined database includes © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright) and is available under [ODbL 1.0](https://opendatacommons.org/licenses/odbl/1-0/).

The processor transforms the game grid to British National Grid, smooths ground samples with a 4 m Gaussian filter and stores centimetres above Ordnance Datum on a 10 m grid. Terrain, streets, player and drones share triangle interpolation. The grid spans 60.72–80.26 m, with an origin at 71.45 m. Projection, filtering and differing survey dates introduce error.

1,373 supplemental footprints passed overlap and roof checks, bringing the source data to 2,554 footprints. OS outlines can represent groups of buildings. The initial height estimates use the 20th and 93rd percentiles of interior surface height above ground, with limits to reject outliers. There are initial estimates for 981 original footprints, including the Town Hall which retains custom vertical geometry. The turret was moved to the northwestern end based on the observed high point. Collision covers building footprints, the ground, selected street props and trunks of trees at least 6 m tall. Tree crowns and most decorative roof details are visual only. The new terrace chimney meshes also take part in impact tests.

### Housing and street-facing roofs

Choose **10 Chinnor Road** or **11 Lea Park** in Explore to visit the new residential streets.

[homes.py](homes.py) estimates 2,211 house bays on 1,251 straight frontages. It uses only address points inside a single building polygon, merges coincident locations and rejects clusters inconsistent with a row of houses. It selects a wall with a clear line to a nearby road, then adjusts even bay divisions towards the projected address positions. Some homes share points, some buildings have multiple addresses and some unclassified buildings may have other uses. The points do not identify doorways. Roof shape, relative height and street position inform the rendering. Storey count, window arrangement, entrance positions, joinery, chimney spacing and garden layouts are estimates.

Run `build/geo/bin/python check_homes.py` to validate all 1,854 approaches longer than 1.8 m against the packaged geometry. Each lies inside the playable boundary and ends half a nominal road width from a centreline along its approach direction. Of these, 410 are wider paved drives on selected deep plots. The paving strips avoid mapped buildings but do not establish the presence of a driveway or check every tree, hedge or prop. Doors are closed scenery. The collision tests check the wall and a chimney on Chinnor Road. Low garden planting, window trim and porches are decorative.

The [Thame design code, pages 62–67 and 72–73](https://www.thametowncouncil.gov.uk/wp-content/uploads/2024/05/8c.-Thame-Detailed-Design-Codes-LR-Publication-06032023.pdf#page=63) informed the white weatherboarding at Lea Park, darker weatherboarding in South Thame, the wider front gardens in Chiltern Vale and the brick terraces along Chinnor Road. Compare figures 58, 63–64, 66–68 and 78 with the walking-height renders in `build/lea-park.png`, `windmill.png`, `maple.png` and `chinnor.png`. Further details draw on [Chinnor Road brick surrounds and chimney pots](https://www.rightmove.co.uk/properties/173968220), [other Chinnor Road terraces](https://www.rightmove.co.uk/house-prices/ox9/chinnor-road.html) and [painted and brick façades on Queen’s Road](https://www.onthemarket.com/details/16741304/). These are street and district references. The individual properties have not been matched to the photographs. No photographs are packaged in the housing data.

[gardens.py](gardens.py) finds 5,001 likely low vegetation samples across 1,056 estimated front plots. It compares the Environment Agency’s 2022 first and last surface returns with the ground grid. Each 1 m sample has a height between 0.39 and 3.25 m, a gap greater than 19 cm between returns and at least one neighbour meeting both conditions. This helps exclude solid objects. Tree edges and mixed returns can still resemble shrubs. A cluster can describe a single plant. Where adjacent tops lie within 45 cm of each other and at least one sample has a relatively high lower return, 475 short connecting strips suggest continuous hedges. Each strip passes a separate clearance check. Where a tall sample has a large gap, the renderer raises the crown on forked stems. Branches, species, colours and crown widths are estimates. Planting does not establish property boundaries or block movement or shots.

Run `build/geo/bin/python gardens.py` after updating homes, streets or survey data. Run `build/geo/bin/python check_gardens.py` with the original three GeoTIFFs to verify the source pixels, heights and return gaps. The check requires the planting radii to stay inside the ring road and clear mapped buildings, road and footway surfaces, parking, tree bases and generated approaches by at least 5 cm. Add `--views` to check foliage coverage in the daylight renders. Compare `build/webster.png`, `coombe.png`, `maple-gardens.png` and `croft-gardens.png` after `--test --render` with the open lawns in `lea-park.png`.

With the garden layer on the M4 at 1920 × 1080, the 16-stop tour presented all 2,032 frames at 52.70 fps with no intervals over 25 ms. The simulated Lea Park controller run presented all 1,784 frames at 52.62 fps and cleared 10 drones in 19 shots. Three intervals exceeded 25 ms, with a maximum of 37.95 ms. The median time from input sampling to presentation was 36.63 ms. These measurements exclude physical controller and panel latency.

To rebuild just the housing data after preparing the survey environment, keep the same `thame.osm` extract, run `bash fetch-homes.sh` and then `build/geo/bin/python roofs.py`. The national ZIP download is about 621 MB. The script keeps a local subset of coordinate columns under `build/`. The game file contains frontage geometry, bay divisions, paving estimates and material classes keyed to building outlines. It omits address identifiers and the original point records.

### Southern Road Recreation Ground

Choose **Explore → Map → 16 Southern Road Rec** to arrive on Moreton Lane. Walk around either end of the short return rail to enter the field. The narrower southern opening is easiest to approach at walking speed, passing the north end of the return.

[Recreation.swift](Recreation.swift) uses six fence lines from the local OpenStreetMap extract, © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright) under ODbL 1.0. The 283.38 m total includes both short returns. Four backed seats, four litter bins and two dog waste bins use mapped positions. [map.py](map.py) preserves the grass surface on ways 1550141122–1550141126. These routes appear in green on the map and give grass footsteps across the field.

The [town council masterplanning report, figure 19 on page 35](https://www.thametowncouncil.gov.uk/wp-content/uploads/2023/06/Thame-Neighbourhood-Plan-MaSterplanninG-Report-March-2023-PDF.pdf#page=35) shows four dark rails, open grass and mature trees. Compare the field and the building beyond it in `build/rec-rail.png`. The viewpoint is approximate. Post spacing, rail heights, the continuation of the same style around the southern edge, bench orientation and furniture finishes are estimates. Four LiDAR crowns overlap the fence. Their centres stay fixed while the trunk bases lean in from 62 cm inside the field. The distant buildings and canopy shapes remain approximate. The [summer 2025 grass running track](https://www.thametowncouncil.gov.uk/2025/07/24/new-400m-grass-track-available-for-summer-running/) was seasonal and its exact line is unverified, so this scene shows unmarked grass.

The built-in tests walk both entrances in both directions with simulated analogue input, check four retained tree trunks, test the seat surfaces and trace shots through the spaces between rails. After rendering, run `build/geo/bin/python -B check_rec.py` for field and entrance image checks. With the original `thame.osm` available, this also compares fence endpoints, furniture and paths with the source coordinates.

On the M4 at 1920 × 1080 the map replay presented all 816 frames at 52.51 fps. All 16 travel confirmations took 18.97 ms each. The 21-location rotation test presented 2,650 frames at 52.39 fps. Southern Road Rec took 37.95 ms to enter, followed by 126 frames at 52.70 fps. Ten intervals across the tour exceeded 25 ms, with a 132.82 ms hitch on arrival at the Elms Park footway. The simulated controller replay cleared Business Park in 20 shots with 80 shield remaining. It presented 1,478 frames at 52.53 fps with five intervals over 25 ms. These are individual runs on the attached display.

### Residential garages and Ireton Court

[Garages.swift](Garages.swift) uses the 13 individual garage buildings and two garage rows tagged in the local OpenStreetMap extract, © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright) under ODbL 1.0. [garages.json](garages.json) is derived from the same footprint and survey data as the housing layer. In Explore, select **15 Ireton Court** to walk down the service lane. Compare `build/ireton.png`, `ireton-back.png` and `ireton-door.png`. The two rows follow [way 734238650](https://www.openstreetmap.org/way/734238650) and [way 734238651](https://www.openstreetmap.org/way/734238651). Their front walls measure 22.92 m and 27.95 m and face the mapped service road. The fitted flat roofs sit about 2.40 m and 2.54 m above the local building datums. Eight and ten closed bays are estimated from these lengths.

Six Maple Road garages have mapped capacity for two vehicles each. The model interprets each as a pair of doors. Other opening counts, door directions, rib patterns, locks, colours and drainage details are estimates. Figure 60 on [page 63 of the council design code](https://www.thametowncouncil.gov.uk/wp-content/uploads/2024/05/8c.-Thame-Detailed-Design-Codes-LR-Publication-06032023.pdf#page=63) informed the range of painted doors in Lea Park. It shows a different group of garages. Compare `build/maple-garage.png` and `build/brook-lane.png` for the other roof forms. Some garages may have changed use since mapping. The player cannot open the shutters.

After updating the town, survey, street and garden data, run `build/geo/bin/python garages.py` with the original `thame.osm`. The script clips the estimated paving to keep roads, pavements, buildings, tree bases and sampled planting clear. The resulting 379.59 m² is a modelling choice. It does not establish access rights or surveyed drive boundaries. The built-in tests check movement clearance, metal shot impacts at all 42 door centres, paving heights, footstep material and 101 positions along the Ireton Court lane. After rendering, run `build/geo/bin/python -B check_garages.py` to check the packaged geometry and images.

The garage image check uses local contrast because tree shade changes the absolute brightness of the locks. For a stronger comparison, render a separate copy of the game with the lock furniture omitted in `Garages.swift` (from the 0.108 m lock plate through the last 0.169 m handle highlight). Save those captures separately, then run `build/geo/bin/python -B check_garages.py --without-handles path/to/control` with the normal captures under `build/`. This checks that removing the hardware brightens at least one pixel by more than 15 levels within each projected 7 × 7 pixel patch. All 38 sampled projections passed with the revised crowns. The smallest peak change was 23 levels. Local contrast on its own can also detect panel seams.

The M4 full-HD map test visited all 15 stops and presented all 768 frames at 51.56 fps. Sixteen intervals exceeded 25 ms. All travel confirmations took 18.97 ms from the preceding presentation. The 20-location camera tour presented 2,526 frames at 52.41 fps with 11 intervals over 25 ms, peaking at 75.89 ms. At Ireton Court, the arrival and all subsequent frames took 18.97 ms each.

The automated Lea Park combat replay on Cromwell Avenue cleared ten drones in 19 shots with 60 shield remaining. The first run averaged 51.26 fps with 48 intervals above 25 ms. An earlier build without the garage layer gave 52.32 fps and 13 such intervals, followed by 52.35 fps and 11 on a repeat with garages. This course is elsewhere in Lea Park. The direct rendering test for the garage rows is the Ireton Court rotation.

### Residential, office and town-centre windows

[HouseWindows.swift](HouseWindows.swift) renders 5,881 residential panes, 260 office panes and 2,868 town-centre panes. The camera looks through each opening into an estimated room. The shader intersects the sightline with a shallow reveal, curtains or a blind, a light fitting and a room shell. A frame on the rear wall, the pendant and the curtain folds shift by different amounts as the player moves. The rooms and furnishings are fictional. They are confined to the window surface and cannot be entered. Close-up models of the timber frames, dividing bars, sloping header pattern and cream brick bands draw on the Chinnor Road photographs above. Roof courses now include the grey slate used along the terraces.

`Streetscape.jpg` stores three 96 × 96 views for each of 2,038 capture positions, totalling 6,114 images. The 1,251 residential views originate 0.52 m outside the wall and 2.67 m above ground. A further 736 views cover selected façades within 440 m of the Town Hall. The selection uses nearby named road centrelines, the wall orientation and space in front of the building. A winding road or narrow yard can produce a false match. Eight more positions cover the supermarket, pharmacy, former Co-op and angled returns of the projecting bays. Nine dedicated positions cover the Bell Lane group, including one for each face of the projecting bay. Two positions cover the Greyhound Inn and adjoining court. Three more face outward from Nos. 107–109 across High Street. Five cover the next two plots and the three faces of the angled bay at No. 112. The offices use two positions on each of twelve walls, with vertical blinds and strip lighting. The town-centre shader uses the individual opening height rounded to the nearest 5 cm. `Streetscape.json` records the building order. A normal build loads both offline and checks that order against the game. Regenerate them with `bash build.sh --bake-homes` after changing the town geometry or lighting. The capture omits moving subjects and uses plain glass to avoid recursive reflections. The shader estimates reflected depth at 19 m. Nearby objects can slide and a single capture position can miss differences along a long terrace. The detailed panes drop out beyond 100 m from their 48 m cell centre, leaving simple glass in the building mesh.

After `--test --render`, run `build/geo/bin/python check_windows.py` in the survey environment. The script checks the original housing order, the extended manifest and the contrast of all 763 town-centre and 24 office captures in three directions. The three `build/sash-*.png` renders move 1.30 m along a Chinnor Road terrace. The measured horizontal displacement places the frame 2.285 m away and the pendant 4.064 m away, against model values of 2.287 m and 4.062 m. The checker separately projects the appropriate street images onto the upper sash and compares blue minus red values with the final composite. Correlation ranged from 0.85 to 0.96. Substituting the next frontage in the atlas reduced the left view’s correlation to 0.51 and failed the test. Reusing the central image for every camera also failed the frame-position check. These checks cover one opening at three angles. They test the renderer, not the physical dimensions of a real room.

After the town-centre extension, two live 1080p M4 tours with 2× MSAA presented all 2,011 and 2,019 submitted frames at 52.11 and 52.32 fps. Both had 11 display intervals over 25 ms. Seven in each run coincided with sunlight redraws on travel. Cuttle Brook had the largest gap on each tour, 132.82 ms on arrival and 75.89 ms during the repeat turn. Peak memory footprint was 2.44 GB on both tours. These timings show a remaining travel hitch. They do not isolate its cause.

The live Museum Run using a gamepad snapshot cleared eight drones in 15 shots with 80 shield remaining. All 1,511 frames presented at 52.60 fps, with three intervals above 25 ms and a 37.95 ms maximum. Median sampling to presentation was 36.66 ms in this session. The separate 60 fps replay is an offline recording and cannot establish the live rate.

### Roof meshes

Run `build/geo/bin/python roofs.py` after regenerating the survey. The checked-in roof database is derived from the same OSM, OS and Environment Agency sources under the licences above. The generator fits planes to interior surface samples using robust regression. It compares offset gables, hipped roofs, paired ridges and flat roofs in the footprint’s principal directions. Triangles are clipped to each plane and the union of the projected faces must match the source footprint to within 0.001 m². The app checks total area and boundary length after loading.

The current data contains 1,633 gables, 495 flat roofs, 133 hips, 129 double ridges and 161 estimated gables where the fit was unreliable. Three landmark models are separate. The nine High Street infill blocks use approximate ridges. Low eaves on shopfronts are raised to allow for a first floor, reducing the corresponding roof rise. A large footprint can still combine buildings with different rooflines. The shot test uses the same fitted triangles and gable ends as the renderer.

For multi-bay frontages the fitter also tests a ridge parallel to the street wall. Median heights in metre-wide strips must indicate a crest with falling heights on both sides. A replacement must reduce mean absolute error on the fitting samples by more than 4.5 cm, with individual errors capped at 1.8 m. On the 169 changed roofs, median absolute error over 4,733 reserved samples fell from 0.46 m to 0.20 m and mean error from 1.07 m to 0.91 m. Outline offsets and low extensions still cause some large errors.

The fitter reserves every fifth raster sample in a staggered pattern. Across 67,633 reserved samples on 2,205 roofs with comparable data, the median absolute error fell from 0.75 m for the former central peak to 0.36 m for the new planes. Mean absolute error fell from 1.20 to 0.91 m. The 90th percentile is 2.69 m. This measures the fitted height above ground before storefront adjustments. It uses the same survey as the initial estimates, which used all interior pixels. It does not validate field dimensions, and adjacent roof pixels can be strongly correlated.

### Wenman Road

The [Thame Business Park brochure, pages 1–2](https://s3-eu-west-1.amazonaws.com/agents-society-assets-files/d7d811c9ef75e37b9bf9132fadb892da-thame-thame-park-business-centre-brochure.pdf) supplied an oblique aerial reference and unit layout. Explore stop 7 faces the row of blue loading doors from Bertie Road. The three office roofs use hipped profiles, and the newer blocks by Wenman Road use flat profiles. Industrial cladding, rooflights, glazing, shutters, unit divisions and paving are illustrative. Parking stripes and parked cars are arranged around the mapped service lanes. No reference photo is bundled.

#### Bertie Road offices

[Offices.swift](Offices.swift) replaces the three office outlines and roof meshes when loading the map. The original OpenStreetMap ways 220455260–262 extend into the eastern bank. Each replacement uses a four-plane fit to the 2022 Environment Agency surface model. The same geometry drives rendering, the map, movement and shots. The fit constrains the length between ridge ends to 13 m. Wall width, depth and the 70 cm eave projection are estimates from the roof extents and photographs. Ridge elevations for the three ranges from north to south are 83.565, 84.135 and 83.900 m ODN.

The [Unit 4 particulars, pages 1, 5 and 7](https://s3-eu-west-1.amazonaws.com/agents-society-assets-files/pdf/569447b6a5bde32b110ca7059a74b1f9.pdf) and [Unit 3 particulars, pages 1, 3 and 4](https://media.onthemarket.com/properties/16824317/1539757107/document-1.pdf) show the buff brickwork, burgundy frames, soldier courses, blue numbers, common entrances, forecourt lamp and planting. The northern range has four narrower entrances. Units 1–2 use the middle pair as a template. The sides, backs, lighting, paving, shrubs and furnishings are approximate. Temporary letting signs and tenant logos are omitted. The six canopy posts block movement, while shots pass through the gaps and hit the canopy overhead. The windows simulate depth. The offices have no playable interiors.

After rendering, run `build/geo/bin/python check_offices.py` with the survey rasters. The median absolute vertical residuals over 481, 480 and 472 surface samples are 1.2, 1.3 and 2.2 cm respectively. These are in-sample roof plane residuals. Absolute survey accuracy, the eave positions and the façade measurements have separate uncertainties. Compare `build/unit-4-photo.png` with the cover photograph rendered at 1,250 px wide and cropped to 1,224 × 716 at (13,13). The script locates the actual window groups and unit number in the game image. Across the ten complete window groups the median horizontal offset was 6 px and the maximum was 12 px. The number centre was 16.6 px from the reference. The canopy and parking stripes still differ in perspective. The same photograph informed the camera and modelling. Other playable views are in `build/unit-3.png`, `build/unit-6.png` and `build/start-5.png`.

A 1080p M4 test after the office rebuild presented all 2,032 frames of the 16-stop tour at 52.70 fps, with no displayed intervals above 25 ms. A simulated controller completed Business Park with 20 shots, nine drones cleared and 60 shield left. That run presented 1,481 frames at 52.67 fps with a single 37.95 ms interval. Median input sampling to presentation was 50.81 ms, compared with 36.68 ms on the tour. This measure includes the display queue and excludes physical controller latency. Timing varies between runs.

### Parked vehicles and the eastern service yard

[Vehicles.swift](Vehicles.swift) builds 90 parked cars. Ten occupy mapped High Street bays and six occupy charging bays at Southern Road. The remaining 74 use the illustrative parking layout at the business park. The cars share a 2.62 m wheelbase with three roof and grille profiles and two wheel designs. Their paint, fleet markings, dimensions and exact occupancy are fictional. Compare `build/parking.png`, `build/hatch-nose.png`, `build/projector.png`, `build/hatch-front.png`, `build/hatch-tail.png`, `build/hatch-side.png`, `build/alloy.png` and `build/start-5.png` after rendering.

[Parking.swift](Parking.swift) follows the 27 individually outlined bays in the local OpenStreetMap extract. Seven are in the [central High Street row](https://www.openstreetmap.org/way/95928373), eight in the [street-side row](https://www.openstreetmap.org/way/1038782281) and twelve at [Southern Road](https://www.openstreetmap.org/way/1559129772). The road generator bridges the roughly 40 cm gap between the estimated carriageway edge and the High Street lay-by. Compare `build/bays-west.png` and `build/bays-east.png`.

The [district council lists twelve charging points](https://www.southoxon.gov.uk/south-oxfordshire-district-council/parking/car-parks/car-parks-in-thame/southern-road-car-park-thame/) at Southern Road. The six dual cabinets use the [council’s Park & Charge photographs](https://www.southoxon.gov.uk/south-oxfordshire-district-council/parking/park-and-charge-ev-charging-sites-in-our-car-parks/) as equipment references from another site. Each pair faces opposite rows, centred between the nearest four mapped corners. Cabinet locations, numbers, protective posts and paint designs are estimates. The other spaces at Southern Road lack individual outlines in the extract. Inspect `build/bays-charge.png`, `build/bays-post.png` and `build/bays-plan.png`. The game checks the two service aisles and High Street approach for movement clearance and tests metal impacts on all six cabinets and twelve posts.

Each car rests on a plane fitted to its four wheel positions. [yard.py](yard.py) samples the one-metre Environment Agency ground model on a two-metre grid across a 90 × 170 m patch by the eastern embankment. The patch blends into the town mesh over eight metres. The coarser ground grid had spread the slope onto six parking bays. At the 33 car centres inside the patch with at least two metres of clearance from its edges, the 95th percentile absolute difference from the source fell from 57 cm to 1.8 cm. The largest difference fell from 67 cm to 2.2 cm. These figures measure agreement with the source used for reconstruction. The positions of the bays have no independent survey.

The body mesh follows the bonnet folds into the front wings. Wipers follow the curved glass, and each mirror has a rounded housing, a gasket and a recessed reflective surface. Paired projectors sit inside light guides that wrap onto the wings. The wheels have bevelled spokes, fixed calipers and recessed brake discs. The material shader uses wheel-local coordinates to shade sidewall ribs and the machined surface of the disc. The illustrated vehicles are original designs. They do not reproduce the cars present on a particular date.

For visibility and shot impacts, the game first checks the 20 m spatial index, then the horizontal distance to the shot segment, then individual triangles of the body, glazing, mirrors and wheels. Wipers, spokes, brake hardware, handles, lamp covers and plates have no separate collision. The player movement envelope still uses five overlapping circles per car. The build test checks both doors and wheel faces, the roof, bonnet, both mirrors, both lower bumper lips, movement exclusion and a clear ray under each car. The cars are stationary with opaque reflective glass and no interiors or damage simulation.

`Vehicles.jpg` stores six square 128-pixel views at each of the 90 positions in `Vehicles.json`. The capture hides the receiving car and draws neighbouring vehicles with matte surfaces. The material reflects the local scenery and sunlight with a separate response for paint, glass, metal and lamps. Reflected distance is an estimate. Moving actors are absent, and close details can slide. Normal offline builds use the checked-in captures. After changing the parking layout, rerun `bash build.sh --bake-cars` before the water and window captures. If rebuilding the terrain from source, run `build/geo/bin/python yard.py` after `survey.py`. After `--test --render`, run `build/geo/bin/python -B check_cars.py` with the terrain sources present to verify the height samples, 27 bay outlines against the source map, 16 vehicle placements, tyre clearance, capture statistics, projector lenses, grille slats, visible brake discs, alloy spokes and rendered colours. A conservative 4.288 × 2.202 m rectangle around each of the 16 cars includes both mirrors and plates. These rectangles have at least 18 cm clearance from each other.

The vehicle meshes add 686,820 triangles to the scene, including the trim. On the M4 at 1080p, simulated controller runs cleared High Street in six shots and Business Park in 20, each with 60 shield remaining. High Street presented 875 frames at 52.58 fps and Business Park presented 1,479 at 52.60 fps. Two and three intervals respectively exceeded 25 ms. Median input sampling to presentation was about 36.7 ms on both runs, excluding physical controller latency. Two 16-stop tours averaged 52.47 and 52.50 fps on this roughly 53 Hz display. Both had a 75.89 ms interval during a jump that refreshed sunlight maps, first at Chinnor Road and then at the play area. All submitted frames were presented without Metal errors. Travel hitches remain visible even when the average frame rate tracks the display. Use `bash replay.sh 5` for the separate 60 fps offline recording.

## Vegetation and the Cuttle Brook corridor

The [Environment Agency first-return surface](https://environment.data.gov.uk/dataset/df4e3ec3-315e-48aa-aaaf-b5ae74d7b2bb) is a 2022 one-metre composite, © Environment Agency copyright and/or database right 2022. All rights reserved. It is available under the [Open Government Licence](https://www.nationalarchives.gov.uk/doc/open-government-licence/version/3/). The first and last returns often differ where a pulse travels through foliage. The generator looks for local height peaks with neighbouring returns separated by more than a metre, excludes roads, mapped buildings and streams, and fits crown radii to likely vegetation. It keeps 8,466 estimated crowns inside the boundary and 461 in a 16 m scenery strip beyond it. Only 12 tree locations are directly mapped. A crown may include multiple trees or an unmapped structure. Canopy positions are estimates of trunk locations. The foliage uses procedural leaf clusters, distance-dependent geometry and projected shade.

### Directional tree crowns

[The survey generator](survey.py) uses [crowns.py](crowns.py) to estimate the shape of trees at least 6 m tall with an estimated radius of at least 2.2 m. For each of eight sectors clockwise from east, the fitter balances coverage of likely vegetation against spill into gaps, with a penalty for departing from the initial radius. It uses the 65th percentile of the outer sector’s measured heights to estimate the top of a bough. An empty sector defaults to 72% of the peak. The `crowns` array in `survey.json` follows the same order as `trees`. Each populated row holds eight pairs of radial reach in centimetres and height as a percentage of the tree peak. Empty rows use the original small-tree model.

[Foliage.swift](Foliage.swift) places 4,244 of the 4,247 profiles after scene clearance and local overrides. Near and distant meshes share a central crown and eight boughs. Each bough has a tapered stem and two crossing planes of leaves to give it volume from the side. The closest mesh adds smaller sprays. Compare `build/rec-rail.png` with the [council’s Southern Road photograph on page 35](https://www.thametowncouncil.gov.uk/wp-content/uploads/2023/06/Thame-Neighbourhood-Plan-MaSterplanninG-Report-March-2023-PDF.pdf#page=35). The far tree line now varies in width and height, although the game still shows larger gaps below it. The photograph is a visual reference, with no surveyed camera match.

Run `build/geo/bin/python -B check-canopy.py` with the three survey rasters. It compares idealised crown footprints with likely vegetation above 3 m at one-metre intervals inside the playable boundary. Across town, the intersection over union rose from 60.91% for round crowns to 67.67% for directional crowns. The latter covered 72.9% of the likely vegetation samples. The directional fit improved all six 101 m square samples, including Southern Road (77.23% to 85.96%) and Elms Park (71.23% to 82.91%). The town total counts overlapping sample areas once.

These figures measure fit to the same data used to estimate the crowns. They do not measure rendered pixels or validate individual trees. Branch structure, leaf colour, species and clearance below each crown remain estimates. Overlapping crowns can contribute to one another’s size and height. The test includes all fitted survey profiles and woodland clusters before the renderer applies local placement rules.

The static mesh upload increased from 502,494,282 to 539,750,994 bytes. The revised sunlight index has 42,781 draws for 53,918 references in 3,818 occupied squares. Both GPU projections matched the full scan at all 21 test positions. The 1080p M4 tour presented 2,665 frames at 52.67 fps with two intervals over 25 ms. All 127 frames at Southern Road Rec and all 127 in the brook woodland presented at 18.97 ms intervals. The map replay presented all 816 frames at 52.58 fps. A simulated controller cleared Business Park in 20 shots with 60 shield remaining. The combat replay presented 1,481 frames at 52.67 fps with one interval over 25 ms. These timings describe individual runs.

### Lawns, meadows and woodland

The [town design code, pages 40–41 and 62–63](https://www.thametowncouncil.gov.uk/wp-content/uploads/2024/05/8c.-Thame-Detailed-Design-Codes-LR-Publication-06032023.pdf#page=40) describes the mix of habitats at Cuttle Brook and shows a shared lawn in Lea Park in figure 58. These references informed the relative colour and height of the grass. The supplied 2K diffuse and DirectX normal maps are Charlotte Baglioni’s [Grass Ground](https://polyhaven.com/a/grass_ground) and [Leafy Grass](https://polyhaven.com/a/leafy_grass), each under [CC0](https://polyhaven.com/license). They cover 2.51 m and 2 m per side respectively. The shader uses the scans for fine variation and relief. The colours, individual plants, mowing, leaf fall and wind are illustrative.

The `rough` indices in `town.json` refer to existing green polygons from © OpenStreetMap contributors, under ODbL 1.0. They identify [Cuttle Brook Nature Reserve](https://www.openstreetmap.org/way/95461958), [the meadow west of Elms Park](https://www.openstreetmap.org/way/332294626) and [a meadow at the southwest boundary](https://www.openstreetmap.org/way/1289004438). The last polygon overlaps play by only about 2 m². This treatment leaves the boundary unchanged. Inside the reserve, the model approximates open areas as meadow and adds darker ground beneath estimated tree crowns. It does not resolve every wetland habitat. Unclassified exposed terrain still defaults to short grass, which can misrepresent paved yards and gardens.

[Turf.swift](Turf.swift) builds a half-metre mask during level loading. Building footprints, roads, paths, paving, streams and special surfaces such as the bridge stairway suppress blade roots with a small setback. Adjacent grass can look sparse near narrow paths. Two overlapping grids of triangular blades reach about 7 m and 16 m from the camera. The GPU recomputes root heights with the terrain triangles, including the fine grid at the railway cutting. The wind moves the tips. The blades receive static sunlight and have no collision. Window captures include textured ground without the moving blades.

Run `build/geo/bin/python check_turf.py` after `--test --render`. Compare `build/meadow.png`, `build/meadow-wind.png` and `build/meadow-bare.png`. A second camera shifts 0.1 mm east across both lattice boundaries to detect displaced roots. Other comparisons cover an Elms Park verge and a section of Cornmarket. Inspect `build/lawn.png` for the shared Lea Park garden and `build/stop-4.png` for the brook.

Run `build/geo/bin/python woodland.py` after `survey.py` with the survey downloads to regenerate the extra clusters. The fitter clips 24 OS OpenMap Local woodland features to the playable area (141,255 m²). It finds compact gaps between the dominant crowns where the one-metre survey indicates tall vegetation. Each fit trades new coverage against spill into clearings and overlap with other crowns. It keeps roots away from paths, roads, water and buildings. Each row of `woodland.json` holds local east and south coordinates, height and radius in metres. The database uses the same sources and licences as the base survey above.

Run `build/geo/bin/python check_woodland.py` to check the fit and root setbacks. The 459 new clusters increase projected crown cover from 58.8% to 64.4% of mapped woodland. Of 91,483 samples over 3 m with evidence of separated laser returns, coverage rises from 82.7% to 91.3%. The added disks overlap 7,924 candidate samples and 283 other samples. Intersection over union rises from 76.5% to 84.3%. The largest remaining gap is in the northwest. These are in-sample geometric comparisons, subject to the 2022 survey date and the difference between disks and visible foliage.

The clusters have forked stems, flared roots, cutout leaves, projected shade and trunk collision. Their growth forms and branching are illustrative. Charlotte Baglioni’s [Bark Willow 02](https://polyhaven.com/a/bark_willow_02) supplies 2K diffuse and DirectX normal maps under [CC0](https://polyhaven.com/license). Two vertical projections blend over the trunks using a 2.15 m repeat. It is a shared bark material and does not identify tree species. Use `--test --render` to inspect `build/old-union.png`, `build/wood-north.png`, `build/wood-path.png`, `build/wood-bank.png` and `build/wood-south.png`. The Phoenix Trail approach also has individual leaflets on the bank and overhanging twigs.

Before adding these clusters, the M4 1080p tour presented all 1,761 frames at 52.20 fps with a 4.47 ms median GPU time and a 2.10 GB peak footprint. The Lea Park controller replay presented all 1,781 frames at 52.56 fps and finished with 19 shots, 10 drones and 60 shield. It had three intervals over 25 ms and a 75.89 ms maximum interval. Median sampling-to-presentation time measured 55.70 ms on the tour and 55.72 ms on the course, about one display interval higher than the earlier static geometry runs. The tests include compositor timing and do not isolate the cause.

With the new woodland geometry, the 16-stop M4 tour at 1080p presented all 2,032 frames at 52.70 fps. Old Union Way, the brook woodland and Phoenix Trail each presented 127 frames. Across the tour, no interval exceeded 25 ms. Peak footprint was 2.22 GB and median GPU time was 4.15 ms. The tour used the previous reflection atlases. After rebuilding the atlases, the Chinnor Road controller simulation cleared eight drones in 12 shots with 100 shield. All 1,439 frames presented at 52.63 fps with two intervals over 25 ms, both 37.95 ms. Median sampling to presentation was 55.65 ms on the tour and 55.62 ms in combat. These are single runs on a roughly 53 Hz display.

### Watkins Bridge and moving water

With the app built, run `bash brook.sh` to make `build/Thame-Brook.mp4`. This silent 12-second preview crosses Watkins Bridge, looks down the brook and visits the Phoenix Trail arch and steps. It renders 720 frames offline at 1920 × 1080. The script uses FFmpeg on the shell path or the imageio-ffmpeg installation in the replay environment.

The inner two points of [Watkins Bridge](https://www.openstreetmap.org/way/40467392) set the 10.25 m span. The reserve volunteers’ [view towards Cox’s Wood](https://cuttlebrook.org.uk/wp-content/uploads/photo-gallery/DSC_0006.JPG) and [winter view](https://cuttlebrook.org.uk/wp-content/uploads/photo-gallery/cuttlebrook_0022_comp.JPG) informed the raised timber deck, diagonal bracing, central cross and sign. Compare `build/watkins.png` and `build/watkins-deck.png`. The game uses summer foliage. The photos are reference only. The wood grain follows each member using Rob Tuytel’s [Rough Wood](https://polyhaven.com/a/rough_wood) 2K diffuse scan from Poly Haven, [CC0](https://polyhaven.com/license).

Ground returns near the banks informed the modelled deck ends at 62.90 and 63.06 m above Ordnance Datum. Trees obscure the deck in the surface model. The 19 cm rise above the straight grade, 1.87 m width, nine bays, 76 boards and roughly 1.09 m rail height are estimates. The walking surface follows the camber. Tests cross in both directions and check shots against the rails, braces and gaps.

In Explore choose **04 Cuttle Brook**. Look along the stream from the deck. Over 63.18 m around the bridge the water now follows the depression in the Environment Agency one-metre ground model. [banks.py](banks.py) samples 253 cross-sections along four mapped segments and estimates the centre from the lower ground in each section. Six obstructed sections use interpolation. The largest lateral correction is 3.49 m. The fitted widths range from 2.68 to 5.04 m. A 60 × 80 m half-metre terrain grid joins the coarser landscape at the edges. The estimated summer surface starts at 62.55 m above Ordnance Datum and falls by about 6 cm. It blends back into the ordinary streams at both ends. Sedge clumps and the root positions of two overhanging trees are illustrative.

After downloading the terrain sources, run `build/geo/bin/python banks.py` to regenerate `banks.json`, then `build/geo/bin/python check_banks.py` to compare the triangulated ground with the source at 725 raster pixel centres within 5 m of the fitted channel. Median absolute height error fell from 29 cm to 2 cm. The 95th percentile fell from 64 cm to 24 cm. The largest remaining difference was 50 cm. These are comparisons with the same data used to create the terrain. They cannot establish the true water depth or seasonal shoreline.

[Water.swift](Water.swift) blends two nearby views along each section of [Cuttle Brook](https://www.openstreetmap.org/way/143917471) and the other mapped streams. The atlas holds five 96 × 96 views at each of 534 positions above the water. Moving ripples change the reflection angle and the amount of reflected light. The renderer measures time from launch so long Mac uptimes retain sub-frame precision. Only static scenery appears in reflections. Estimated reflection distances can make objects slide. The usual 3.8 m strip width, bank edges, water levels and current are approximate. The railway channel has a separate grade and width. Seams can appear at bends and channel joins.

After changing scenery or light, rebuild the vehicle reflections and then run `bash build.sh --bake-water` before rebuilding the two window atlases. Run `build/Thame.app/Contents/MacOS/Thame --test --render` followed by `build/geo/bin/python check_water.py` to check 255 stream segments outside the railway channel, sample both crossings and measure ripple motion against stationary rails and trees. See `build/brook.png` and `build/rail-brook.png`.

Before refining the banks, one 1080p M4 tour presented all 2,017 frames at 52.24 fps with 14 intervals over 25 ms. Peak process footprint was 2.21 GB. A simulated controller run through Museum Run cleared eight drones in 15 shots, retaining 80 shield. It presented all 1,511 frames at 52.57 fps with four intervals over 25 ms. Both runs used the roughly 53 Hz display.

With the fitted channel, a 1080p M4 tour presented 2,023 frames at 52.42 fps. The Cuttle Brook and Phoenix Trail camera turns held 18.97 ms between frames after a 37.95 ms arrival at each site. Seven of the tour’s nine intervals over 25 ms occurred on arrival at a new site. The longest was 75.89 ms on Chinnor Road. Peak footprint was 2.59 GB. Museum Run with simulated controller input presented 1,507 frames at 52.39 fps and cleared eight drones in 15 shots with 80 shield remaining. Eight intervals exceeded 25 ms. Median input sampling to presentation was 55.70 ms on that run.

### Cuttle Brook railway bridge

Select **05 Phoenix Trail** in Explore to approach the brick arch from the reserve. Climb the stairs to join the trail. The playable boundary still runs down the trail centreline, so only the town-facing side of the deck is accessible. The stream under the bridge is out of bounds for walking.

[Figure 27 of the submission neighbourhood plan](https://www.southoxon.gov.uk/wp-content/uploads/sites/2/2024/05/TNP2_SubmissionVersion_LR-1.pdf#page=108) provides the view used for `build/rail-arch.png`. The [bridge](https://www.openstreetmap.org/way/40467391), [stairway](https://www.openstreetmap.org/way/39990306) and [brook](https://www.openstreetmap.org/way/143917471) supply the alignment. The estimate of 18 risers uses the photograph and the change in grade. Arch dimensions, ironwork, vegetation, water level and the 2.8 m asphalt width are approximate.

[trail.py](trail.py) resamples the one-metre ground model at half-metre intervals across a 50 × 60 m patch. It blends the edges into the town mesh, cuts the channel through the interpolated embankment and fits the approach grades. The bridge deck is about 4.5 m above the water. A continuous incline smooths camera travel over the visible treads. The shot tests distinguish the arch soffit, open channel and deck. Movement tests traverse the stairs and deck in both directions.

### Pearce Memorial Gardens and the Upper High Street war memorial

In Explore, follow Cornmarket southeast onto Upper High Street. The garden is on the right, roughly 380 m southeast of Town Hall. From Elms Park, head northwest along Park Street for about 200 m. The existing curved path runs around the front of the steps.

[Pearce.swift](Pearce.swift) places the memorial at [OpenStreetMap node 488787571](https://www.openstreetmap.org/node/488787571), 1.94 m from the National Grid reference SP 70908 05668 in [Historic England’s Grade II listing](https://historicengland.org.uk/listing/the-list/list-entry/1391140). The middle segment of [the footway](https://www.openstreetmap.org/way/587863722) sets its alignment. The rear wall follows the long southwest edge of [the garden](https://www.openstreetmap.org/way/40409831). The extent of the wall beyond the photographed area is inferred.

The listing identifies Portland stone and bronze. The model includes four shallow steps, corner piers, a tapered base, three panels around the octagonal drum, recessed arches and the wheel cross. [The War Memorials Trust](https://www.warmemorials.org/search-grants/?gID=604) identifies the carved laurel wreath. [War Memorials Online photographs](https://www.warmemorialsonline.org.uk/memorial/92603/) informed the side lettering, poppy wreath, silhouettes and lectern. These pictures served as references only. The plaques use dates and simplified rows in place of personal names. The lectern graphics, planting and flag are illustrative. Flag and wreath placement varies over time.

The narrow shaft is unresolved in the one-metre surface model. The reconstructed height of 6.88 m, step widths and carving depths are estimates. [Figure 14 on page 38 of the design code](https://www.thametowncouncil.gov.uk/wp-content/uploads/2024/05/8c.-Thame-Detailed-Design-Codes-LR-Publication-06032023.pdf#page=38) shows the street elevation. Using the span from the top of the cross to the bottom of the large plaque, the cross arms, upper plaque top and lower plaque top differ from the photograph by about 0.5%, 3.9% and 2.5% of that span. The comparison checks proportions against the same image used for modelling. It does not establish absolute dimensions.

After `--test --render`, run `build/geo/bin/python -B check_pearce.py`. Compare `build/pearce-road.png`, `build/pearce.png`, `build/pearce-side.png`, `build/pearce-head.png`, `build/pearce-base.png` and `build/pearce-garden.png`. The build checks the footway centreline, movement around the plinth, four step elevations, surface contacts on the shaft and plaques and clear rays through all four wheel openings. The stepped monument is solid for movement and cannot be climbed.

### Elms Park

In Explore choose **06 Elms Park**. Face the stone piers across Park Street and enter through the pedestrian opening to the right of the closed iron gates. Follow the lamps to the open field. The multi-use courts are to the west, across the grass. Each court has a gap halfway along its outer sideline.

The [council site appraisal, PDF page 19](https://www.thametowncouncil.gov.uk/wp-content/uploads/2021/09/5.-Appendix-A-Thame-Community-Youth-Center-Feasibility-Study.pdf#page=19) shows the street entrance, a view along the path and the park plan. Compare these with `build/elms-gate.png`, `build/elms-path.png` and `build/elms-courts.png`. The two nearest corners of [the mapped park](https://www.openstreetmap.org/way/332294627) set the 9.75 m entrance span. The photograph informed the spacing of the four piers, paired gates, railings, clipped planting and lamps along [the footway](https://www.openstreetmap.org/way/40409820). The street half of the adjoining OS footprint reaches about 9–11 m on the surface raster. Its modelled ridge is 10.86 m above the local ground reference. The side wall, brick elevation, 3.28 m pier heights, sign text, gate state, path width and lamp spacing are approximate. The side opening stays level for play. The game does not model a possible low step in the photograph.

OSM ways [331922868](https://www.openstreetmap.org/way/331922868) and [585167938](https://www.openstreetmap.org/way/585167938) define adjoining enclosures of about 29.9 × 13.9 m each. The [town council facilities description](https://www.thametowncouncil.gov.uk/thame-town-council/parks-and-play-areas/#elms_park) confirms basketball posts. See `build/elms-hoop.png`. Court colours, markings, goals, backboards, mesh heights and access gaps are estimates. Four benches and five bins use mapped positions with inferred orientations and designs. The running track and most of the outer park fencing remain unmodelled.

Movement uses solid spans across railings and mesh. Impact rays use the individual rendered bars, including the spaces between them. The test walks through the side entrance, checks a gate bar and a gap, verifies the neighbouring roof, checks both court entrances and the central divider, and traces shots to two backboards. The court perimeter must have consistent winding and cover both playing areas.

### Elms Park play area

Follow the lamp-lined path south from Park Street. The entrance is on the left between two benches. The fence in [Playground.swift](Playground.swift) follows [OSM way 40409824](https://www.openstreetmap.org/way/40409824). The 51.38 by 25.82 m rectangular approximation places the corners and centre of the entrance within 6.5 cm of the five source vertices. This is a check against the map data. Ground accuracy depends on the underlying mapping and the local projection.

The [council’s opening photograph](https://www.thametowncouncil.gov.uk/wp-content/uploads/2025/11/Elms-Park-Open-3-24.5.24-scaled.jpeg) guided the timber uprights, red bars, crenellated panels, telescope, curved tube slide, lower chute and three colours of rubber surfacing. Compare it with `build/play-castle.png`. The [opening montage](https://www.thametowncouncil.gov.uk/wp-content/uploads/2024/06/Elms-Park-Now-Open.png), [proposal illustrations](https://www.thametowncouncil.gov.uk/wp-content/uploads/2024/04/elms.jpg) and [post-installation review](https://www.thametowncouncil.gov.uk/wp-content/uploads/2025/01/8.-Elms-Park-Post-Project-SWOT-Analysis.pdf#page=1) informed the other equipment, separated swings, hedges and fence. The source photographs are excluded from the build. See `build/play-wide.png`, `build/play-climb.png` and `build/play-gate.png`. The hopscotch shown in `build/play-hop.png` uses colours based on the opening montage.

The survey predates the 2024 refurbishment. The equipment grouping, orientation, dimensions, access widths, extent of rubber surfacing and hedge locations are estimates. Some smaller play items and markings are omitted. The equipment is static. Rounded movement barriers keep players outside the equipment while sight and impact tests use the rendered geometry. The build checks the approach, pedestrian opening, footpath clearance, fence, equipment collisions, rope pyramid mast and slide height.

## Street comparison and reconstruction

The northwest Town Hall view in `build/hall.png` was compared with [Spud’s Daily Photo, April 2015](https://spudsdailyphoto.blogspot.com/2015/04/t-is-for-thame.html) and pages 2, 16 and 18 of the [2024 council condition survey](https://www.thametowncouncil.gov.uk/wp-content/uploads/2024/06/9b.-Town-Hall-Building-Condition-Survey.pdf). The market-facing gable uses the central stacked sash windows, stone panels, banded brick piers, paired lamps and entrance surround seen in the survey. Those views also informed the dormers, telephone box, clock faces, spire and chimney silhouettes. The building is simplified and the camera placement is approximate. No reference photograph is distributed.

The current `build/hall.png` uses a 49° vertical field of view to bring the spire and street into a framing closer to the photograph. The corner kerb, dark clock case, louvres and weather vane follow features visible in the street view. See `build/turret.png` for the four-sided clock detail. The hands are fixed at nine, and the numerals, gilding and vane dimensions are interpretations. The council condition survey also informed staining at the brick base and the entrance plaque. The rendered side elevation remains more regular than the photograph, and the opposite terrace, traffic and illumination still differ.

### Town Hall telephone kiosk

The [Grade II listing](https://historicengland.org.uk/listing/the-list/list-entry/1047986) identifies the K6, its iron construction, dome, crowns and margin lights. The model uses a [typical restored K6 size](https://www.thetelephoneboxes.com/buy-original-k6-telephone-box-restored.html) of 0.91 m square by 2.54 m high. The front photograph on [page 2 of the 2024 survey](https://www.thametowncouncil.gov.uk/wp-content/uploads/2024/06/9b.-Town-Hall-Building-Condition-Survey.pdf#page=2) shows the placement beside the entrance pier, door handle on the left and narrow panes flanking wider central panes. [Clerks & Councils Direct, November 2024](https://www.clerksandcouncilsdirect.co.uk/content.asp?id=18) reports the conversion to house a defibrillator. [OpenStreetMap node 9344997012](https://www.openstreetmap.org/node/9344997012) also records that use.

The mapped centre falls at (−8.95, −11.69) m in town coordinates. The model moves it 0.40 m to clear the projecting window sill and stone pier. The door faces the market. The lettering, crown relief, interior cabinet, paint and exact position are estimates. The door stays shut and the cabinet is scenery. No operating status is implied.

Inspect `build/kiosk-door.png`, `build/kiosk-side.png` and `build/kiosk-glass.png` after `--test --render`. [Kiosk.swift](Kiosk.swift) checks impacts through the centre of all 72 panes, on the metal rails and uprights, on the solid rear and across the dome. The glass remains intact and stops a shot. The player collides with the square footprint. Tests also walk towards the door, check muzzle clearance, sample the path to the Town Hall entrance and verify the old location is clear. Small trim such as the handle has no separate impact surface.

### Town Hall from Cornmarket

Compare `build/hall-rear.png` with the [street photograph on Komoot](https://www.komoot.com/highlight/4444510) and `build/crossing.png` with [Sandy Gemmill’s southeast view](https://www.geograph.org.uk/photo/3795503). The two intermediate vertices on [OSM way 220669954](https://www.openstreetmap.org/way/220669954) are about 2.88 m from the southeast corners. The Environment Agency surface model minus ground returns approximately 3 m over this strip and about 12 m along the ridge behind it. The model uses a low brick extension, a recessed gable with three upper lights, a blind panel, five side bays and a raised chimney with a circular vent. `build/hall-annex.png` shows the extension directly. Its far half is partly obscured in the photographs. The repeated doors, blue paint, window details, lamp positions, chimney dimensions and opposite side are interpretations. The photographs show different door colours and periods. Temporary scaffolding and stalls are omitted.

Run `build/geo/bin/python hall_camera.py` with NumPy and SciPy to reproduce the camera used for `build/hall-photo.png`. The source is the [768 × 576 Komoot photograph](https://d2exd72xrrp1s7.cloudfront.net/www/000/1k6/1f/1fwtbqsu37s5n480xhpmc83g746hgixbj-uhi49916526/0?crop=true&height=576&width=768). Twelve manually picked points fit the camera. Eight further features excluded from the original camera fit had a median projected error of 7.4 pixels and a maximum of 16.4 pixels. The largest fitting residual is about 23 pixels at the roof apex. This comparison covers approximate architectural coordinates in one perspective. It does not establish survey accuracy or whole-image similarity.

The dormers and chimneys in [TownHall.swift](TownHall.swift) use the rooftop views on [page 16 of the council’s condition survey](https://www.thametowncouncil.gov.uk/wp-content/uploads/2024/06/9b.-Town-Hall-Building-Condition-Survey.pdf#page=16) and the street views above. Look up from the shelter side or inspect `build/hall-dormer.png` and `build/hall-stack.png`. Both sides have staggered slate courses, ball finials, three stone-framed sashes, curved chimney shoulders, lead flashing and a round vent. The profiles are mirrored estimates. The survey shows weathering, moss and slipped tiles that the game does not reproduce. The clock has a raised rim, minute divisions, shaped hands, louvre posts, eaves brackets and spire seams. These details are interpretations. The hands remain fixed at nine.

The shot mesh includes the dormer bodies, pitched roofs, masonry shoulders and caps. The test fires through the face and upper triangle from each side, then checks the open space above the slope, beside the shaft and above the cap. Fine trim, including the ball finials and hands, has no separate impact surface. The vehicle, shop and upper-window reflections were regenerated with the revised geometry.

The chimney vent and cap positions in the southeast Komoot photograph subsequently informed a 0.37 m shift towards the eaves and a 0.23 m reduction in cap height. These two points now project within 0.4 and 5.6 pixels of the measurements. After `--test --render`, run `build/geo/bin/python -B hall_camera.py --render` to check the red masonry in the finished image. At eight separately sampled rows from 65 to 120, the mean absolute horizontal edge error fell from 11.38 pixels at `d550159` to 4.81 pixels. The largest error rose from 15 to 16 pixels at the curved shoulder. This colour test can exclude the pale coping or include weathered stone. It covers one view of one stack.

The Cornmarket bus stop point lies at the edge of the road. The shelter sits back on the stone paving, southeast of the mapped bin. The curved canopy, four rear panes and two end panes follow the Komoot view. Its offset, flag, seat, timetable, no-entry sign and bay dimensions are approximate. The [Traffic Signs Manual marking diagram](https://en.wikisource.org/wiki/Traffic_Signs_Manual/Chapter_5/2009/17) informed the lettering order. See `build/hall-stop.png` and `build/hall-bay.png`. Each sheet has separate reflections viewed from inside and outside, with one shared collision plane. The panels stop shots and remain intact. The game tests the boarding route, panel and canopy impacts, all four corner posts on the pavement, the extension roof and the open space above it. The older shelter farther up High Street remains a generic model.

### Town Hall cycle parking

[OpenStreetMap node 6763792194](https://www.openstreetmap.org/node/6763792194) marks an uncovered cycle stand area with capacity for 16 bicycles. [Figure 37 on page 49 of the council’s design code](https://www.thametowncouncil.gov.uk/wp-content/uploads/2024/05/8c.-Thame-Detailed-Design-Codes-LR-Publication-06032023.pdf#page=49) shows bikes, a rail with notices and three silver hoops on the Buttermarket side. It also shows a blue door facing the lane, a green bin and a one-way sign. The annex now has a window in the previously inferred third door position facing Cornmarket.

[CycleParking.swift](CycleParking.swift) interprets the capacity as eight two-sided stands, with one dark stand at the mapped point. The three silver stands share two base rails near the annex. Spacing of the dark stands, rail details, bin shape and four parked bikes are illustrative. The tyres follow the levels of the paving under their respective axles. Movement uses simple barriers. Projectile and visibility queries test the actual triangles of the nearby parts, leaving gaps between the bars open. The bicycles are stationary scenery.

Run `build/geo/bin/python -B check_cycles.py` after `--test --render` with the local `thame.osm` extract. Compare `build/cycle-photo.png` against figure 37. Fifteen architectural anchors fit the camera with a median residual of 11.2 pixels and a maximum of 44.1 pixels at the roof apex in a 739 × 825 crop. Inverting the projection at pavement level gives the approximate positions of the outer silver stands. The six visible legs have a mean absolute horizontal offset of 3.75 pixels from the photograph. This measures the fit to the same photograph used for placement. It does not establish dimensional accuracy. The fitted camera height is a comparison parameter, independent of player eye height. The walkable views are `build/cycle-row.png`, `build/cycle-side.png`, `build/cycle-front.png` and `build/cycle-corner.png`.

### Streets, junctions and pedestrian refuges

[streets.json](streets.json) is derived from © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright) under [ODbL 1.0](https://opendatacommons.org/licenses/odbl/1-0/). Use the same `thame.osm` extract as `map.py`. After rebuilding town.json and paving.json, run the commands below. The checker uses the OS OpenMap Local archive supplied by `fetch-survey.sh`. Offline game builds use the checked-in geometry.

```sh
build/geo/bin/python roads.py
build/geo/bin/python check_roads.py
bash build.sh --bake-cars
bash build.sh --bake-water
bash build.sh --bake-glass
bash build.sh --bake-homes
```

After rendering, the checker also reads `build/courses.json`, exported from the live simulation data. All 863 points sampled at one-metre intervals along the four additional routes land on asphalt. The lines lie inside the game boundary and the largest sampled offset to a corresponding OpenStreetMap road axis was 1.58 m. Comparing with the same named OS road gave median offsets of 0.23 m on Chinnor Road, 0.59 m on the Museum Run and 1.37 m along Cromwell Avenue. Bertie Road had no matching OS name. The median distance to the nearest OS road axis was 2.36 m, so the Business Park comparison is less conclusive. These distances refer to the route between drone anchors, not the player’s actual path.

The generator omits centre dashes on ways marked `lane_markings=no`, including [Park Street at Elms Park](https://www.openstreetmap.org/way/72455473). The short double yellow lines here follow the entrance photograph. Their extents are estimated.

The generator joins 815 motor-road ways, rounds corners and subtracts carriageways, parking and detailed market paving from raised footways. It uses 65 explicit sidewalk tags, including changes of side, and estimates the rest from road class. The 313,196 m² of road and 116,319 m² of raised footway include scenery beyond the play boundary. Path ribbons remain separate. Widths, entrances, line lengths and pavement edges are approximate. The southern terrain grid extends to 1,140 m from the origin to cover the full Wenman Road edge. The play boundary is unchanged.

Seven mapped mini-roundabouts use white discs and clockwise arrows. Their 2.52 m diameter is an estimate within the range in the [Department for Transport guidance](https://assets.publishing.service.gov.uk/media/5a75806ae5274a1622e224ab/mini-roundabouts-report.pdf#page=9). [Figure 33](https://www.thametowncouncil.gov.uk/wp-content/uploads/2024/05/8c.-Thame-Detailed-Design-Codes-LR-Publication-06032023.pdf#page=47) and [figure 86](https://www.thametowncouncil.gov.uk/wp-content/uploads/2024/05/8c.-Thame-Detailed-Design-Codes-LR-Publication-06032023.pdf#page=81) of the design code informed the Bell Lane frontage paving and roundabout treatment. The surrounding façades, hatch markings and exact kerb lines still differ. The eight mapped crossings tagged with a refuge have paired bollards. The islands, ramps and buff tactile flags use inferred dimensions. Flags require enough continuous pavement. The detailed market crossing has its own layout.

The checker sampled the bundled motor-road axes every 5 m inside the boundary. All 11,255 points intersected the asphalt mesh within 2 mm and none fell on its raised footways. This checks internal continuity. For 7,325 samples on named roads at least 5 m wide, the distance to the nearest OS OpenMap Local road axis had a median of 1.20 m and a 95th percentile of 5.41 m. This comparison can match a nearby road. The largest discrepancy was 50.70 m on Marston Road. Restricting the comparison to matching names left 6,922 samples on 162 names and gave a median of 1.22 m and a 95th percentile of 15.00 m. The greatest same-name discrepancy, 438.48 m on Howland Road, was 2.24 m from another OS axis. The two sources differ in coverage and naming. No automatic alignment was applied.

The Mac tests verify ramp heights, bollard collision, pavement impacts, one-sided paving on Southern Road and open space around the mini-roundabouts. After rendering, inspect `build/double-mini.png`, `build/north-circle.png`, `build/cornmarket-mini.png`, `build/bell-lane.png`, `build/upper-high.png` and `build/refuge.png`.

### Road and pavement materials

[Materials](Materials) contains the original 2048 × 2048 diffuse and DirectX normal maps from Poly Haven, released under [CC0](https://polyhaven.com/license). [Asphalt 02](https://polyhaven.com/a/asphalt_02) by Rob Tuytel covers 3 m per side. [Asphalt 04](https://polyhaven.com/a/asphalt_04) by Sergej Majboroda and Jenelle van Heerden covers 4.04 m per side. The scans show generic surfaces. Wear, cracks and repairs are illustrative. The flagstones keep their own colour, joints and dimensions and borrow fine surface detail from the second scan. The simulation uses dry daylight, so the road lacks the wet reflections visible in the northwest Town Hall photograph.

The renderer uploads four shared mipmapped textures as the world loads. [Ground.swift](Ground.swift) blends rotated samples in town coordinates so adjacent meshes share a continuous finish. Paint and gutter channels sample the same aggregate as the carriageway. The fine normals affect direct light while the original mesh still determines shadow positions, walking height and collision.

After `--test --render`, inspect `build/aggregate.png`, `build/flags.png`, `build/hall-bay.png` and `build/kerb.png`. Run `build/geo/bin/python check_ground.py` to check two overhead views of each surface. Moving the camera about 7 cm east shifts the road, slab and sett detail 32 pixels west in the centre of each image. The test measures the displacement and correlation of high-frequency detail. It checks registration at three points and cannot establish the real condition of the road.

### Cornmarket and High Street paving

[paving.json](paving.json) derives from the same © OpenStreetMap contributors extract as town.json, under ODbL 1.0. Use `build/geo/bin/python paving.py` from the repository root with `thame.osm`, the corresponding `town.json` and the Python environment from fetch-survey.sh. The generator records ten OSM way IDs, checks the selected endpoints, unions adjoining pedestrian areas, preserves the opening into the car park and checks triangle areas. The game loads the result offline. After an OSM update, revisit edge selections if the assertions fail.

The mesh includes 5,807 m² of raised surfaces, 1,816 m² of carriageway and 441 m of detailed kerb. The figures include estimates. The Town Hall island and northeast pavement follow mapped pedestrian polygons. The southwest strip uses a 3.4 m offset from the road centreline and an estimated 8.1 m depth. The continuous asphalt replaces the earlier dashed markings alongside the hall. The nominal 95 mm step, flag sizes, joints, bitumen finish, channel and drain positions are illustrative. The Cornmarket crossing is modelled separately. Other dropped crossings, road markings and the ends of the street still need survey work. Some paving extends beneath buildings.

The collision query uses the triangulated walking surface for ground impacts, with a short smoothing interval for the camera when stepping up and down. Fine details such as kerb bevels and drain grilles have no independent collision. Build tests walk over the edge in both directions, check the pavement below the telephone box and bench, and verify ground contact and all six challenge positions. Inspect `build/kerb.png` after rendering for the bend and drainage channel at the market-facing corner.

The flagstone and brick paving shader projects each pixel onto both course axes before staggering the rows. It filters the dark central joint and pale worn edges separately, then blends the tones of adjacent slabs at their boundaries. This keeps the long joints continuous when viewed nearly edge-on. The dimensions are illustrative. The flagstones use a 762 × 508 mm module and the smaller blocks use 205 × 104 mm.

Run `build/geo/bin/python -B check_flags.py` after `--test --render`. Two Town Hall cameras 41 mm apart each render at 900 × 600 and 2700 × 1800. The test averages each 3 × 3 reference patch and measures brightness error on the paving, excluding the road and building. It checks reference contrast and verifies the staggered joint positions in both overhead registration views. Against the same pre-change high-resolution captures, root mean square error in the grazing strip fell from 7.64 to 2.44 and from 7.62 to 2.43 on a 0–255 scale. The near strip improved from 4.50 to 1.41 and from 4.53 to 1.43. The automated test uses fresh references from the current build. These checks cover two still positions, with no direct measurement of temporal shimmer.

### Shop glazing and Cornmarket

The 282 transparent shop panes use 60 capture positions, including two along the pharmacy. The generator samples each candidate's outward centreline every 27 cm to 2.7 m against the full footprint index. This excludes the recess behind the infill at [way 152497805](https://www.openstreetmap.org/way/152497805) and the shared wall between [way 1038773710](https://www.openstreetmap.org/way/1038773710) and [way 1038773711](https://www.openstreetmap.org/way/1038773711). The test checks the opening at the centre only. It cannot confirm shop occupancy or the full frontage width. Display cases sit behind the wall plane, with depth reduced near footprint corners. Shelving, stock, clothing, lights and signs are illustrative. Shops remain closed to the player. The existing footprint walls still stop movement and shots, so glass cannot be broken and the shallow rooms cannot be entered. At 48 m from each 20 m rendering cell, small goods switch from boxes to coloured front faces and labels. These disappear at 155 m. The shelves remain. The full stock uses 33,832 triangles and the distance model uses 7,688. Compare `build/stock-full.png`, `build/stock-flat.png` and `build/stock-empty.png`. At the fixed Superdrug camera, summed absolute RGB error relative to full detail was 22.1% of the error with empty shelves. This tests the meshes at one angle, without measuring transition timing. The display cases do not represent surveyed interiors.

`Reflections.jpg` contains 225 views rendered by this game, including nine for the kiosk and 18 for each of the two bus shelters. Each frontage uses three 90° views at 256 × 256 pixels, taken just outside the glass with the player, targets and reflective surfaces absent. The material reflects the viewing direction into those views and blends the result over the physical display. It assumes a nominal 22 m distance for lateral parallax. Nearby objects can slide in the reflection, and moving targets and the player are absent. Rebuild the atlas after changing shop order, geometry, lighting or scenery with `bash build.sh --bake-glass`. Normal builds copy the existing file. Run `build/geo/bin/python check_windows.py` to flag unusually flat reflection captures. Inspect `build/boots.png`, `build/display.png` and `build/terrace.png` after rendering.

[Figure 39 of the Thame design code, page 51](https://www.thametowncouncil.gov.uk/wp-content/uploads/2024/05/8c.-Thame-Detailed-Design-Codes-LR-Publication-06032023.pdf#page=51) shows two pale Sainsbury’s frontages with different eaves and a pair of dormers on the left. Compare `build/supermarket.png`. Both sides now carry the shop name. Profiles through the Environment Agency surface model at roughly two-metre intervals along the frontage show peaks around 8.3 and 9 m above local ground. Two supplementary roof ranges rise 2.01 and 2.72 m over the 6.301 m roof model for OSM way 158796971. Rendering and shot contacts share these planes. The dormers, chimneys and shop frames are visual details. The original flat fit remains under both ranges and in the roof statistics. The market stalls, adjoining buildings, foreground surfacing and camera location differ from the photograph.

[OSM node 5615082850](https://www.openstreetmap.org/node/5615082850) identifies a button-operated pelican crossing at the starting position. See `build/crossing.png` and `build/buttons.png`. The [Department for Transport crossing diagram on PDF page 144](https://assets.publishing.service.gov.uk/media/656ef4271104cf0013fa74ef/know-your-traffic-signs-dft.pdf#page=144) informed the stud rows and zig-zags. Pole positions, stop lines, paint lengths, signal heads, kerb ramps and tactile paving are approximations. The pedestrian and traffic signals are static scenery. Build checks cover both ramp heights, pole collisions and a clear route between the pavements.

### Greyhound Walk and the former Greyhound Inn

In Explore, go to the northwest end of Town Hall and look across High Street for the green Waitrose sign beside Biagio. The rectangular opening leads through to the paved court. [Greyhound.swift](Greyhound.swift) splits [building 1038773734](https://www.openstreetmap.org/way/1038773734) around the two shared nodes of [passage 1038773727](https://www.openstreetmap.org/way/1038773727). The centreline is 11.56 m long. The walk continues along [footway 98228646](https://www.openstreetmap.org/way/98228646). The 3.62 m opening along the frontage, 2.76 m soffit above the entry terrain and 167 mm paving rise are estimates. The rear court follows facing parcel edges. The trunk stays at the survey location and the canopy has been shortened from below to clear the path.

The [listed building photograph](https://s3.britishlistedbuildings.co.uk/lbimg/101/194/272/101194272-116139-800.jpg) and [Closed Pubs photograph](https://www.closedpubs.co.uk/oxfordshire/thame_greyhound2.html) show the parapet, two contrasting brick colours, arched window heads and the central projecting bay. The 2022 surface model gives a median of about 10.2 m above terrain in the strip 2 m behind the façade. The new ridge reaches 10.27 m there. The rear range retains a simplified flat roof. [Bob Denton’s Greyhound Walk photographs](https://bobdenton.com/thame/greyhound-walk/) informed the jeweller’s windows, signs and timber-framed gables. The photographs show different periods. The inner unit positions, displays, passage lining, lamps and boundaries of the paving are inferred. Some decorative fittings and upper projections have no separate collision.

Run the app with `--test --render`, then run `build/geo/bin/python -B check_greyhound.py`. Compare `build/greyhound.png`, `build/walk-in.png`, `build/walk-north.png`, `build/walk-out.png` and `build/greyhound-court.png`. The built-in checks walk both directions, cast six sightlines, test wall and ceiling contacts at eleven positions and check clearance at 200 samples on the next two footway segments. The central paving is lit using the same two footprints as player collision.

The image check maps the upper wall in each view to a unit square using manually marked corners. It locates six groups of glazing by colour in the render. Relative to the hand-picked photograph centres, the mean absolute horizontal offset fell from 2.47% to 0.43% of wall width and the vertical offset from 4.13% to 1.95% of upper wall height. The projecting bay introduces parallax. This comparison measures alignment in a single view. It cannot establish the exact dimensions of the building.

### High Street opposite Town Hall

In Explore, stand on the northeast side of Town Hall facing away from the building, with Greyhound Walk on the left. Compare `build/east-row.png`, `build/east-chemist.png`, `build/east-hardware.png` and `build/east-corner.png` with the [Fields Commercial street photograph](https://as-images.imgix.net/9255a066fb50e6cba5b2815c7faabca9-img-8169.jpeg) and the [town council’s Robert Dyas view](https://www.thametowncouncil.gov.uk/wp-content/uploads/2018/07/Robert-Dyas-1000x750.jpg). The historical listings describe the three upper elevations. [No. 107](https://historicengland.org.uk/listing/the-list/list-entry/1368764) has a rendered cornice and two rows of sashes with different pane counts. [No. 108](https://historicengland.org.uk/listing/the-list/list-entry/1047988) has grey brick, red dressings and unbarred sashes. [No. 109](https://historicengland.org.uk/listing/the-list/list-entry/1194261) has a narrower red brick frontage with two openings per floor. The game uses the Specsavers version of the frontage shown in the Fields photograph. Tenant names span different dates. The shop displays, fittings and chimney dimensions are illustrative. No. 109 uses the shared historic brick material, which approximates the bond and colour variation.

[HighStreetEast.swift](HighStreetEast.swift) retains the three mapped parcels and cuts their roof triangles and perimeter edges at matching depths behind the façades. Each front range follows an estimated cross-section fitted to the 2022 surface model. Beyond the last cut the roof returns to the generated rear shape. The rear wall heights are estimates. Shot tests use the same roof triangles, including the raised parapets, and the two chimney stacks at No. 108. Window bars and signs have no separate collision.

Run the app with `--test --render`, then use `build/geo/bin/python -B check_high_street.py` and `build/geo/bin/python -B check_east_row.py`. The first checker compares vertical impacts at 5 cm intervals with the survey after excluding mixed pixels near the shop edges. Across 132 cells the median absolute difference was 0.143 m and the 90th percentile was 0.792 m. The surface model was also used for fitting, so these numbers measure fit to the survey.

| Address | Cells | Highest median one-metre strip | Model maximum including parapet | Median absolute difference |
|---|---:|---:|---:|---:|
| 107 | 37 | 9.21 m | 9.43 m | 0.142 m |
| 108 | 61 | 11.75 m | 11.79 m | 0.140 m |
| 109 | 34 | 9.64 m | 9.71 m | 0.147 m |

The second checker rectifies each upper façade at 108 and 109 separately. It compares ten manually marked window centres in the Fields photograph with glass detected by colour in the render. Adjusting the sash spacing and sill heights reduced the mean absolute horizontal offset from 1.40% to 0.74% of wall width and the vertical offset from 2.87% to 0.87% of upper wall height. With the comparison camera moved 0.96 m towards the shops to clear the new bicycle stands and its vertical field of view widened to 76.3°, the mean offsets are 0.58% horizontally and 0.78% vertically. The photograph shows only part of No. 107, so this check excludes it. The check measures proportions in one view and cannot establish absolute scale.

### Nos. 110–112 High Street

Follow the pavement past Specsavers towards the jeweller’s blue blinds. [Bazaar.swift](Bazaar.swift) uses the corners of [way 1038739039](https://www.openstreetmap.org/way/1038739039) and [way 1038739040](https://www.openstreetmap.org/way/1038739040). The [listing for 110 and 111](https://historicengland.org.uk/listing/the-list/list-entry/1047987) and the [listing for 112](https://historicengland.org.uk/listing/the-list/list-entry/1194253) distinguish the three dormers and unequal sashes from the gabled neighbour with its projecting two-storey bay.

Compare `build/bazaar-row.png`, `build/bazaar.png` and `build/tim-russ.png` with the photographs of the [jeweller](https://s3.britishlistedbuildings.co.uk/lbimg/101/047/987/101047987-356784-800.jpg) and [estate agent](https://s3.britishlistedbuildings.co.uk/lbimg/101/194/253/101194253-116200-800.jpg). The [display photograph](https://www.professionaljeweller.com/cloud/2024/10/24/thame-store.jpg) informed the two shelf levels in `build/jewellery.png`. Tenants and signage reflect the reference dates. The watch faces, jewellery and property cards are invented. The [wider view](https://as-images.imgix.net/56a18edb7cda12c9c0345a53ad99b874-img-8168.jpeg) and shop photos guide the curved apron in [paving.py](paving.py). Its extent is estimated within the existing walk polygon. Photos serve as visual references only.

Compare `build/sett-lane.png` and `build/sett-kerb.png` with the foreground in the wider view and the two listing photographs. The photographed area includes grey and buff stone setts between the flagstones and the market. [Paving.swift](Paving.swift) places a curved kerb and two worn yellow lines around the bench. [World.swift](World.swift) shades the stones in courses perpendicular to the shopfronts. The shader uses the existing aggregate scan for grain, with rounded edges, varying lengths and darker recessed joints. The lines share the joint pattern.

The 35 m extent, 340.55 m² area, 75 mm drop and 119 mm course spacing are modelling estimates. Three one-metre transitions blend the ends and far side into the existing walk surface. The stone finish continues past the far ramp to cover the bend in [Buttermarket](https://www.openstreetmap.org/way/1038908314). The generator verifies that all 19.26 m of this mapped cobbled centreline lie within the setts. The footprint of the walk is preserved. The game checks eleven walking and projectile heights including the two ramp intersections. The 4 mm paint and kerb cap are visual details. After rendering, `build/geo/bin/python -B check_ground.py` checks the displacement of surface detail and measures the spacing in an overhead image. The strongest repeat along the frontage was 119.0 mm, with a much weaker signal across it. This verifies the rendered scale against the model.

After `--test --render`, run `build/geo/bin/python -B check_bazaar.py`. The measured centres of the three dormers and three upper sashes differ horizontally from the marked photo by 0.15–3.94% of the frontage width after perspective correction. The eaves project forward, so this is an approximate spacing check. It cannot determine heights or setback. The game checks projectile contact with the ridges, dormers, gutter, awnings, bay and cases, plus walking clearance at 149 points. Movement uses a continuous 36 cm projection across the entrances. Shops remain closed.

`build/geo/bin/python -B check_high_street.py` compares the nearest 10 cm sample of the impact mesh with the 2022 surface minus terrain survey. It covers the first six metres of each roof and omits cells centred within 40 cm of a footprint edge. The survey also guided the fit. These numbers measure agreement with that survey.

| Address | Cells | Median absolute difference | 90th percentile | Maximum |
|---|---:|---:|---:|---:|
| 110–111 | 53 | 0.189 m | 0.468 m | 2.356 m |
| 112 | 17 | 0.375 m | 0.737 m | 1.038 m |

The largest discrepancy falls on the rear slope 8.89 m along the jeweller’s frontage and 5.35 m behind it. The model reaches 6.15 m there and the survey reads 8.51 m. The cause is unresolved. The rear extensions, bay depth and dormer profiles remain estimates.

### Seating outside the jeweller

Compare `build/iron-seats.png`, `build/seat-detail.png` and `build/baskets.png` with the foreground in [Fields Commercial’s view towards Robert Dyas](https://as-images.imgix.net/9255a066fb50e6cba5b2815c7faabca9-img-8169.jpeg) and the [reverse angle](https://as-images.imgix.net/56a18edb7cda12c9c0345a53ad99b874-img-8168.jpeg). The [first bench](https://www.openstreetmap.org/node/6763800289) and [litter bin](https://www.openstreetmap.org/node/6763793438) use the OSM extract. The photograph shows a second seat and two hanging baskets on a common stand. Their placement and the bench angles are estimates. Fitting the shopfronts alone did not reliably locate foreground objects, so the mapped positions take precedence. In particular, the bin appears farther left of the post in the game. The no-entry sign and its overhead lamp are visible in the first photograph. The sign faces back towards the junction, using the direction of the mapped one-way lane. Its location is estimated beside the second seat. Inspect the approach in `build/buttermarket-turn.png`.

[MarketSeats.swift](MarketSeats.swift) builds the curved timber slats, open castings, footplates, twin arms and basket bowls in metres. The seats obstruct movement along their length. Impacts use their actual triangles, including gaps below the seat and inside the rings. The trailing flowers and leaves are decorative and let shots through. They represent one summer arrangement. The arms and flowers are static. Native tests check each support, the seat tops, space underneath, the stand, the bin, the sign face and clearance for the four cameras.

Run `build/geo/bin/python -B check_market_seats.py` after rendering to compare pink flower spacing and dimensions with the first photograph. The checker uses two separate colour masks and expresses their widths and heights relative to the apparent stand height. It uses saved measurements from the 650 px reference, which can also be supplied as `build/dyas5.png`. The angles differ and the base of the rendered stand is partly hidden. The comparison tests approximate proportions only.

### High Street from the supermarket to Boots

In Explore, start at Cornmarket and turn left towards the pale supermarket façades. Follow the pavement northwest past the projecting bays, postbox and pharmacy. The 51.62 m run in [HighStreet.swift](HighStreet.swift) follows the order of shops and divisions visible in [Bob Denton’s street photographs](https://bobdenton.com/thame/high-street/). The Post Office shares the Morrisons frontage. The pharmacy spans two of the previous model’s plots.

The [council’s supermarket photograph](https://www.thametowncouncil.gov.uk/wp-content/uploads/2018/06/Sainsburys-e1528980831890.jpg) informed the projecting central casements, two hanging signs and ironwork. The [photograph of Boots](https://s3.britishlistedbuildings.co.uk/lbimg/101/180/493/101180493-115755-800.jpg) shows five upper bays with the middle one blind. Compare `build/market-row.png`, `build/ironwork.png`, `build/oriels.png`, `build/daily.png` and `build/chemist.png` after rendering. The source photographs remain outside the game.

I estimated a common building line from the surface model and moved the supermarket’s three front vertices about 2 m back, retaining the shared corner with Bayfields. The upper bays project 0.62 m and the doorway recedes about 0.64 m. The three adjoining ranges have modelled ridge heights of 9.98 m, 9.61 m and 11.94 m above each plot’s base. Window sizes, building divisions, rear roofs, materials and signs are interpretations of photographs from different dates. Shop names describe the references and may have changed. The new tests check shared corners, roof hits, both projecting bays, the entrance recess and the postbox. Small fittings, window bars and hanging signs have no separate collision geometry.

After `--test --render`, run `build/geo/bin/python check_high_street.py` with the survey rasters present. The renderer records vertical shot contacts at 5 cm intervals along the centre of each front roof range in `build/shop-roofs.csv`. The checker interpolates that profile across the width of each shop, excluding the first 70 cm at the street, 65 cm along each party wall and the trailing 25 cm of the profile. It compares heights above the model plot base with surface minus terrain at each survey pixel. It retains cells affected by chimneys and dormers.

| Roof | Survey cells | Highest median 1 m strip | Model ridge sampled every 5 cm | Median absolute difference across slopes |
|---|---:|---:|---:|---:|
| Supermarket left | 46 | 8.33 m | 8.31 m | 0.23 m |
| Supermarket right | 49 | 9.08 m | 9.01 m | 0.13 m |
| Twin bays | 32 | 9.89 m | 9.97 m | 0.25 m |
| Morrisons and Post Office | 45 | 9.72 m | 9.60 m | 0.50 m |
| Boots | 103 | 11.81 m | 11.94 m | 0.14 m |

Across these 275 cells the median absolute difference was 0.195 m and the 90th percentile was 0.780 m. The two supermarket ridges sit 3.96 and 3.67 m behind the façade. I selected these depths by minimising mean absolute height difference with each error capped at 1 m to reduce the influence of chimneys. The table uses uncapped errors. These measurements describe the fit to the same 2022 survey used to shape the roofs. They cannot establish the accuracy of the façades or buildings elsewhere in town.

The rebuilt row was tested on an M4 at 1920 × 1080 with 2× MSAA, audio and an approximately 53 Hz display. The simulated gamepad cleared High Street in six shots with 60 shield remaining. All 870 frames presented at 52.28 fps. Median input sampling to presentation was 55.64 ms. Seven intervals exceeded 25 ms and the longest was 37.95 ms. The 16-stop Explore tour presented all 2,006 frames at 52.03 fps. Eighteen intervals exceeded 25 ms, including seven arrivals. The longest arrival took 94.87 ms. These measurements include no physical controller or display scan-out test.

### 6–9 High Street and the Southern Road passage

From Boots, continue northwest past the glass bus shelter to the passage before Costa. [Cooperative.swift](Cooperative.swift) uses the **existing** three-part frontage visible in the [Fields Commercial marketing photograph](https://as-images.imgix.net/d59ab1f7cbfa3997c6df87deb790394c-All%20Windows%20Situ.jpg?fit=crop&h=1260&w=1890). The [town council report of 29 April 2025, pages 1, 2 and 5](https://www.thametowncouncil.gov.uk/wp-content/uploads/2025/04/6.-Report-P25S0868FUL-6-8-High-Street.pdf) records the supermarket’s 2023 closure, the travel agency’s move to Buttermarket and the proposed alterations. The game depicts the pre-redevelopment building. The window graphics and letting notices are illustrative. [Bob Denton’s High Street photographs](https://bobdenton.com/thame/high-street/) informed the funeral premises, Costa, the alley and pavement tables. The precise state of the property today is unverified. No source photographs are packaged.

The street end of [way 158796972](https://www.openstreetmap.org/way/158796972) moves back about 1.6–2.3 m. The fitted street line turns about three degrees at Boots. The three front sections span 10.46, 11.29 and 10.10 m. The model leaves a 2.51 m passage beside the café. The build checks centreline clearance in 10 cm steps over 13.9 m, including the approach. The rear footprint, adjoining yards, shop interiors and onward link to the car park remain approximate. Dormer cheeks and attached signs have no separate impact geometry.

The additional four profiles in `build/parade-roofs.csv` use the same vertical shot test as the first five. Across 222 cells, median absolute difference was 0.103 m and the 90th percentile was 0.677 m. This measures fit to the survey used to select the ridge positions and rear slope heights. No. 6 has a 0.032 m median but a 0.446 m mean, with greater differences around the dormers and changes of roof height. The model ridge of No. 7 stands 0.40 m above the highest median one-metre strip. The comparison includes both slopes within a strip around the crest.

Compare `build/parade-photo.png` with the marketing photograph scaled to 840 pixels wide. This is a manually aligned level camera, 23.5 m from the wall and 4.67 m above shop ground. The photo includes added advertising and people. The check compares horizontal placement only. The three dark panels are within 3 pixels of their reference centres. The four upper windows are 11–12.5 pixels farther right. The shelter posts fall within 3 pixels of the reference. The camera height, cropping and perspective are estimates. For eye-level views see `build/parade.png`, `build/co-op.png`, `build/high-stop.png` and `build/alley.png`.

The High Street shelter sits 2.88 m from the façade with a 5.62 m span between outer posts. Its approximate position follows the photograph and a group of raised laser returns in front of No. 6. The bench, glass, posts, canopy, cabinet and bin stop shots and the shelter has an open boarding side. The yellow road markings follow the modelled kerb. Their dimensions and positions are estimates.

### 13–14 Cornmarket

In Explore, open the map and choose **08 Cornmarket**. Walk under the large arch on the right to look back across the street. The model uses the 13.40 m frontage of [OSM way 950078058](https://www.openstreetmap.org/way/950078058), next to No. 15. The [Historic England entry for Nos. 13–14](https://historicengland.org.uk/listing/the-list/list-entry/1368761) describes the two Dutch gables, five upper bays, smaller arch at the left, door fanlight and carriage arch. Figures 8 and 42 in the council design code ([page 29](https://www.thametowncouncil.gov.uk/wp-content/uploads/2024/05/8c.-Thame-Detailed-Design-Codes-LR-Publication-06032023.pdf#page=29) and [page 51](https://www.thametowncouncil.gov.uk/wp-content/uploads/2024/05/8c.-Thame-Detailed-Design-Codes-LR-Publication-06032023.pdf#page=51)) informed the relative bay widths, decorative brickwork, circular windows, shop next door and historic lettering. The extract marks the former bank as vacant. The lettering depicts the photographed period. No reference photo is bundled.

The local surface survey shows heights around 11 m near a line 3 m behind the façade and a high sample around 12.4 m near one end. The front ridge is modelled at 10.96 m, the two parapet peaks at 11.86 m and chimney pots at 12.19 m above the local ground reference. The rear retains its fitted hip. These extra surfaces are separate from the roof statistics. The arch depth of 4.75 m, closed gate, ribs, fine stonework, refuge geometry and colour palette are estimates. The island position comes from [OSM node 1133965976](https://www.openstreetmap.org/node/1133965976). The passage is accessible up to the gate. There is no through route or accessible banking hall.

Next door, the two lower shop-window sections follow [the mapped edges of No. 15](https://www.openstreetmap.org/way/950078059). The upper façade spans their chord. The photograph shows a large first-floor casement and two attic sashes. The 1 m surface model reaches about 9.5 m at a depth of 3 m, which informed the 9.52 m front ridge. The additional front roof also participates in shot traces. The rear remains the original estimate.

After rendering, compare `build/bank-photo.png` with figure 8. The revised arch centres, measured from the façade midpoint towards No. 15, are −4.91, −1.96, 0.19, 2.36 and 5.14 m. Back-projecting the photographed outer arch courses suggested moving the carriage opening 0.36 m towards No. 15. The adjacent mapped party wall recedes about 1.60 m along the frontage in 11.76 m of depth. The passage now angles 0.45 m away from the shop over its 4.75 m depth, leaving just over 0.12 m of wall at the rear corner. This is an estimate of the interior. Automatic window frames are suppressed on that common wall.

Run `build/geo/bin/python bank_camera.py` to reproduce the two pinhole comparisons. Figure 8 uses the 1100 × 778 page image. The camera is fixed by eight hand-picked landmarks on the original model. The projected median discrepancy at ten other points fell from 8.0 to 3.2 pixels and the maximum from 22.2 to 7.7 pixels. The revised model used the same photograph to adjust the openings and circular windows. These points are no longer independent checks.

Figure 42 uses a separate fit to the four visible upper windows, fascia and right edge of the building on the 1250 px wide page. For eight points on the gables and arches outside that fit, the median discrepancy fell from 6.5 to 3.3 pixels and the maximum from 15.5 to 7.8 pixels. Both views assume a centred lens, no roll or distortion and a camera height between 1.3 and 2.1 m above the façade base. Both fits reached the lower bound. The second view is sensitive to perspective assumptions. An exploratory unconstrained planar fit extrapolated poorly above the windows and gave a worse median for the revised geometry. The figures indicate alignment under the stated camera model. They cannot establish survey accuracy or whole-image similarity.

Inspect `build/bank-stone.png`, `build/bank-crown.png` and `build/bank-entry.png` for the projecting sash rails, carved fans and flowers, stepped gable caps and fluted keystones. The carving patterns and depths interpret small details in the photographs. Run `build/geo/bin/python -B check_cornmarket.py` to check the circular window centres, jambs and rails in the Metal render and look for intrusive windows on the passage wall from both directions. The app tests the sloping passage footprint, paving, gate, vault, ribs and both walls with movement and shot traces. Use `build/passage.png` for the view looking back from the gate.

### High Street at Bell Lane

Choose **09 Bell Lane** on the Explore map. The yellow house straight ahead is [No. 24 High Street](https://historicengland.org.uk/listing/the-list/list-entry/1368750). Walk under its projecting upper storey to see the side door. Look back across the road for [Croft Cottage, No. 83](https://historicengland.org.uk/listing/the-list/list-entry/1047954). The Historic England entries describe the carriageway, gable, timber framing, brick infill, doors and window divisions. The photographs in [figure 33](https://www.thametowncouncil.gov.uk/wp-content/uploads/2024/05/8c.-Thame-Detailed-Design-Codes-LR-Publication-06032023.pdf#page=47) and [figure 86](https://www.thametowncouncil.gov.uk/wp-content/uploads/2024/05/8c.-Thame-Detailed-Design-Codes-LR-Publication-06032023.pdf#page=81) of the council design code guided the elevations, rooflines and paving. The photographs are excluded from the repository.

The cottage listing grid reference SP7048706082 falls within the 9.31 m end bay of a longer OS outline. The model splits off this bay, with a 4.39 m eave and 7.51 m ridge estimated from the surface model. The taller adjoining range and rear buildings remain approximate. Opposite, [No. 24](https://www.openstreetmap.org/way/152665091) occupies a 6.80 m frontage. The Georgian house, projecting bay and neighbouring frontage use OSM ways [152495463](https://www.openstreetmap.org/way/152495463), [152495183](https://www.openstreetmap.org/way/152495183) and [152665475](https://www.openstreetmap.org/way/152665475). The model adapts the street ends of the survey roofs to fit two cross-gables. Building divisions, colours and chimney positions are estimates. The passage width of 2.12 m, timber detailing, depth of 4.32 m and closed gate are inferred. There is no through route. Tests check movement, headroom, impacts on the gate, bay and ridge, and pavement heights.

After rendering, compare `build/croft-photo.png` with the figure 33 crop described in [bell_camera.py](bell_camera.py). Run `build/geo/bin/python -B bell_camera.py` to fit a centred pinhole camera to eight manually selected points. The fit reaches the 2.1 m camera height limit. Median and maximum errors are 17.7 and 39.8 pixels at 760 × 697, with the largest discrepancy at the right ridge end. Five window centres and the number plate excluded from the camera fit have median and maximum errors of 7.0 and 10.7 pixels. The same image guided the model, including adjustments to window placement. These figures measure alignment in one view. They cannot establish real-world dimensional accuracy. Other views include `build/croft.png`, `build/bell-row.png`, `build/bell-passage.png` and `build/stop-9.png`.

The street roof at No. 83 has 2,386 overlapping clay tile faces in 43 staggered courses and 31 half-round ridge tiles. The underlying roof plane receives hits across the narrow tile joints. The front door sits 104 mm behind the frontage and has its own impact test. Inspect `build/croft-detail.png` for the herringbone brick panels, sloping timber and recessed entry.

`check_walls.py` measures the dominant row spacing in five strips across the fitted roof view. Over 143 pixels of image height, the mean absolute difference from figure 33 fell from 4.2 courses with the previous surface pattern to 0.6 with the modelled tiles. The script includes the measured reference values and repeats the measurement on `build/bell-frames.png` if that crop is available. The same photograph guided the choice of tile spacing, so this measures fit to that view only. The physical tile count and door depth remain estimates.

#### High Street looking towards No. 24

Compare `build/row-photo.png` against [figure 35 of the council design code](https://www.thametowncouncil.gov.uk/wp-content/uploads/2024/05/8c.-Thame-Detailed-Design-Codes-LR-Publication-06032023.pdf#page=49). This photograph informed the first-floor sash positions, cream return wall, small two-light casement, black downpipes, slate roof above the red door, chimney stacks and raised dark base of the bay. The collision outline follows the revised bay. The windows simulate interiors. The number and contents of rooms have no survey basis.

Run `build/geo/bin/python -B row_camera.py` for the six-parameter camera fit to ten marked points. The fitted position reaches the 20 m distance limit and the 1.04 m lower height limit relative to the yellow building’s base. The ground falls towards the camera. The renderer checks player clearance at that position. The looser fit placed the eye inside the opposite building. At 1,026 × 867, the ten points have a median error of 14.7 pixels and a maximum of 44.4. At that same pose the projected centres of nine windows improved from a median error of 24.7 to 7.3 pixels and a maximum of 40.2 to 13.9. The window centres informed the façade adjustments and are excluded from the camera fit.

With the local photograph crop described in [row_camera.py](row_camera.py), the script also compares the first roof or chimney edge in 855 columns of the rendered and photographed skies. The median vertical difference is 11 pixels, the 95th percentile 25 and the maximum 45 near the right chimney. Lighting, chimneys, the right edge of the brick range, street furniture and the apparent position of the roundabout remain visibly different. This comparison checks one projection and does not establish surveyed dimensions.

### The Thatch at 29–30 High Street

The pub uses the 28.32 m street edge of OpenStreetMap way 153916967. [Historic England’s Grade II listing](https://historicengland.org.uk/listing/the-list/list-entry/1368751) identifies the change from tile to thatch, the gabled three-light dormer and the three swept two-light dormers. The timber layout, window proportions and hanging board draw on the [Fork & Talk street view](https://forkandtalk.com/2015/04/28/the-thatch-thame-review/), [CAMRA photographs](https://camra.org.uk/pubs/thatch-thame-115969) and [Bitten Oxford entrance detail](https://bittenoxford.co.uk/wp-content/uploads/2021/06/The-Thatch-exterior-1.jpg). These photographs are reference only. The sign artwork and roof surfaces are generated in the game.

Five robust fits to 114 one-metre Environment Agency surface samples give approximate ridge heights of 7.69, 6.71, 7.28, 6.50 and 5.26 m above the local ground reference. The median absolute residual within each section ranges from 7 to 20 cm. The residuals describe the fit to the survey. Individual architectural details have greater uncertainty. The model centres the ridges on the mapped building depth. Eaves, rear slopes, chimney profiles, colours and the dimensions of openings are estimates. The building is exterior only.

After `--test --render`, use `build/geo/bin/python -B check_thatch.py` with the survey raster in place. It refits the roof sections and measures the spacing of the four dormers in `build/thatch.png`. The cross-ratio of their image centres is about 1.51 against 1.55 in the Fork & Talk photograph. This comparison reduces sensitivity to camera angle. The dormers sit at slightly different heights and depths, so it only tests approximate spacing. Inspect `build/thatch-row.png`, `build/thatch-west.png` and `build/thatch-sign.png` for the two approaches and the projecting board. The game tests check contact with the roof sections, sign, doors and windows and clearance beneath the board.

### Museum and church

The Thame Museum model at 79 High Street uses the 14.55 m front edge of the mapped footprint. The 1 m surface survey indicates a lower street range with a taller gallery behind it. The comparison view in `build/museum.png` and the playable stop in `build/stop-3.png` face the entrance. The [museum’s exterior photograph](https://thamemuseum.org/wp-content/uploads/2023/09/Museum-Outside-Front-3-1024x661.webp) and [council condition report, page 2](https://www.thametowncouncil.gov.uk/wp-content/uploads/2024/02/15a.-Museum-Building-Condition-Summary-Report.pdf#page=2) informed the three arched sashes, door and fanlight, brick banding, four stacks, signboard and planting. The crest, side entrance, chimney heights, rear and paved forecourt are approximations. The entrance is closed. Build checks cover the viewpoint direction, doorway approach, obstacle positions and visibility through the façade.

The [2024 condition report, appendix B, photographs 4–6](https://www.thametowncouncil.gov.uk/wp-content/uploads/2024/02/15a.-Museum-Building-Condition-Summary-Report.pdf#page=16) shows a flat roof with standing seams and a long glazed lantern over the main gallery. Compare `build/gallery.png` and `build/gallery-plan.png` with that page. The ten bays on each pitch, end panes and raised perimeter coping follow the photographs. Pane colours simulate diffuse glazing. The underside, small connecting roofs and high windows are estimates. The former court’s stone relief, arch keystones, brick piers, painted noticeboard and planting are interpreted from the exterior views. The carving and poster contents are illustrative. Compare `build/court-west.png` with the report cover.

Run `build/geo/bin/python -B check_museum.py` after `--test --render` with the survey downloads present. The check aligns the surface returns to the footprint by shifting them 0.86 m along the frontage and 2.36 m towards the rear, leaving the game map unchanged. This approximate local registration places the flat return and its raised central strip over the gallery. Relative to the entrance datum, 60 deck samples have a median height of 7.099 m and six central samples have a median of 8.815 m. Median absolute differences from the model’s 7.11 m deck and 8.85 m ridge are 0.026 and 0.035 m. These are in-sample height comparisons. They do not establish centimetre accuracy in plan. The overhead image test checks spacing and counts for 21 deck seams and 11 glazing bars on each side.

The same script rectifies the front wall in the museum photograph and the fixed render using four manually chosen corners. The centres of the three sashes and the door are marked in the photograph and detected from dark pixels in the render. In left-to-right order, the rendered centres lie 0.47%, 1.27%, 2.03% and 1.63% of the wall width to the right of the photographic marks. Part of the left edge is hidden by a tree in the photograph. The check compares horizontal placement only.

The player can climb the three main treads and four side treads to the closed doors. The renderer and stone footstep queries share the tread dimensions. Gunfire uses the structural triangles, including the gallery leadwork, lantern glass and framing. Small carved details and foliage are decorative. Build tests walk both approaches at 1 cm intervals and check impacts on the steps, gallery roof, lantern sides, street roof and in the clear air above the ridge.

### St Mary’s Church

Choose **02 St Mary’s Church** in Explore. Follow the left path to walk under the south porch as far as the closed plank doors. The tests walk this approach and check the bench, side pier, vault, door, tower and churchyard wall. The close views are `build/porch.png`, `build/vault.png` and `build/belfry.png`.

The [mapped plan](https://www.openstreetmap.org/way/97558663) and one-metre terrain and surface survey place the two offset transepts, 4.42 m wide porch, aisles, chancel and approximately 27 m crossing tower. [Historic England’s Grade I listing](https://historicengland.org.uk/listing/the-list/list-entry/1194053) informed the window divisions, stone dressings, tower, battlements, two vaulted bays, bench and upper niche. The inner doors mark the limit of the playable area here. The exact window tracery, masonry, figure, clock markings, north elevation and porch decoration are approximations.

Compare `build/church-photo.png` with [figure 55, page 60 of the town design code](https://www.thametowncouncil.gov.uk/wp-content/uploads/2024/05/8c.-Thame-Detailed-Design-Codes-LR-Publication-06032023.pdf#page=60). Run `build/geo/bin/python church_camera.py` to reproduce the camera fit. Eight points on the tower, transept and chancel give a median projection error of 4.7 pixels in the 670 × 652 reference crop. Six other points give a median of 5.75 and a maximum of 13.5 pixels. The same image informed the proportions, so these numbers measure registration only. The camera height reached the lower fit bound of 1.3 m above the church datum. The actual photographic position is uncertain. The foreground wall falls outside the fitted framing. See `build/church-wall.png` for the roadside view and `build/stop-2.png` for the playable approach.

#### Southwest tower and porch

Compare `build/belfry-photo.png` with [Basher Eyre’s Geograph photograph 3990900](https://commons.wikimedia.org/wiki/File:St_Mary,_Thame,_tower_-_geograph.org.uk_-_3990900.jpg) ([CC BY-SA 2.0](https://creativecommons.org/licenses/by-sa/2.0/)). The photograph informed the recessed pairs of openings, two levels of stone arches, horizontal divisions, narrow slit, cornice, gold Roman numerals and porch parapet. The game uses original geometry and does not include that photograph. The clock reads about 1:55 and stays fixed. The southern openings have an estimated 59 cm recess. The model repeats the bell openings on four sides and the clock on the opposite wall. Details beyond the photographed faces are uncertain.

Run `build/geo/bin/python -B belfry_camera.py` for the six-parameter camera fit. In the 640 × 480 photograph, 12 marked tower and porch corners give a median error of 9.8 pixels and a maximum of 24.6 pixels at the entrance arch. Seven additional features, including the clock centre and the two transoms, give a median of 10.2 pixels and a maximum of 15.5 pixels. The camera height reached the upper bound of 2.1 m above the church datum. The fit measures a single view. Differences remain in the porch proportions, tracery, statue, tree cover and surrounding graves.

The walls use [Stone Wall 02](https://polyhaven.com/a/stone_wall_02), photographed by Charlotte Baglioni and processed by Dario Barresi, under [Poly Haven’s CC0 licence](https://polyhaven.com/license). The game removes the brown cast of the scan, applies a paler limestone tint and varies the colour by course. The masonry pattern and weathering are illustrative. The two 2048 × 2048 source images are in `Materials/`.

The build tests shots against the dial, mullions, transoms, screens and battlements, including clear space between merlons. After `--test --render`, run `build/geo/bin/python -B check_belfry.py` to check the gold markings in all twelve sectors, the four shadowed openings, their transoms and stone detail on either side of the belfry.

The low wall follows the short western roadside edge of the [mapped churchyard](https://www.openstreetmap.org/way/40521399). The coping, lamp, pollarded tree shapes and varied grave markers are illustrative. Marker positions avoid mapped paths and do not identify individual burials.

Most streams follow mapped lines with estimated widths. Watkins Bridge has a walkable deck and solid rails. Water has no swimming or buoyancy simulation.

The large OS terrace polygon overlaps existing footprints. Nine additional blocks fill gaps on the southwest side of High Street using the roof survey cross sections. Their divisions, heights and depths are estimates. Shop names use mapped points and way names with approximate assignments. Shop colours, display windows and awnings are illustrative and occupancy may have changed. The bus stop, bench and bin positions use mapped points. Road signs, vehicles and shelter dimensions are illustrative. The data extract includes 19 parking areas near the centre and six mapped bays, four with parked cars. Business Park parking is modelled separately. Selected props block movement.

Brick courses follow the wall direction, and slate and clay courses follow roof slopes. Within 320 m of the Town Hall, generic windows and doors use estimated casement or sash divisions, sills, lintels and ironmongery. Detail is grouped in 32 m cells and culled beyond 81 m from each cell centre. The base window and door shapes remain visible at distance.

The daylight sky is generated by `build/geo/bin/python sky.py` after installing the survey environment. The checked-in panorama is ready to use. The renderer shades central pavements using a blurred footprint mask. Upper windows approximate reflections from the viewing direction. Shop panes use the rendered street views described above.

### Contact shading

[ContactLight.swift](ContactLight.swift) uses the depth from the player camera to reduce light near projections, including the timbers at The Thatch, museum window reveals and Chinnor Road door frames. The Metal pass reconstructs the local surface orientation, compares eight directions at three distances and smooths the result using neighbouring depths. A 59 cm search radius is capped at 48 pixels. The effect fades out between 22 and 37 m and is suppressed within 72 cm of the camera to keep the weapon clear. It runs inside the active viewport before compositing the HUD. The map preview, stills and recorded runs use the same pass. The baked reflection cameras are unchanged.

Only surfaces visible in the depth buffer contribute. Overhangs can lose some shading at the edge of the screen and fine or moving edges can show grain. The filter attenuates the resolved colour, including some direct light. The world-space sun and ground shadow maps still supply the larger-scale lighting.

Run this comparison from the repository root after building. The two captures keep the camera, geometry, sample counts and time fixed. The first run disables the depth effect. The second restores the usual captures in `build`.

```sh
app=build/Thame.app/Contents/MacOS/Thame
mkdir -p build/contact-control
"$app" --test --render --no-contact-light
cp build/{street,stop-1,stop-10,museum,thatch,thatch-sign}.png build/contact-control/
"$app" --test --render
build/geo/bin/python -B check_contact_light.py build/contact-control
```

On an M4 at 1920 × 1080 with 2× MSAA, a simulated controller replay of Museum Run presented all 1,513 frames at 52.67 fps. It cleared eight drones in 15 shots. One presentation interval reached 37.95 ms. Median GPU time was 7.00 ms against 5.74 ms in the preceding build on the same route. A separate 16-stop tour presented all 2,032 frames at 52.70 fps, with no presentation intervals over 25 ms. These are individual runs on a display refreshing at about 52.7 Hz.

### Haze and distant foliage

The game camera and reflection cameras share a 400 m far plane. The daytime atmosphere fades from 90 m to full haze at 370 m on a quadratic curve. The generated panorama uses the same pale blue as the fog below the horizon, with a gradual transition to cloud and sky above it. These settings are an artistic choice for visibility. They do not model local weather. The foliage shader applies its 0.43 coverage cutoff before fog and makes surviving samples opaque. This prevents translucent texture edges from leaving dark outlines around distant trees. Regenerate all four reflection atlases after changing the sky or atmospheric settings.

After `--test --render`, run `build/geo/bin/python -B check_haze.py`. It checks the sky, four elevated views, the trees beyond Town Hall and a nearby canopy at the business park. The test counts pixels more than 20 brightness levels darker than the median in a 5 × 5 neighbourhood. The five skyline regions had 7,196 such pixels before the change and 40 afterwards. This metric also catches some ordinary edges. In two fixed middle-distance regions, the standard deviation of mean RGB increased from 16 to 27 at the business park and from 9.5 to 16 over the terraces. The check guards against obscuring those details by increasing haze.

Two M4 Business Park controller replays with the revised atmosphere at 1920 × 1080 averaged 52.31 fps each. They presented all 2,945 frames. Both had an extended interval at the sunlight update around 6.98 s, measuring 75.89 and 37.95 ms. The second run’s longest interval was 56.92 ms at 0.68 s. Two 16-stop tours presented all 4,046 frames at 52.52 and 52.42 fps, with a worst interval of 132.82 ms at stop 09 on the repeat. A displayed frame can still arrive late. These runs show a timing problem during some lighting updates and do not isolate its cause.

### Static sunlight

[Sunlight.swift](Sunlight.swift) draws the town into two 4096 × 4096 Metal height maps. Each texel records the highest surface along the sun ray and the height directly overhead. The 128 m and 512 m views use 128 MiB together, plus scene buffers. They shift in 32 m and 128 m steps. The projection stays aligned to the town grid, so a stationary street does not need to be redrawn into these textures on every frame. The build reads the ridge and projected clock turret back from the GPU and checks their heights across grid changes.

The renderer keeps a world point at a fixed texel address, wrapping around the edges of each texture. Crossing a single grid line retains three quarters of the old projection in place. Each projection covers a four-by-four grid of fixed world squares. At load time the renderer indexes each group of shadow casters by every square touched by its projected bounds. The index stores offsets into the geometry lists. Both sides include geometry exactly on a boundary. This preserves the same draw order and edge coverage as scanning the complete lists. The ground, vehicle, glove, grass, leaf and water shaders all use the same wrap convention. For batches with more than 4,096 triangles, the sunlight pass groups indices into 16 m squares. Each group keeps the full extents of the triangles and their projected shadows. Diagonal moves and longer jumps reuse every square still inside the new bounds. A jump with no shared area replaces all 16 squares of that map.

The earlier build with Pearce Memorial Gardens had 9,718 geometry groups, with 50,267 references across 3,827 nonempty squares at both scales. The same 4 MiB working texture renders each square at a local origin before copying it into the wrapped map. `--reference-sunlight` skips the index and scans the complete geometry lists per square. This is separate from `--full-sunlight`, which controls whether overlapping map regions are retained.

The renderer packs neighbouring groups from each mesh together in index memory. It orders 16 m squares by their containing 128 m and 32 m squares, including negative coordinates. On each sunlight projection it combines consecutive ranges from the same buffer into one Metal draw. Any gap, including an alignment pad between 16-bit index ranges, ends the draw. This changes neither the number of submitted triangles nor the shadow resolution. Before the directional crown update, the complete index covered 3,826 occupied squares and 9,854 geometry groups. The 50,747 group references took 41,481 draws across the index, a reduction of 18.3%. Each frame uses only the squares it needs.

Run `build/Thame.app/Contents/MacOS/Thame --test --check-sunlight` to validate all occupied squares. The test scans every geometry group for each square and verifies that the ranges expand to exactly the expected sequence of buffers, offsets, origins and index counts. It also compares both 4096² GPU maps byte for byte with uncombined full scans at the 21 camera tour locations. Add `--separate-casters` to a live tour for the indexed comparison with one draw per range. Keep the same executable for both runs so the index ordering and other settings match.

Four 1080p M4 tours ran in grouped, separate, separate, grouped order. With 40 direct jumps per path, median arrival simulation and encoding fell from 4.87 to 4.68 ms and median whole-frame GPU time fell from 12.72 to 11.04 ms. Grouping had 11 arrivals over 25 ms versus seven with separate draws. The longest gaps were 75.89 and 56.92 ms respectively. Both paths reached the Elms Park footway in 18.97 and 37.95 ms on their two runs. The earlier 132.82 ms hitch did not recur, but the timing variation leaves the cause unresolved. Grouping reduces submission count. A frame pacing improvement remains unproven.

The live map test presented 816 frames at 52.58 fps and all 16 travel confirmations took 18.97 ms each. Business Park cleared nine drones in 20 shots with 60 shield remaining. The run presented 1,478 frames at 52.53 fps and all eleven sunlight crossings took 18.97 ms each. Four other intervals exceeded 25 ms. Against the previous executable at `353b539`, `check_mesh_views.py --surfaces` found four changed pixels in 24,182,982 across 32 views. The largest channel change was two levels. The default 16-view comparison found one changed pixel in 14,139,904, by one level.

The following measurements predate draw grouping. Two fresh M4 tours per path with `--live-profile --full-hd --tour` measured 30 arrivals per version. The control used a full geometry scan and one square per pass. The indexed runs used the same square resolution and working texture. [check_frames.py](check_frames.py) separates simulation and encoding after drawable acquisition from GPU duration for the whole arrival frame. Both figures include the rest of the scene.

| Arrival measure at 1920 × 1080 | Full scan | Indexed |
|---|---:|---:|
| Median simulation and encoding | 5.72 ms | 4.51 ms |
| Median GPU time | 12.74 ms | 12.95 ms |
| Presentation gaps above 25 ms | 10 of 30 | 8 of 30 |
| Longest arrival gap | 113.84 ms | 37.95 ms |

The index reduced CPU work in this sample. The worst gaps varied considerably between launches. A trial grouping eight squares per render pass needed another 28 MiB of working textures and still had a 94.87 ms arrival gap. The shipped path keeps one square per pass. A separate Business Park controller replay presented 1,478 frames at 52.56 fps and cleared nine drones in 20 shots. All 44 incoming squares came from prefetch, yet one crossing had a 56.92 ms gap. Travel and mid-course hitches remain possible.

During live movement the renderer looks up to four metres ahead of each grid edge. When the camera moves towards an edge, the renderer submits one incoming square after the display command buffer on a separate Metal queue. Only one preparation can be in flight. Nine private textures (up to 36 MiB) hold two incoming strips and the diagonal corner. Each entry is keyed by world coordinates and projection scale. Static geometry stays immutable. Drone shadows update separately.

The display queue only uses completed tiles. It copies them into the wrapped map at the crossing. A late or unavailable tile uses the ordinary redraw path, as does a fast-travel destination with no cache entries. The producer leaves each tile alone until the last command buffer reading it finishes. If fewer textures are available, the cache can hold fewer squares. Use `--no-sunlight-prefetch` for the on-demand control. Offline reflection captures skip the cache.

Run `build/Thame.app/Contents/MacOS/Thame --test --check-sunlight` to compare each incremental update with a complete redraw at the same camera position. At all sixteen Explore destinations and the five extra camera tour locations the test compares both projections with fresh maps rendered by scanning every group of casters. Two closed loops around the Town Hall cross all four edges in both maps. The test compares every byte of both height channels, including strip seams and previously populated areas that should have become empty. With all nine slots available the test also approaches four straight edges and two corners per scale on separate producer and display queues, checks the number of cache hits, and jumps to the business park. The two 64 MiB readback buffers exist only during this check.

Live profiles count partial updates in `sunlight_slides`, a subset of `sunlight_updates`. The frame audit separates whole-frame GPU times for partial updates from those that include a full redraw. Add `--full-sunlight` to a live profile to force every grid crossing to redraw the entire wrapped projection.

The CSV also records cumulative tile submissions (`sunlight_prepared`), copies from completed tiles (`sunlight_hits`), synchronous draws (`sunlight_immediate`), completed preparation time (`prefetch_gpu_ms`) and failures (`prefetch_errors`). The time is the sum of individual GPU durations on the preparation queue. It can overlap display work. Run `python3 -B check_events.py build/live.csv build/events.csv` after a `--live-profile --full-hd --controller-replay --course 5 --event-probe` run. The audit checks the installed tile count against map shifts and reports preparation and crossing frames separately. The frame following a submission can still be waiting for its tile to finish.

On the M4, three consecutive 1080p Business Park replays cleared nine drones in 20 shots with 60 shield left. All frames were presented. The middle run disabled preparation on the same binary.

| Preparation | Tiles copied / drawn on demand | Median crossing GPU time | Crossings over 25 ms | All intervals over 25 ms | Median sample to display |
|---|---:|---:|---:|---:|---:|
| Enabled | 44 / 0 | 6.72 ms | 0 of 11 | 3 | 36.70 ms |
| Disabled | 0 / 44 | 12.24 ms | 4 of 11 | 11 | 55.65 ms |
| Enabled | 44 / 0 | 6.93 ms | 0 of 11 | 1 | 55.69 ms |

Each enabled replay submitted 45 tiles. Their median GPU times were 0.60 and 0.51 ms, with a maximum of 4.71 ms across both runs. The crossing measurements exclude that earlier work. Median GPU-end-to-display delay varied by a refresh interval across runs, so these results do not establish an input latency improvement. The 16-stop travel tour presented 2,020 frames at 52.42 fps. It needed 437 on-demand tiles, with no prepared tiles. Seven of the 15 jumps exceeded 25 ms and the slowest took 56.92 ms.

On this M4, three 1920 × 1080 Museum Run controller replays with the event probe presented all 4,539 submitted frames. The 30 frames that crossed sunlight grids had a median whole-frame GPU time of 8.17 ms and a maximum of 10.49 ms. All 30 displayed at the usual 18.97 ms interval. Six other intervals reached 37.95 ms, at the beginning of each run and around 1.37 s. The display link switched to direct Metal presentation in all three tests. An earlier build with full camera-centred projections recorded six gaps over 25 ms at the same 30 crossings and 21 overall. That build stayed on the shared Core Animation transaction path, so the two sets of timings alone cannot isolate the effect of this change.

A control replay on the same tiled build with `--full-sunlight` also used direct presentation. Its ten full redraw frames took a median 9.82 ms and a maximum 11.89 ms on the GPU. They all reached the next refresh too. This sample supports a GPU time saving at grid crossings. It does not establish a frame rate gain from partial updates alone. The registered scenery allocation grew from 1,051,246,592 to 1,059,553,280 bytes including the target and index groups.

A full-HD 16-stop Explore tour presented all 2,032 frames at 52.68 fps. All 15 arrivals included a full redraw of at least one map and arrived 18.97 ms apart from their preceding frame. One other interval was 37.95 ms. Water, grass, ground, vehicle and window checks passed. Across 14 matched views from before and after the change, ten pixels differed by more than 25 levels in any 8-bit RGB channel. The new tile projections can change fine rasterisation at edges compared with the earlier camera-centred maps.

The shader filters sunlight across both scales and samples surrounding heights to darken ground near walls and objects. Leaf clusters and bank vegetation cast shadows through the same cutouts used in the scene. The sun direction is an artistic choice. Shadow detail blends between 36 and 46 m and fades out by 189 m in projected coordinates. The foliage, fittings and buildings are static. Moving equipment is excluded from these cached maps. Run `bash build.sh --bake-glass` after lighting or streetscape changes to update window reflections. Inspect `build/hall.png`, `build/stop-2.png` and `build/stop-6.png` after a render for turret, churchyard and canopy shadows.

### Moving sunlight and cover

[DroneShadow.swift](DroneShadow.swift) extracts the body, warning lens and two rotor meshes after SceneKit has applied their dimensions. A separate 256 × 256 Metal texture follows the drone, covering four metres in the same sunlight projection as the streets. It costs 1 MiB. The shader uses the highest surface along each ray and filters the edge over four texels. Combining the stronger of the static and moving shadows avoids double-darkening existing shade. Entering Explore or clearing the last drone clears the moving texture once. The `sunlight_updates` counter in live profiles continues to count only the two static maps.

The drone, sleeves, gloves and weapon sample nearby scenery for shade. Emissive indicators stay visible. This approximates the loss of direct light on the existing materials. The first-person model remains compressed near the camera and does not cast a player shadow. The drone casts onto opaque scenery, excluding the separate foliage and reflective glass passes. The spinning blades use their instantaneous pose, without motion blur.

Run `bash build.sh` for Metal readback tests covering 13 poses, clipping, target disappearance, restoration and static map reuse. The render suite writes `drone-lit.png`, `drone-bank.png` and `drone-empty.png` from the same camera. Compare `weapon-day.png` and `weapon-shade.png` for the same weapon pose on Cornmarket and inside the bank passage. After rendering, run `build/geo/bin/python check_lighting.py` with NumPy and Rasterio to measure the shadow movement, receiver brightness change and stability of the illuminated indicators in the saved frames.

On the Apple M4 with the approximately 53 Hz display, the 1920 × 1080 controller replay with moving lighting presented all 876 frames at 52.64 fps. GPU time was 6.38 ms median and 8.18 ms at the 95th percentile. The 12-location Explore sweep presented all 1,522 frames at 52.67 fps. Each run had one frame interval above 25 ms. These are scripted tests with no physical gamepad. The display limits the result, so neither run verifies 60 Hz or 120 Hz presentation.

## Work ahead

Review the southwest gameplay boundary with a local player, check roof shapes and canopy positions, and match façades against dated photographs. Improve moving-object lighting, road junctions, shopfronts and street furniture. Refine finger articulation, close interaction with decorative props and environmental audio. Playtest mouse and controller response, listen to the audio output and check pacing on 60 Hz and high-refresh displays before treating this as a release.
