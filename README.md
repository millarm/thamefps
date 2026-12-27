# Thame • High Street

A native Mac first-person prototype in Swift, SceneKit and Metal. The display link requires macOS 14 or newer. Build with Xcode's command-line tools from this directory.

```sh
bash build.sh
open build/Thame.app
```

Press **E** or controller **Y** at the start screen to explore without a weapon, targets or time limit. The display shows your location (Swan Walk, Church Meadow, the tennis courts, the bowling green, a sports pitch or the nearest named road within 45 m), compass heading and ground elevation in metres above Ordnance Datum. Pause before switching modes. Entering Explore from a challenge starts you at Cornmarket.

In Explore, approach either yellow button box at the Cornmarket crossing and face it from the dropped kerb. Press **Space**, click or squeeze the right trigger when prompted. The button moves, **WAIT** lights up and both signal posts change together.

Press **M** or D-pad up in Explore to open the north-up map and release the mouse pointer. The orange arrow shows your location and heading. Click a numbered pin or destination row, or use the up and down arrows or D-pad, to preview a stop. The live view above the list looks out from the selected arrival point. Choose **Travel** with Return or A to go there. Close the map with M, Escape or B to stay where you are. The map is disabled during challenges.

To walk there, choose **Set waypoint** with P or controller X. The map closes. Follow the orange arrow and remaining walking distance at the top of the screen. LEFT and RIGHT cues give the distance to the next bend. Reopen the map to see the solid orange route and the walking distance to the marked stop. Other stops still show straight-line distances. The game recalculates if you leave the route. To remove the waypoint, reopen the map, select the marked stop and press P or X again. Selecting a different waypoint replaces the current one. The marker clears within 3 m when the destination is reachable in a straight walk, or when you fast travel.

To mark your own destination, **right-click or Control-click** the map. With a controller, move the right stick and press **X** to drop the pin. Custom pins use the same walking directions. A dotted line shows the direct bearing while a route is being calculated. If no path is found, the display says **DIRECT** and keeps that bearing. Only numbered stops support fast travel. If the point is blocked, the game searches up to 8 m away for clear ground. A point outside the boundary or with no clear ground nearby leaves the old waypoint intact. Press **Delete** or controller **Y** on the map to clear the waypoint without closing the map.

Use **← / →** or the **D-pad left and right** on the start, pause or result screen to browse nine 90-second courses. The camera moves to the start and the map shows the route, with orange for the starting point and cyan for the drone positions. **Click, Return or A** commits the selection. **Escape or B** cancels a preview and restores the previous screen. A paused run keeps its current drone, armour damage, ammo and timer while you browse. Starting another course replaces that run.

| Course | Route length | Drones | Hits required | 60 Hz scripted time |
|---|---:|---:|---:|---:|
| 01 High Street | 126 m | 6 | 6 | 16.57 s |
| 02 Chinnor Road | 203 m | 8 | 12 | 27.23 s |
| 03 Museum Run | 210 m | 8 | 15 | 28.64 s |
| 04 Lea Park | 239 m | 10 | 19 | 33.97 s |
| 05 Business Park | 210 m | 9 | 20 | 28.06 s |
| 06 Touchline | 268 m | 12 | 26 | 32.48 s |
| 07 Crescent Circuit | 277 m | 13 | 28 | 53.82 s |
| 08 Swan Walk | 61 m | 9 | 19 | 14.49 s |
| 09 Cornmarket | 127 m | 10 | 20 | 21.47 s |

For **Cornmarket**, press **←** or **D-pad left** once from High Street, then **Return** or **A**. Start in the aisle on the Birdcage terrace. Fire between the planters, sprint into the square and turn right past the bakery. When the fifth drone falls, turn around and follow the return flight towards the pub. The first cell lasts through the sixth drone if every shot lands. The final target has two armour rings and flies low over the pavement.

For **Swan Walk**, press **←** or **D-pad left** twice from High Street, then **Return** or **A**. Enter the hotel passage, follow the shops around the bend and exit through the rear passage. With no misses the cell runs out on the sixth drone. Take cover for the recharge. The final drone climbs above the service lane.

For **Touchline**, press **←** or **D-pad left** four times from High Street, then **Return** or **A**. Follow the near touchline, turn across the pitch and head back on the opposite side. The final three targets cut through midfield. The drones climb and dive in alternating directions. Track the orange core through the turn and sidestep incoming fire while recharging. A perfect run still needs two recharges.

For **Crescent Circuit**, press **←** or **D-pad left** three times from High Street, then **Return** or **A**. Enter from Mays Field, follow the west path to the pavilion and turn right. The drones fly figure eights, climbing higher and weaving farther sideways over the open lawn. Cut across the grass to the east path and follow it back to the street. Leave room to sidestep during both recharges.

Destroy the drones in sequence. An orange chevron points towards the active drone when its centre leaves the screen. It accounts for the narrower view while aiming. Aim at the orange core and hold the trigger to keep firing. Each blue ring takes one extra hit. A metallic sound and an extinguished ring confirm armour damage. The bars under the range indicator show the remaining hits. Armour damage leaves the drone’s attack charge intact. Within 32 m a visible drone charges a pulse and gives an audible warning. Break line of sight to drain its charge. When **SIDESTEP** appears, move sideways with A or D or the left stick. A split orange arc points towards the source of the shot, even if the chevron has moved to the next drone. **PULSE CLEAR** means the shot would miss at your current position. Stepping back into its path can still cost you shield. Each hit costs 20 shield points. Five hits end the run. The weapon carries 12 charges and recharges automatically when empty. On courses 3–8 you need at least one recharge. Press R or X between encounters to recharge early.

If the drone stays behind cover for more than 0.38 seconds, look below its range for **CLEAR VIEW**. Follow the cyan arrow with the left stick or movement keys. It points to a nearby spot where you can see the drone. The white range above still measures the distance to the drone. **STAND FOR VIEW** means rising from a crouch should be enough. These hints are optional. Staying behind cover can help you recharge.

[SightGuide.swift](SightGuide.swift) checks for a straight walk of up to 8 m using the game's collision checks every 16 cm or less. It samples one candidate per HUD refresh for drones within 64 m and tests the view now and at estimated walking arrival. It does not plan around multiple corners. A moving drone can disappear again before you get there. Run `build/geo/bin/python -B check_sight.py` after the render tests to check the arrows from both sides of the Swan Hotel entrance.

The result shows time, shots and accuracy. The game stores the fastest successful time per course in local Mac preferences. Automated profiles and replays never set personal records. Click, press Return or A to retry. Course length is the distance from the starting point through all drone anchors. You can move freely inside the playable town and take shots from a distance.

After each drone, **SPLIT** appears below the timer for 2.4 seconds. It shows the time from the start to that drone until you have a personal best with splits. On later attempts it shows how far ahead or behind you were at the same drone in your fastest successful run. Armour hits do not end a split. The last drone takes you straight to the results.

Pause or finish to see **Time per drone**. Each bar includes movement, shooting and reloading since the previous drone. The white mark shows how long that part took in your best run. Cyan means you matched or improved on it and orange means you took longer. The top figure compares your total through the last completed drone. The footer identifies the single largest time loss, so you can see where to improve even after a new best. Without a previous split history it shows your longest completed section. A new record is compared with the run it replaced until you retry.

Existing times from older builds still count. Their individual splits become available when you beat that time. The game saves the cumulative times locally under `thame.courseSplits.v1` alongside `thame.courseBest.v1`. Incomplete or out-of-order splits and splits that disagree with the saved finish are ignored. Pausing and cancelling a course preview keeps your current splits. Retrying resets them.

| Action | Keyboard and mouse | Extended gamepad |
|---|---|---|
| Move and look | WASD and mouse | Left and right sticks |
| Sprint | Shift | Press left stick |
| Crouch | Hold C | Hold left shoulder |
| Aim | Hold Q or the right mouse button | Left trigger |
| Fire | Space or the left mouse button | Right trigger |
| Reload | R | X |
| Start, resume or retry | Click or Return | A |
| Browse courses while paused | Left and right arrows | D-pad left and right |
| Cancel preview | Escape | B |
| Toggle vibration in menus, if supported | V | Right shoulder |
| Open aiming settings in menus | Tab or click Aiming | X |
| Pause and release cursor | Escape | Menu |
| Switch modes while paused | E | Y |

**Playing on a Mac trackpad** — Press Return to start. Move one finger to look, hold **Q** to aim and tap **Space** to shoot. Keep Space down for repeated shots. You can also hold Q and click. Releasing one control leaves the other active if both are down. Pausing clears held mouse and keyboard actions. These shortcuts use the physical Q and Space positions on a US keyboard.

The game uses the first connected controller with an extended gamepad profile. Menu actions respond once per press, except for holding left or right to adjust an aiming slider. Pause takes precedence over a simultaneous resume press. Holding D-pad up while opening the map leaves the selection where it was.

During combat, a quick right-trigger or X press can start and finish between two input polls. The game listens for these presses and carries one tap per action to the next physics step. Holding the trigger still gives continuous fire. Press **R** or controller **X** once to recharge a partially spent cell. Holding reload through the swap lets you continue shooting when the fresh cell latches. It will only recharge again on a new press or when empty. Multiple taps of the same button within one poll interval merge. A fresh trigger press or click during the final five simulation ticks (up to 41.7 ms) before the next shot or the end of a recharge reserves one pulse. It fires as soon as the weapon is ready, even if you have already released the button. An earlier tap expires on the next step. Cover along the firing direction, starting a new recharge or pausing cancels the reservation. Holding the trigger keeps the usual rate of fire and cannot build up extra shots. Pausing discards pending combat actions and detaches the handlers. The map and menus retain their normal button polling.

## Opening flight and photo mode

The game opens with a 15-second flight over the town. Press any key, click or press a controller button to skip it. It does not run when macOS is set to reduce motion, or with `--no-opening`. The route is invented. The build tests check that it meets no building and ends exactly at the first view.

In Explore, press P or D-pad down for photo mode. Move with WASD or the left stick, look with the mouse or right stick, and rise or drop with Space and C or the shoulder buttons. Scroll or use the triggers to zoom. Return, a click or A saves a picture at least 2,560 pixels wide in `Pictures/Thame`, with the OpenStreetMap credit. P or Esc leaves. The camera stays within 80 m of the player and 60 m above the ground, and walls stop it.

`--look-opening` draws eight moments of the flight as `build/opening-*.png`. `--time-opening` plays the flight, prints its frame rate, tests skipping it and using photo mode through the real key handlers, saves one picture in `build/photos` and exits.

## Aiming settings

Press **Tab** or **X** at the start, pause or results screen. Use up and down to select a row, then left and right to adjust it. You can also drag a slider or click an inversion switch. **Return / A** saves the changes on this Mac and returns to the previous menu. **Escape / B** discards them. **R / Y** previews the defaults, which you can apply or cancel.

Mouse and right-stick speeds each range from 25% to 200%. Aimed sensitivity scales both from 25% to 150% as you zoom in. All three default to 100%. The stick dead zone ranges from 0% to 35% and defaults to 13%. Vertical inversion is independent for each device and starts off. These adjustments leave walking and the map cursor unchanged.

With a controller connected, release the right stick. If the cyan dot drifts off centre, raise the dead zone until it stays centred. The orange dot tracks the physical input. The cyan dot shows the direction and fraction of full deflection after the dead zone, response curve and inversion. The two turn rates below include sensitivity and show degrees per second from the hip and while aiming.

The native `--test` run uses an isolated preferences suite and a software gamepad to check saved values, D-pad holds, slider dragging and turn angles at 30, 60, 120, 144 and 240 Hz. After `--test --render`, run `build/geo/bin/python -B check_aim.py` to verify the two rendered panel sizes and stick positions.

## Shield direction and controller vibration

A red arc with a white centre mark points back along the pulse that struck your shield. A hit from behind appears below the sight. Turning moves the arc around the sight for 0.45 seconds. The orange chevron still points towards the current drone. If you destroyed the shooter before its pulse arrived, these can point in different directions. The strike sound uses the incoming bearing at impact, independently of the current target. A vertical or coincident strike has no horizontal direction, so the sound is centred and only the red screen edges flash.

On a controller that reports haptics, press **V** or the **right shoulder button** on the start, pause or results screen to toggle vibration. The game remembers this setting on this Mac. Vibration starts enabled and only operates in challenges. You can feel a short recoil, a sharper second tap on armour or a heavier follow-through on a destroyed drone. Two light beats signal an attack warning. A shield hit overrides recoil. A low pulse starts a recharge. A light tap marks the cell release, a firmer pulse signals that it has seated, and a short click confirms the weapon is ready. An attack warning or a shield hit takes priority over the latch feedback.

[Rumble.swift](Rumble.swift) uses the active extended controller’s default actuator group. It prepares the nine Core Haptics patterns on a serial queue and drops feedback delayed more than 65 ms. A blocked trigger produces no recoil. Pausing, disconnecting or leaving the game releases the engine. A final course hit can finish for up to 200 ms on the results screen. An engine interruption invalidates the players for recreation on the next event. Controllers without haptics retain the visual and stereo cues.

Run `build/Thame.app/Contents/MacOS/Thame --test --render`, then `build/geo/bin/python -B check_incoming.py`. The simulation checks a pulse that outlives its shooter at 30, 60, 120, 144 and 240 Hz. The offline mixer test separates simultaneous damage and return fire on opposite channels. The image test compares four matched pairs including `build/shield-right.png` and `build/shield-right-clear.png`. It checks the arc, centre highlight and unobstructed aim point. The native tests construct all patterns and exercise held buttons and an unsupported controller snapshot. These tests do not measure physical vibration or latency on a handheld controller.

With directional shield feedback enabled, the six 1920 × 1080 M4 controller replays cleared 53 drones in 98 shots. The game presented all 8,773 submitted frames at 52.16–52.60 fps per course. There were 40 presentation gaps above 25 ms, with a maximum of 94.87 ms. Eight gaps coincided with drone destruction, though all 53 destruction frames stayed under 25 ms on the GPU. These runs used simulated inputs and audio with no controller connected. They exclude the cost of hardware haptic playback.

## First-person animation and cover

Hold **C** or the **left shoulder button** to duck behind parked cars. The camera drops 64 cm over 0.20 seconds and rises over 0.24 seconds on release. A drone loses charge while it cannot see you. A pulse already in flight keeps going, so duck early. If the sight says **OBSTRUCTED** after you stand, step back or move towards the bonnet to give the weapon room. A blocked tap spends no ammunition. Holding fire shoots as soon as the barrel clears.

A drone within 32 m needs a clear line to both the camera and its aim point 16 cm below the camera. Blocking either drains the charge three times as fast as it builds. While crouching, **IN COVER** means scenery blocks one of these lines to the current drone. **OBSTRUCTED** means the weapon cannot fire. You can see both when looking over the planters. A shot in flight takes priority because it can still arrive from a different direction. The cue does not predict where a moving drone will go next.

Crouching works in Explore too. Steps are shorter and quieter, head movement is smaller, and sprint resumes only once you stand. Full crouch limits movement to 2.15 m/s or 1.4 m/s while aiming. It changes eye height and the shield position. The ground collision radius and walkable passages stay the same.

Hold aim to bring the four cyan arcs around the target. The central dot stays on the firing ray through recoil. A confirmed hit replaces the arcs with diagonal marks. The strip beneath the sight shows one illuminated segment per remaining shot and turns red at three or fewer. During recharge it fills as the power cell reseats.

The sight in [Equipment.swift](Equipment.swift) has a separate transparent pane, a bevelled frame, fluted wheels and a segmented charge display. The glass uses a sky tint that varies with angle and distance from the rim. It approximates a coating without tracing local reflections or bending the image. [HUD.swift](HUD.swift) draws the aiming marks in screen space, independent of movement of the physical frame.

After `--test --render`, run `build/geo/bin/python -B check_optic.py`. The test isolates the glass with matched images, measures the visible orange core, checks the centre dot and hit marks, and counts illuminated segments at 0, 3, 7, 11 and 12 shots. At 1024 × 576 in the fixed Cornmarket view, 95 of 111 orange core pixels remained orange under the new reticle, up from 38 with the previous crosshair. This measures one distance and pose.

On the M4, the simulated controller replay of Museum Run at 1920 × 1080 cleared eight drones in 15 shots with 100 shield. All 1,514 frames presented at 52.70 fps with no interval over 25 ms. Median input sampling to presentation was 36.05 ms and the maximum was 55.03 ms. This excludes physical controller and panel latency.

The support glove moves from the foregrip to the power cell during a 1.1-second recharge. The cell pulls free and reseats in time with the latch sounds. Sprinting lowers the weapon, and aiming returns the optic to the centre of the view. The camera carries a scaled copy of the equipment to limit clipping against walls. The hands, fingers, cuffs and sleeves are original geometry. The support fingers uncurl, spread and close around the cell, then reverse the motion to regain the foregrip. The thumb bends at three joints to press a ribbed amber button on the cell. The cuff tracks the rotating wrist. The firing palm stays on the grip. The index finger follows a hinged trigger through each confirmed shot, then straightens outside the guard during a recharge, sprint or obstructed stance. The two inner joints bend to keep the pad against the lever during the stroke. The glove can still overlap nearby surfaces slightly. Between simulation steps the view advances recoil, the slide and both hands without changing shot timing or ammunition.

The thumb pad depresses the release 4 mm before the cell starts moving at 275 ms. It holds the button until the cell seats at 687.5 ms, then lets go. Button travel is measured in the weapon model before the camera scale. [Sound.swift](Sound.swift) places both clicks at these times in the 48 kHz recharge clip. [Rumble.swift](Rumble.swift) checks for the same two crossings in the simulation timer, so a pause cannot trigger an extra pulse. Physical audio and controller latency can shift the perceived timing.

The native tests sample 529 poses through one recharge, checking the three segment lengths, joint connections, cell clearance and alignment with the button. The camera translation is temporarily zeroed for these measurements to avoid rounding distant world coordinates. The thumb stayed in contact for all 197 sampled poses where the cell was displaced. The tests also check the audio transients and the sequence of controller effects at seven update rates from 10 to 240 Hz. Hardware vibration strength remains unverified.

The moving power cell carries twelve cyan lamps in three rows of four. The receiver has six longer bars, each representing up to two shots. Both follow the same charge value as the strip under the optic, including during the recharge stroke. A toothed latch moves with the slide. The sleeves use a folded mesh with surface normals calculated across the folds, filtered cloth weave and two stitched seams. The folds move with the forearm and retain their shape as it bends.

Run `build/geo/bin/python -B check_cell.py` after `--test --render`. It counts illuminated windows and receiver bars at all 13 charge levels, checks the order in which the rows fill and compares the moving grip through seven points of the recharge. It also checks the amber release and the thumb in eight fixed left-side views. Compare `build/thumb-14.png`, `thumb-34.png`, `thumb-52.png` and `thumb-103.png` for the open hand, button press, extraction and release. Inspect `build/cell-7.png` for the partial charge, `build/charge-52.png` for the extracted cell and `build/aim.png` for the view along the split rail.

With the folded sleeves and cell display, a 1080p Museum Run replay on the M4 presented 1,514 frames at 52.70 fps without an interval over 25 ms. Three Business Park replays cleared nine drones in 20 shots at 50.83, 51.89 and 52.31 fps. The first two skipped three and two presentations respectively. The third presented all 1,473 frames with six intervals over 25 ms. A comparison run of the previous build at `924a3cd` had eight intervals over 25 ms and no skipped presentations. Both versions recorded GPU spikes on frames when drones broke apart, including the second drone at 5.07 s. This comparison does not isolate a cause. The tests used simulated controller input.

When the weapon meets cover, it lowers and an orange **OBSTRUCTED** cue replaces the reticle. Step sideways, back up or turn away to raise it. Holding aim brings the sight back automatically. A blocked tap consumes no charge and is discarded. Holding fire resumes automatic pulses as soon as the weapon clears. Recharging still works against cover.

[Clearance.swift](Clearance.swift) checks three short rays from the eye at each simulation step. They approximate the unscaled weapon’s centre, right edge and lower grip. The probes extend 1.18 m to anticipate contact. A surface within 0.92 m of forward travel blocks firing. The weapon must clear 0.97 m and start lifting before the block releases. This small margin reduces flicker during footsteps. The envelope stays fixed as the optic moves, so it can err on the side of blocking very tight shots. Farther shots use the sightline. The equipment itself still uses a scaled camera model.

A pulse follows the sightline up to 150 m. The orange core and its housing have a 44 cm spherical hit radius, including when shielded. The game checks for cover between the eye and the first intersection with that sphere. A pole in the crosshairs stops the shot even if the drone centre is visible beside it. Conversely, you can hit the exposed edge of a drone whose centre is hidden. The tracer and sparks meet at the point of contact. The broken housing separates around the drone’s original centre. The sphere is an aiming allowance and does not model individual rotor blades.

On Cornmarket the two crossing posts use the rendered shafts, hoods, traffic lights, pedestrian displays and button housings for shots. The walking clearance still gives the player room around the fittings. The bright moving indicators and button animation share the static backing geometry for impact tests. The native tests fire through the gap beside each shaft, distinguish the glass lenses from the metal frames on both sides, and check partial cover in both directions. The breakup tests aim 32 cm to either side of the centre of both an armoured and an unarmoured drone.

With these shot and cover changes, simulated controller runs on Apple M4 at 1920 × 1080 with 2× MSAA and audio cleared all 41 drones in the minimum 72 shots across five courses. All 7,076 submitted frames reached the display at 52.34–52.62 fps per course. Of 31 presentation intervals over 25 ms, five were on shot frames. Median input sample to display time ranged from 36.1 to 36.4 ms. In a separate course 3 replay, all 15 mouse presses hit despite an immediate off-target drag after each press. That run presented all 1,503 frames with 16 intervals over 25 ms, including two shot frames. These runs measure software replay and exclude physical controller latency.

Blue pulses show your shots. Each trail starts at the barrel position on the firing tick, then fades towards its impact over 46 ms. Turning or strafing moves the gun and its muzzle flash while the trail stays on the original line. A missed shot scatters particles at the first contact within 150 m, with a separate sound within 45 m. Orange pulses travel towards your position at launch. Visibility and shot traces use terrain, building walls, the fitted roof triangles, parked vehicle meshes, the kiosk frame and glazing, and approximate cylinders for substantial tree trunks. The Town Hall uses its structural mesh. The museum and High Street infill use wall collision only above ground. St Mary’s uses its structural triangles, including the porch vault and crossing tower. Shots use the actual stone marker and lamp meshes. The churchyard wall uses approximate cylinders. Decorative details, crowns and most street furniture can still be shot through.

[Incoming.swift](Incoming.swift) fixes the drone’s aim 16 cm below eye level when the 2.45-second charge completes. A distinct launch sound follows the warning. At 20 m the pulse takes about 0.42 seconds to reach the original aim point. It moves at up to 48 m/s and slows at short distances. The orange bar counts down to the closest approach to your current position. Moving away along the shot can extend the warning beyond the original aim point. After a successful sidestep the bar turns cyan and counts down to the original aim point or an earlier obstruction. A shot already in flight can still hit after you destroy its drone while the course continues. Finishing the course ends combat.

The warning uses the remaining shot segment up to its first collision with scenery. It checks the nearest point to the displayed shield centre at each frame, including fractional simulation steps. It assumes you stay there. If the remaining segment overlaps the shield, the warning tests the same visibility rays used by the damage calculation at the start of each overlapping physics tick. This accounts for a thin pane or a wall inside the 42 cm shield radius. Damage follows the moving shield, so stepping back into the line can change the outcome. The orange arc uses the launch direction relative to your yaw. It points down for a shot from behind, then gives way to the red impact arc if you are hit.

The simulation tests a 42 cm shield radius against the moving pulse throughout each 120 Hz tick. A single trace at launch clips the trajectory to static cover. A missed pulse travels up to 11 m beyond its aim point and flashes on contact with a surface. The shield approximates the upper body, and the trace uses the same simplified cover as player fire. The automated test checks High Street dodges and stationary hits at 30, 60, 120 and 144 Hz, a point-blank launch, return fire and the jeweller’s display glass. After `--test --render`, run `python3 check_incoming.py` with NumPy and Rasterio installed. It checks the countdown and pulse in four `incoming-*.png` images of the same sidestep. Paired `threat-*.png` and `shield-*.png` frames check all four bearings before and after impact while the next drone is active. The same check compares median solid lettering against the brightest pixels in the side margins of the label. The lowest contrast across seven 1024 × 576 frames was 6.11 to 1, with the pulse behind the player.

On the M4 at 1080p with the roughly 53 Hz display, the controller replay with incoming pulses cleared High Street in six shots with 60 shield and Business Park in 20 shots with 80 shield. High Street presented 876 frames at 52.64 fps with one interval over 25 ms. Business Park presented 1,477 frames at 52.49 fps with four intervals over 25 ms, the longest at 75.89 ms. Both had a median 36.63 ms from input sampling to presentation. These tests use software gamepad input and exclude physical controller latency.

### Armour and drone destruction

Four split cyan strokes around the sight confirm a broken armour ring. Twelve blue pieces spread from the ring while the remaining drone keeps moving. Four unbroken orange strokes confirm a destroyed core. The two rotor assemblies, lid and housing separate, the blades coast down and the next target becomes active immediately. Shots and movement pass through the wreckage.

The strokes contract towards the sight and fade between 65 and 135 ms after impact. A dark outline keeps them visible against the sky. The sight clears before the next automatic pulse at 19 simulation ticks (158.3 ms). The sparks can continue for 190 ms without making a follow-up miss look like a hit.

After `--test --render`, run `build/geo/bin/python -B check_optic.py`. The test fires twice at the first Business Park drone, once keeping aim for the second shot and once aiming down at the road. It checks the marker on all four diagonals, its contraction and fade, and the return of the ordinary sight both before the next pulse and on a miss. The `confirm-*.png` and `plain-*.png` pairs use a fixed lens background so differences isolate the HUD.

[Breakup.swift](Breakup.swift) captures the drone’s position, orientation and velocity on the firing tick. The parts follow gravity and lose energy when they bounce. Each trajectory uses short straight segments to check for contact against the same town geometry as a shot. Each part checks only as far as the chord containing its current pose. Skipped frames catch up along exactly the same chords of up to 90 ms, and looking back at a previous pose reuses the recorded rebounds. The lower contact point approximates the shape of the part, so a tumbling corner can clip a surface. A separate 16 m shadow map follows the most recent destroyed drone. The earlier pieces can still be visible during rapid hits. The blue fragments are decorative and fade after 0.31 s. The solid pieces fade out by 1.18 s. Pausing freezes the effect. The result screen lets the last pieces settle without moving the player or changing the recorded time.

After `--test --render`, run `build/geo/bin/python -B check_breakup.py` and `build/geo/bin/python -B check_lighting.py`. The first checks the armour spread on Chinnor Road and the separated rotors, housing and moving road shadow at Cornmarket. The second checks the intact drone and weapon shading. The numbered `armour-*.png` and `breakup-*.png` captures use 120 Hz tick numbers. Tick 0 precedes the shot. Native tests cover road rebound, consecutive hits, expiry, switching to Explore and the final score.

An initial 1080p Lea Park controller replay on the M4 had a 304 ms presentation gap at 1.9 s, as the first housing started to fade. It skipped three submitted frames. The game now draws the intact and fading debris offscreen during setup, using a temporary run that cannot affect the player’s score. A fresh launch presented all 1,785 frames at 52.65 fps, with a maximum interval of 37.95 ms. Preview and effect preparation took 45.46 ms on the CPU. Driver caches can persist between launches, so the improvement cannot be attributed entirely to the offscreen draws.

### Footsteps and pulse impacts

In Explore, walk away from the jeweller’s windows over the edge of the flagstones, or follow the wooden deck across Watkins Bridge. [Simulation.swift](Simulation.swift) samples the ground 10.5 cm either side of the player at each 1.58 m step. Each foot has three takes per surface. Speed at footfall sets the volume. Repeated positions at rest and the interpolated display pose cannot produce extra steps. The simulation tests the same walks with display updates grouped at 4, 30, 60, 120 and 144 Hz.

[Surfaces.swift](Surfaces.swift) distinguishes asphalt, flags and masonry, setts, vegetation, timber, metal, glass and pond water. The street polygons and bridge models take precedence over a one-bit copy of the ground cover mask at 50 cm resolution. Where no material is mapped, exposed ground defaults to asphalt if the grass mask is empty. Thin path edges can sound paved outside their visual boundary. The Phoenix Trail stair sound approximates the whole flight as timber. A footfall on a bridge uses the upper deck, while projectile hits still use the separate structural triangles.

[CombatLight.swift](CombatLight.swift) adds light and sparks to the live picture. A broken drone, a cracked armour layer, a pulse and its impact each light the surfaces around them, using the depth of the scene and its picture as the surface colour. Sparks follow arcs worked out on the GPU from the age of the event. They stop at nearer objects but do not bounce. A hit on the player drains some colour for up to 0.45 seconds. None of this changes aiming, damage or timing, and `--plain-picture` leaves it out. `--no-combat-light` turns the light and sparks off alone. Run the app with `--look-combat` to draw ten staged moments as `build/combat-*.png`. The strengths and colours are a judgement by eye.

The first impact supplies the fragment colour, shape, launch speed and sound. Timber creates splinters, metal throws bright sparks, and grass produces a shorter spray. The pitch and decay of each impact are synthesized. The volume falls with distance out to the 45 m cutoff. These are authored effects. Windows remain intact. The game identifies shelter glass, the display cases and glazed entrance panels at 110–112, parked vehicle bodies, tree trunks, the market seats, sign and basket stand. Many untagged structures still use masonry, including most shop windows. Water has no dedicated splash response.

[PulseMark.swift](PulseMark.swift) leaves a small mark at the first solid contact of each shot. Player impacts glow cyan and drone impacts glow amber. After the flash, look for a split in wood, a bright rim on metal or a frosted star on glass. The marks fade from three to 4.5 seconds, including on the results screen. The game retains the latest 32 contacts, draws them out to 60 m and clears them for a fresh run.

The Metal pass uses the hit plane and the player camera’s depth buffer. Opaque scenery in front masks the mark. Transparent panes can have an open space behind them, so the renderer accepts a more distant background for glass. Near a pane edge a ray can extend beyond the glass. Small differences between visual and collision geometry can clip a mark. The diagnostic switch `--no-contact-light` skips this pass too.

Run `build/geo/bin/python -B check_marks.py` after rendering to compare matching views with and without each mark. The paving test moves the camera 36 cm right, checks a hidden contact 50 cm behind the surface and compares both colours and a fading shot. To exercise sustained fire in the live renderer, run `build/Thame.app/Contents/MacOS/Thame --live-profile --full-hd --mark-replay`. The replay fires twelve shots across the road, recharges and proceeds through the opening course. It checks the peak mark count and expiry by the final drone.

On the M4 at 1920 × 1080 with 2× MSAA, the sustained-fire replay reached 12 simultaneous marks and cleared six drones in 18 shots. It presented all 971 submitted frames at 51.12 fps. Thirty intervals exceeded 25 ms, including two drone hits. GPU time on the twelve road shots peaked at 12.73 ms. In the 1024 × 576 paired captures the paving mark moved 55.05 pixels against a predicted 55.04. Its contrast at 4.2 seconds was 8.9% of the original measurement.

Use `--test --render` to capture `build/strike-wood.png`, `strike-metal.png`, `strike-glass.png` and `strike-setts.png` from four reachable firing positions in Buttermarket. The test verifies the actual ray contact, matching mixer cue and active burst after the beam disappears. Listen to `build/surfaces.wav` for six steps each on asphalt, flags, setts, grass and timber, then eight impacts covering those same five surfaces followed by metal, glass and water. The 15.2-second file comes from the same AVAudioEngine graph in offline mode. Run `build/geo/bin/python -B check_surfaces.py` to audit stereo balance, clipping, separation between takes and the dominant ringing frequencies. After rendering the default course with `--replay`, add `--high-street` to the Python check to match all six asphalt steps to the stereo gameplay recording. No microphone, external samples or recordings of real weapons are used.

### Combat sound timing

[Sound.swift](Sound.swift) sends each simulation update’s effects to a single 48 kHz stereo source. Twelve voices play precomputed samples. When all slots have been assigned, the next sound replaces the oldest assignment. A pulse and its hit start together in the next available audio block. Pan attenuates the far ear. A centred sound has equal gain in both ears. The audio callback keeps playing existing voices if a request is being written and picks up the batch on its next pass. It never waits for the simulation. The game no longer starts a player node on demand during a shot.

`--test` renders one second of silence, then compares the first 800 samples of a centred shot and a hard-right hit against the original clips in both channels. The surface recording test checks all 37 attacks, including reused slots. The debris clips have an authored 32 ms lead-in. After subtracting it, the first signal above 0.001 full scale arrived 1–4 samples into each slot. In one earlier recording, 20 of the 37 sounds began one 800-sample block late. These measurements cover the offline mix. Live input, device buffering and speaker latency are separate.

On the M4 with 2× MSAA, two 1080p Business Park controller replays each cleared nine drones in 20 shots with 80 shield remaining. With individual players, the frames at 1.025 and 1.183 seconds each took two refreshes in both runs. Simulation and encoding on those frames took 21.89–22.54 ms and 15.23–15.44 ms respectively. With the shared mixer those costs fell to 6.22–8.38 ms and 2.78–3.55 ms. Both new runs presented 1,482 frames at 52.70 fps without a gap over 25 ms. Median input sampling to presentation was still about 55 ms. These are local results with a controller snapshot. To repeat, launch with `--live-profile --full-hd --controller-replay --course 5 --event-probe` and run `python3 check_events.py build/live.csv build/events.csv`.

### Finding a drone by sound

In **Swan Walk**, turn away from the hotel entrance, listen for the drone on one side and turn back towards it. Walk under the hotel and through the lower rear passage. The outdoor sound recedes under each roof. Steps, shots and cell changes pick up short, directional reflections. The warning, incoming pulse and shield cues stay dry.

[Acoustics.swift](Acoustics.swift) uses the moving target and listener positions in all nine courses. The motor tone follows the six blade tips on each rotor at 48 radians per second, with higher harmonics, slight detuning and an air component. Its pitch shifts with relative velocity. It fades out at 48 m, loses brightness behind the listener and becomes quieter and more muffled when the game collision mesh blocks the direct path. The motor drops during an incoming attack. Alternating voices let the previous target fade out independently of the next. Explore has no target tone.

The thirteen covered runs include both Swan Walk passages, Greyhound Walk, the bank arch, Bell Lane and eight covered drives. At the start of each local sound, a vertical contact test gives the distance to the soffit. The passage axis, half width and player position supply the two wall distances. Eight delayed copies of a filtered signal approximate early reflections at 343 m/s. The mix fades over the first and last 1.35 m. Reflections follow the orientation at emission. The dimensions use the game model and the gains are listening estimates. This does not model diffraction, the reverberation of open streets or an acoustically measured impulse response.

Run `build/Thame.app/Contents/MacOS/Thame --acoustics` and `build/geo/bin/python -B check_acoustics.py`. The full `--test --render` also writes both files. In `build/acoustics.wav` each section lasts one second. Seconds 0–3 compare a dry pulse, two opposite headings under the hotel and the lower rear passage. Seconds 4–7 compare a dry and reflected step and two identical warning cues. Seconds 8–13 cover a target on the right, left, behind cover, during a warning, in Explore and on pause. `build/swan-combat.wav` is the complete scripted 60 Hz course with the same stereo mixer as the live game.

In the 48 kHz test the hotel return started at sample 278 and the lower rear passage at sample 212. The rotor bands favoured the right ear by 11.6 dB, then the left by 11.3 dB after turning. The full course mix peaked at 0.813 of full scale. On the M4 with audio enabled and 2× MSAA, the held and tapped gamepad replays at 1920 × 1080 both ran at 52.64 fps. All 1,544 frames presented, with two intervals over 25 ms. These are digital mix and scripted gameplay checks. Speaker and headphone output remain unverified.

### Outdoor sound

In Explore, use **M** to travel to Cuttle Brook. Walk towards either end of Watkins Bridge, face along the brook and turn around. The water shifts across the headphones. Compare the sound at the Phoenix Trail railway crossing, on the tree-lined entrance path inside Elms Park and near Town Hall. The map and pause menu fade the environment to silence. During a course the ambient level drops, with a second reduction during the drone warning and incoming pulse.

[Ambience.swift](Ambience.swift) uses the centre lines of the rendered water reaches, the positions and radii of crowns that passed the scenery placement checks, and named roads at least 6.8 m wide. The mix weights each road and stream sample by the length it represents. A fixed subset of trees contributes bird calls. The four layers fade within 48 m for road noise, 24 m for water, 28 m for foliage and 40 m for calls. Stereo placement uses the listener’s right vector. All distances are horizontal. These outdoor layers approximate distributed sources. They fade under the mapped passages but do not trace individual trees, roads or water sources through buildings. The bird phrases, wind, tyre wash and brook are original synthesis. No local recordings, verified species or live traffic counts are used.

The game publishes gains to a 48 kHz stereo source. The audio callback filters independent noise and generates water resonances, with eight prepared bird phrases at irregular intervals. The callback holds its last mix if a gain update is in progress. The main thread does the map queries. The environment has its own source so it never consumes any of the twelve effects voices.

Run `build/Thame.app/Contents/MacOS/Thame --test --render`, then `python3 check_outdoors.py` with NumPy and SciPy installed. Open `build/outdoors.wav` for the stereo comparison. Each section lasts four seconds. The route covers Cornmarket, the Elms Park entrance path, both listening directions at the west end of Watkins Bridge, a sideways crossing, the railway bridge, a combat warning at the same spot and the pause fade. This is a scripted recording through the game mixer. Device latency and speaker or headphone reproduction require separate checks.

The 32-second render shifted from 5.9 dB louder on the left to 6.0 dB louder on the right after turning at Watkins Bridge. The stereo recording reached digital silence during pause. High Street’s 995-frame replay peaked at 0.698 of full scale. On the M4 with the approximately 53 Hz display and audio engine active, the 1080p Business Park controller simulation finished in 20 shots with 80 shield, presenting 1,480 frames at 52.63 fps. Two display intervals exceeded 25 ms. The 16-destination map run presented 816 frames at 52.64 fps with one interval above 25 ms.

## Playtests and performance

The simulation advances in 1/120 s increments. The game and replay share movement, collision, aiming, charge, reload, shield and scoring logic. The build tests fingertip clearance against the cell and cap, the sequence of grips, wrist alignment, sprint recovery, sight centring, muzzle clearance, clear paths and shots, first contacts on terrain, roofs, a car and the telephone box, Town Hall occlusion, missed shots, automatic recharging, defeat, timeout and untimed exploration. The map tests sample both sides of each perimeter segment at three points, check six exterior locations and verify all nineteen travel destinations and the challenge lock. The 30, 60, 120 and 144 Hz tests feed a scripted player into the simulation. The original script tracks the exact target and fires inside 11 m. The second driver in [Controller.swift](Controller.swift) writes to an Apple extended gamepad snapshot. It starts 0.71 radians off heading and 0.22 radians below level. It steers through the same stick curves, dead zones, sprint button and triggers used during play. It has access to target coordinates and cannot set the camera pose or bypass turn speed. Both drivers cleared High Street in six shots at all four rates. For the other six routes the gamepad driver starts on the normal spawn heading and closes to 17 m. Each run must finish with the minimum shot count, the expected number of armour hits and full recharges, and legal player positions. Each route segment also gets 101 player clearance checks and 101 drone position and sightline checks over a 16-second sample. The test checks browsing, cancellation during a charged attack, a fresh start, replaying a completed course and score comparisons in memory. Separate snapshot tests cover reload, the dead zone, diagonal movement, mode switching, map navigation, pause, resume and held buttons. These checks do not measure human difficulty, hardware connections, controller transport latency or physical feel.

```sh
build/Thame.app/Contents/MacOS/Thame --test --render --profile --replay
```

- `--render` writes the opening scene, menu, gameplay, aimed and architectural views, the town map and 21 numbered exploration views under `build/`. The `charge-*.png`, `pulse-*.png` and `sprint.png` frames cover weapon transitions. The four `trigger-*.png` views isolate the trigger and firing finger from the side with camera recoil removed. The render test compares the pull, return and extended finger with the ready pose and rejects the magenta shader error colour in the sample. The `grip-*.png` frames show the hand from below. At frames 14 and 52 the renderer repeats the shot with the four moving fingers hidden and checks that their removal changes the image. The elevated inspection views are `roofs.png`, `terraces.png`, `estate.png` and `business-park.png`. The HUD samples use the same AppKit drawing code as the live view.
- The `cover-blocked.png`, `cover-lift.png`, `cover-ready.png` and `cover-pulse.png` captures follow a sidestep past the projecting pier at 13–14 Cornmarket. The test verifies an open sightline, an off-axis pier contact, a blocked trigger, recovery and a hit on the rear gate. It also checks a sprint into the façade, a recharge and a turn away at four input rates.
- `--profile` measures 60 synchronous 1280 × 720 snapshots after 12 warm-up frames. It includes image readback and excludes the HUD.
- `--replay` renders the entire challenge at 1920 × 1080 with a simulated 60 Hz input stream, the HUD and a 48 kHz stereo mix combining the continuous environment with 48 synthesized clips. It saves `profile.csv`, `replay.wav`, `warning.png`, `impact.png` and `clear.png`. The timing columns separate simulation and audio, scene updates and readback, and HUD composition. The synchronous work includes copying images into CPU memory. Physical input, output-device latency and live display pacing require separate verification.
- Optional `bash replay.sh` exports `build/Thame-Replay.mp4` from the same run with a 1.2 s result animation. It uses FFmpeg from PATH or installs imageio-ffmpeg in the build environment. The encoder runs concurrently and can affect timing. No encoder is needed to play. Pass a number from 2 to 7 to export another course. For example, `bash replay.sh 5` uses the gamepad driver and writes `build/Thame-Course-5.mp4`. Replays share a temporary audio and profiling output, so run one at a time.

### Town-wide live run, December 2026

This run includes the five school sites, the leisure centre and the allotments. It used an Apple M4 at 1920 × 1080 with 2× MSAA, on a display refreshing at about 52.7 Hz.

| Run | Frames shown | Rate | Intervals over 25 ms |
| --- | ---: | ---: | ---: |
| Explore tour, 65 stops | 8,227 of 8,227 | 52.53 fps | 27 |

Median GPU time was 8.41 ms and the 95th percentile was 13.56 ms. St Joseph’s Church and Barley Hill School held the full display rate. The allotments averaged 51.87 fps, with two repeated frames. Median time from reading the controls to display was 37.56 ms. The run used simulated input and does not measure a physical controller or panel response.

### Separated houses, December 2026

Three town-wide tours at 1920 × 1080 on the M4, alternating with the build before the merged outlines were divided, both presented 52.6 fps. Median GPU time rose from 8.1 to 8.3 ms. Of about 8,250 frames per tour, 10 to 13 were one refresh late, against 7 to 9 before. The longest interval was 38 ms in both.

### Park boundary hedges, December 2026

OpenStreetMap tags ways 585167936, 585167937 and 585167939 around the park only as fences, with no height or type. The 1 m Environment Agency lidar does not show a separate fence. The open stretches show a broken hedge beside the mapped line instead.

[park_hedges.py](park_hedges.py) fits 130 hedge sections, with heights and widths from the lidar. Openings follow bare ground in the survey. Stretches under tall trees are left out because a hedge cannot be told apart there. A thin wire or post fence may still exist, so none is drawn. The hedges block walking.

### Steadier frames in the town centre, December 2026

Of 138 intervals over 25 ms in five earlier course recordings, 134 came within two frames of GPU work above 16.5 ms. The display allows 18.97 ms. Run `--cost-study` to time fixed views with each material hidden. At Cornmarket the shared surface shader accounted for most of the cost.

[World.swift](World.swift) now sorts dense scenery into upright, level and other triangles. Upright and level triangles use versions of the shader without the sections that cannot apply to them. Add `--one-shader` to go back to the full shader for comparison.

[FrameBudget.swift](FrameBudget.swift) also lowers the 3D resolution, to 76% at the least, while GPU time stays above 87% of the display interval. It restores full resolution afterwards. The HUD keeps its own resolution. Add `--render-scale 1` to turn this off.

These live controller replays used an Apple M4 at 1920 × 1080 with 2× MSAA on a 52.7 Hz display. All submitted frames were shown. Each figure is one run.

| Course | Intervals over 25 ms before | After | Rate before | After |
| --- | ---: | ---: | ---: | ---: |
| 1 | 13 | 2 | 51.86 fps | 52.52 fps |
| 2 | 0 | 0 | 52.70 fps | 52.70 fps |
| 3 | 12 | 1 | 52.29 fps | 52.67 fps |
| 4 | 0 | 0 | 52.70 fps | 52.70 fps |
| 5 | 0 | 0 | 52.70 fps | 52.70 fps |
| 6 | 0 | 0 | 52.70 fps | 52.70 fps |
| 7 | 3 | 2 | 52.59 fps | 52.62 fps |
| 8 | 32 | 0 | 50.37 fps | 52.70 fps |
| 9 | 28 | 1 | 51.27 fps | 52.66 fps |

About 95% of the frames after the change were drawn at full resolution. With resolution fixed at 100%, the shorter shaders alone cut median GPU time from 12.0 to 9.5 ms on course 8 and from 14.4 to 12.2 ms on course 9.

The allotment seedlings were also drawn twice and at every distance. They are now drawn once and hidden beyond 81 m. That change also moved them outside the town by mistake, so the fall from 8.3 to 3.6 ms of GPU time measured then in a fixed allotment view came partly from plants that were missing. The mistake was corrected on 27 December 2026, and the test run now fails if short-range detail is built away from its place. With the plants back, eight 1080p tours a side averaged 51.38 fps against 51.26 before, with median GPU time of 8.93 against 8.88 ms.

Before the seedling change, both shader paths were rendered at full resolution in 1,025 test views. Of 851 million pixels, 17,788 differed. One view, `book-entry`, exceeded the comparison limit: 108 pixels along one door board differed by more than six levels, against a limit of 102. The cause is a tie between two touching faces.

[TileOrder.swift](TileOrder.swift) draws the 90 m tiles of the town from near to far, so that the closest walls hide what stands behind them before it is shaded. Before December 2026 the order came from a Swift dictionary, which is shuffled at each launch. Over eight alternating 1080p tours a side on an Apple M4, the average rose from 50.0 to 51.2 fps, median GPU time fell from 9.25 to 8.78 ms, and frames at full resolution rose from 52% to 63%. Add `--loose-tiles` to turn it off for comparison.

### Live scenery comparison

On an Apple M4 at 1920 × 1080 with 2× MSAA and audio, I compared the parent `7eb9a3e` and the scenery commit `74b7976`. Each build used its checked-in reflections. This isolates the scenery change before the later reflection refresh. I ran baseline, scenery, scenery, baseline in separate processes with no other build or game profile running. Background macOS services were active. The cameras rotate once in 2.4 seconds at each stop. The three residential views were checked visually for visible panels.

| View | Median GPU ms before | After | GPU p95 ms before | After |
| --- | ---: | ---: | ---: | ---: |
| Church Meadow | 7.18 | 8.36 | 10.45 | 11.75 |
| Tennis Courts | 7.26 | 8.49 | 9.55 | 11.73 |
| Northern estate | 7.36 | 7.34 | 10.75 | 10.47 |
| Eastern estate | 6.93 | 7.15 | 10.45 | 10.71 |
| Southern estate | 6.69 | 6.85 | 8.87 | 9.58 |

Each cell uses 252 samples across two runs, excluding entry frames. Both sports grounds cost roughly 1.2 ms more GPU time at the median. All four runs displayed all 635 frames. The 95th percentile presentation interval stayed at 18.97 ms at every site. One baseline interval reached 37.95 ms on the northern estate. Both scenery runs held 52.70 fps without any intervals over 25 ms. These short sweeps establish performance at this display cadence. They do not establish sustained 60 fps.

Run `python3 -B compare_scenery.py 7eb9a3e 74b7976` from a checkout containing both revisions. The script extracts isolated copies under `build/scenery-*`, substitutes the five identical viewpoints in each live tour, adjusts the expected stop count in each copy’s frame checker, and saves logs, CSV files and frame audits there. It leaves the playable app untouched. Allow about 1.2 GB for both builds.

### Live display test

Run this from the repository root with a display attached. A temporary window plays the challenge with scripted controls and audio, then exits. It leaves the mouse free. Keep the window visible during the test.

```sh
build/Thame.app/Contents/MacOS/Thame --live-profile --full-hd
```

The HUD and map cache immutable Core Text lines and draw the text and shadow from the same layout. The cache is capped at 512 entries. This avoids the AppKit string drawing path that failed while preparing font attributes during a live profile.

The game keeps full overlay redraws during play. In the optional `--live-profile --partial-hud` experiment, [HUD.swift](HUD.swift) requests a repaint of the top status strip and the area around the sight. It expands the centre region for offscreen target arrows and repaints the lower panels when ammunition, reload, shield or stance changes. The requests cover both the old and new states so that a disappearing indicator leaves no remnants. Damage flashes and the frame that clears them use the whole view. Menus, Explore and transitions also retain full redraws.

The native `--test` paints 18 successive overlays at each of three sizes and scales, comparing every byte of the retained image with a full redraw. To measure live drawing, run `build/Thame.app/Contents/MacOS/Thame --live-profile --full-hd --course 1 --controller-replay --crouch-replay --event-probe` with and without `--partial-hud`. The reported percentage comes from AppKit’s drawing rectangles in combat, clipped to the view bounds. It measures the area requested during painting and cannot establish how much work the compositor did.

In the M4 High Street trial, partial updates covered 71% of the overlay and ran at 41.50 fps against 44.40 fps with full redraws. A repeat skipped 682 presentations. Earlier runs with partial updates also had intermittent extended gaps. The original traces lack window visibility, so the cause is uncertain.

The live CSV now includes `window_visible` from AppKit at submission. [check_frames.py](check_frames.py) separates presented, skipped and pending frames by that observation before checking timing. The window can change visibility between submission and presentation. A zero timestamp still fails the replay even when AppKit marked the window as occluded.

With visibility tracking, the two full redraw runs presented all 764 and 774 frames at 44.48 and 44.92 fps. The partial redraw run between them presented all 743 frames at 43.16 fps with 70.85% mean area. The window was visible at all 2,281 submissions. Partial redraws remain a profiling option only.

The game uses an AppKit display link to acquire each Metal drawable before polling controls and advancing the simulation. The renderer starts with two drawables and 2× MSAA where supported. It schedules the Metal buffer, then presents the drawable in the same Core Animation transaction as the HUD. The live test uses the same scene, simulation, sound engine and HUD as play. It substitutes scripted controls for human input. The first second and at least 35 frames warm up the renderer.

- `--full-hd` requests a 1920 × 1080 render target inside the test window. Omit it for the window's native backing dimensions. The profiler enforces the requested size on the Metal layer and checks every measured drawable. A mismatch stops the run before it exports misleading timings.
- Add `--controller-replay` to `--live-profile --full-hd` to run the live challenge with a writable extended gamepad snapshot. Use `--course 1` through `--course 9` to choose the course. The tour option takes precedence if both are set.
- Add `--tour` to `--live-profile --full-hd` to turn through a full circle over 2.4 simulation seconds at each Explore stop, then on Old Union Way, in the brook woodland, inside the play area, along the Elms Park path, inside a court, on Park Street, along Michaelis Road looking towards the Old Union, outside Oxford House, on Summerbee Court, on Windmill Road, beside the Michaelis Road lodges, on Priest End, outside the former fire engine house, inside Seymour Court, on East Street, in Gas Alley, outside the Cross Keys, facing Park Court, looking back along Park Street, outside Westgate Court, between its garages, at three stops in Sharman Beer Court, near The Poplars, at two stops on Cromwell Avenue, on both sides of Mercian Road, on Hazelton Close and Burgage Place, at both ends of Moat’s Crescent, across the lawn at Michaelis Road, on both sides of the Old Grain Store, on Wellington Street, on both sections of Corbetts Way, on the Western Bypass and on Wenman Road. The test writes `build/tour.csv`. The per-site rates exclude the jump into each location. The aggregate includes jumps, which can redraw both sunlight maps.
- Add `--map-tour` to `--live-profile --full-hd` to open the map, browse all 21 destinations, confirm each trip, cancel a final selection and toggle a waypoint. It writes `build/map-tour.csv`. Use this separately from `--tour`, which measures direct jumps without a preview.
- Add `--verify-frame` to copy one warm-up frame (the Cuttle Brook preview during a map tour) to `build/live-frame.png`. This checks the 3D rendering before AppKit adds the HUD. The test also counts HUD draw calls. Leave this option off for routine profiling because it changes how Metal allocates the drawable.
- `build/live.csv` records callback start, CPU encoding duration, GPU execution time, presentation timestamp, frame interval and cumulative light-map redraws. A change in `sunlight_updates` identifies a frame that updated one or both static sunlight textures. Draw-to-presentation starts at the display callback, before drawable acquisition. It excludes time waiting for the callback, physical input and panel response. The test reports unavailable drawables or command buffers, skipped frames, pending callbacks and Metal errors.
- The profile includes the rendered camera’s local east, south and height in metres, pitch and yaw in radians, and the nearest street or named play area. The game resolves names after recording. Height uses the scene datum. At junctions the nearest street can change between frames.
- [check_frames.py](check_frames.py) lists the five views with the most intervals over 25 ms. Each view groups a street, a 20 m square and one of eight compass directions. The coordinates mark the square’s centre. The report counts a gap against the frame that ends it and omits intervals touching the map. GPU medians include every eligible frame in the group. Earlier queued work can delay presentation, so a cluster identifies a view to investigate without establishing the cause. Older CSV files still work without this section.
- `acquire_ms` measures time from callback entry until just before reading controls, including drawable acquisition and render pass setup. `encode_ms` includes that wait. `sample_interval_ms` measures the time between input polls. `sample_to_present_ms` measures time from starting the input poll to the drawable’s reported presentation. Neither measurement includes the delay before the poll, device transport or panel response. A zero interval on the first frame means there is no previous sample.

Run `build/Thame.app/Contents/MacOS/Thame --test --render` followed by `build/geo/bin/python -B check_splits.py`. The timing tests exercise all nine courses at 30, 60, 120 and 144 Hz. Record tests use temporary preference suites. The images use simulated previous times. Compare `build/pace-ahead.png` and `build/pace-behind.png` for the 13-drone result at 800 × 540. The Business Park comparison uses the same scene with and without a reference time to check that the live split changes only its own row. The expiry check uses an additional snapshot 2.5 seconds after the hit.

Run `bash check_courses.sh` after building to exercise all nine courses consecutively with the controller driver. It saves each course’s log and CSV separately. Run `python3 check_frames.py` after profiling both combat and the tour. It checks the raw timestamps against the recorded intervals and detects skipped, failed or out-of-order presentations. Pass specific CSV paths to compare saved runs. Both combat drivers write `build/live.csv`, so preserve that file before switching drivers.

### Pulse light on the weapon and gloves

The muzzle casts a short cyan light on the foregrip, receiver and supporting hand. [Equipment.swift](Equipment.swift) transforms the recoiling bore into camera space. [DroneShadow.swift](DroneShadow.swift) converts distances back to weapon metres, adds a soft diffuse response and a sharper reflection after the town shadow, then cuts the light off at 53 cm. Its power follows the remaining portion of the 46 ms flash. The materials update while the shot is visible and once when it ends. The optic, charge indicators and other luminous parts keep their own brightness. This is a local lighting approximation without cast shadows from individual weapon parts or light bouncing off the town.

A depth-tested glow surrounds the barrel when firing from the hip. Bringing the weapon to the eye fades the glow away and reduces the radius of the luminous mesh by 60%. This helps preserve the view through the sight during recoil. The tracer still follows its original trajectory.

After `--test --render`, run `build/geo/bin/python -B check_lighting.py`. Compare `build/weapon-shade-burst-0.png`, `build/weapon-day-burst-1.png` and `build/pulse-2.png`. The first two omit the outgoing tracer to isolate the muzzle. Both use a fixed 67° field of view and 78% recoil for comparison. The third shows the gameplay HUD and tracer. The checker verifies the central 11 × 11 pixels in both stances and lighting conditions. It also hides the luminous mesh and measures the reflected light alone at 0, 2, 4 and 6 ticks. At tick 4 the blue-channel difference retained 30–34% of its initial sum. The two resting views matched their original pixels after firing.

With this effect enabled, the two 1080p Business Park controller replays on the M4 presented 1,481 and 1,494 frames at 52.67 and 52.70 fps. One presentation interval exceeded 25 ms across both runs. Median GPU time was 9.69 and 9.71 ms, up from 8.97 and 8.98 ms in the previous runs. These are separate runs and do not isolate the cost of the effect.

### Pulse trails during turns

[Equipment.swift](Equipment.swift) computes the same pose for the rendered weapon and the start of the shot, including the view model scale, sprint, aim, movement and recoil. The simulation saves both ends in world coordinates before the first draw. The near end moves down the line in metres, independently of target range. The trace is an afterimage of an instantaneous hit. The weapon flash stays on the gun.

Run `build/Thame.app/Contents/MacOS/Thame --test --render` followed by `build/geo/bin/python -B check_tracer.py`. The native test checks the launch point against the SceneKit barrel and verifies both beam ends across 84 moving poses at seven aim levels. The image test uses `build/tracer-left-0.png` and `build/tracer-right-0.png` plus the views two, four and six ticks later. Each shows a road strike followed by a turn through about 18° before the first draw. It checks for a shrinking cyan trace, a separate muzzle flash and a clear gap between them. Each matching `no-beam` capture hides only the outgoing beam so the test can separate the trail from hot debris and the longer-lived road mark. At tick six the two cyan masks must be identical. The previous effect put 505 and 856 bright cyan pixels in those gaps. The new views have zero in both.

### Low cover on High Street

[Clearance.swift](Clearance.swift) tests a parked car near the last High Street drone at 30, 60, 120 and 144 Hz. It compares standing and ducking as a pulse launches, checks that crouching interrupts the charge and blocks firing into the car, then checks that standing restores aim. The five `stance-*.png` captures follow a second sequence through the return shot.

```sh
app=build/Thame.app/Contents/MacOS/Thame
"$app" --test --render
build/geo/bin/python -B check_stance.py
for input in --key-replay --controller-replay; do
    "$app" --live-profile --full-hd --course 1 "$input" --crouch-replay
    python3 -B check_frames.py build/live.csv
done
```

On the M4 at 1920 × 1080, the timed key replay presented all 900 frames at 52.41 fps with five intervals over 25 ms. The virtual gamepad replay presented all 904 frames at 52.65 fps with one interval over 25 ms. Both reached full crouch, stood up, and cleared six drones in six shots with 60 shield remaining. These runs test software input paths only.

### Short keyboard movements

The old keyboard reader used the keys still held at the display poll for every simulation step since the last frame. A tap could disappear completely. [Game.swift](Game.swift) now records each WASD press and release with its AppKit event timestamp. [Simulation.swift](Simulation.swift) averages the requested direction over each 1/120 s interval. It limits diagonals before averaging, so tapping W and D together for half a tick requests half speed. A partial camera update reads the same history without consuming it. Pausing or opening the map clears the history. Shift and gamepad axes are still sampled at the frame poll. The game cannot reconstruct events delivered after their physics interval has already run, and the existing 250 ms catch-up limit still applies.

The native tests repeat a forward tap, diagonal and reversal at 10, 30, 52.7, 60, 120, 144 and 240 Hz. With the old reader the whole sequence disappeared at 10 Hz. The tests now require the same final position and velocity at every rate. They also check opposing stick and key inputs, repeated previews and cancellation before the next step.

```sh
app=build/Thame.app/Contents/MacOS/Thame
"$app" --live-profile --full-hd --course 3 --key-replay --flick-replay --event-probe
python3 -B check_events.py
```

The live replay sends timestamped AppKit key events directly to the movement reader. The opening D press lasts 4.17 ms and ends before the first poll. The test checks the resulting sidestep velocity before driving the course with W presses and releases. It keeps the simulated mouse and sprint controls. This does not measure a hardware keyboard or the delay through the operating system’s event queue.

On the M4 at 1920 × 1080 with 2× MSAA, High Street registered 14 keyboard transitions, cleared six drones in six shots and presented 876 of 876 frames. Museum Run registered 18 transitions, cleared eight drones in 15 shots and presented 1,521 of 1,521 frames. Both ran at 52.64 fps, with one and two presentation intervals above 25 ms respectively. The same display settings gave about 36 ms median sampling to presentation in these runs and about 55 ms in the previous session. The unmodified input path also measured 36 ms during the comparison, so the change in presentation time cannot be attributed to keyboard handling.

### Keyboard aim and fire

The first press of Space or the primary mouse button saves the direction under the reticle. Auto-repeat and pressing the second control during a hold cannot queue another tap. The native tests deliver a Space press and release between polls, then check that a subsequent turn leaves the shot on target at 30, 52.7, 60, 120, 144 and 240 Hz. They also check mixed key and mouse holds, cancellation, controller input and both crossing buttons.

```sh
app=build/Thame.app/Contents/MacOS/Thame
"$app" --live-profile --full-hd --course 3 --trackpad-replay --crouch-replay --event-probe
python3 -B check_frames.py build/live.csv
python3 -B check_events.py build/live.csv build/events.csv
```

The replay uses synthetic AppKit key events for movement, crouching, Q and Space. It steers the camera programmatically. It cannot measure physical trackpad response or macOS palm rejection.

On the M4 at 1080p with 2× MSAA and audio, Museum Run registered eight Q presses and eight Space presses across 50 timed key events. The keyboard and virtual controller replays both crouched, stood up, cleared eight drones in 15 shots and retained 100 shield. The keyboard run presented all 1,429 frames at 48.87 fps with 112 intervals over 25 ms. The virtual controller presented all 1,428 at 48.77 fps with 115 long intervals. Five of 15 shot frames exceeded 25 ms on each run.

### Mouse aim between frames

The first press before a physics step captures the current mouse aim. Later drags still turn the camera immediately. At the next 120 Hz step the game casts the shot from the updated eye position, checks the weapon against cover along the saved aim and applies the normal cooldown and reload rules. A reserved click keeps its original aim. Each waiting tick checks the muzzle again from the current eye position. Held fire follows the new direction after the first shot. Pausing discards any waiting press. Explore keeps its crossing-button behaviour.

The native tests turn away after clicking on a drone and turn onto it after clicking at the ground. They also check the next held shot, the edge of the bank doorway and pausing. The live replay below makes a short turn away from the target on every click, checks that the new direction would miss and requires the course minimum shot count.

```sh
app=build/Thame.app/Contents/MacOS/Thame
"$app" --live-profile --full-hd --flick-replay --course 3 --event-probe
python3 -B check_events.py
```

This driver calls the same press and turn methods used by the mouse handlers. It tests input order and rendering with synthetic controls. It cannot measure a physical mouse or the delay before AppKit delivers events.

On the M4 at 1920 × 1080 with 2× MSAA, High Street took six presses for six drones and Museum Run took 15 presses for eight drones, including armour. Every press was followed by an off-target turn. The two runs presented all 2,394 submitted frames at 52.40 and 52.67 fps. Five and one presentation intervals respectively exceeded 25 ms. Median sampling to presentation remained about 55 ms. A separate High Street gamepad snapshot replay finished in six shots at 52.40 fps. These timings still include macOS presentation delays.

### Short controller presses

The simulation tests hold fire and reload together with 12, 5 and 0 rounds at 10, 30, 52.7, 60, 120, 144 and 240 Hz. They check the number of manual and automatic swaps, continued fire, and another press after release. Keyboard repeats are ignored. The controller test also releases X and presses it again between two polls while the trigger stays down.

With the single-press reload and revised markers, 1080p M4 replays presented all 4,134 frames at 52.20–52.64 fps with 13 intervals over 25 ms. Business Park registered 20 shots for 20 taps, seven during recovery. High Street registered six shots for six taps, including one received 25 ms before a manual swap finished. Touchline cleared 12 targets in 26 shots with 100 shield. These replays used a simulated controller.

The built-in tests use a writable Apple extended gamepad snapshot. They check a shot across two half steps, an early reload, a held trigger with delayed callbacks, a blocked muzzle and detaching the handlers with callbacks still queued. To test the complete input path from a snapshot through the simulation and live renderer, run the following commands.

```sh
app=build/Thame.app/Contents/MacOS/Thame
"$app" --live-profile --full-hd --controller-replay --tap-replay --course 5 --event-probe
python3 -B check_events.py
```

To check a short trigger press just before the new cell seats, run the following from the repository root.

```sh
app=build/Thame.app/Contents/MacOS/Thame
"$app" --live-profile --full-hd --course 1 --controller-replay --tap-replay --recharge-tap --event-probe
python3 -B check_events.py
```

The driver presses and releases X between polls while tracking a drone. It sends a released trigger tap in the last five steps of the 1.1-second swap. The test checks that the game received the tap with more than one step left, fired exactly on the ready step and consumed one charge. The cooldown remaining after that frame identifies the firing tick, even when the frame included several simulation steps. The timing window uses the game state at input delivery. The test cannot measure radio or device delay.

The native tests repeat the last-five-step mouse press after both manual and automatic recharges at 30, 52.7, 60, 120, 144 and 240 Hz. They check the original click direction after a drag, cue order, cancellation by cover or pause, and rejection one step before the window. A separate writable gamepad test checks a tap across a fractional frame and release of a hold that began too early.

With a writable gamepad on the M4 at 1080p, High Street received the tap 25 ms before the latch. Museum Run and Business Park each received it 41.67 ms early with `--early-taps` also enabled. Each shot landed on the first ready tick. The three runs cleared 23 drones in 41 taps and 41 shots, presenting all 4,156 submissions at 52.37–52.51 fps. Nineteen presentation intervals exceeded 25 ms. Median synthetic message to display time was 46.11–46.15 ms. The change prevents a missed press and leaves the weapon’s recharge time and the display schedule unchanged.

Add `--early-taps` to the controller tap replay on an armoured course to exercise the recovery window. The driver sends a press and release between polls as soon as the cooldown enters the window and aim is aligned. The run must receive at least one fresh tap with more than a physics tick of cooldown left, fire exactly once per tap, and clear the course with the minimum number of shots.

```sh
build/Thame.app/Contents/MacOS/Thame --live-profile --full-hd --course 3 --controller-replay --tap-replay --early-taps
python3 -B check_frames.py build/live.csv
```

On the M4 at 1920 × 1080 the early-tap replay cleared Chinnor Road, Museum Run and Touchline with 12, 15 and 26 shots respectively. All 53 trigger taps produced a shot. Of those, 4, 4 and 8 arrived with more than a tick of recovery left. The three runs presented all 4,683 submissions at 52.46–52.56 fps with 16 intervals over 25 ms. Median polling to presentation was 36.51–36.53 ms. This measures a software gamepad snapshot. A physical controller was not connected.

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

### Shot tests around landmarks

The collision meshes of 16 landmarks, including the Town Hall, Birdcage and St Mary’s, carry a hierarchy of bounding boxes in [Contact.swift](Contact.swift). It covers contiguous groups of up to 16 triangles at the leaves. A ray that misses a box skips its descendants. Construction order stays intact for shots that hit overlapping surfaces at exactly the same distance. The boxes include a 0.01 mm margin for the edge tolerance of the triangle test. The mesh remains independent of camera level of detail.

Run `build/Thame.app/Contents/MacOS/Thame --test --audit-shots` for the extended comparison. It casts oblique, vertical and outward rays around each landmark and tests shared edges and vertices at the Birdcage. Four paired passes alternate which algorithm runs first. The comparison covers the entire world query, including the same terrain and non-landmark tests in both paths. It requires exact agreement on misses, hit coordinates, normals and materials. The regular test runs a smaller set.

On the M4, the original 11-landmark comparison returned 6,488 hits per pass and 2,056 misses. The full scan took 429–433 ms per 8,544 rays and the indexed version took 316–320 ms, about 26% less time. In two 1080p Cornmarket controller replays bracketing a run of the previous build, the new build achieved 48.14 and 48.87 fps against 49.11 fps. Median input sampling to presentation stayed between 54.4 and 54.6 ms across all three. Every frame was presented and every run cleared the six targets with six shots. The query savings are measurable in isolation. These runs show no overall frame rate gain.

The original release kept two drawables. In an experimental build, three with shared transactions achieved 52.64 fps but skipped the first frame and measured 52.75 ms median input latency, up from 34.76 ms in the preceding two-buffer run. Three with direct presentation and immediate polling reached 52.64 fps with 72.95 ms median latency. Compositor timing varied by a refresh even between two-buffer runs.

### Cornmarket combat and cover

After `--test --render`, compare `build/course-9.png`, `build/start-9.png`, `build/market-run-return.png` and `build/market-run-pub.png`. The start, stations and finish are gameplay choices in the mapped street. The bend follows Cornmarket’s OpenStreetMap centreline. Run `build/geo/bin/python -B check_market_run.py` to check the exported route and first-person images. At intervals of at most 25 cm the outward and return legs stay within 0.74 and 1.99 m of the mapped road centre respectively. These measurements exclude the links to the terrace. The entire route stays at least 544 m inside the game boundary.

The native tests check 48 flight phases at every station, including the rotor edges above and below the core. They also sample the walking route, sightlines and approach to the end planter. Compare `build/market-cover-stand.png`, `build/market-cover-duck.png` and `build/market-cover-rise.png`. A separate synthetic test places a pulse behind the bakery glass, only 19.6 cm from the shield at impact. The glass blocks it without displaying a dodge instruction. The High Street replay checks the opposite case, where a crossing post hides the camera but exposes the lower aim point.

On the M4 at 1920 × 1080 with 2× MSAA and audio, the scripted gamepad and early-tap runs each cleared all ten targets in 20 shots with full shield. All 1,102 and 1,133 frames respectively reached the display at 52.66 fps. Nine taps arrived more than one simulation tick before recovery ended. The signed release repeated the first result with all 1,102 frames presented and a median of 55.37 ms from input sampling to presentation. Each run had one interval over 25 ms. On the release run it coincided with a shot and lasted 37.95 ms. These tests use controller snapshots and exclude physical controller latency.

### Combat frame timing

The live CSV records cumulative shots, drones cleared and the number of active impact effects. `simulation_ms` measures wall time from input sampling through the scene update, including controller playback, audio scheduling and camera placement. `simulation_s` is the game clock. [check_frames.py](check_frames.py) reports whole-frame GPU times separately for drone destructions, other shots and frames without shots. It lists shots that took more than 25 ms to appear after the preceding image and flags shots that never reached the display. This breakdown runs before the presentation audit so a skipped frame still leaves useful diagnostics and still fails the audit.

For each long presentation interval the checker compares consecutive draw starts, input polls, scene updates, encoding completions, GPU completions and presentations. It counts the first milestone where the gap crossed 25 ms. These intervals overlap. A gap that first crosses the threshold at presentation can still reflect earlier work missing a compositor deadline.

The falling drone parts use a separate 256 × 256 shadow texture. Leaving it unchanged between hits produced intermittent stalls on the first frame of the next breakup. Disabling only that shadow removed the spike in a diagnostic replay. Sharing geometry with the live drone or requesting Metal residency did not reliably help. The game now clears the texture alongside the live drone pass while waiting for the next hit. No fragment triangles are drawn in those empty passes. After both maps clear in Explore, the game skips both passes.

On an M4 at 1920 × 1080 with 2× MSAA, run `--live-profile --full-hd --controller-replay --course 5 --event-probe` for Business Park. Each replay below cleared nine drones in 20 shots with 80 shield remaining. The table shows the trials in order, including a return to the original build.

| Shadow texture between hits | Destruction GPU median / max | Display intervals over 25 ms | Presented fps |
|---|---:|---:|---:|
| Unchanged | 10.66 / 25.80 ms | 7 | 52.42 |
| Cleared | 7.49 / 13.29 ms | 5 | 52.46 |
| Cleared | 6.91 / 8.73 ms | 3 | 52.60 |
| Unchanged | 23.97 / 34.25 ms | 10 | 52.28 |
| Cleared | 7.48 / 10.49 ms | 3 | 52.60 |

All 4,435 submissions in the three updated runs reached the display. Two shots still had long presentation intervals despite GPU times below 14 ms. The display refreshed at about 52.7 Hz and the controller input was simulated. These measurements do not establish sustained 60 fps or physical controller latency.

On the M4, `--live-profile --full-hd --controller-replay --course 3 --event-probe` cleared Museum Run in 15 shots with 100 shield in each trial. The first run calculated all fragment rebounds on impact. The following two used the incremental path. Each run presented every submission. The display interval was about 18.97 ms.

| Fragment calculation | Scene update on eight destruction frames, median / max | Long shot frames | Long frames overall | Median poll to display |
|---|---:|---:|---:|---:|
| Entire flight | 3.09 / 8.24 ms | 3 / 15 | 7 / 1,509 | 54.52 ms |
| Incremental | 1.86 / 2.67 ms | 0 / 15 | 4 / 1,510 | 54.72 ms |
| Incremental repeat | 2.56 / 2.96 ms | 4 / 15 | 6 / 1,509 | 54.78 ms |

The destruction frames took less CPU time in these trials. Display latency remained similar. Two additional experiments on the same course kept the original impact calculation. Limiting direct presentation to two outstanding submissions reduced throughput to 35.00–35.03 fps. Requesting the next drawable immediately after submission delivered 52.43–52.46 fps with seven or eight long frames, similar to the original 52.43 fps with eight long frames. Both experiments were removed.

### Late frames in combat

A frame reaches the next refresh only if everything finishes within about 19 ms on this display. In December 2026 missed combat frames took a median of 20.7 ms from the start of drawing to the end of the GPU's work, and frames shown on time took 17.6 ms. The resolution control watched the GPU part alone, so it did not react. During a challenge it now counts the whole frame, and this reason can lower the 3D resolution to 82% at most. Exploring keeps the old rule. The HUD always keeps its own pixels.

[TextureBinding.swift](TextureBinding.swift) removes a slow step. SceneKit asks each texture whether it conforms to `MTLTexture` whenever it attaches one, and the search took a fifth of the drawing time in a profile. The game adds an override to the driver's texture class that answers this directly. `--slow-binding` turns it off.

One simulated controller run of each course on the M4 at 1080p, against `main` at `1ac2cbe`, on a 52.7 Hz display:

| Course | Before, fps (late frames) | After, fps (late frames) |
|---|---|---|
| 1 | 47.06 (93) | 50.48 (34) |
| 2 | 50.58 (58) | 52.52 (5) |
| 3 | 48.22 (127) | 48.99 (107) |
| 4 | 49.59 (106) | 51.68 (35) |
| 5 | 47.16 (154) | 50.00 (76) |
| 6 | 52.67 (1) | 52.55 (5) |
| 7 | 50.24 (139) | 51.56 (64) |
| 8 | 48.24 (63) | 50.44 (32) |
| 9 | 41.66 (230) | 46.59 (125) |

Most of these runs were drawn at 82%, and some frames at 76% where the GPU alone was too slow. Courses 3 and 9 still miss about one frame in eight or more. Median time from reading the controls to presentation stayed near 35.4 ms. Four alternating town tours averaged 50.22 fps against 50.06, with full resolution held for 73% of frames against 66%.

### Combat input timing

In active combat [Game.swift](Game.swift) can sample controls later in the same display interval. It uses the slowest of the last 16 measurements from sampling through GPU completion. It reserves 3 ms for timing variation and gradually increases the requested delay by at most 0.25 ms per frame, up to 2.5 ms. A long render reduces the budget immediately on completion. Irregular ticks or intervals outside 15–21 ms restart the measurement. A slow drawable acquisition also cancels the delay. Menus, Explore and the map keep their existing timing.

The serial drawable queue schedules a return to the main queue. Input handlers can run in the meantime. Only one acquired drawable may be waiting. A display tick arriving first consumes the pending frame, an old timer cannot consume a new one and a resize invalidates a stale texture. The 120 Hz simulation uses elapsed time at the actual poll. The game keeps display sync, both rendering passes and the same presentation fallback. The timer can wake late, so the 2.5 ms limit applies to the request.

To compare the two paths, run each line after building and keep the corresponding frame and event files together. The immediate option is a profiling control. Compare runs with the same presentation depth and review long intervals as well as median response.

```sh
app=build/Thame.app/Contents/MacOS/Thame
"$app" --live-profile --full-hd --course 7 --controller-replay --event-probe --immediate-input
python3 -B check_events.py
"$app" --live-profile --full-hd --course 7 --controller-replay --event-probe
python3 -B check_events.py
python3 -B test_frame_latency.py
```

The CSV retains `acquire_ms` as the entire draw-start to poll interval for compatibility. Subtract `poll_wait_ms` to isolate setup. The event audit separates messages sent during each part. The frame audit also estimates when a uniformly timed input could first affect a displayed sample. It integrates the wait until the next poll across each measured interval, weighting longer intervals by their duration. This estimate excludes event delivery, device and panel latency. The 4 ms message probe includes main-queue delivery. Neither measure accounts for an action waiting for a simulation tick.

The audit uses a centred 31-poll median to identify sustained changes in the number of earlier frames awaiting display. The endpoints use smaller symmetric windows. It lists periods of at least 31 polls. On a repeat of the pre-Oxford House build, the same Crescent Circuit replay changed from two earlier frames to one around measured frame 1,116. Poll-to-display medians on either side were 55.51 and 36.55 ms. Median GPU completion to display fell from 43.35 to 26.52 ms. The shared transaction stayed active throughout. The Oxford House build held two earlier frames throughout its repeat with a median of 55.51 ms. The extra refresh can occur on either version.

On the M4, each of these 1080p Crescent Circuit controller replays used the same executable, shared presentation, 2× MSAA and audio. The centred queue depth stayed at one in both runs. Both cleared 13 drones in 28 shots with full shields. Each row includes the entire measured course. The simulation responds to actual frame times, so the two paths had different durations.

| Combat polling | Frames | Presented fps | Intervals over 25 ms | Median poll to display | Probe to display median / p95 |
|---|---:|---:|---:|---:|---:|
| Adaptive | 3,047 | 52.55 | 8 | 34.04 ms | 44.19 / 52.79 ms |
| Immediate | 3,016 | 52.65 | 3 | 36.52 ms | 46.05 / 54.57 ms |

The adaptive run deferred 2,542 polls. The measured wait on those frames was 2.58 ms at the median and 2.62 ms at the 95th percentile. A regular main-queue timer in an earlier trial let 690 of 14,395 probe messages slip to a later poll. In the packaged build the strict timer on the drawable queue let 50 of 14,491 slip through. Immediate polling missed 31 of 14,316. Three adaptive shot frames and one immediate shot frame had intervals above 25 ms. All submitted frames presented. The observed 1.86 ms reduction in median probe time is smaller than the variation caused by a change in display queue depth. This change does not eliminate that extra refresh.

On High Street both runs had two earlier frames in the queue. Only 85 of 876 adaptive frames had enough spare time to delay sampling. Both runs measured 55.46 ms median poll to display. The probe medians were 64.94 ms adaptive and 65.24 ms immediate. Two adaptive and nine immediate intervals exceeded 25 ms. The two courses show no consistent improvement in frame pacing. These are software input tests on one Mac. No physical gamepad was attached.

The first synthetic replay frame now advances exactly one 120 Hz tick. After 97 days of system uptime, reconstructing that duration from two large timestamps could round it short by half a nanosecond and drop the opening movement. The native tests include a half-tick key tap at 8,416,078 seconds. The 1080p Museum Run replay verified the opening sidestep, 18 timed key events and 15 shots followed by off-target drags. It presented all 1,518 frames at 52.60 fps, with three intervals above 25 ms. A separate resize sweep presented all 798 frames through 40 drawable changes across 120 resize ticks.

The 1080p map tour recorded zero combat waits in all 960 frames on each of two runs. During the first Business Park preview, frame 300 recorded 1,125 ms of GPU time. Frames 300–304 were discarded and the profile failed. An identical repeat presented all 960 frames and verified the overlay, all 19 destinations and boundary direction. The cause of the stall remains unresolved.

### Reserving time for impacts

During combat, the game estimates whether a hit is likely from the most recent physics pose. It allows about two degrees of aim change around the drone and checks the remaining reload and cooldown time. While sprinting with the weapon lowered, ordinary late polling continues unless a press is pending. When a hit is plausible the scheduler deducts drawable acquisition time and an extra 3 ms from the optional wait budget. This estimate only changes when controls are sampled. The firing ray, cover test and damage still use the actual input. The opening preview also draws Cornmarket’s armour shards offscreen at 50 and 180 ms so both opaque and fading pieces have been rendered before combat.

For a repeatable comparison use `--live-profile --full-hd --course 7 --controller-replay --event-probe` and save both CSV files after each run. Run `python3 -B check_frames.py build/live.csv` for the breakdown by actual wait. A shot frame is the first displayed image reporting a new shot count, with undelivered images counted separately. The probe measures synthetic main-queue events through the next poll and presentation. Physical controller and display hardware latency remain unmeasured.

| M4 Crescent Circuit at 1080p | Shot intervals over 25 ms | Mean shot poll to display | All intervals over 25 ms | Median probe to display |
|---|---:|---:|---:|---:|
| Previous build, first run | 11/28 | 42.71 ms | 30/2,978 | 43.86 ms |
| Previous build, repeat | 11/28 | 42.09 ms | 56/2,979 | 44.44 ms |
| Impact reserve, first run | 1/28 | 36.65 ms | 44/2,973 | 45.33 ms |
| Impact reserve, repeat | 2/28 | 37.48 ms | 23/2,818 | 45.04 ms |

All four runs used direct presentation, audio and 2× MSAA and finished with 13 drones cleared and full shields. Each previous run had ten long shot frames after a deferred poll. Both revised runs deferred three shot polls each, with no long intervals on those shots. The revised build favours consistent shot presentation at the cost of roughly 1 ms in median probe response. These trials combine the scheduling and warm-up changes. They cannot isolate the effect of preloading shards or establish a consistent improvement in overall frame rate.

### Frames awaiting presentation

The frame audit counts earlier recorded frames whose presentation timestamps are still in the future at each input poll. It excludes polls before the first measured presentation, since warm-up submissions are outside the trace. This counts images awaiting display, including any held by the compositor. It does not measure the number of Metal textures or GPU jobs.

On the M4, two 1080p Business Park replays both took a median 8.48 ms from input sampling to GPU completion. In the first replay, two earlier images were still awaiting presentation at 1,467 of 1,473 eligible polls. The median time from GPU completion to presentation was 46.89 ms. In the repeat, one earlier image was pending at 1,478 of 1,479 polls and the median was 27.87 ms. The difference was close to one display interval. These observations locate the variation after GPU completion but do not identify its cause.

An experimental build waited for presentation callbacks before allowing more than two outstanding submissions. Three High Street trials achieved 51.68–52.22 fps and a median of 36.50–36.72 ms from sampling to presentation. Two uncapped trials achieved 52.16–52.40 fps and 36.67–36.68 ms. Neither control reproduced the longer queue. A one-submission limit dropped to 26.23 fps. The packaged game keeps the original scheduling policy.

### Sustained display delay and shot response

Run `python3 -B check_frames.py build/tour.csv build/live.csv` after profiling a town tour and a combat replay. For each sustained change in queue depth, the audit compares 31 frames on either side, leaving out the two closest frames on each side. It reports the change in median time from polling to display, from polling to GPU completion and from GPU completion to display. The medians are taken independently. The largest nearby presentation interval helps locate the event in the CSV. This comparison alone cannot establish cause.

On the M4 Corbetts tour, frame 2,159 had a 37.95 ms presentation interval. Depth increased from one to two at frame 2,161 and stayed there for the remaining 3,427 frames. The local medians increased by 18.94 ms overall, 4.16 ms to GPU completion and 14.85 ms after completion. The previous tour held one earlier image at nearly every poll.

Shot timing starts at the input poll for the first frame reporting a higher shot count. It ends at the drawable presentation timestamp. The report includes the last shot, separates the slowest shot frame at GPU completion and counts missing images separately. The frame audit still rejects missing presentations. This measure excludes physical input, the wait for the next poll and display scanout. Run `python3 -B test_frame_latency.py` for the synthetic cases.

Eight High Street controller replays used the same M4 at 1920 × 1080 with audio, 2× MSAA and a 4 ms main-queue event probe. All six shot images arrived in every replay. The first four ran in the order single refresh, control, control, single refresh. The event column includes the wait for a poll after dispatch. The last two trials each ran once.

| Scheduling experiment | Presented fps | Intervals over 25 ms | Median shot poll to display (ms) | Median event to display (ms) |
|---|---:|---:|---:|---:|
| Existing scheduler | 52.64 / 52.29 | 1 / 7 | 55.70 / 55.00 | 65.21 / 64.93 |
| Leave one refresh free after persistent delay | 52.70 / 52.52 | 0 / 3 | 55.13 / 55.69 | 64.93 / 65.12 |
| Wait once for one outstanding image | 52.70 / 50.54 | 0 / 36 | 55.72 / 55.08 | 65.17 / 65.44 |
| Always wait for one outstanding image | 34.92 | 297 | 55.09 | 70.37 |
| Allow deferred polling after long acquisitions | 45.70 | 117 | 53.33 | 67.79 |

The strict wait reduced measured queue depth to one while slowing the game. Later polling improved the shot median but delayed two shot frames by a refresh. None of these experiments consistently reduced event delay. The game retains the existing scheduler.

### Metal display link comparison

I tested [CAMetalDisplayLink with a preferred latency of one frame](https://developer.apple.com/documentation/quartzcore/cametaldisplaylink/preferredframelatency) in a separate build. It supplied a drawable directly before polling and used command-buffer presentation with display sync. The comparison used the usual two textures and 2× MSAA at 1920 × 1080 on the M4. The table gives median time from poll to presentation, then intervals longer than 25 ms and skipped submissions. Each course ran with the experimental path first. Some runs overlapped compilation or offline tests, and previous sessions with the existing renderer have also recorded 55 ms medians.

| Controller replay | Metal display link | Existing scheduler |
|---|---|---|
| Chinnor Road | 56.77 ms, 0 long, 0 skipped | 36.50 ms, 6 long, 0 skipped |
| Museum Run | 56.78 ms, 2 long, 1 skipped | 36.58 ms, 1 long, 0 skipped |
| High Street | 56.81 ms, 0 long, 0 skipped | 36.54 ms, 1 long, 0 skipped |

A separate High Street run requesting two frames of latency skipped two submissions, including the final shot. The one-frame request gave even spacing on two courses but failed to reduce the measured delay. The game retains the existing scheduler.

### Timing a spare drawable during repeated stalls

The game starts with two textures. If direct presentation is already active and three of the last four completed acquisitions each blocked a display tick, the renderer waits for submitted images to retire before enabling a third texture. One long wait still counts once. With two earlier pictures outstanding, the spare is available only in the final 4 ms before the next predicted presentation, using the last actual presentation time and a display interval of 15–21 ms. Otherwise the game waits for a presentation callback while AppKit processes events. A disconnected screen has the same 125 ms retirement limit as a resize. The texture pool stays expanded for the session. Input is still sampled after acquisition.

Run `python3 -B test_frame_latency.py` and the native `--test` for the span and scheduling checks. To exercise the fallback under controlled conditions, run the following from the repository root.

```sh
app=build/Thame.app/Contents/MacOS/Thame
"$app" --live-profile --full-hd --course 1 --controller-replay --crouch-replay --event-probe --spare-probe
python3 -B check_events.py build/live.csv build/events.csv
```

The probe holds eight separated acquisitions at frames 8 through 64 and three more at 72–74. The native test checks the direct waits and activation. For normal measurements omit `--spare-probe`. The frame audit groups consecutive presentation intervals over 25 ms and reports how much of the elapsed time they occupy. For synthetic probes this additional measurement starts after frame 80. Whole-run rates and latency figures still include the controlled delays.

On the M4, four 1080p High Street comparisons used the original eight-wait probe and the same scene from c969f8f. The trial enabled the timed spare as soon as direct presentation started. In run order, the longest stretch of consecutive slow intervals after frame 80 lasted 37.95 ms (timed), 265.63 ms (two textures), 189.74 ms (two textures) and 56.92 ms (timed). The two timed runs had only isolated gaps. The two controls had runs of seven and five. Median sample to presentation increased from 36.78–36.83 ms to 39.54–39.75 ms. An unrestricted three-texture trial reached 74.56 ms. These measurements motivated keeping the spare in reserve until repeated delays. Other work was running on the Mac during parts of the comparison. The simulated controller and timing probes cannot establish physical gamepad latency.

The final policy presented 904 of 904 frames at 52.53 fps on High Street with three isolated intervals over 25 ms and 36.60 ms median sampling to presentation. This ordinary run stayed in the shared transaction. Two controlled `--spare-probe` replays each presented all 882 frames, with medians of 39.68 and 39.66 ms. After frame 80 the longest slow spans were 75.89 and 37.95 ms. Each replay cleared six drones in six shots. The controlled map tour presented all 960 frames and passed all 19 preview checks. Separate stepped and continuous resize runs presented every submission but did not activate the spare. The continuous resize itself ran at 17.72 fps.

### Recovery when display frames are delayed

On one M4 display session the nominal refresh interval was 18.97 ms. The two-drawable layer began taking about 20.2 ms to return a texture. With presentation tied to the AppKit transaction, every second display callback found a request outstanding. The 1080p High Street run delivered all 447 frames at 26.35 fps, with 55.62 ms median sampling to presentation. The 16-stop tour and map test both ran at the same half rate. Simply remembering the last missed tick still yielded 26.35 fps twice. Using three textures in a shared transaction raised the rate but skipped presentations on two trials.

[Game.swift](Game.swift) tracks the last 64 attempts to acquire a Metal drawable. A wait that spans one or more display callbacks counts once. After eight such waits in that window, the next acquisition switches to command-buffer presentation for the rest of the session. This catches bursts separated by timely frames. Older waits expire, and the layer keeps two textures and display synchronisation. Direct presentation can put the AppKit overlay one frame out of step with the Metal image. The profiler checks the Metal frames, HUD draw activity and preview contents. It cannot verify the final composite on the physical display.

A previous Lea Park replay had 79 intervals above 25 ms in 1,705 frames. The late frames had a median GPU time of 6.56 ms. Using the older trace to estimate a blocked wait from acquisition above 15 ms and a gap above 28 ms between draw starts, the new rule would first trigger at frame 146 and the consecutive rule at frame 988. These are estimates from recorded timings. A different presentation path could change later waits.

The map can miss a refresh every time it opens without accumulating eight waits in 64 frames. The first submitted map frame is followed by a request for the next drawable. If that request spans a display tick on two of the last three openings, the game switches to direct presentation before the following request. This uses submitted views so a key repeat or a menu that opens and closes between frames cannot count as multiple openings. Ordinary play retains the 64-frame rule. The game keeps display sync enabled in either mode.

To reproduce the comparison, run the signed executable with `--live-profile --full-hd --map-tour --verify-overlay`, then run `build/geo/bin/python -B check_map.py --overlay` before the next profile overwrites the trace. Add `--window-only` for the previous 64-frame rule alone. The CSV records `map_visible` on each frame. The checker verifies the opening, selection, travel, cancellation and waypoint schedule and reconstructs the first switch opportunity from the waits.

Four consecutive M4 runs at 1920 × 1080 presented all 3,648 frames. Each contained 19 main openings and two additional openings for waypoint changes. All eight waypoint reopenings and all 72 travel confirmations took one refresh. Both adaptive runs switched on frame 55 after two slow openings. The remaining 34 main openings in those two runs took one refresh. Frame pacing improved while median time from input sampling to presentation stayed near 55 ms.

| Run in order | Main openings over 25 ms | All intervals over 25 ms | Presented fps | Median sample to presentation |
|---|---:|---:|---:|---:|
| Adaptive | 2 / 19 | 3 / 912 | 52.53 | 54.88 ms |
| Window only | 17 / 19 | 17 / 912 | 51.74 | 54.88 ms |
| Window only | 16 / 19 | 16 / 912 | 51.80 | 54.86 ms |
| Adaptive | 2 / 19 | 2 / 912 | 52.59 | 54.89 ms |

New CSV files mark each interrupted acquisition in `busy_acquisition` and the presentation mode for that frame in `direct_presentation`. `check_frames.py` reports the first observed triggers for the consecutive, rolling-window and map-opening rules, checks that the active policy never returns to shared presentation and separates the timing by mode. A wait on one frame can trigger the switch on the next. Warm-up draws and abandoned resize requests are outside the CSV. The live profiler now exits with a failure if a drawable is unavailable, skipped or missing its presentation callback.

For a controlled check, run the map test below. Save a copy of `build/map-tour.csv` before repeating with `--streak-only` for the previous eight-consecutive rule. Use `--shared-transaction` to disable switching entirely. The probe holds the drawable until a display callback has occurred on frames 8, 16, 24, 32, 40, 48, 56 and 64. It leaves the main thread free and skips the hold if the actual wait already crossed a callback. The CSV marks these runs with `cadence_probe`. Omit the probe for normal frame-rate measurements.

```sh
build/Thame.app/Contents/MacOS/Thame --live-profile --full-hd --map-tour --verify-overlay --cadence-probe
build/geo/bin/python -B check_map.py --overlay
```

On the M4 both controlled runs presented 816 frames and passed the 16-stop preview checks. The window reached eight busy waits on both traces by frame 49, including delays outside the controlled holds. The new policy switched at frame 49. The previous policy stayed in shared presentation. The runs had 11 and 21 intervals over 25 ms respectively. The imposed delays count towards these totals. These two runs establish that the switch works under intermittent pressure. They do not establish an average improvement in ordinary play.

Two ordinary 1080p Lea Park controller runs per policy completed all ten drones in 19 shots with 80 shield. The window runs presented 1,774 and 1,780 frames at 52.38 and 52.56 fps with 11 and 5 intervals over 25 ms. The two complete consecutive-rule runs presented 1,776 and 1,777 frames at 52.38 fps with 9 and 11 long intervals. Another consecutive-rule run skipped its first frame during a 159.20 ms GPU stall and failed the trace audit. The normal map tours had 8 and 12 long intervals respectively. Neither trigger fired in any of the complete ordinary runs. Differences between those runs should not be attributed to the recovery change.

A further controlled run on the signed build presented all 816 frames and verified all 16 map rows. It switched at frame 33, including waits from warm-up. The CSV alone first reached eight at frame 41. The continuous resize check also passed all four legs, with 40 size changes and 17.72 fps during the 2.26 seconds of resizing. The resulting 56.92 ms intervals are still visible during window changes.

The earlier sustained half-rate comparison used the consecutive rule.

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

### Walking directions in Explore

[Walk.swift](Walk.swift) samples the same player clearance as the game every 40 cm and saves the result in [Walk.lzfse](Walk.lzfse). The grid covers the whole playable area with an exterior margin. It favours pavement, pedestrian paths and mapped roads over open ground and adds a cost beside obstacles. It excludes stream centre strips except for mapped crossings and the detailed bridge areas. It uses the same OpenStreetMap and survey inputs as the town. The network models game movement. It can cross roads, fields or private land and has no information about legal access, traffic or temporary closures. Use it only in the game.

A background worker runs weighted A* on an 80 cm lattice with a finer 40 cm retry. It tracks the bridge deck separately from the trail. At an ambiguous map pin, the opening selects the lower trail and the approach selects the deck. The search simplifies each route into straight legs, then checks them against the live movement code at intervals of at most 8 cm. Rejected links trigger another search. The route favours useful paths without guaranteeing the shortest walk. Small gaps can be missed and a disconnected pin or an exhausted search budget returns to a direct bearing.

The HUD shows the distance left along the path and upcoming turns of at least 32° within 60 m. It advances at a bend only if the next leg is reachable. Leaving the current segment by over 3.2 m or losing the clear line triggers a fresh search. Replacing the destination cancels pending work. A late result cannot overwrite a new route. Marked locations and travel use the existing map controls.

For a new town layout, rebuild the app first. Run the following from the repository root to regenerate the grid, package it and verify the walks.

```sh
app=build/Thame.app/Contents/MacOS/Thame
bash build.sh --bake-walk
"$app" --walk-test --all-pairs
"$app" --test --render
"$app" --live-profile --full-hd --map-tour --verify-overlay
build/geo/bin/python -B check_map.py --overlay
```

The extended check verifies all 420 ordered journeys between different stops, all 21 routes from the Cornmarket spawn, a football pitch pin from Town Hall, Swan Walk, and the deck and trail at each of two bridges. It also follows the HUD bearing with ordinary movement controls from Cornmarket to each stop, checks cancellation and deliberately moves the player away from the route. Inspect `build/map-pin.png`, `build/map-marked.png`, `build/waypoint.png` and `build/waypoint-turn.png`. The indicator describes the next change of direction along the route, independent of which way the camera faces.

The earlier 19-stop M4 release passed all 367 route checks. All 19 movement replays reached the 3 m arrival radius on their first plan. The Town Hall to football pitch pin measured 1,432 m along the route against 1,191 m directly. At 1080p the live map tour presented 960 of 960 frames at 52.54 fps with three 37.95 ms intervals during sunlight redraws. The Cornmarket controller replay presented 1,102 of 1,102 frames at 52.70 fps without a gap over 25 ms. These are scripted tests with no physical gamepad connected.

### Church Meadow and Tennis Courts in Explore

Press **E**, then **M** and choose **20 · Church Meadow** or **21 · Tennis Courts**. **P** sets walking directions and **Return** travels directly. The recreation outlines in `town.json` supply the map shading and location names. The arrival points are chosen for the view and walking clearance. Game access is fictional.

The 21-stop build passed 447 route checks. All 21 movement replays reached the 3 m arrival radius on their first plan. From Cornmarket the routes measured approximately 399 m to the nets and 1,114 m to the tennis courts. The map audit checks all 21 numbers, names and distances in the 800 × 540 window and verifies both new ground labels after travel.

Run `build/geo/bin/python -B check_meadow.py` after `--test --render` with the Environment Agency first-return and ground rasters and the OSTN15 grid. The check projects the upper tower from 82 one-metre cells above 22 m relative height, looking from the nets at 1.67 m eye height. The estimated centre is 1.45 m from the model axis. The median top elevation is 94.55 m ODN. In `build/stop-20.png` the tower projects at (452.9, 209.9) and the upper stone silhouette measures (448.0, 209.0). The top of the net frame projects at row 227.3 and appears at row 229. The central ray clears the highest foreground angle by an estimated 0.51 m at 12.88 m range. Raster resolution, the mesh structure and the estimated eye position limit precision.

The 1080p M4 map replay presented all 1,056 frames at 52.65 fps with one interval above 25 ms. Preview correlations with the corresponding arrivals were 0.976 and 0.977. The full 62-position rotation tour presented all 7,863 frames at 52.62 fps with nine intervals above 25 ms. Both sunlight maps passed the full caster comparison at all 62 positions.

### Live destination previews

Stops 12–16 look towards the memorial in Pearce Gardens, the street frontage of The Thatch, the entrance to Greyhound Walk, the garages at Ireton Court and the railings by Southern Road Recreation Ground. Stop 17 faces the Chinnor Road bridge along the Phoenix Trail. Stop 18 looks across Upper High Street towards the Swan. Stop 19 faces the goal on the artificial hockey pitch. Stop 20 looks over the practice nets at Church Meadow towards St Mary’s. Stop 21 faces the net on the western tennis court near Hampden Avenue. The image audit compares these previews with their arrival views and checks the waypoint dots in `build/map-marked.png` and the walking arrow in `build/waypoint.png`. The simulation checks bearings, arrival, travel and pin and row selection at four window sizes. The live map test calls the same actions as the mouse handler. It does not test physical devices or system cursor capture.

The map uses the same camera and renderer as play. Selecting a destination positions a copy of the Explore state there, with the player’s actual position, orientation and elapsed time preserved. Metal renders into the preview rectangle. AppKit draws the map around that opening. A separate AppKit layer holds buildings, greens, streets, water, the playable perimeter and fixed text at the current window size. Browsing updates the markers, destination list and Metal preview without repainting the base layer. The map follows the surveyed Cuttle Brook bends. Labels move away from the player arrow and show a line back to the stop.

During startup, the game renders the first destination and two combat poses into a temporary Metal texture and lays out the map labels offscreen. The camera returns to its original position, orientation and field of view before the display link starts. Every visible preview uses the live renderer and current lighting.

Before adding the combat poses, preparing the first preview and labels on the M4 took 32–33 ms of CPU time during setup, including initial renderer work previously done on the first display tick. This measurement covers submission. The effect on total launch time remains unmeasured. In three fresh 1080p launches, CPU time after drawable acquisition on the first map opening was 3.26–4.41 ms, down from 9.24–10.16 ms across the preceding three trials. The first map frame appeared 54.83–55.04 ms after sampling, down from 73.65–73.74 ms. All three 864-frame tours ran at 52.70 fps without a presentation interval over 25 ms. These comparisons preceded the additional first-frame readback below.

While the preview is stationary, the renderer prepares sunlight for the adjacent stop in the last browsing direction. Moving the pointer over a different pin or row gives that destination priority without selecting it. The renderer reuses the nine walking cache slots, starting with the missing tiles that would submit the most indices. A quick reversal or unexpected selection draws any missing tiles immediately. Direct jumps in the camera tour have no advance hint.

The map can prepare up to two tiles in one background command buffer after each preview frame. The producer visits each slot at most once per batch. It skips any slot still in use by the display queue and publishes both tiles together only after Metal reports completion. A single batch can be in flight. Walking and combat still prepare at most one tile per display frame. By default, the same nine textures serve both modes.

An optional Metal experiment, `--expanded-preview-cache`, prepares up to 32 tiles and copies ready tiles in a single blit encoder. It requires nine initial slots and a recommended GPU working set of at least 8 GiB. While the map is open, it adds up to two private textures per batch, checking for 128 MiB of headroom against that recommendation before each allocation. The extra 23 slots cost up to 92 MiB. Allocation failure caps further growth for the session. After returning to play and moving more than eight metres from the resumed camera, the renderer drops the extra slots as soon as the producer is idle. A stationary player can retain them. In-flight draws keep their sources alive.

On an M4 at 1920 × 1080 with 2× MSAA and audio, each comparison used four fresh launches in expanded, default, default, expanded order. All 7,680 frames presented. The regular tours used `--verify-overlay`. Rapid tours used `--quick-browse` without capture.

| Measure across two launches per column | Regular, expanded | Regular, default | Rapid, expanded | Rapid, default |
|---|---:|---:|---:|---:|
| Tiles reused on selection | 1,132 / 1,280 | 356 / 1,280 | 3,628 / 9,632 | 2,810 / 9,632 |
| Selections needing no redraw | 34 / 42 | 0 / 42 | 0 / 316 | 0 / 316 |
| Median selection GPU time (ms) | 5.89 | 7.22 | 7.15 | 6.92 |
| Median sample to presentation (ms) on selection | 54.95 | 54.94 | 54.89 | 54.91 |
| Total background GPU time (ms) | 860 | 399 | 2,415 | 2,502 |
| Intervals over 25 ms out of 1,918 | 3 | 2 | 1 | 2 |
| Peak process footprint range (decimal GB) | 3.59–3.64 | 3.46–3.53 | 3.40–3.43 | 3.38–3.41 |

All four regular runs took an extra display interval on first selecting Upper High Street. The larger cache reduced foreground rendering work on regular selections but gave no consistent presentation benefit. The smaller cache remains the default. These trials changed copy batching and capacity together. To repeat, save each run's `build/map-tour.csv` and use `build/geo/bin/python -B check_preview.py --compact --enabled expanded1.csv expanded2.csv --control regular1.csv regular2.csv`. Append `--quick` for rapid browsing. Run `--test --check-sunlight` with and without `--expanded-preview-cache` to check both projections against full redraws, including wrong predictions, a reversal, a long preview and the return to walking.

To compare the two batch sizes, run the map test below in paired, single, single, paired order. Use `--single-preview-tile` for the middle two launches and copy `build/map-tour.csv` after each run. Name the files `pair1.csv`, `single1.csv`, `single2.csv` and `pair2.csv` in order. Run `build/geo/bin/python -B check_preview.py --single --enabled pair1.csv pair2.csv --control single1.csv single2.csv`. The checker verifies the observed batch sizes, identical transition workloads and reuse of the preview lighting at every confirmation.

In four 1920 × 1080 M4 runs with the regular map tour, paired preparation reused 356 of 1,280 lighting tiles across 42 selections. Single preparation reused 346. Most previews had time to fill all nine slots with either setting before the next selection. Both paths had seven selection intervals above 25 ms and none over 25 ms on 38 confirmations. All 3,840 frames presented. Median selection GPU time was 6.45 ms with pairs and 6.37 ms with singles. The maxima were 89.75 and 29.32 ms respectively.

For continuous browsing, use `--live-profile --full-hd --map-tour --quick-browse` without frame capture. This opens the map once, changes destination every six display frames, reverses direction midway, and confirms the last preview. The simulation verifies that the player stays in place until confirmation and that the camera follows the selection. Add `--quick` to the comparison command above to check these traces, including the 158 selections, final arrival and frame delivery in each run.

Across four continuous browsing runs in the same order, all 3,840 frames presented. Paired preparation cut selection intervals over 25 ms from 38 to 19 out of 316 per path. The whole-frame GPU median on selection fell from 6.63 to 5.95 ms. Each path still had a worst display gap of 113.84 ms. The background queue consumed 2.54 s with pairs and 1.77 s with singles across the two runs each. Of 9,632 tile installations at selection time per path, 2,826 used the cache with pairs and 1,714 with singles. A tile can be reused more than once. This improvement was specific to rapid browsing. Unannounced jumps still need to rebuild lighting immediately.

The accompanying Business Park controller simulation cleared nine drones in 20 shots with 80 shield remaining. The renderer prepared 45 individual tiles and used 44 across eleven crossings with zero on-demand draws. Each crossing arrived within 25 ms. All 1,470 frames presented at 52.24 fps, with 13 intervals above 25 ms elsewhere.

Four earlier M4 map tours at 1920 × 1080 ran with preparation on, off, off and on. Each pair covered 36 selections and 32 confirmations. The prepared runs reused 292 of 326 speculative tiles across 1,076 tile installations. The background queue recorded 300.3 ms of cumulative GPU work, which can overlap display rendering.

| Map tour measure | Preparation on | Preparation off |
|---|---:|---:|
| Median selection simulation and encoding | 5.20 ms | 5.28 ms |
| Median selection GPU time | 5.57 ms | 7.10 ms |
| Longest selection GPU time | 26.69 ms | 11.59 ms |
| Selection intervals over 25 ms | 1 of 36 | 1 of 36 |
| Confirmation intervals over 25 ms | 0 of 32 | 0 of 32 |
| All intervals over 25 ms | 3 of 1,630 | 5 of 1,630 |

The median GPU time fell, but the longest selection took more GPU time and neither pair eliminated late previews. The automated test exercises pin and list actions without moving a physical pointer.

To repeat the comparison, use the live map command below four times. Add `--no-preview-prefetch` for the middle two runs to keep walking preparation enabled. After each run, copy `build/map-tour.csv` to `on1.csv`, `off1.csv`, `off2.csv` and `on2.csv` respectively. Run `build/geo/bin/python -B check_preview.py --enabled on1.csv on2.csv --control off1.csv off2.csv` to compare matching transitions.

Before adding Ireton Court, the 1080p map test on the M4 presented all 720 frames at 52.56 fps. Two display intervals exceeded 25 ms, including one when browsing. All 14 travel confirmations and both waypoint changes took one 18.97 ms display interval each. The 19-location camera tour presented all 2,408 frames at 52.60 fps, with five intervals over 25 ms. These timings describe the attached display and automated runs.

For a map check, run the following commands after building. The last command requires the local terrain tools environment. Compare `build/map.png`, `build/map-brook.png`, `build/map-compact.png` and `build/map-centre.png`. The two compact captures use the minimum 800 × 540 window size.

```sh
app=build/Thame.app/Contents/MacOS/Thame
"$app" --test --render
"$app" --live-profile --full-hd --map-tour --verify-overlay
build/geo/bin/python -B check_map.py --overlay
```

The test drives the normal map actions directly. It checks the player and camera positions while browsing, on arrival and after cancellation. It records every frame, including the first time the map opens. Each of the 22 visits takes 48 frames, covering 21 travel confirmations and a cancellation. The map opens on frame 5, changes selection on frame 12 and confirms or cancels on frame 28. The last visit also sets and removes a waypoint on frames 36 and 45. The first visit also moves back up on frame 18. The image check reads the live 1080p Metal attachment, checks the preview bounds and compares the brook with two independently rendered map captures. With `--verify-overlay`, the first opening saves the live Town Hall preview to `build/map-opening.png`. The audit compares this crop against the Town Hall and Cuttle Brook reference renders. The fourth visit also captures both AppKit layers in `build/map-overlay.png`. The app combines them with the Metal frame in `build/map-composite.png` after profiling. The audit checks the preview opening, the player arrow at the museum, all 19 list rows, the Cuttle Brook highlight and the visible preview. These images show the app’s layers before desktop composition. Use `--verify-frame` and omit `--overlay` from the Python command for timing runs to avoid reading the layers during the tour.

#### Measuring when a selection becomes visible

The map audit measures the time from the simulated action after drawable acquisition to the first presented frame showing that selection. It stops looking at the next action. If the system skips the original frame, the report gives the first visible frame alongside the original CPU and GPU timings. The frame audit still rejects the trace. On the earlier failed Upper High Street visit, frame 828 took 193.60 ms on the GPU. Frame 830 was the first one displayed, 283.11 ms after selection. The display gap was 265.63 ms. These timings exclude physical controller and monitor response.

For renderer comparisons, keep two-tile sunlight preparation enabled on both paths. Run the candidate, control, control and candidate in that order, saving the CSV after each launch. Use `build/geo/bin/python -B check_preview.py --paired --enabled candidate1.csv candidate2.csv --control control1.csv control2.csv`. Add `--quick` for four `--quick-browse` runs. The comparison checks the batch sizes and matches the number of tiles installed at each selection. Keep the executable and flags with the traces as the CSV alone cannot identify the build.

The render test now captures every Explore card. The image audit averages each preview crop and each full-size arrival into 64 × 36 RGB samples. Each card must have a correlation above 0.70 with its own arrival and rank it first among all 21 arrivals. These 441 comparisons test camera placement and selection within the game. They cannot establish whether the scenery matches a real photograph.

In the 173-car build every preview ranked its own arrival first. Greyhound Walk scored 0.755 against its arrival and 0.209 against the next closest view. The other 18 matches ranged from 0.950 to 0.986. The final live overlay run presented 960 of 960 frames at 52.49 fps with four display intervals over 25 ms.

#### Testing additional startup rendering

I tested drawing all 19 destinations to the temporary preview attachment during launch, finishing on Town Hall and waiting for each additional draw. The control prepared only Town Hall. Both used the same two-tile sunlight preparation while browsing. All 7,680 frames appeared in eight M4 runs at 1920 × 1080. The regular and rapid tours each ran twice per configuration, with the control in the middle two launches of each group.

| Measurement | Town Hall only | All destinations |
|---|---:|---:|
| Initial preview setup across the four runs | 99–122 ms | 383–1,535 ms |
| Regular selection CPU after acquisition, median | 6.77 ms | 3.99 ms |
| Regular selection response, median / maximum | 36.62 / 131.42 ms | 36.53 / 74.06 ms |
| Regular selection gaps above 25 ms | 11 of 42 | 8 of 42 |
| Rapid selection response, median / maximum | 36.54 / 93.11 ms | 36.54 / 150.33 ms |
| Rapid selection gaps above 25 ms | 11 of 316 | 11 of 316 |
| Rapid confirmation gaps above 25 ms | 0 of 2 | 2 of 2 |

All 76 regular confirmations took one display interval. The additional startup draws reduced CPU time on first visits. They added launch time and left the largest rapid browsing stalls unresolved, so the game retains the Town Hall startup draw.

#### Earlier map timing results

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

When Xcode provides `textureconverter`, [build.sh](build.sh) also packages the four reflection atlases as sRGB ASTC 4 × 4 textures in KTX files. The first conversion takes extra time and adds about 228 MiB to the app. Later builds reuse those files until the corresponding JPEG or build script changes. The original JPEGs remain in the bundle for Macs without ASTC support and as a fallback if a compressed texture fails to load. Rebuilding with no converter removes stale KTX files from the app. The same bake commands regenerate the JPEG sources.

[ReflectionAtlas.swift](ReflectionAtlas.swift) loads the same number of texels across each image at full resolution. The shaders explicitly clamp the mip level to 2 for residential windows and water and 3 for shopfronts and cars, so the compressed files store three or four levels respectively. The 96 × 96 and 256 × 256 source tiles are multiples of a 4 × 4 block even at level 2, as are 128 × 128 vehicle faces and 512 × 512 shop views at level 3. This keeps block boundaries aligned with the individual camera views.

Shop glass uses the full 512 × 512 view out to 5.5 m. From there the shader gradually reduces detail, matching the earlier sampling footprint from 11 m onward. Within roughly two degrees of a 45° join at eye level, a smooth transition to the 256-pixel footprint limits shimmer when turning. The margin at the outer edges of each strip grows continuously with viewing distance to protect the next row.

In the High Street supermarket test, two light bars on a reflected upper window measured 25.1 and 25.6 levels brighter than the pane in the compressed build and 25.0 and 24.9 with JPEG fallback. The 256-pixel version measured 14.2 and −0.1 on the same 0–255 scale. At the left join of the 4 m test pane, the centre step was 20 levels with unfiltered 512-pixel faces and 9 with the transition. The fixed camera check in [check_windows.py](check_windows.py) measures both bars separately and checks the joins at three distances.

The M4 reported 88,293,376 bytes for the compressed shop texture, up from 22,233,088. Its JPEG fallback expanded to 358,137,856 bytes. Across all four reflection textures the revised build used 244,645,888 bytes compressed and 984,367,104 decoded. The GPU comparison covers all 14 sampled mip levels. The largest linear RGB root mean square error for the shop texture was 0.00780 or less on a scale of zero to one.

To compare both encodings after a build on Apple silicon, run the following from the repository root.

```sh
swiftc -O check_atlases.swift -o build/check-atlases
build/check-atlases
build/Thame.app/Contents/MacOS/Thame --test --render
for name in windows water cars; do build/geo/bin/python -B "check_$name.py"; done
```

Before the shop resolution increase, [check_atlases.swift](check_atlases.swift) read every texel at all 13 sampled levels across the four pairs. It decoded sRGB to linear RGB with Metal and compared against the JPEGs with Metal-generated mipmaps. The largest per-level channel mean absolute error was 0.00990 on a 0–1 scale. The largest per-level RGB root mean square error was 0.01536. The Metal allocations fell from 561,872,896 to 140,099,584 bytes. This figure covers the four textures only.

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

### Checking texture bindings under LLDB

The [Mac sampler audit](Tests/Samplers.md) compares normal and debugger launches and measures individual texture contributions in eleven views. It also reproduces SceneKit’s eight-sampler diagnostic on a single plane. The audit runs in a separate app bundle.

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

### Sharing scenery vertices

[StaticMesh.swift](StaticMesh.swift) builds a temporary hash table per draw during loading. Two corners can reuse an index across faces only when all eleven Float32 components have matching bit patterns. A hash collision searches the next slot. UV seams, material IDs, sharp normals and the original triangle sequence survive the upload. A batch that fits in 65,536 distinct vertices can now use 16-bit indices even when its input was larger. SceneKit and the sunlight pass read the same positions. With `--test`, the game reads the uploaded buffers back and compares every indexed corner with its source.

Sharing across all faces saved 91,880,064 bytes but changed highlights on cars and windows. Seven of 706 images exceeded the limits in [check_mesh_views.py](check_mesh_views.py). A second render of the unmodified build changed no channel by more than two levels in those seven views. The game retains the previous quad grouping and index width for vehicle shells, panes, residential window meshes and the four central town tiles. These surfaces still share the common corners of each matching triangle pair.

To compare builds, run the old app with `--test --render --check-sunlight` from a directory containing an empty `build/` folder. Save that folder, then render the new app from the repository root and run `build/geo/bin/python -B check_mesh_views.py path/to/saved/build --all`. This checks every reference PNG, including alternate views and close-ups. The test allows small rasterisation differences. It measures continuity between builds, separate from the photographic checks.

Compared with `83dcd1f`, the same 24,140,757 input corners now occupy 16,876,193 vertices instead of 18,401,369. The buffers including indices fell from 865,617,010 to 797,950,630 bytes. The M4 reported 1,612,611,584 bytes of resident scenery allocations, down from 1,680,195,584. These figures exclude temporary CPU construction data. All 706 comparisons passed. Of 578,296,649 pixels, 52,255 differed and 894 differed by more than six levels in any channel. Both sunlight scales also passed the full-scan checks.

The first 1080p High Street controller replay waited 173 ms for its first measured drawable and skipped the first two of 848 frames. The repeat presented 859 of 859 frames with 18 intervals over 25 ms and 10.80 ms median GPU time. A subsequent run on the previous build presented 863 of 863 frames with 15 such intervals and 10.79 ms median GPU time. Touchline presented 1,713 frames at 52.55 fps and the 19-stop map replay presented 960 at 52.16 fps. The verified benefit is lower memory use. These runs show no consistent frame pacing gain on the 53 Hz display.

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

The presentation settings were compared on the same Apple M4 with a roughly 53 Hz display. At 1920 × 1080 the original scripted challenge measured 30.92 ms median from control sampling to presentation with two drawables, 50.16 ms with three, and 56.72 ms using a Metal display link configured for one frame. These short runs include window compositor latency. A separate pair of controller snapshot runs compared two drawables with asynchronous presentation and shared HUD transactions. Median times were 31.42 and 31.38 ms respectively, with nine and four intervals over 25 ms. The latter is the initial setting. Single-run differences can vary with display timing and system load.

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

Within 25 m of the limit, a small diagram in the upper right rotates with your view. The white arrow faces forward and the shaded side is playable. A solid cyan line marks the ring road and a broken orange line marks the southwest section. Walking diagonally into the limit preserves motion along it. On the Phoenix Trail bridge only the town-facing half of the deck is playable.

Run `build/geo/bin/python -B check_boundary.py` with the original `thame.osm` extract. The 8,003.7 m perimeter has 254 segments. Of these, 187 match major road segments and 61 more follow mapped features in the southwest. The remaining six straight joins total 120.6 m, with the longest spanning 43.1 m between Jane Morbey Road and the verge. These are distances in the local map projection. The audit checks for intersections with closed OSM building ways and checks containment of 2,601 packaged footprints. After a test render it also checks the polylines connecting the seven courses’ target positions. These checks establish consistency with the local data. The choice of where to close the gap in the ring road still needs local review.

The built-in tests sweep across the boundary at 762 points and compare left and right movement on the bridge at simulated 30, 60, 120 and 144 Hz. Inspect `build/edge-bridge.png`, `build/edge-trail.png` and `build/edge-road.png` after a test render to check the diagram at contact, on approach and during a challenge.

The [Historic England listing](https://historicengland.org.uk/listing/the-list/list-entry/1368763) informed the Town Hall's brickwork, mullions and clock turret. Dimensions above the footprint, the placement of details and the treatment of the rear are approximations. Most other buildings use procedural façades and fitted roof planes. Footprint coverage is incomplete. Roads have estimated widths and markings. The central paving is approximate. The app bundles generic road, vegetation and building material scans. Thame street photographs and aerial images are reference material only.

### Brickwork and painted render

The app includes unmodified 2K diffuse and DirectX normal maps from Poly Haven under [CC0](https://polyhaven.com/license). [Red Bricks 04](https://polyhaven.com/a/red_bricks_04) by Rob Tuytel supplies weathered brick for landmarks including the Town Hall and bank. [Brick Wall 09](https://polyhaven.com/a/brick_wall_09), processed by Rob Tuytel and Matterfield, supplies residential brick. [White Stucco](https://polyhaven.com/a/white_stucco) by Amal Kumar supplies painted render, including No. 24 High Street and the Six Bells. The brick scan continues across the Six Bells terrace, Business Park loading bays, the Elms brick gables and dark brick plinths on housing. The Elms cream walls and painted shop gables use stucco.

The shader projects each scan along the wall and up the façade. The two brick repeats span 42 and 30 courses respectively at an estimated 78 mm per course. Shallow relief catches the sun, with darker staining near the foot of the wall. The fine detail fades between 29 and 72 m. Material choices follow the model’s colour palette. Brick bonds, mortar, weathering and colours are illustrative. Some shaded brick still looks more saturated than in the street photographs.

Run `build/geo/bin/python check_walls.py` after `--test --render`. Each camera pair moves sideways by about 4 cm at a distance of 1.1 m from the wall. The test checks local contrast and a 32-pixel shift at the Town Hall, a Chinnor Road house, No. 24, the Six Bells lane wall, the adjoining terrace and a Business Park loading bay. In the three close-ups using Brick Wall 09, the horizontal mortar courses measure 77.1–78.4 mm apart. Five strips of brickwork between windows and doors in `build/bells-row.png` resolve the joints at 4.23–4.33 pixels apart from across the street. These tests check texture scale against the model’s assumed pitch and visibility at a distance. The actual brickwork has not been measured on site.

With these finishes and the rebuilt window reflections, one 1080p run on the M4 with 2× MSAA presented all 2,032 frames on the 16-stop tour at 52.70 fps. The 95th percentile GPU time was 6.24 ms. A separate Museum Run using simulated gamepad input cleared eight drones in 15 shots and presented all 1,514 frames at 52.64 fps. Two display intervals exceeded 25 ms, with a maximum of 37.95 ms. Median input sampling to presentation was 55.60 ms during combat. These measurements cover this display and session only.

## Elevation and building coverage

[survey.json](survey.json), [woodland.json](woodland.json), [verges.json](verges.json), [trail.json](trail.json), [homes.json](homes.json), [gardens.json](gardens.json) and [roofs.json](roofs.json) are packaged alongside town.json. Run `bash fetch-survey.sh` to refresh them using Python 3 and the public source services. A normal build needs no Python packages or network. Source editions can change, so the checked-in JSON is the reproducible game input.

- The [Environment Agency ground model](https://www.data.gov.uk/dataset/01b3ee39-da3f-47b6-83da-dc98e73a461f/lidar-composite-dtm-2022-1m) and [surface model](https://www.data.gov.uk/dataset/cf3f1137-c12b-44a1-a835-e80fe4a60b92/lidar-composite-dsm-2022-1m) are 2022 one-metre composites. © Environment Agency copyright and/or database right 2022. All rights reserved.
- [OS OpenMap Local](https://api.os.uk/downloads/v1/products/OpenMapLocal) grid SP, October 2026 edition. Contains Ordnance Survey data © Crown copyright and database right 2026. See the [Open Government Licence](https://www.nationalarchives.gov.uk/doc/open-government-licence/version/3/).
- [OS Open UPRN](https://api.os.uk/downloads/v1/products/OpenUPRN/downloads), December 2026 CSV edition. Contains Ordnance Survey data © Crown copyright and database right 2026. See the [feature specification](https://docs.os.uk/os-downloads/products/addresses-and-names-portfolio/os-open-uprn/os-open-uprn-technical-specification/feature-type/os-open-uprn) and [Open Government Licence](https://www.nationalarchives.gov.uk/doc/open-government-licence/version/3/).
- The combined database includes © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright) and is available under [ODbL 1.0](https://opendatacommons.org/licenses/odbl/1-0/).

The processor transforms the game grid to British National Grid, smooths ground samples with a 4 m Gaussian filter and stores centimetres above Ordnance Datum on a 10 m grid. Terrain, streets, player and drones share triangle interpolation. The grid spans 60.72–80.26 m, with an origin at 71.45 m. Projection, filtering and differing survey dates introduce error.

1,373 supplemental footprints passed overlap and roof checks, giving 2,554 initial footprints. Refining four outlines at Marston Road and the groups at Glenham Road, Cromwell Avenue, Weldon Way, Broadwaters Avenue, Arnold Way and Blake Way brings the packaged count to 2,587. The runtime also restores a missing terrace beside the Six Bells. OS outlines can represent groups of buildings. The initial height estimates use the 20th and 93rd percentiles of interior surface height above ground, with limits to reject outliers. There are initial estimates for 981 original footprints, including the Town Hall which retains custom vertical geometry. The turret was moved to the northwestern end based on the observed high point. Collision covers building footprints, the ground, selected street props and trunks of trees at least 6 m tall. Tree crowns and most decorative roof details are visual only. The new terrace chimney meshes also take part in impact tests.

### Footways between residential streets

[map.py](map.py) adjusts 13 footways totalling 1,185.8 m to clear mapped walls. The largest displacement is 2.13 m. Outer connections stay fixed. The bend shared by ways 106381599 and 106381600 moves as one junction, 0.85 m towards the open ground. The narrowest centreline-to-wall gap along the adjusted paths is 0.97 m between Fleetwood Way and Lambert Walk. The game exercises each path in both directions on the centreline and 46 cm either side, using the Explore movement and collision code.

On the [link to Cavalier Road](https://www.openstreetmap.org/way/40745252), the source line ran through 12.26 m of a supplemental OS terrace outline. The revised path passes west of the end wall. Sampling the Environment Agency surface minus terrain at 20 cm intervals gives roughly 9 m of returns above 3 m on the old line and a maximum of 1.20 m on the new one. The rasters have 1 m cells and include vegetation. On the [Fleetwood Way link](https://www.openstreetmap.org/way/98145562), roughly 17.6 m of the adjusted line still has returns higher than 3 m, up from 16.6 m. The fitted path follows the gap between the mapped buildings there. The ground alignment beneath these returns remains uncertain.

[roads.py](roads.py) joins 193 ordinary footways before rounding the inside of bends and cutting the edging. The mesh covers 13.95 km of centrelines within the boundary. The 1.80 m width, weathered asphalt where material is unspecified, 78 mm concrete edging and 24 mm joints are estimates. Bespoke bridge decks, steps, market paving and grass routes keep their own treatment. The path west of Stock Road was mapped in 2017, before the new houses were built across it. Its route now bends west through the clear strip beside them. That bend is an estimate, because I have not seen the real diversion. Outside the central lighting map, [Lighting.swift](Lighting.swift) shades the ground around wall bases using the outlines of the separate wings at covered drives.

Run `build/geo/bin/python -B check_footways.py --survey --renders` after rendering to compare the exported triangles, the source ways, mapped walls and surface heights. Six fixed views in `build/path-<way>.png` show the links near Cavalier Road, Hazel Avenue, Berkeley Road, Fleetwood Way, Wellington Street and Overton Drive. The checker measures the path surface and edging in those views. These measurements check game geometry and rendering, and do not establish the real paving finish.

### Glenham Road, Parliament Road and Phoenix Court

The [69.10 m link to Kingsey Road](https://www.openstreetmap.org/way/98029994) retains all its mapped vertices. The original generalised footprint blocked 11.64 m of the route. [survey.py](survey.py) uses the bearings of that outline and the Environment Agency’s one-metre surface returns to model three staggered gabled houses, including one missing to the southwest. Each contains one distinct OS Open UPRN position. Door locations, finishes and planting remain estimates. See `build/glenham-path.png`, `build/glenham-back.png` and `build/glenham-west.png` after rendering.

[map.py](map.py) keeps the endpoints of the [Parliament Road footpath](https://www.openstreetmap.org/way/40413708) and the [Phoenix Court steps](https://www.openstreetmap.org/way/40405024). Their old centrelines ran through 11.66 m and 5.94 m of building footprints. The revised lines shift by up to 2.26 m and 3.44 m respectively to pass outside the walls. These bends are estimates, not surveyed path edges. Compare `build/parliament-path.png` and `build/phoenix-steps.png`. The separate road, stair and trail levels are described below under Chinnor Road bridge.

Run `build/geo/bin/python -B check_links.py` in the survey environment after `--test --render` to compare the exported paths with the original ways, check the full widths inside the playable boundary and measure clearance from all building footprints. The minimum centreline distances are 1.18 m, 1.61 m and 1.65 m respectively. The three Glenham roofs have a mean absolute height error of 0.16 m across 117 interior samples from the same lidar used for fitting. Two of 16 returns near the path exceed 4 m. The data cannot resolve exact clearance beneath vegetation or overhangs. The game’s `--test` walks all three links in both directions along the centre and 46 cm either side, and checks impacts against the facing Glenham walls.

The reverse view also checks three upper windows. The old side and rear wall generator assumed 3 m per storey, leaving a single row of windows below eaves as high as 5.59 m. The revised generator uses the same local ground, eave and ridge test as the residential frontage. The side and rear window positions are procedural. The image test samples 25 points along the path from each end and projects the three upper openings into `build/glenham-back.png`.

### Marston Road footpath

From Explore stop **11 Lea Park**, the near end of the passage is about 79 m northwest in a straight line. Follow Marston Road into the cul-de-sac. Compare `build/marston-path.png` and `build/marston-return.png` with `build/marston-row.png` and `build/marston-east.png` after a test render.

The OS OpenMap Local road line ends at the junction west of the [residential spur](https://www.openstreetmap.org/way/40746090). The mapped road continues between the surveyed buildings. Its last section accounts for the 50.70 m discrepancy in the road audit. The carriageway stays on its OpenStreetMap alignment. The cul-de-sac connects to [footpath 99843701](https://www.openstreetmap.org/way/99843701). A generalised building polygon previously blocked 10.88 m of this route.

[marston.py](marston.py) divides four OS outlines into 13 gabled sections. It uses offsets estimated from Environment Agency surface cross-sections, including the breaks between rows. [map.py](map.py) preserves the two footpath junctions and moves the middle section 1.21 m towards the southeast through the opening. Eleven of 33 lidar cells within 55 cm of the original path centre were above 4 m. None of the 32 cells along the revised path reached that height. The nearest wall is 1.04 m from the centre of the modelled 1.8 m path. Wall positions are inferred from roof edges. The survey resolution cannot establish the exact clearance or position of the paving.

The 41 estimated bays follow the spacing of distinct OS Open UPRN locations, counting stacked points as a shared entrance. Two points near the same end of the western row are too close along its length to support separate bays. Brick, weatherboarding and frontage details follow the wider Lea Park character described on pages 62–63 of the [town design code](https://www.thametowncouncil.gov.uk/wp-content/uploads/2024/05/8c.-Thame-Detailed-Design-Codes-LR-Publication-06032023.pdf#page=62). The materials, doors and rear windows are estimates. The access side of the two rows at (790, -190) was seen in street views in December 2026 and is on their northwest side. For the others it is an estimate.

Run `build/geo/bin/python -B check_marston.py` after rendering with the survey rasters available. For comparison, pass `--before` with a directory containing `survey.json` and `roofs.json` from commit `05e40aa`. Across 1,251 common roof cells the mean absolute height error fell from 0.469 m to 0.135 m. Within two metres of the combined outlines, intersection over union between footprint coverage and returns above 4 m rose from 0.671 to 0.914. Both comparisons use the same lidar that informed the edits. They measure agreement with that survey. The game tests walk the path both ways along the centre and 47 cm to each side, check sightlines and test impacts against both gable walls.

Both 1080p M4 Lea Park controller replays cleared ten drones in 19 shots with 80 shield remaining. The first run averaged 50.34 fps and had 79 intervals over 25 ms in 1,705 frames. The repeat averaged 52.35 fps with 11 such intervals in 1,774 frames. The two 816-frame map tours passed all 16 preview comparisons but had 28 and 17 intervals over 25 ms. These measurements cover the surrounding course and map. The passage itself was tested in the simulation and still renders. The cause of the timing variation is unresolved.

### Cromwell Avenue near Roundhead Drive

From Explore stop **15 Ireton Court**, the six new houses lie about 165 m east and 35 m north in a straight line. The Lea Park challenge runs on a different stretch of Cromwell Avenue. To inspect these houses directly, render the four views `build/cromwell.png`, `build/cromwell-pair.png`, `build/cromwell-door.png` and `build/cromwell-end.png`.

The generalised OS outline was 55 m long. One gable with an eave height of 3.26 m hid the upper floor and closed the five side gaps. [survey.py](survey.py) splits it along the breaks in the 2022 Environment Agency surface. Each main block contains one distinct OS Open UPRN position after rounding to 10 cm. Four fitted ridges run along the street and the middle two face it. The eaves range from 4.82 to 5.51 m. The fitted gaps are 1.52–1.92 m wide. Their openness in the game is an estimate, as the survey cannot reliably resolve gates and fences.

[Cromwell.swift](Cromwell.swift) adds the lower projecting garages, separate drives and segmented metal doors. [Roof.swift](Roof.swift) adds ridge caps, gutters and verge boards. Compare the coloured garage doors and brick gables with [figure 60 on page 63 of the Thame design code](https://www.thametowncouncil.gov.uk/wp-content/uploads/2024/05/8c.-Thame-Detailed-Design-Codes-LR-Publication-06032023.pdf#page=63). This is a neighbourhood reference. The specific garage dimensions, colours, joinery and paving are inferred. The lower surface returns at the middle pair suggest shallower garage roofs. Garden generation keeps the new drives free of planting.

Run `build/geo/bin/python -B check_cromwell.py --renders` after `--test --render`. For a comparison, pass `--before` with a directory containing `roofs.json` from commit `2c50e74`. On 235 common interior roof cells the mean absolute height error fell from 0.592 to 0.203 m. On the 46 cells reserved from plane fitting it fell from 0.582 to 0.228 m. Both measurements use the same survey that guided the outline changes. They exclude the garage roofs. Native tests check the six ridge orientations, garage door and roof impacts, twelve walks from the street and five side passages.

### Weldon Way opposite Stuart Way

From Explore stop **11 Lea Park**, the bend lies roughly 195 m south and 18 m west. The four street-level views from `--test --render` are `build/weldon-street.png`, `build/weldon-end.png`, `build/weldon-gable.png` and `build/weldon-bend.png`.

The former 51 m flat block crossed five gaps in the 2022 Environment Agency surface. [weldon.py](weldon.py) uses the OS outline as a local axis and separates the six main roofs along those gaps. Each plan encloses one distinct OS Open UPRN position at 10 cm precision. The end ridge points towards the street. The other five follow the street, with staggered setbacks and eaves between 4.80 and 5.52 m. The 1.47–2.34 m gaps are open in the game. The data cannot establish access or fence positions.

[Weldon.swift](Weldon.swift) interprets the lower returns as two garages by the turning head and four projecting window bays. Their use, roof details, paths, glazing and colours are estimates. The brickwork and garage fronts draw on the Lea Park neighbourhood photographs cited above. The main roofs and lower projections appear on the map and block movement and shots.

Run `build/geo/bin/python -B check_weldon.py --renders` after rendering. Pass `--before` with a directory containing `roofs.json` from `e6d2e8e` to compare the same 225 interior cells. Mean absolute height error fell from 0.962 to 0.134 m. On the 41 cells reserved from plane fitting it fell from 0.994 to 0.123 m. The survey also guided the outline choices, so these checks measure agreement with that survey. They exclude the lower projections. Native tests check ridge orientation, impacts, approach clearance and the five side gaps.

### Arnold Way

Three houses face the short eastern spur of Arnold Way. The original OS outline formed a single 33 m block. [arnold.py](arnold.py) uses the street edge as an axis and follows the height breaks in the one-metre Environment Agency surface above terrain. Each main range contains a separate OS Open UPRN position. Two lower side roofs flank the middle and eastern houses. Two more additions sit at the rear of the western house. The revised footprints expose 165.9 m² of the former block and extend about 2.3 m² beyond its old edges.

[Arnold.swift](Arnold.swift) treats the two street-facing additions as garages. The roller doors, colours, window arrangement and driveways are inferred. The survey supports a separation between buildings but cannot establish passability or access rights. The game leaves both gaps open. The native tests walk from the street into the gardens, trace both sightlines, check impacts on the two garage shutters and sample all seven roof surfaces.

After `--test --render`, run `build/geo/bin/python -B check_arnold.py --views` with the survey rasters and address coordinates. The visual check covers both shutters, the approach and the gaps in `build/arnold-street.png`, `build/arnold-centre.png` and `build/arnold-roofs.png`. It samples the old and new roofs at the same 355 raster centres inside the original outline, including ground in the gaps. Mean absolute height difference fell from 1.734 to 0.672 m. On the staggered subset of 71 cells the median fell from 0.800 to 0.107 m and the mean from 1.676 to 0.587 m. The whole raster informed the interpretation, so these figures describe fit to the source. Individual differences reach 5.65 m near the inferred edges. No photograph confirms the exact wall lines.

### Blake Way

The 39 m OS outline beside the path to Dunbar Drive used to form one continuous building. Five OS Open UPRN positions and four breaks in the Environment Agency’s 2022 surface support five separate houses. [blake.py](blake.py) places each ridge parallel to the street and steps the front walls back by about two metres over the length of the row. The main roofs and five low projections leave 149.46 m² of the former footprint open. The end path meets the mapped footway beyond the turning head. The four remaining entrances and five driveways face Blake Way.

The low roofs rise towards the houses. [Cromwell.swift](Cromwell.swift) builds a single slope from the gutter to the wall with edge boards, flashing and a downpipe. Interpreting these projections as garages is an assumption. No street photograph confirms the shutters, paint, door positions, paving or exact wall lines. The game leaves four side gaps open to movement and shots. The survey cannot establish real access.

Run `build/geo/bin/python -B check_blake.py` with the original survey rasters and address points. It compares the exported main roof triangles and lower roof profiles with 395 one-metre cells across the former block, including ground in the gaps. The mean absolute height difference fell from 1.467 to 0.486 m. On the staggered subset of 78 cells it fell from 1.411 to 0.562 m. These are fits to the source used to interpret the buildings. The largest individual discrepancy is still 6.77 m near a wall. The native `--test` walks all four gaps, checks the five drives and door paths, and traces impacts against each shutter and three points along each lower roof. After `--test --render`, use `build/geo/bin/python -B check_blake.py --views` to check the shutter colours, roof edges, drives and grass strips in `build/blake-street.png`, `build/blake-centre.png` and `build/blake-roofs.png`.

### Housing and street-facing roofs

Choose **10 Chinnor Road** or **11 Lea Park** in Explore to visit the new residential streets.

[homes.py](homes.py) estimates 3,825 house bays on 2,218 straight frontages. For the automatic fits it uses only address points inside a single building polygon, merges coincident locations and rejects clusters inconsistent with a row of houses. It selects a wall with a clear line to a nearby road, then adjusts even bay divisions towards the projected address positions. Some homes share points, some buildings have multiple addresses and some unclassified buildings may have other uses. The points do not identify doorways. Roof shape, relative height and street position inform the rendering. Storey count, window arrangement, entrance positions, joinery, chimney spacing and garden layouts are estimates.

Run `build/geo/bin/python check_homes.py` to validate all 3,136 approaches longer than 1.8 m against the packaged geometry. Each lies inside the playable boundary and ends half a nominal road or footpath width from a centreline along its approach direction. Of these, 499 are wider paved drives on selected deep plots. [approaches.py](approaches.py) measures both sides of each one, so the paving ends at the kerb where a house stands at an angle to its road. Before that, 1,212 lapped over a road. Eight still do, by at most 0.38 m². The paving strips avoid mapped buildings but do not establish the presence of a driveway or check every tree, hedge or prop. Doors are closed scenery. The collision tests check the wall and a chimney on Chinnor Road. Low garden planting and window trim are decorative. The recessed entrances described below have walkable floors and solid sides.

The [Thame design code, pages 62–67 and 72–73](https://www.thametowncouncil.gov.uk/wp-content/uploads/2024/05/8c.-Thame-Detailed-Design-Codes-LR-Publication-06032023.pdf#page=63) informed the white weatherboarding at Lea Park, darker weatherboarding in South Thame, the wider front gardens in Chiltern Vale and the brick terraces along Chinnor Road. Compare figures 58, 63–64, 66–68 and 78 with the walking-height renders in `build/lea-park.png`, `windmill.png`, `maple.png` and `chinnor.png`. Further details draw on [Chinnor Road brick surrounds and chimney pots](https://www.rightmove.co.uk/properties/173968220), [other Chinnor Road terraces](https://www.rightmove.co.uk/house-prices/ox9/chinnor-road.html) and [painted and brick façades on Queen’s Road](https://www.onthemarket.com/details/16741304/). These are street and district references. The individual properties have not been matched to the photographs. No photographs are packaged in the housing data.

[gardens.py](gardens.py) finds 5,114 likely low vegetation samples across 1,080 estimated front plots. It compares the Environment Agency’s 2022 first and last surface returns with the ground grid. Each 1 m sample has a height between 0.39 and 3.25 m, a gap greater than 19 cm between returns and at least one neighbour meeting both conditions. This helps exclude solid objects. Tree edges and mixed returns can still resemble shrubs. A cluster can describe a single plant. Where adjacent tops lie within 45 cm of each other and at least one sample has a relatively high lower return, 488 short connecting strips suggest continuous hedges. Each strip passes a separate clearance check. Where a tall sample has a large gap, the renderer raises the crown on forked stems. Branches, species, colours and crown widths are estimates. Planting does not establish property boundaries or block movement or shots.

Run `build/geo/bin/python gardens.py` after updating homes, streets or survey data. Run `build/geo/bin/python check_gardens.py` with the original three GeoTIFFs to verify the source pixels, heights and return gaps. The check requires the planting radii to stay inside the ring road and clear mapped buildings, road and footway surfaces, parking, tree bases and generated approaches by at least 5 cm. Add `--views` to check foliage coverage in the daylight renders. Compare `build/webster.png`, `coombe.png`, `maple-gardens.png` and `croft-gardens.png` after `--test --render` with the open lawns in `lea-park.png`.

With the garden layer on the M4 at 1920 × 1080, the 16-stop tour presented all 2,032 frames at 52.70 fps with no intervals over 25 ms. The simulated Lea Park controller run presented all 1,784 frames at 52.62 fps and cleared 10 drones in 19 shots. Three intervals exceeded 25 ms, with a maximum of 37.95 ms. The median time from input sampling to presentation was 36.63 ms. These measurements exclude physical controller and panel latency.

To rebuild just the housing data after preparing the survey environment, keep the same `thame.osm` extract, run `bash fetch-homes.sh` and then `build/geo/bin/python roofs.py`. The national ZIP download is about 621 MB. The script keeps a local subset of coordinate columns under `build/`. The game file contains frontage geometry, bay divisions, paving estimates and material classes keyed to building outlines. It omits address identifiers and the original point records.

### Ordinary residential streets

Twelve ordinary streets were compared with Google Street View from the same positions and headings: Queen's Road, Nelson Street, East Street, Garden City, Hampden Avenue, Churchill Crescent, Croft Road, Roundhead Drive, Maple Road, Ludsden Grove, Youens Drive and Cotmore Gardens. Street View was used only for visual comparison, to see which general features were missing. No imagery was saved to the project, traced, measured or used as a texture. The views are dated April 2026, except Nelson Street (July 2023).

The most widespread differences, and what changed:

- **End walls.** Each side wall had a full row of large windows on every floor. Real end walls mostly have one small window or none. [Frontages.swift](Frontages.swift) now gives two in three a single small window and leaves the rest plain. Which houses have one is a guess. The 142 reflection views those walls used have been removed.
- **Chimneys.** Most houses had none. [frontages.py](frontages.py) looks for small solid returns at least 0.75 m above the fitted roof, near the ridge, in the 1 m Environment Agency grids. It finds 406 stacks on 324 homes, of which 401 are drawn. Their positions are good to about a metre. The brick, caps and pots are generic. Stacks low on a roof slope are left out because a dormer can look the same.
- **Front boundaries.** Real gardens usually end in a low wall, hedge or fence, but the model had open lawns. The grids show a continuous narrow rise behind the pavement at 168 places. These are now 97 brick walls (444 m) and 71 clipped hedges (322 m). Both stop shots and block walking. The grids cannot tell a wall from a hedge, so rises under 0.95 m are drawn as walls. Hedges are drawn as trimmed boxes covered in small leaf cards. The trimmed shape, colour and 0.5 to 1 m width are estimates.

- **Cotmore Gardens.** Fifteen two-storey houses now have pale ground floors, a strip of tiled roof across the front, and white or timber boarding with wide windows above. The street name selects the houses and the design follows the general character of the street. A test for the strip in the 1 m grids found it no more often here (40%) than on other streets (45%), so the survey neither confirms nor places it. Which houses have timber, and every dimension, are guesses. In the real street the main roof also sweeps down beside the upper storey. That is not modelled.

- **Upper storeys.** The one-metre height grid blurs the edge of a roof, so many two-storey houses had been fitted with walls too low for upstairs windows. [roofs.py](roofs.py) now raises the eaves of 222 houses to 4.65–5.25 m. It does so only where the ridge is at least 6.9 m up and the fitting cells agree with the new roof to within 5 cm of the old one. On the cells kept back, the median error goes from 0.26 to 0.24 m and the mean from 0.72 to 0.75 m. Some houses with rooms partly in the roof may now have walls that are too high.

- **House fronts in the south.** An earlier estimate put dark boarding on a third of the houses in the south of the town. Street-level views on eleven streets showed none, so those houses are now brick. On three of the eleven only an end wall was visible, and most other streets have not been compared. 31 houses on Broadwaters Avenue, Van Dieman's Road and the south-east end of Chinnor Road have pale render above brick, and all 18 two-storey houses on Hollier's Close have grey-green cladding. Which houses have the render is a guess. The front gables on Hampden Avenue and Windmill Road, and a three-storey house on Pickenfield, are not modelled.

- **Nelson Street.** The pair of houses with twin front gables has stone bay windows, sashes, white gable boards and a low front wall. They follow the general character of the street. All of their sizes are estimates, as is the single door in the middle. The bays on other houses in the street are not modelled.
- **Outlines still out of place.** `positions.py` had refused some moves because a half house, found earlier in the lidar, stood in the way. Four houses on Roundhead Drive were drawn as two halves back to back, and are now one outline each, 11 m by 10.3 m, with one ridge. 18 more mapped outlines outside the centre slide 1 to 3.7 m to where the lidar shows them, and a surplus half behind a row of five is gone. Moves that would touch a road, path or neighbour, or that the lidar backs only weakly, were left alone, so some outlines outside the centre may still be 1 to 4 m out. A later pass moved 18 more and redrew nine from the lidar, and removed seven boxes that repeated part of a house already there. Five moves are still blocked, and about a dozen more outlines look doubtful but the lidar does not settle them.

- **Maple Road.** The estate's houses now have red brick with dark corner bricks and bands, and brown timber windows. One house turns a blank end wall to the road, with two brick diamonds, a small gabled timber window and a clipped hedge in front. That house was seen from the street. The same brick details on its neighbours are an assumption, and all sizes are estimates.

- **Churchill Crescent.** The road is now pale concrete laid in slabs, 6.2 m wide, with a pavement on each side, as seen from the street. [Concrete.swift](Concrete.swift) draws it. The slab length, joints, width and colour are estimates. OpenStreetMap maps the road as one-way, and the model had narrowed it and left out its pavements.

Differences that remain:

- Many more front walls, fences and hedges exist than the grids can show. Thin walls under about 0.3 m disappear in a 1 m grid.
- Real streets have more parked cars than the next section adds, and many stand partly on the pavement.
- Hampden Avenue and the rest of Maple Road have long clipped hedges along the pavement that the grids mostly miss.
- Churchill Crescent has a tall clipped hedge at its junction. The model has open grass there.
- Garden City has buff-brick bungalows with garages, low brick walls and timber fences. The model has the bungalows, some of the garages and the tall hedges by the road. The low walls and the fences are too thin for the one-metre survey, so they are left out rather than guessed.

Run `build/geo/bin/python -B frontages.py` to rebuild `frontages.json`, then `bash build.sh --bake-homes` and `bash build.sh --bake-walk`.

### Cars parked along the streets

Cars stood along nearly every street in the comparison, and the model's streets were empty. [kerb_cars.py](kerb_cars.py) looks beside each named road for isolated returns the size of a car in the 1 m Environment Agency grids. Before any filtering by direction, 76% of the 585 elongated returns lie within 15 degrees of their road. Chance would give 17%. After the checks below, 227 cars are kept.

What is measured and what is invented:

- **Position.** The side of the road and the distance along it come from the grids, to about a metre. Road widths in the model are estimates, so each car is moved sideways onto the drawn carriageway, by 0.6 m at the median and never more than 1.5 m.
- **Date.** The grids show where cars stood when the area was flown. They say nothing about today.
- **Appearance.** Paint, plates and wheels are invented. The three body shapes follow the measured height loosely. Most cars face the traffic flow, and one in six faces the other way. That is a guess.

Cars are left out near junctions, footpath ends, buildings, trees, lamps and bus stops. Another 22 are left out because they stood in the lanes used by the shooting courses. This is a gameplay compromise. Vans over 2.1 m, cars under trees and most cars parked nose to tail are missed.

[KerbCars.swift](KerbCars.swift) shares 24 car bodies between them. Neighbouring cars share one street reflection. Cars switch to a plain shell of about 500 triangles beyond roughly 65 m. They stop shots and block walking. Run `build/geo/bin/python -B kerb_cars.py`, then `bash build.sh --bake-cars` and `bash build.sh --bake-walk` to rebuild, and `build/geo/bin/python -B check_kerb_cars.py` to check them.

On the M4 at 1920 × 1080, the town tour presented 52.67 frames per second with 5 intervals over 25 ms. The simulated gamepad run on Chinnor Road presented 52.40 with 3.

### Local details by neighbourhood

[Areas.swift](Areas.swift) applies colours, upper-floor finishes and extra shapes to named houses from the files in [areas](areas). Each entry says whether a street view supports it (`viewed`) or it follows from similar houses nearby (`inferred`). Street views are compared by eye only. Nothing is traced or measured from them, and no images are kept. [area_homes.py](area_homes.py) lists the houses on a street.

The same files can correct faults in the shared data. [area_doors.py](area_doors.py) moves front doors, and [frontages.py](frontages.py) adds front walls and hedges. [area_roofs.py](area_roofs.py) fits a roof again where its direction or number of storeys was wrong. The direction and storeys come from a street view, or in one case from the bearing of mapped solar panels. Heights still come from the lidar, except that a house marked as two-storey keeps eaves of at least 4.65 m. Some corrected roofs therefore match the raw lidar grid slightly less well than before. Run `area_roofs.py` after the last pass of `wings.py`. An entry can also mark a front as `doorless`, for flats that are entered from another side. Two blocks on Chinnor Road and Station Yard use this.

A first batch covers 365 homes in 187 buildings on 15 streets in Lea Park, around Hampden Avenue and around Towersey Drive. 164 of the buildings were compared with a street view and 23 are inferred. It adds garages with drives, porches, door canopies, bay windows, front gables, chimneys and coloured upper floors. The sizes of these parts are estimates. Known faults in the outlines and roofs beneath them are listed in [issue 59](https://github.com/millarm/thamefps/issues/59).

I compared this batch with `main` at `f345612` in four alternating 1080p town tours on the M4. The new build presented 50.92 and 50.96 fps, with 278 and 272 intervals above 25 ms. `main` presented 50.90 and 50.86 fps, with 280 and 286. macOS background services were busy during all four tours. Quieter tours earlier the same day ran at about 52.6 fps, so these figures show no added cost but not the best rate.

A second round covers 1,425 homes in 746 buildings in eight more neighbourhoods. 558 of the buildings were compared with a street view and 188 are inferred. Many views were distant, blurred or partly hidden, and a number of entries set colours only. It adds garages, door hoods, bays, gables, dormers and coloured upper floors. The files also move front doors on 263 buildings, correct the roof direction or storeys of about 50 and give 39 a front wall, hedge or open front. Sizes and colours are estimates. Issue 59 lists the outlines still to split, the fronts that seem to face the wrong way and the streets not yet compared.

I compared this round with `main` at `40da9f8` in four alternating 1080p town tours on the M4. The new build presented 50.84 and 50.80 fps, with 291 and 296 intervals above 25 ms. `main` presented 50.84 and 50.90 fps, with 292 and 281. In the first pair, the new build drew 79% of frames at full internal resolution and `main` drew 84%, so the added detail has a small cost. macOS background services were busy again.

A third round covers 1,057 homes in 605 buildings in the last six neighbourhoods. 459 of the buildings were compared with a street view and 146 are inferred. Together the three rounds give local details to 1,551 of the 2,218 buildings with a generated residential front, or 2,871 of 3,840 homes. 357 of the 1,551 are inferred, and 448 have colours only. The Old Union estate (College Close, Old Union Way and Michaelis Road) has no street view, so its houses are inferred from public listing photographs. Those were only looked at. Nothing was copied or measured from them.

Two more fields correct the frontage. `faces` puts the doors on the wall that really is the front, for 17 buildings. `homes` sets the number of houses, for 14 buildings. Thirteen of those counts agree with the number of address points. The other was judged from its front alone. Three houses near (1220, 740) were built after the lidar was flown, so the 2.8 m rise of their roofs is an estimate. One corrected roof near (1374, 166) has room for only part of its mapped solar array.

I compared this round with `main` at `cdf7e14` in four alternating 1080p town tours on the M4. The new build presented 50.80 and 50.66 fps, with 298 and 319 intervals above 25 ms. `main` presented 50.79 and 50.74 fps, with 299 and 304. The new build drew 78% and 76% of frames at full internal resolution, and `main` drew 78% and 74%. A macOS Wi-Fi driver was using about one processor core, so these are not the best rates this Mac can reach.

A fourth round fills gaps in the same neighbourhoods, for 329 homes in 248 buildings around Cromwell Avenue, Beech Road, Cedar Crescent, Queen's Road and Maple Road. 212 of the buildings were compared with a street view and 36 are inferred. Many views were blurred, and some showed only a side or back wall, so details of those fronts are inferred too. At four houses near Ludlow Drive and Cromwell Avenue a low garage stands against the front and can hide the door.

A fifth round finishes the list, for 609 homes in 389 buildings across the rest of the town. 320 were compared with a street view and 69 are inferred. Hedges, lanes without imagery and blurred views hid most of the inferred ones. Eighteen buildings with a generated front still have no entry: hand-made models, industrial units, offices, a metal shed, one strip of ground and one front that the imagery blurs out. Four houses on Maple Road that are partly white-rendered are now drawn that way. A house whose front an entry moves to another wall no longer gets the finishes guessed for its street. Known faults that these files cannot correct are listed in [issue 59](https://github.com/millarm/thamefps/issues/59).

A sixth round compares 20 buildings with a street view and corrects ten of them, and one more follows its neighbours. Three houses on Seven Acres get white upper floors between brick piers, and two on Montrose Way get red tile hanging. A pair on Corbetts Way becomes one double-fronted house, 2 Roman Way turns to face its own road, and houses on Southern Road, Chiltern Grove, Cromwell Avenue and Corbetts Way get their gables, render or porches. Of the 2,214 entries, 1,770 now rest on a view and 444 are still inferred. The Corbetts Way house keeps a single gable, although the survey shows a front range with a wing behind it.

A seventh round works through guessed fronts that can be seen from a named street. 45 buildings change and five more were already right. Glenham Road and Vane Road get white porches and small gables over the right-hand bedroom, Langdale Road gets a rendered house with a gabled wing and brick fronts with garages, and Lambert Walk gets its flat-roofed garages. Fourteen buildings that showed doors to the road where the real wall is blank now face the way the views suggest. Of the 2,220 entries, 1,816 rest on a view and 404 are inferred. Most of those were only seen from the side or back, so their new fronts are plain estimates, and five are still marked as inferred.

An eighth round corrects 30 more fronts from street views, by eye. Langdale Road gets buff brick and red-brown window frames, Rooks Lane its white panels, Queens Close and Greenway two homes where one was drawn, and Charles Drive a gabled front. After that round 372 of 2,237 entries were inferred.

A ninth round corrects 42 more entries, confirms two and adds six, from street views compared by eye. Holliers Close gets the fronts of two pairs that stood as plain blocks, Town Farm its dark boarded barns, and flats on Cromwell Avenue, Pym Walk and Berkeley Road lose front doors that they do not have. Of the 2,243 entries, 1,907 now rest on a view and 336 are inferred.

A tenth round starts from a different question: which houses had no front at all? The map scripts only make one when an address point falls inside the outline and strict shape and road tests pass. 166 buildings inside the ring road with an address did not pass, and stood as plain boxes with guessed doors on every side and random wall colours. They now have a front that faces a road or open ground, as do two houses divided from a block on Nelson Street. Of these 168, 66 rest on street views compared by eye. The other 102 take the brick, roof and side to the road of the houses around them, and are marked inferred. Some of their doors may be on the wrong side. Seven older entries were confirmed from views. Of the 2,407 entries, 1,977 now rest on a view and 430 are inferred. Garages and sheds without a colour of their own now take that of the nearest house within 32 m.

An eleventh round corrects about 40 more entries from street views compared by eye. Lee Court is now four storeys of flats with balconies and a shared entrance. The last part of the Park Street terrace next to Park Court is pale stone with brick corners, bands and surrounds, and has a tiled bay window, as seen from the street. Two bungalows on Mercian Road that shared one outline stand apart. That left 2,011 entries resting on a view and 392 inferred. Most of the inferred ones cannot be seen from a named street.

A twelfth round gives fronts to ten homes that had none, so they were drawn as plain boxes. They are three buildings on Rooks Lane, one each on Queen's Road, Griffin Road, Aylesbury Road, Oxford Road, Chestnut Avenue and Cedar Crescent, and a block at Orchard Close. Each was seen from the road and compared by eye, some of them only in a blurred view. Colours, door positions and the number of homes in a block are estimates. The Griffin Road building is really open underneath, which is drawn as a wall. That left 2,021 entries resting on a view and 392 inferred.

A thirteenth round moves the last five outlines that the automatic comparison had to leave, by one to two and a half metres, and the terrace between two of them. Their new positions were read from the 2022 lidar. Two of the moved buildings then stood on mapped footpaths, near Fleetwood Way and Pearce Way. The lidar shows open ground beside each, so [map.py](map.py) bends those paths by up to 1.8 m to run there. The same surface shows that a plain box off Onslow Drive is two detached houses, and one on Glenham Road is a house with a low block at each end, probably garages. Both are now divided, and a bungalow on Chestnut Avenue has a front and a garage door. Which way the Onslow Drive houses face comes from a blurred street view, and the Glenham Road front is inferred. That left 2,025 entries resting on a view and 393 inferred.

A fourteenth round removes five buildings that are not there. A comparison of every outline with the 2022 lidar found 45 with a drawn height the surface does not support. Thirty-nine are the new estate in the south-east, which is newer than the survey, and one is a low garage block already drawn low. Of the other five, two on Hampden Avenue are front gardens in current street views, one by Phoenix Court is an open yard and one off Old Union Way is a paved pad. A low block in the next garden on Hampden Avenue is not there either. [lost_houses.py](lost_houses.py) leaves them out. The fifth, on the school site, is a building newer than the survey, so it stays. A pair on Hampden Avenue now faces its street. Of the 2,417 entries, 2,025 now rest on a view and 392 are inferred.

A fifteenth round corrects a mistake in the outline moves above. The lidar is read through OSTN15 for OpenStreetMap outlines and through the older approximate transformation for outlines that came from Ordnance Survey data, and the two differ by 1.6 m. Earlier moves of some OpenStreetMap outlines were measured with the older one. All 58 were measured again: about 45 fit well, ten move by one to two metres, and a few that would then touch a road or a neighbour stay up to 1.3 m off. One more outline moves that had not been corrected before. [lost_houses.py](lost_houses.py) now picks the transformation by the source of the outline. Five outbuildings that were only the uncovered edges of misplaced houses are gone, and one more was found.

A sixteenth round compares the newer estate on the west side with street views by eye, some of them from April 2026. Thirteen corner houses have their front door on the long side and a bay window on the gable end, where the entries had put both on the gable end. In the 2022 lidar the ridge of the deeper ones runs parallel to the long side and 3.9 m behind it, which supports this. One of them was not seen clearly and stays inferred. Houses with two small gables now have a central door between them, a pattern seen on several and applied to all of that type. Two buildings are pairs of dark-boarded garages, not houses. [WestArea.swift](WestArea.swift) draws the end bays. Their sizes are estimates. Of 2,417 entries, 2,043 now rest on a view and 374 are inferred.

A seventeenth round looks again at the inferred entries around Pickenfield and in the lanes of the old town. By eye, 25 more houses matched a street view, most of April 2026 and at least four of 2011. Six of them had their front on the wrong wall. The garage wing of one house is now a part of its own. Two garden walls follow the views, with positions and heights by eye. Most of the old lanes have no imagery, so their houses stay inferred. Of 2,417 entries, 2,068 now rest on a view and 349 are inferred.

An eighteenth round covers streets off Kingsey Road, Southern Road, Cromwell Avenue and Youens Drive. By eye, 34 more entries matched a street view, most of April 2026. For a few of these the view shows only the side or the rear, and the front stays an estimate. Several fronts moved to another wall. Three double garages were added, and walls and fences follow the views by eye. The views also showed that some long, thin, flat blocks among the outbuildings are not buildings. [outbuildings.py](outbuildings.py) now compares the surface on both sides of a block that is over three times as long as it is wide, under 3 m wide, over 2.65 m high and clear of the houses. Where the ground beside it is low, it counts as a tall clipped hedge, and [hedges.py](hedges.py) plants it. Where the surface slopes away evenly, it is the ridge of a pitched garage and is searched again as one. The rule is an inference: six blocks were looked at, four were clearly not buildings and two were unclear. Two of the hedges are left out, because the views show only a fence there. Of 2,417 entries, 2,102 now rest on a view and 315 are inferred.

A nineteenth round covers streets off Moorend Lane, Seven Acres, Grenville Way, Elms Road and Churchill Crescent. By eye, 33 more entries matched a street view, most of April 2026 and at least one of 2010. Several fronts moved to another wall, and one pair that was drawn as a single house is divided. For some of these the view shows only the side, the upper floor or part of the front, so the rest stays an estimate. One double garage was added where lidar shows its gable. The Elms Road house gets two ridges, which fit lidar better than one. Its pitch comes out lower than in the view. On Seven Acres one house keeps a front room drawn two storeys high, although lidar shows it is single-storey. Most of the remaining entries are blurred, hidden by trees or hedges, or have no imagery. Of 2,417 entries, 2,135 now rest on a view and 282 are inferred.

### Houses moved to their surveyed positions

Some OpenStreetMap outlines sat beside the real building. Whole batches share an offset, so they were probably traced from aerial images that were slightly out of line. [positions.py](positions.py) slides each group of joined outlines over the Environment Agency surface and finds where walls and open ground separate best. The offset of nearby outlines in the same batch guides unclear groups. It moves 720 buildings by a median of 1.35 m and at most 2.83 m, and records the offsets in [positions.json](positions.json). It leaves alone 159 groups with hand-made models, names, archway roads or a place in the centre, and 36 that would then overlap a road, path or building.

Two sources that played no part in the choice agree. The share of a moved house that lies within an Ordnance Survey building rose from 79% to 84% on average, with 479 better and 156 worse of the 738 moved in a first run. Address points within half a metre of a wall fell from 68 to 24. House roofs that miss the surface by more than 1 m on average fell from 159 to 82, and the median error from 0.33 to 0.26 m. The new Stock Road estate is left out of those counts because it is newer than the survey.

Outlines taken from Ordnance Survey have a separate error. survey.py converts them with an older transformation, which places them about 1.5 m west and 0.6 m south of their true position. Their roofs are sampled the same way, so they still fit. This is a known compromise.

### Merged and missing houses

OS OpenMap Local often draws a whole row of houses, gaps included, as one shape, and the importer dropped any shape that touched a road or another building. In places a street of houses was one long block or open grass. [terraces.py](terraces.py) looks for separate roofs in the 1 m Environment Agency surface. It cuts the raised cells into straight rectangles and keeps those with at least one OS Open UPRN address point and a pitched or flat roof that fits well. Address points are only counted. None are stored.

- **Divided.** 368 merged outlines are replaced by separate houses, where that explains the surface clearly better. Another 464 were tried and left alone. On every fifth cell, held back from the fitting, the mean height error over the divided outlines falls from 1.22 to 0.64 m. Those cells also decided which outlines to divide, so the gain is flattering, and it says nothing about the rest of the town.
- **Added.** 298 houses that no outline showed are now drawn. 36 more were left out because they overlapped something.
- **Links.** 118 low parts between houses, such as garages and porches, are plain blocks. What they are is a guess.

Rectangles are trimmed clear of neighbours, roads and mapped footpaths, so some walls are up to about a metre out. Nothing within 218 m of the Town Hall is changed, nor are buildings with their own models. `modelled.json` lists the outlines that Swift code creates or reshapes, so the search treats them as occupied. Write it with `build/Thame.app/Contents/MacOS/Thame --export-outlines modelled.json`.

A few surveyed plants on verges now stand inside a new house.

[homes.py](homes.py) also has a second, more tolerant pass for homes without a front. It accepts homes on footpaths (121) and address points on or near a wall, and spaces the doors evenly. The number of homes comes from the address points. Which wall is the front, and where each door stands, are estimates.

Run `build/geo/bin/python -B positions.py`, `survey.py` and `outer.py`, then `roofs.py`, `annexes.py`, `wings.py`, `homes.py`, then `annexes.py`, `wings.py` and `homes.py` once more so that new houses keep their fronts whole. Roofs and houses depend on each other, so repeat `roofs.py`, `annexes.py`, `wings.py` and `homes.py` until none of their files change, which took two more rounds in December 2026. Then run `split_drives.py`, `approaches.py`, `lea_dormers.py`, `gardens.py`, `frontages.py`, `drive_cars.py`, `kerb_cars.py`, `outbuildings.py`, `hedges.py`, `garden_walls.py` and `roadside.py`, followed by `bash build.sh --bake-cars`, `--bake-homes` and `--bake-walk`.

### Houses that no outline covers

On the estate between Glenham Road and Vane Road, the map outlines the garages between two houses and leaves out the houses. The game drew those garage blocks as homes, with open ground where the houses stand. [lost_houses.py](lost_houses.py) adds nine houses, six on that estate, and trims five garage outlines that lapped over them. I searched the lidar for smooth raised patches the size of a house, away from every building in the game, and list the middle of each accepted one in `lost_houses.json`.

- **Measured:** positions, sizes and roofs. The roof fits the lidar with a mean error of 0.06 to 0.22 m.
- **Supported by a second source:** three garage outlines each held exactly two addresses, and the gap left between the two houses is about two garage doors wide. A street view of Glenham Road shows one of these pairs. The other three houses each have an address within 3 m that no building held.
- **Estimated:** doors, windows and colours.
- **Left out:** patches with a poor roof fit, too little room beside a neighbour, or the size of an outbuilding.

A second search in December 2026 adds ten more houses that street views had shown to be missing. They are four in the stepped row on Coombe Hill Crescent, one each on Park Street, Weldon Way and beside Southern Road, two at (667, 5) and (661, 11), and one at (740, 9). Seven have an OS Open UPRN point inside them. The other three have one within 1.4 m that no building held. Their roofs fit the lidar with a mean error of 0.07 to 0.37 m. Joined rows make one raised patch, so each of those entries gives a rough rectangle, and the position and size are fitted within a metre. Four of the ten were compared with a street view. The finishes of the other six are inferred from their neighbours.

The same file corrects eleven outlines that merged separate buildings or missed part of one. Nine are divided or trimmed to the raised cells, which separates the house from its garage or wing, or two houses from each other. The low parts take the brick of their house, and get a garage door only where a car could reach it. A small porch in front of the pair at (403, 183) is left out, because as a block it would hide both doors.

The lidar also shows eight low flat-roofed blocks that neither map has, and `lost_houses.json` adds them. Rows of garages near Van Dieman's Road, King's Close, Ormond Road and Lambert Walk get doors. Three of the rows were seen from the road. The fourth, near Van Dieman's Road, is inferred, as are the other four blocks. One of those gets a door because a car could reach it.

[garages.py](garages.py) also reads `yard_garages.json`, which lists 13 buildings that are garages and not homes. Ten were seen in street views and three follow the same pattern. The number of doors is judged from the views or the width.

Run `build/geo/bin/python -B lost_houses.py` after `survey.py` and before `roofs.py`, and `garages.py` after `gardens.py`.

### Station Yard and other works

Address points had made houses of eight industrial buildings, and six of their neighbours had brick walls with house windows. [works.json](works.json) lists all 14, and [Works.swift](Works.swift) draws them: ten units and an office in Station Yard, a metal shed at Bambrooks Mews and two offices on the trading estate.

- **Measured.** The outlines come from OpenStreetMap, except the shed's, which was recovered from lidar. Heights and roofs come from the Environment Agency lidar.
- **Seen.** Station Yard and the shed were compared with Google Street View. That gave the grey cladding, brick bases, shutter colours, the near-black unit, the brick office and the concrete yard. Nothing was traced or measured from the images.
- **Estimated.** The position, number and size of doors, shutters and windows, the slab joints and the exact edges of the concrete. The unit at (848, 758) and the two trading estate offices could not be seen from the road, so their finishes are inferred. Signs, vans and containers are left out.

Two parked cars on drives that these buildings never had are gone.

### Thatched cottages and corrected fronts

- **Thatch.** The cottages at (26, -389), (38, -362), (23, -528) and (-44, -248) had a flat brown roof with tiles and gutters. Any house with the reed colour in `areas/` now gets a thick reed coat, deep eaves and a raised ridge band from [Thatch.swift](Thatch.swift). The slopes under the reed come from the lidar. The coat, eaves and ridge band are estimates.
- **Fronts.** Four houses at (209, -332), (767, -8), (-797, -53) and (554, 629) had their doors on an end wall. The compass direction in `areas/` now puts them on the right one. The rows at (967, 623) and (921, 592) moved to a long side too, but which side was chosen from the paths and neighbours, not seen.
- **Outlines.** `lost_houses.json` now divides the 45 m block at (699, 460) into a pair and two single houses, matching its four open address points. It separates the garage at (-52, -569) and the side wing at (-44, -248). It can also correct an OpenStreetMap outline in `town.json`, so run `lost_houses.py` again after `map.py`.
- **Flats.** The end wing at (675, 934) no longer has a front door.
- (-730, -62) had been reported as one long cottage. It holds two address points, so it stays as two homes.

### Eight more corrected spots

These were compared by eye with street views, and heights were read from the 2022 lidar.

- **Maple Road.** The houses at (-773, 415) and (-846, 385) have white render upstairs. Both now have their front on the road side, or the drive side for the corner house. The corner house also has a hipped roof over each arm. That roof fits the lidar no better than the old one (0.59 m against 0.57 m on reserved pixels) and was chosen because it matches the street view. Its eaves were raised 0.4 m to leave room for two floors, under the measured ridge.
- **Missing buildings.** No map outline covered the garages at (-337, -201) or the gabled wing at (-41, -583). `lost_houses.json` adds both as rectangles read from the lidar, to about a metre. Their windows are generated, and the real garages have three doors on the long side.
- **One outline, several buildings.** At (1361, 326) a house shared one half-gabled roof with its garage. They are now separate, with two low side parts. The house could not be seen clearly past a tree, so its front is inferred.
- **Finishes.** Twenty-one houses on Stock Road and Beatrice Gardens have black window frames, set by the new `frames` colour in `areas/`. The dormers at (932, -210) are dark and the house at (893, -118) is pale brick.

### Outlines that joined separate buildings

These were compared by eye with street views. The gaps and wall lines were read from the 2022 lidar, to about a metre.

- **Strafford Way.** The straight terrace at (681, -11) is four detached houses, set forward and back by up to two metres.
- **Charles Drive.** The pair at (641, -92) is two houses. The two sheds in front of them were the ends of their garages, now drawn as garages under a lean-to roof.
- **Dunbar Drive.** The block at (684, -181) and its link building are two L-shaped houses facing south-west, each with a joined roof. Their south-west fronts were only seen at an angle.
- **Rooks Lane.** The brick workshop at (56, 234) and the flats at (50, 246) shared an outline and a front. The stepped parapet is an estimate, and the doors on the flats are generated.
- **Fothergill Place.** The building at (-53, 234) has a blank brick wall to the road and is no longer a home. Its use is not known.
- **Cedar Crescent.** The house at (-797, 292) has been rebuilt with tan boarding and a dark roof. Its front was mostly hidden, so one boarded gable stands for the two that show above the parked vehicles. The heights are those of the bungalow in the lidar.
- **Lea Park.** Sheds covered the front doors at (922, -4) and (914, -2). A gabled garage and a lean-to garage replace them. The first is a room with a window in the street view.
- **Overton Drive.** The garage buildings at (968, -124) and (971, -111) have doors.

`drive_cars.py` now looks beside the door that `areas/` gives a house, not the generated one, and leaves out houses with a projecting porch. That changes the cars on driveways from 22 to 21. Two more appeared on Hampden Avenue when the false buildings there were removed.

### Outlines larger than the houses in them

A search of the 2022 lidar for outlines that are mostly low ground found 21 to correct in `lost_houses.json`.

- **Divided.** Eleven outlines each held two to four separate houses. They now give 17 more buildings, including detached rows of four on Henrietta Road and at (572, -121), and pairs on Goffe Close and at (389, -371).
- **Trimmed.** Ten outlines ran over a garden or a drive. Their walls now stop at the raised cells.
- **Later.** One block on Weavers Branch is three hipped bungalows, a house on Corbetts Way has a T-shaped roof, a house at the corner of East Street has two parallel roofs, and a double garage in Yeates Close was missing. The first, third and fourth were also seen in street views.
- **Nelson Street.** The block at its south end is two houses joined by a low garage, with a separate house behind. All three were seen in the lidar, and the two on the street in street views.
- **Garages.** Eleven low parts stand apart from the house. They get a door only where a car could reach it.
- **Measured.** Positions, sizes and heights come from the lidar, to about half a metre.
- **Seen.** Henrietta Road and Goffe Close were compared with street views. Finishes elsewhere follow the entry for the old outline.
- **Estimated.** Doors, windows and the number of homes in a long building. The small projection on one Goffe Close house is left out.

`drive_cars.py` now also keeps parked cars off garden paths that cross in front of the next house.

### Blocks with too few homes

Some outlines hold more OS Open UPRN positions than the game drew homes. Nine of 22 were clear enough in the 2022 lidar and in street views, compared by eye, to correct.

- **Terraces drawn as one house on the end wall.** The blocks at (358, 53), (382, 32), (1075, -30) and (763, -370) are rows of five, four, three and four. The block at (-313, 436) is a row of six, not a pair. The number of homes comes from the address positions and is divided evenly. The street views show blank end walls. The long fronts on King's Close and Moat's Crescent were only seen at an angle, so which side has the doors is partly inferred.
- **Two houses under one outline.** The outlines at (617, -196), (1412, 386) and (1193, -31) each cover two detached houses. The second house on Whittle Road, at (1418, 381), was not seen.
- **Pearce Way.** The building at (1314, 917) is four stepped homes, three of them bungalows.

- **Newer houses joined together.** Three outlines off Charles Jones Road, at (1265, 659), (1344, 676) and (1199, 792), each held two or three detached houses. They are newer than the lidar, so the views supplied the gaps, and positions are estimated within the old outlines. Three houses at the back were not seen.

The other 13 are unchanged. Several look like flats, where one entrance can serve many addresses, and the rest have not been checked closely enough.

### Outlines that overlap a road or neighbour

The importer dropped any Ordnance Survey outline that lapped over a road or another building, even by a square metre. That lost whole blocks, such as two at St Andrews Court. It also lost one house of many pairs, where OpenStreetMap has only the other. [clipped.py](clipped.py) cuts the overlap away and keeps a piece if it holds an address no building has yet, is at least 3.8 m wide and 34 m² in area, and has a roof in the 2022 surface. This adds 26 buildings. [AbingdonClose.swift](AbingdonClose.swift) gives the terrace on Abingdon Close its garages and small front gables, seen in a comparison by eye with street views. Their sizes and colours are estimates, and the real forecourts are deeper. [standrews.py](standrews.py) fits three joined hipped roofs to the office on St Andrews Court, which had an upright gable before. The median error on survey points kept out of the fit fell from 0.68 m to 0.38 m. [StAndrewsCourt.swift](StAndrewsCourt.swift) adds its bands of windows, corner entrance and forecourt. Those follow a street view from 2008 by eye, so their sizes and colours are estimates and the paving may have changed since. [old_rows.py](old_rows.py) divides three mapped blocks into the separate roofs that the height survey shows. By the car park on Nelson Street there is a row on the pavement, two cottages set back behind a garden wall, and wings behind. On Wellington Street there is a long low white row, a taller brick house, a stone cottage, a pair and an end house. On Montrose Way there are four staggered houses and pairs, joined by low garages. Their extents were read from survey cross-sections to about a metre. Wall colours follow street views by eye, and porches, dormers and rubble walling are not modelled. The cut edges follow the neighbouring outline, so a shared wall can be up to about a metre out. Within 150 m of the Town Hall nothing is added, because that area was matched to photographs building by building.

[partition.py](partition.py) does the same automatically for 96 more outlines listed in [merged.json](merged.json). It cuts each one parallel to its own walls wherever separate roofs describe the Environment Agency surface clearly better than one. One surface cell in five takes no part in choosing the cuts, and I kept a block only when those cells also improved. I dropped 14 blocks that would have lost house fronts, one that turned a blank wall to the road, and three that other files model by hand. The result is 270 parts, 118 of them with house fronts. Thirty-five of the 96 are two-storey houses with one clear low part, such as a garage or rear extension. For the 52 candidates of that kind, the mean height error on the reserved cells fell from 1.06 to 0.55 m. I dropped 17 of them: ten would have lost a front and seven would have turned it to face another way. Low parts beside a two-storey house are drawn as garages or extensions in [SplitBlocks.swift](SplitBlocks.swift). The cuts follow measured heights. [split_drives.py](split_drives.py) makes a low part a garage only if it could hold a car, its door would face a road and a straight strip from the door to the road or pavement is clear. That gives 32 garages, each with a paved drive that planting, walls, hedges and sheds keep clear of. Another 17 low walls facing a road have plain windows. The use of each part, its doors, windows, colours and paving are estimates, and I compared only Overton Drive, Victoria Mead and Whittle Road with street-level views. At Overton Drive the real house has its gable to the road and a garage door that the game does not show.

Ten blocks of four in Lea Park share one design, on Ormond Road, Overton Drive, Hamilton Road, Grenville Way, Clarendon Drive and Marston Road. I found them from their height profile and compared one on each street by eye with street views. Averaging the Environment Agency surface over all ten (2,320 cells) puts the two-storey body 3 m behind the front of the mapped outline, with front eaves near 5.3 m and a ridge near 7.3 m. Two wings about 7.5 m wide stand in front, each under a roof that climbs from about 2.7 m to the main eaves and carries a wide dormer. [lea_dormers.py](lea_dormers.py) trims the outlines to the main body, and [LeaDormers.swift](LeaDormers.swift) draws the wings. The mapped fronts are in [lea_fronts.json](lea_fronts.json). Which wings have garages, the doors, windows, colours and paved forecourts are estimates. Every block uses the same wing size, so any one can be out by about half a metre. On Overton Drive the fitted front eaves are about 0.5 m higher than the average, which is probably too high.

I compared this build with `main` at `9d3c0c5` in eight alternating town tours at 1920 × 1080 on the M4. The four new runs averaged 52.54–52.59 fps with 18–25 frames of about 8,230 more than 25 ms apart. The four `main` runs averaged 52.55–52.62 fps with 13–24. In the first pair of new runs one interval reached 76 and 57 ms. In the repeat, and in every `main` run, the longest was 38 ms. After the later changes to pavements, house fronts and upper storeys, two more pairs of tours gave 52.59 and 52.62 fps against 52.62 and 52.63 on `main`, with 18 and 13 late frames against 13 and 12. The longest interval was 38 ms in both new runs and 57 ms in one `main` run. With the 35 further houses divided, another two pairs gave 52.63 and 52.62 fps on both builds, with 12 and 14 late frames against 12 and 13, and no interval above 38 ms. With the garage drives and windows added, two pairs gave 52.58 and 52.59 fps against 52.59 and 52.60, with 19 and 18 late frames against 17 and 16. The longest interval was 38 ms in both new runs and 57 ms in one `main` run. With paths ending at the kerb, two pairs gave 52.59 and 52.63 fps against 52.60 and 52.62, with 18 and 11 late frames against 16 and 13. With the dormered Lea Park blocks, two pairs gave 52.66 and 52.62 fps against 52.61 and 52.63, with 7 and 13 late frames against 15 and 11. No interval in those eight tours was above 38 ms. With the houses at their surveyed positions, two pairs gave 52.60 and 52.58 fps against 52.57 and 52.63 on `main` at `a3c264b`, with 16 and 19 late frames against 21 and 11. The longest interval was 38 ms in both new runs and 57 ms in one `main` run.

Other outlines take in a yard or garden, which hid the roof from the height test. For those, the script fits a rectangle to the raised part alone. This adds 15 more buildings, including a row at Pearce Court with five addresses. Their sides follow the one-metre survey, so they can be up to about a metre out.

Of 5,409 distinct address points more than 218 m from the Town Hall, 514 now have no building within a metre, down from 1,129. At least 90 of these stand in open fields beside the Western Bypass and Weavers Branch, where neither OpenStreetMap nor OS OpenMap Local shows a road or a building. They look like numbers reserved for homes not yet built or mapped, so nothing is drawn there. The 514 divide roughly like this:

| Where the address point is | Count |
| --- | --- |
| Within 5 m of the centre line of a road, so probably a street record or a plot entrance | 180 |
| Open ground in the 2022 survey, and on no current Ordnance Survey outline | 123 |
| The two fields | 98 |
| On a current Ordnance Survey outline that is not drawn | 37 |
| 1 to 5 m from a drawn building | 55 |
| In or beside a garage, store or shed added below | 6 |
| On a solid raised surface with no outline | 6 |
| On low or leafy ground | 9 |

So 43 are likely to be buildings that the model should have. The 123 on open ground may be homes built since the survey, such as those by Mays Field, but no source used here shows their shape.

### Roadside hedges

Many streets run beside a tall hedge that belongs to a side garden, a works or a field. [hedges.py](hedges.py) samples both sides of every named street once a metre in the 2022 Environment Agency first-return surface. It keeps continuous raised strips near the back of the pavement, 1 to 3 m high and at least 5 m long, with lower ground behind them and nothing in the model there yet. That gives 314 sections, 2.2 km in all. Deeper planting comes from the next section.

- **Surveyed:** which stretches have a hedge, and its height.
- **Estimated:** species and trimming. Every hedge is drawn about 0.9 m thick, though many are thicker. Where the survey puts a hedge on the estimated pavement, it is moved to the back of the pavement. Some sections are really fences or walls. A comparison by eye found one by Pearce Court, which is now drawn as a timber fence.
- **Left out for play:** hedges within 18 m of the Business Park combat course, which needs open sightlines.

Three stretches were compared by eye with Google Street View (April 2026 where dated). Nothing was measured, traced or saved into the project. On Towersey Road, Garden City and Kingsey Road the hedge is on the right side of the street and about the right height. One difference remains. The works side of Garden City has a crash barrier in front of a lower hedge.

Fourteen more hedges, about 126 m in all on Oxford Road, Hampden Avenue, Hunt Road, Victoria Mead, Sycamore Drive, Cheshire Road, Chestnut Avenue, Croft Close, Moreton Lane, Onslow Drive and Langdale Road, were seen in street views but do not show clearly in the grid. Their lines and heights are estimates. A strip on Aylesbury Road that the survey reads as a hedge is a brick wall in the views, so it is drawn as one.

Run `hedges.py` after `outbuildings.py`.

### Deep hedges and grass verges

Kingsey Road, Queen's Road and other main roads run between hedges and shrubs two to five metres deep. `hedges.py` misses these because it looks for lower ground close behind. [roadside.py](roadside.py) samples both sides of every named street in 2.2 m steps, out to 14 m from the road. It keeps planting 0.95 to 7.5 m high that runs on for at least four steps, and adds 3,384 plants between the trees already in the model. Ten more fill a hedge on Oxford Road by Sycamore Drive, which was seen to be dense below its trees. Their heights come from the survey as well.

- **Surveyed:** position, height and depth, from the Environment Agency first returns. Only places where the first and last returns differ count, which leaves out walls and vehicles.
- **Estimated:** species, colour and the shape of each plant.
- **Left out:** the town centre within 150 m of the Town Hall, ground within 10 m of buildings with their own model, and the Business Park combat course.

The pavements in the model are mostly estimates, since the map rarely shows their edges. In some places the survey has a hedge growing through one. Street views at 30 such places, dated April 2026 where a date showed, found a grass verge and no pavement on nine stretches. These are both sides of Kingsey Road and parts of Towersey Road, King's Road, Garden City, Town Farm Close, Maple Road, Chinnor Road and Brookside. `VERGES` in [roads.py](roads.py) lists them. The ends of each stretch are estimates, and a short piece of pavement stays at each bus stop. The other places do have a pavement, or were not clear enough to change.

Run `roadside.py` last, after `garden_walls.py`.

### Turning circles, garden paths and drives

OpenStreetMap marks turning circles at the ends of closes, which the model ignored. [roads.py](roads.py) now paves the 15 that lie on a drawn road, with an estimated radius of 6.2 m.

`homes.py` paves straight out from a front door and gives up where no road lies ahead. That left about 560 doors, mostly round the ends of closes and beside footpaths, with grass up to the step. [door_paths.py](door_paths.py) leads a path out from the door, turns it once and takes the shortest clear way to a road, pavement or footpath, up to 24 m. It finds a way for 509 doors. [DoorPaths.swift](DoorPaths.swift) leaves out the few that a porch or garage blocks, and checks that the player can walk along every other one. All of these routes are estimates. The end of each close was not compared one by one.

The area files draw 429 garage doors. Where the front garden is at an angle to the road, 98 of them stood on grass. The same script now leads a drive from 88 of these to the road or its pavement, up to 18 m and with at most one bend. Eight more have no clear way, and two already touch the pavement. Garden bushes, garden buildings and parked cars keep off the drives. Their routes, widths (up to 2.5 m) and surfaces are estimates.

[garage_doors.json](garage_doors.json) lists the garage doors for the script. When an area file gains or loses one, write the list again with `build/Thame.app/Contents/MacOS/Thame --export-garages garage_doors.json`. Run `door_paths.py` after `lea_dormers.py` and before `gardens.py`, and rebake the cars with `bash build.sh --bake-cars` if `kerb_cars.json` changes.

Some surveyed trees stood in the middle of a front path or drive. The surface survey shows the top of a crown, and the trunk can stand a metre or so from there. For 52 trees, [trunks.py](trunks.py) puts the foot of the trunk in the nearest clear ground beside the paving, a median of 0.7 m and at most 1.65 m away. The crown stays where it was measured, so the trunk leans. These roots are estimates. One tree, at (806, -68), has no clear ground near enough and is unchanged. Run `trunks.py` after `door_paths.py`.

### Garden walls and fences beside the main roads

The gardens that back onto Tythrop Way, Howland Road and part of Cromwell Avenue stand behind long brick walls. [garden_walls.py](garden_walls.py) lists the stretches where a wall was seen in Google Street View, dated April 2026 where a date was shown. The views gave the material and a rough height. Nothing was measured, traced or saved from them.

- **Surveyed:** the line. A wall is thinner than the one-metre grid of the Environment Agency surface, so it shows as a faint ridge. The script follows the best ridge along the road and keeps about 755 m of it. It stops where the ridge meets a building, a hedge or paving.
- **Estimated:** another 273 m of brick wall on Tythrop Way and Cromwell Avenue, where the ridge fades but the views show the wall running on. Height (1.8 to 1.95 m), piers, coping and brick colour are estimates everywhere. A gap in the model may be a fence, a gate or a wall that the survey missed.
- **Timber fences, 234 m.** Seen on Kingsey Road, Towersey Drive, Cedar Crescent, Van Dieman's Road and Wellington Street. One 52 m stretch of Kingsey Road follows a ridge in the survey. The others stand at the back of the pavement, or at an estimated distance from the road where there is no pavement.
- **Stone walls, 173 m.** Priest End and Southern Road have low stone walls with hedges above. Their position at the back of the pavement, height and stonework are estimates.

- **Ring road wall, 81 m.** A brick wall with ivy runs beside the B4012 south from Towersey Road. It shows as a faint ridge in the survey, and its points follow that ridge by eye. Its height is estimated.
- **Corner wall, 46 m.** A brick wall runs around the corner of Kingsey Road and Tythrop Way. Its points follow the survey by eye, and its height is estimated.
- **Short garden walls.** Brick walls on Nelson Street, Roman Way and Cheshire Road and a fence on Coombe Hill Crescent were seen in street views. Their lines and heights are estimates.
- **More garden walls and fences.** Walls or fences on Wellington Street, Jane Morbey Road, Ludsden Grove, Croft Road, Aylesbury Road, Southern Road, Oswy Close, Yeates Close, Pearce Way, Hazelrig Drive, Rooks Lane, Wentworth Road, Moreton Lane, Roman Way, Glenham Road, Queens Close, Roundhead Drive, Cuttle Brook Gardens, Horton Avenue and a second stretch on Priest End stand at the back of the pavement where street views show them. A low wall on Broadwaters Avenue was seen too, but there is no clear ground for it in the model. Their ends and heights are estimates.
- **Low rails, 131 m.** Garden City has a steel barrier beside the works, the green on Weavers Branch has a knee-high timber rail on three sides, and a short rail stands on Youens Drive. All were seen from the road. Their positions and sizes are estimates.

[GardenWalls.swift](GardenWalls.swift) draws them, and its test checks that each panel stops walking and sight and stands clear of the pavement. Run `garden_walls.py` after `hedges.py`.

### Footpath steps and the churchyard wall

The map marks eight flights of steps on footpaths. Two were already drawn, at Chinnor Road and the Phoenix Trail bridge, and two lie outside the ring road. [Steps.swift](Steps.swift) draws the other four.

- **Brookside to the garage court:** seen in Google Street View, dated April 2026. It has wide, shallow concrete steps, a ramp beside them and galvanised rails.
- **Priest End to the churchyard:** seen in a view dated May 2026. It is a short stone flight through the churchyard wall.
- **Two banks beside Cuttle Brook:** not seen. The timber edging is an estimate.

The treads follow the game's ground, which has a ten-metre grid and smooths out short banks. Every flight is therefore gentler than in life. At Brookside the survey shows a rise of about 1.4 m, and the game about 0.5 m.

[churchyard_wall.py](churchyard_wall.py) fits the stone wall along Priest End. It starts from the churchyard edge in OpenStreetMap and moves to the place where the 2022 ground survey steps up, by a median of 1.1 m. The rubble stone was seen in street views, but the colour, coping and upstand of 0.42 m are estimates. Nothing was measured from the views.

The map also marks cycle barriers on the Phoenix Trail. Views from May 2026 near two of them, by Howland Road and Windmill Road, show no barrier, so none are drawn.

### Fronts that faced the wrong way

[homes.py](homes.py) puts the front of a house towards the most likely road. Of 2,224 frontages, 332 also have a named road behind them. I looked at the likely mistakes from that road. Nineteen buildings with 48 homes had their doors on the garden side and are now turned round with `faces` in the neighbourhood files, or in [marston.py](marston.py). They are on Ormond Road, Marston Road, Hamilton Road, Grenville Way, Chowns Close, Youens Drive, Stuart Way, Griffin Road, Whittle Road, Putman Close and Cromwell Avenue. A few others could not be settled from the views and are unchanged.

### Backs of houses

Many houses show their back to a road, path or green. Where the rear wall matches the homes in front, [RearWalls.swift](RearWalls.swift) gives each home a back door or glazed doors, a kitchen window, a bedroom window, a smaller bathroom window and a downpipe. The layout is an estimate for every house. Where the wall faces a street, the clear windows reflect the view opposite like the other street windows. Low rear wings keep the older plain windows where the wall does not match the homes in front.

### Garages, stores and sheds

The maps leave out most small outbuildings. [outbuildings.py](outbuildings.py) looks for compact, solid blocks between 1.75 and 4.6 m high in the 2022 Environment Agency surface that nothing else in the model explains. It fits a rectangle to each, one height level at a time, so that a garage is parted from the hedge or roof it touches. A block is kept if the rectangle matches its outline and a flat or evenly pitched roof fits its top within 22 cm. That gives 815 outbuildings.

A second pass finds garages that the first one misses. It cuts thin bridges to the next roof or hedge, allows roofs up to 5 m with four slopes, and keeps a block of 14 to 90 m² if its top follows a clear slope within 33 cm. That adds 17. Three more on the Pickenfield estate were seen in street views and could not be parted from their neighbours by either pass, so `outbuildings.py` lists the rectangles read from their raised cells. The total is 835.

- **Surveyed:** position, size, height and roof shape, limited by the one-metre grid. Sides can be up to about a metre out, and some irregular garages are narrower than in life.
- **Estimated:** what each one is. The 320 with room for a car and an open way to a road are drawn as garages, with a door for about every 2.9 m of width. The rest are 312 brick stores and 203 timber sheds, divided by floor area. Doors, materials, colours and the paving before the garages are estimates.
- **Left out:** anything within 150 m of the Town Hall, more than 38 m from a house front, on a road or parking space, or shaped like a parked van. Some real sheds are lost this way, and a few caravans or dense hedges may have been drawn as buildings.

A front path to a house is only a guess, so it now gives way to a block that the lidar shows. Before, the two could take turns to block each other each time the scripts ran.

Run `outbuildings.py` after `kerb_cars.py`, because blocks must stay clear of parked cars and planting. [Outbuildings.swift](Outbuildings.swift) draws them and checks that each one blocks walking and shots.

The maps do outline several hundred more low blocks and give no use for them. They used to be drawn as plain boxes with a house door. [block_doors.py](block_doors.py) picks those with the size and height of a garage, near a house and clear of other buildings, and puts garage doors on the wall that a car could reach most easily. That gives 324 garages with 536 doors.

- **Surveyed or mapped:** the outlines, heights and roofs.
- **Seen:** the doors of the blocks marked `viewed` in `block_garages.json`. On 17 garages whose doors were seen, the rule picks the right wall for 12. The rule was adjusted on 15 of them, so expect it to be wrong more often elsewhere.
- **Estimated:** every other door, the number of doors, colours and paving. Some of these blocks may be stores or workshops.

Run `block_doors.py` after `trunks.py`, and again after `outbuildings.py`, because its paving gives way to the blocks found there. [BlockDoors.swift](BlockDoors.swift) draws the doors. `block_doors.py --check` repeats the comparison.

### The Stock Road estate

The 2022 Environment Agency survey still shows a factory where Stock Road, Beatrice Gardens, Charles Jones Road and Welply Way now stand. The importer used to drop any mapped building the survey did not show, and gave the 12 it kept the height of the old factory. [stock.py](stock.py) now takes all the outlines there from the current OS OpenMap Local and treats the old survey surface inside the estate as bare ground.

- **Mapped:** the outlines and the number of addresses in each. This gives 82 buildings, 51 of them with house fronts.
- **Estimated:** every height, roof shape, door, window, garage door, balcony and colour. No survey covers these buildings. Google Street View (April 2026) was used only to see the general character: three-storey pairs with dark roofs and garages beside the green, three-storey flats with balconies, a two-storey care home with hung tiles, and two-storey brick houses elsewhere. Nothing was measured, traced or saved into the project.
- **Divided by guesswork:** the two long rows beside the green are one outline each. They are drawn as pairs with 1.6 m gaps. A row of four houses on the west side is divided evenly with garages between.

The parking and railings on the green, the cream-rendered houses, front gables and the garden walls are not modelled. Trees the 2022 survey showed inside the estate have been removed, because it is not known which survive.

[StockRoad.swift](StockRoad.swift) draws the garage doors, balconies and hung tiles.

### Houses with lower extensions

Some mapped outlines cover both a two-storey building and a low extension or garage. One fitted roof then sat too low on the first part and too high on the second. [annexes.py](annexes.py) tries one straight cut through each outline and fits a roof to each side from the 1 m Environment Agency grids. It chooses the cut on four fifths of the pixels and keeps it only if the reserved fifth also fits clearly better. This divides 152 outlines, 95 of them homes. On their 5,158 reserved pixels the mean height error falls from 1.31 m to 0.73 m. This figure covers only outlines that passed the test, so it says nothing about the rest of the town.

[wings.py](wings.py) gives L and T shaped homes a ridge along each wing. It splits the outline into the largest rectangles inside it, gives each a hipped or gabled roof at one pitch, and keeps the highest at every point. Some mapped outlines sit a metre or more from the survey: about 1.5 m on the Maple Road estate. So the old and new roofs may each look for their own offset, up to 1.5 m each way, before they are compared. Both choose it on four pixels in five and are scored on the fifth. Of 167 homes tested, 65 get a joined roof, and their mean error falls from 0.59 to 0.33 m on 1,388 reserved pixels. Those 65 were chosen because they improved on these pixels, so the gain is somewhat flattering. The outlines themselves are not moved. Run it after `roofs.py` and `annexes.py`, then run `frontages.py`.

One outline on Nelson Street is handled separately. The grid shows a low row about 22 m long, open ground, then a taller end house, so it becomes two buildings with a gap between them. Roof returns run about 2.5 m in front of the end house's outline, towards the road. The house is moved forward 1.2 m, which is what the mapped pavement allows, so it is still about 1.3 m too far back. The grid also shows its ridge running along the street, two smaller gables in front and a wing behind, and `annexes.py` builds that roof. The even pitch and the gable widths are estimates. A low lean-to beside the wing is left out.

Limits:

- Extensions have no generated doors, because nothing shows where they are. Their windows follow the generic pattern.
- Another 35 homes would need a cut through the front wall, which would move their doors and gardens. They are unchanged.
- Buildings within 150 m of the Town Hall and buildings with their own models are left alone.

[front_cuts.py](front_cuts.py) makes the cuts that `annexes.py` cannot, where the tall and low parts both reach the street. It shares the houses between the two parts and may move a party wall by up to 1.6 m. Twenty-one blocks are divided this way. On lidar cells held back from the search, their mean roof error fell from 1.12 m to 0.55 m, before the adjustments to eaves described below. The search tried 16 more and left them whole, because they carry local details that no one has checked against the cut, would leave a house too narrow, or the tall part may be a tree. A block with local details is only cut when its `areas` entry has `cut`, the number of houses left of the cut. `second` lists the shapes of the second part. Nine blocks have this after comparison with street views: Queen's Road, Willow Road, Cotmore Gardens, Chalgrove Road, Towersey Drive, Chinnor Road, Park Street, Greenway and Bannister Road. `at` places a cut that the search misses, and it must still improve the fit. `floors` and `eaves` correct a roof edge that a porch or a row of gables hides from the survey. The ridge stays as fitted with `eaves`, which is an estimate by eye. `beside` draws a garage door in a low part without a house. The four tall houses on Chinnor Road have stone fronts with white bays, and the low pair beside them is painted. Colours, bays, gables, doors and windows are estimates from the views. The tall end of the Queen's Road terrace is a pair of stone houses. Their height is measured, and their colours, bands, gables and windows are estimated from the view. Run it after `area_roofs.py`. [split_drives.py](split_drives.py) paves the way from the road to a garage door that the data file puts beside a house, as at Greenway and Bannister Road. The survey does not show those two drives. Their position follows the door and their width is assumed.

Run `build/geo/bin/python -B annexes.py`, then `frontages.py`, `bash build.sh --bake-homes` and `bash build.sh --bake-walk` to rebuild.

### Residential entrances

Visit Explore stop 11, turn towards the white weatherboarding and follow a garden path up to a recessed front door. Compare `build/lea-park.png`, `build/lea-entry.png` and `build/lea-door.png` with [figure 58 in the council design code](https://www.thametowncouncil.gov.uk/wp-content/uploads/2024/05/8c.-Thame-Detailed-Design-Codes-LR-Publication-06032023.pdf#page=63). At stop 10 look for paired doors along Chinnor Road. Compare `build/chinnor-detail.png`, `build/chinnor-door.png` and `build/chinnor-step.png` with [figure 78](https://www.thametowncouncil.gov.uk/wp-content/uploads/2024/05/8c.-Thame-Detailed-Design-Codes-LR-Publication-06032023.pdf#page=73). The photographs show a deep opening with a glazed door at Lea Park and a mix of diamond, rectangular and plain panels on brick terraces. They establish local design examples. The specific doors, fittings, recesses and dimensions are estimates.

[Homes.swift](Homes.swift) builds 3,621 entrance assemblies. The 225 recesses on 58 Lea Park frontages use two-storey terrace bays at least 4.18 m wide, with over 2 m of approach and space behind the original wall. Each recess is 1.496 m wide and 0.74 m deep. The player can step under its lintel. The closed door and jambs stop movement. The ground index supplies the landing level and stone footing. The model samples terrain and pavement across each threshold before placing the sill. At the two corners and midpoint of the front edge, the steps outside flush doors stand 6.5 to 26.7 cm above the local surface. The largest differences arise on sloping plots or where the pavement edge intersects a step. Interior access and door operation are outside the current model.

The 3,059 rectangular glazed door panels use a softened street reflection and ribbed privacy glass. Diamond lights use a simpler fixed finish. Shots resolve the door surface, panes, letter flap, porch walls, floor and soffit. Small hardware, trim and the exact contours of the raised panels are simplified in collision. Run `--test --render` and then `build/geo/bin/python check_entrances.py` to check the fluting, shaded return and step in the saved views. The Swift tests check recessed outlines and floor heights, walk a character into a porch and test stone, metal, glass and wood impacts.

With the updated entrances and reflections, simulated gamepad runs on the M4 at 1920 × 1080 cleared Chinnor Road in 12 shots and Lea Park in 19. The approximately 53 Hz display presented 1,438 frames at 52.63 fps and 1,785 frames at 52.68 fps respectively. Two intervals exceeded 25 ms on Chinnor Road and one on Lea Park. Median time from software input sampling to presentation was 36.81 and 36.70 ms. The scene reported 1,271,758,848 resident bytes, about 22.6 MB more than before the entrance changes.

### Entrances on sloping ground

The generic wall generator in [World.swift](World.swift) used to set every door 60 mm above the terrain at the building’s centre. At the North Street roundabout the centre of OpenStreetMap building 1038748875 lies about 40 m behind the façade. The old doorstep hung 1.51 m above the grass. The new door leaf starts 111 mm above the ground at the centre of the step’s outer edge.

Each generated wall now takes 15 samples across a 1.27 m wide step, including the terrain and any paving. The highest point sets the door level. At close range the stone extends below the lowest sample. Window rows follow the same floor level and adjust their spacing under the surveyed eaves. Where a whole opening will not fit, the generator can shorten a sash or omit an opening. Dedicated residential entrances and individually modelled shopfronts retain their own placement.

The geometry test counted 4,682 fitted openings. Under the original placement, 456 step bottoms would sit more than 150 mm above the highest sampled point and 435 door leaves would start more than 150 mm below it. These counts include side and rear walls.

These are inferred openings. The local terrain and pavement meshes constrain their height, but do not establish the real positions or number of doors. The steps are visual details on solid building shells. The 10 m terrain grid can miss changes within a garden or across a narrow path.

After `--test --render`, compare `build/north-road.png`, `build/north-front.png` and `build/north-threshold.png`. Run `build/geo/bin/python -B check_entrances.py` to project the grass contact from the survey independently and test the rendered stone and grass on either side.

### Thame Leisure Centre

The [mapped sports centre](https://www.openstreetmap.org/way/97417352) off Oxford Road has a low entrance range, a sloping pool roof and a taller sports hall behind. [Leisure.swift](Leisure.swift) fits 18 roof sections to the Environment Agency surface model using the local east/south axes and OSTN15 registration. The 73.40 m ODN datum is near the lobby floor. The footprint overlaps 89% of the union with the mapped outline and 91% of the union with OS OpenMap Local building `C29F68D0-D8D3-4E71-97A1-C2A17975A182`. The latter omits much of the low front range visible in both the raster and OpenStreetMap.

The [Daily Info entrance photograph](https://s3-eu-west-1.amazonaws.com/images.dailyinformation.co.uk/venue/d05e7cc2-422f-4d1c-890f-7cf765e24687/ab60b8de47d38ffbfedb238f0ed0ee5d) and the [district council’s photograph on the right](https://www.southoxon.gov.uk/leisure/revamps-for-changing-rooms-at-didcot-wave-and-thame-leisure-centres/) informed the glazed entrance, white lobby, red brick, narrow paired windows, canopy, green directory, benches and crossing. The camera, signs, furniture positions, side and rear elevations, plant, paving and roof transitions are estimates. The game uses original geometry and text. Neither photograph is bundled. Five local reflection probes provide the exterior glazing. The building is closed to entry.

Run the following after a full bake, with the local OS and EA downloads and OSTN15 grid present.

```sh
app=build/Thame.app/Contents/MacOS/Thame
"$app" --test --render --check-sunlight --audit-shots
"$app" --look photo:-986.6512,154.3983,-978.0379,166.9223,1.53,0.0,39.4 hall:-1006.3851,160.0812,-990.056,176.7654,1.67,0.094,57 pool:-931.292,173.9746,-945.6606,177.7881,1.67,0.12,57
build/geo/bin/python -B check_leisure.py
build/geo/bin/python -B check_windows.py
```

[check_leisure.py](check_leisure.py) compares the exported game roof to the 2022 surface raster, inset 1.5 m from the wall line. Across 2,608 pixels shared with the old model, median absolute error fell from 1.014 m to 0.063 m and the 90th percentile fell from 2.706 m to 0.553 m. Across the new outline alone, the 2,797 samples had a mean absolute error of 0.200 m. These are measurements against the same survey used for fitting.

The camera for `build/photo.png` is fitted to the Daily Info view. Measured centres of the door header, freestanding directory and green bin differed from the photograph by at most 0.8% of frame width and 1.8% of frame height. This is a check of the composition from one public viewpoint. It does not measure absolute positions. Native tests check roof contacts on five sections, glazing, masonry, the approach to the entrance and the bench barrier.

### Playing fields near the southwest limit

In Explore, open the map and travel to **19 · Playing Fields** to start on the hockey pitch. To walk from the Phoenix Trail bridge, follow the trail west towards Hatchetts Lane. The grass rugby pitch is east of the fenced artificial pitch. The football pitch and cricket square are farther west. The HUD identifies each pitch when you step onto it. Touchline uses the rugby pitch for a timed challenge inside the same town boundary.

The Touchline circuit follows twelve anchors on the [mapped rugby pitch](https://www.openstreetmap.org/way/1452032640). Their positions and flight patterns are game design choices. The 267.71 m centreline stays 7.85 m or more inside the source outline. [check_fields.py](check_fields.py) expands the route by 2.46 m for drone movement and 1.20 m for rotor clearance. That area is inside the mapped pitch and at least 71.08 m from the game boundary. Drones fly tilted ovals between 1.73 and 5.03 m above local ground. The native test samples the route, line of sight and flight clearance at 101 points per leg.

The controller replay moves sideways after a pulse launches, holding its direction on the ground through camera turns. Only the automated Touchline and Crescent Circuit replays use this control. During play the player chooses when and where to dodge. At 30, 60, 120 and 144 Hz the simulation avoided all four incoming pulses and completed two recharges. After `--test --render`, compare `build/course-6.png`, `build/start-6.png`, `build/touchline-turn.png` and `build/touchline-win.png`. The field audit checks every marker at two window sizes, plus left, right and upward cues against the centred start.

Two live M4 runs at 1920 × 1080 on the 52.7 Hz display cleared Touchline with 26 shots and 100 shield. The held-trigger run presented all 1,720 frames at 52.67 fps, with one interval over 25 ms. The second replay registered 26 taps between input polls and presented all 1,737 frames at 52.64 fps, with two intervals over 25 ms. Median input sampling to presentation was 55.35 and 55.28 ms respectively. The second run measured 64.92 ms median from synthetic event to display. These figures exclude physical controller latency. Use `bash replay.sh 6` for the separate 60 fps offline capture with game audio.

[Sports.swift](Sports.swift) fits rectangular ground frames to four ways from the local © OpenStreetMap contributors extract (ODbL 1.0). The markings, mowing strips and sand-based turf follow the same terrain triangles as the player's feet. The distances below measure the closest point of the fitted frame to the game boundary. Heights are the range of Environment Agency bare-earth cells at least 1 m inside each frame, in metres above Ordnance Datum. Frame overlap is intersection area divided by union area against the same source used to fit it.

| OpenStreetMap outline | Overlap | Inside limit | Ground height |
|---|---:|---:|---:|
| [Football](https://www.openstreetmap.org/way/1452032639) | 99.95% | 12.77 m | 73.40–74.44 m |
| [Rugby](https://www.openstreetmap.org/way/1452032640) | 99.95% | 58.83 m | 67.77–69.37 m |
| [Artificial pitch](https://www.openstreetmap.org/way/97418063) | 99.91% | 119.22 m | 72.91–74.21 m |
| [Cricket square](https://www.openstreetmap.org/way/1452032641) | 99.79% | 107.16 m | 74.82–75.59 m |

At the football pitch the 2022 first-return surface has two narrow clusters 1.3–2.4 m above ground near the ends of the later mapped footprint. I interpreted these as crossbars and shifted the markings 1.6 m along the negative long axis and 2.1 m across the field. The seven western and six eastern cells have median offsets of 0.23 m and 0.17 m from the modelled goal lines, measured along the pitch. The mown strip extends beyond the source rectangle to include the goals. The returns cannot verify the present position of portable goals or current line paint.

[Thame Hockey Club](https://www.thamehockey.co.uk/a/about-thame-hockey-club-38426.html) identifies the pitch at Thame Leisure Centre. The district council's [hockey assessment](https://www.southandvale.gov.uk/app/uploads/sites/2/2024/12/5.-South-Hockey-Assessment-Tables.pdf#page=38) confirms the full-sized sand-based pitch, fencing and floodlights. Its [rugby assessment](https://www.southandvale.gov.uk/app/uploads/sites/2/2024/12/6.-South-Rugby-Union-Assessment-Tables.pdf#page=57) places a marked pitch with posts downhill. The layout draws on [FA pitch dimensions](https://thefa.com/-/media/files/thefaportal/governance-docs/laws-of-the-game/2020-21/law-1---the-field-of-play.ashx), [FIH goal and field specifications](https://www.fih.hockey/static-assets/pdf/fih-Rules-of-hockey-2026-final.pdf#page=60), [World Rugby Law 1](https://passport.world.rugby/laws-of-the-game/laws-by-number/1-the-ground) and [MCC Law 6](https://www.lords.org/getattachment/8c96a135-beff-4a46-b5c6-2a02a7245386/Laws-of-Cricket-2017-Code-4th-Edition-%282026#page=24).

The colours, striping, gate openings, six unlit floodlight masts, post heights and placement of individual lines are estimates. No matched ground photograph was available for these views. The artificial surface shows the hockey layout only. The cricket square has one prepared strip. The football frames are bare. The hockey boards and posts stop movement and pulses, while the thin net cords are visual only. Artificial turf uses the grass footstep and impact sounds.

Run `build/geo/bin/python -B check_fields.py` after `--test --render` with the original map and survey rasters. The check compares the actual exported frames with the mapped polygons, checks for street overlaps, measures the two football goal clusters and projects the near posts into `build/football.png`, `build/rugby.png` and `build/hockey.png`. See also `build/cricket.png` and the elevated view `build/fields.png`. The native tests check both ends of all three goal sports, the boards, clear openings, ground material and the two breaks in the perimeter fence.

The 19-stop map test checks the football pin and rugby cursor in the 800 × 540 map, compares stop 19 with its arrival view (0.973 correlation), and verifies that a blocked pin beside a football goal moves to clear ground within 1 m. The preview comparison measures consistency between game views, not agreement with a photograph.

On the M4 at 1920 × 1080, the map tour presented all 960 frames at 52.32 fps with six intervals over 25 ms. The 26-location camera tour presented all 3,271 frames at 52.19 fps with 29 intervals over 25 ms. The longest was 75.89 ms on arrival at Upper High Street. At Playing Fields, the 125 frames averaged 52.28 fps after arrival, with median GPU time of 6.34 ms. Arrival and one turn interval each took 37.95 ms. The display ran at about 52.7 Hz. Controller checks used simulated input.

### Southern Road Recreation Ground

Choose **Explore → Map → 16 Southern Road Rec** to arrive on Moreton Lane. Walk around either end of the short return rail to enter the field. The narrower southern opening is easiest to approach at walking speed, passing the north end of the return.

[Recreation.swift](Recreation.swift) uses six fence lines from the local OpenStreetMap extract, © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright) under ODbL 1.0. The 283.38 m total includes both short returns. Four backed seats, four litter bins and two dog waste bins use mapped positions. [map.py](map.py) preserves the grass surface on ways 1550141122–1550141126. These routes appear in green on the map and give grass footsteps across the field.

The [town council masterplanning report, figure 19 on page 35](https://www.thametowncouncil.gov.uk/wp-content/uploads/2023/06/Thame-Neighbourhood-Plan-MaSterplanninG-Report-March-2023-PDF.pdf#page=35) shows four dark rails, open grass and mature trees. Compare the field and the building beyond it in `build/rec-rail.png`. The viewpoint is approximate. Post spacing, rail heights, the continuation of the same style around the southern edge, bench orientation and furniture finishes are estimates. Four LiDAR crowns overlap the fence. Their centres stay fixed while the trunk bases lean in from 62 cm inside the field. The distant buildings and canopy shapes remain approximate. The [summer 2025 grass running track](https://www.thametowncouncil.gov.uk/2025/07/24/new-400m-grass-track-available-for-summer-running/) was seasonal and its exact line is unverified, so this scene shows unmarked grass.

The built-in tests walk both entrances in both directions with simulated analogue input, check four retained tree trunks, test the seat surfaces and trace shots through the spaces between rails. After rendering, run `build/geo/bin/python -B check_rec.py` for field and entrance image checks. With the original `thame.osm` available, this also compares fence endpoints, furniture and paths with the source coordinates.

On the M4 at 1920 × 1080 the map replay presented all 816 frames at 52.51 fps. All 16 travel confirmations took 18.97 ms each. The 21-location rotation test presented 2,650 frames at 52.39 fps. Southern Road Rec took 37.95 ms to enter, followed by 126 frames at 52.70 fps. Ten intervals across the tour exceeded 25 ms, with a 132.82 ms hitch on arrival at the Elms Park footway. The simulated controller replay cleared Business Park in 20 shots with 80 shield remaining. It presented 1,478 frames at 52.53 fps with five intervals over 25 ms. These are individual runs on the attached display.

### Smaller play areas

[PlaySpots.swift](PlaySpots.swift) draws six public play areas besides Elms Park, and the ground where a seventh stood. Outlines, gates, benches and the 11 pieces and zip wire at Queen Elizabeth Circle are © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright), ODbL 1.0. Street views were compared by eye.

- **Queen Elizabeth Circle (297, -597).** Orange swing hoops and a timber frame show over the Tythrop Way hedge. Every piece stands where it is mapped, but its size, colours and direction are otherwise estimates, as is the style of the low fence.
- **Saxon Square (-965, -259).** The timber climber, pale bed with a raised edge, boulders and roadside hedge were seen. The beam and springer are approximate.
- **Pickenfield (1331, 558) and Pearce Way (1286, 914).** Pale ground with dark mats and red-topped units, and dark ground with a green and blue unit, were seen from the road. The views were not sharp enough to identify the equipment.
- **Churchill Crescent (1062, 47).** Not seen. The council's [play area strategy](https://thametowncouncil.gov.uk/wp-content/uploads/2021/04/11a.-Play-Area-Strategy.pdf) classes it as a local equipped area, so the climber and swings are a guess.
- **Michaelis Road (-523, -270).** Not seen, and only its outline is drawn.
- **Southern Road (-266, 72).** The council's [May 2026 answers](https://www.thametowncouncil.gov.uk/wp-content/uploads/2026/05/FAQs-Project-Link-May-2026.pdf) say the youth centre car park replaces this play area. The [December 2026 aerial](https://www.thametowncouncil.gov.uk/wp-content/uploads/2026/12/8eeb43ed-bf39-d394-ab5d-4ae226cd5415.jpg) shows stripped soil and broken surfacing. Projected through the camera in `check_works.py`, that ground falls on the mapped play area. The edges, heaps and track marks are approximate.

The skate park lies north of Tythrop Way, outside the ring road, and is not drawn.

### Southern Road construction site

From Explore stop 16, head northwest across the recreation ground to the fenced site at its northern edge. **Works** on the map marks the closed area. Follow Southern Road to the Scout Hall access lane for the roadside view. The in-game banner reflects the advertised opening date in the [November site photograph](https://www.thametowncouncil.gov.uk/wp-content/uploads/2026/11/470a72c4-cb7e-bdc7-00be-fa22060a752f.jpg).

The [July demolition notice](https://www.thametowncouncil.gov.uk/2026/07/02/demolition-of-changing-rooms-at-southern-road/) and [August meeting record](https://www.thametowncouncil.gov.uk/thame-town-council/about-the-town-council/council-meetings/agendas-minutes/annual-town-meeting/27-august-2026-minutes-draft/) supersede the changing rooms in the older survey. [SouthernWorks.swift](SouthernWorks.swift) removes OpenStreetMap building 322648553 and its roof from the runtime model before terrain masking, collision, sunlight and map drawing. The original source files retain the footprint. The game also replaces the estimated gable on 1st Thame Scouts (322648554) with a hipped roof, retaining its fitted eave and peak heights. The roadside doors, shutters, lettering, colours and small fittings are interpretations. The [November construction notice](https://www.thametowncouncil.gov.uk/2026/11/12/building-works-scheduled-to-start-on-site-for-thame-community-youth-centre/) confirms the Scout Hut remained open.

The site represents the [10 December 2026 progress update](https://www.thametowncouncil.gov.uk/2026/12/10/progress-update-on-thame-community-youth-centre/). Compare the [aerial photograph](https://www.thametowncouncil.gov.uk/wp-content/uploads/2026/12/8eeb43ed-bf39-d394-ab5d-4ae226cd5415.jpg) with `build/works-air.png`. The photographer’s position is unknown. A perspective fit uses three Scout Hall eaves corners, one ground corner, the distant church tower and an estimated horizon. The local ground plane gives approximate positions for two linked foundation sections, the perimeter, machinery and cabins. Construction changes frequently. The model omits workers, parked vans, some materials and off-site activity. It retains the game's summer foliage and lighting. The fence is a gameplay boundary, not a record of public access or a survey of temporary works.

After `--test --render`, run `build/geo/bin/python -B check_works.py`. The test fits the reference camera at a rescaled 1500 × 844 resolution and checks the rendered formwork against marked image coordinates. These are in-sample alignment checks. The street-level views are `works-field.png`, `works-road.png`, `works-gate.png` and `works-hall.png` under `build/`. Simulation tests check that the old roof no longer stops a shot, the replacement foundation and excavator do, and each fence run blocks movement. They also sample 101 positions each along the Scout Hall approach and the field crossing.

In the 1500 × 844 check the five marked corners were 3.61–11.05 pixels from the rendered formwork. On the M4 at 1920 × 1080 the 16-stop map replay presented all 816 frames at 52.64 fps. The 21-location camera tour presented 2,666 frames at 52.68 fps. Each run had one display interval over 25 ms. The simulated controller replay cleared Business Park in 20 shots with 60 shield remaining, presenting 1,483 frames at 52.63 fps with two intervals over 25 ms.

### Solar roofs, sports grounds and overhead lines

[outer.py](outer.py) writes [outer.json](outer.json) from the local thame.osm extract, OS OpenMap Local grid SP, the OSTN15 registration grid and the Environment Agency rasters. It is a derived database © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright), under ODbL 1.0. Contains Ordnance Survey data © Crown copyright and database right 2026 and Environment Agency data © 2022. Run `build/geo/bin/python -B outer.py` after changing the map or survey.

[solar_sites.py](solar_sites.py) restores 18 roof sections. Several generalised OS outlines cover multiple houses and open ground. The original survey rejected those blocks because of low returns in the gaps. The new limits follow individual high returns, using the mapped panel bearing to orient each section. Each footprint overlaps its OS outline by more than half, lies within the ring road and clears the imported buildings and mapped road and path widths. The roof fitter reserved 126 one-metre surface samples. Absolute height errors at those samples were 0.101 m at the median and 0.347 m at the 90th percentile. The samples come from the same survey used to trace the outlines. They test plane fitting, not independent plan accuracy. Front doors, property divisions, window arrangements, brick colours and panel rows are inferred.

[Solar.swift](Solar.swift) places 136 of 142 mapped rooftop arrays, up from 114. They contain 1,362 of the 1,433 modules attributed to those 136 nodes. All 142 nodes together list 2,474 modules. The 20 newly placed arrays sit on reconstructed roof sections. Narrow pitches can use rows shifted off the mapped centre in either module orientation. The fitter checks roof coverage, nearby stacks and occupied rows on shared slopes. The physical model assumes 1.70 × 1.02 m units. Individual cell divisions, busbars and casing colours are estimates.

Six records remain open for better source evidence.

- Three lack a reliable building match. At (−24.91, 543.35) the complex roof fit had a median reserved error above 0.5 m. At (−50.40, 529.84) the candidate overlapped about 10% of its area with the OS outline. At (−40.38, −580.60) the OS outline overlaps an existing building and the node lies over 4 m outside the outline.
- Two have no supported layout on a matching pitch. Their local east/south coordinates are (−700.91, 210.23) and (528.04, 258.12). At the second, the fitted hip end covers about 8 m² and eight modules need 14 m².
- [OSM node 9767513565](https://www.openstreetmap.org/node/9767513565) lists 1,012 units. That would need 1,755 m² before any gaps. The OS footprint is about 317 m² and the principal roof section identified in the EA data covers about 107 m² in plan. The model retains the building and omits the array pending a corrected count.

Reproduce the geometry, collision and source checks after `bash build.sh --bake-all` with the following commands. The native test casts a short vertical ray through each panel centre on the recovered roofs. [check_solar.py](check_solar.py) matches the original 28 omissions to OSM IDs, reports OS distances and local EA surface heights and checks for lost arrays. Elevated cameras show the layout. The street camera is at walking height.

```sh
app=build/Thame.app/Contents/MacOS/Thame
"$app" --test >build/solar.log
build/geo/bin/python -B check_solar.py build/solar.log
"$app" --look street:-95,440,-88,429,1.67,0.19,56 terrace:-95,440,-88,429,11,-0.27,55 east:621.67,520.49,626,507,13,-0.37,58 hospital:564,310,563,294,12,-0.31,55 bungalow:377,141,384,128,8,-0.26,55
```

[Overhead.swift](Overhead.swift) draws the mapped wood-pole lines near the boundary, with nine poles inside it. First returns at most poles are 5.6 to 8 m high. The crossarms, three conductors and sag are inferred. The conductors are visual only.

[Grounds.swift](Grounds.swift) covers three places that were plain grass:

- **Church Meadow.** The 2022 ground model shows the cricket table as a raised rectangle of about 41 × 24 m. The surface returns show a net cage 3.7 m high and a low wall along the burial ground. The [town council](https://thametowncouncil.gov.uk/?p=19714) describes the kissing gate in that wall. The boundary circle, strips, sightscreen positions, stone and number of net lanes are interpretations.
- **Tennis courts and bowling green.** The outlines come from OpenStreetMap. Fence returns reach about 2.75 m, and a cross fence with returns near the nets fits five courts. Surface colours, gates and rink layout are estimates.
- **Lord Williams’s Lower School.** The asphalt outline is mapped. The four netball courts are assumed.

Mapped hedges within 40 m of the boundary now have plants where the survey returns exceed 0.6 m. Fifteen small outlines without a mapped height use a single storey, replacing the 6.1 m default where it applied. Their first returns are below 3.6 m.

Use `--look name:x,z,targetX,targetZ,eye,pitch,fov` to render any viewpoint to `build/<name>.png` without the test suite. For example, `build/Thame.app/Contents/MacOS/Thame --look cricket:-92,-318,-79,-341,1.67,-0.03,67`. The built-in tests check the arrays against the impact roofs, pole and wall collisions, court surfaces, net lanes and all three entrances.

### Lord Williams’s Lower School

[LowerSchool.swift](LowerSchool.swift) replaces 13 generic buildings on Towersey Road with 52 blocks. [School.swift](School.swift) holds the drawing code shared by the schools. The outlines are from OpenStreetMap. Heights, ridges, valleys and the curved sports hall roof follow the 1 m Environment Agency surface model. The mapped footprints still control walking, so `Walk.lzfse` is unchanged.

The school’s [image gallery](https://www.lordwilliams.oxon.sch.uk/image-gallery/2634.html) shows the coloured panels on the Phoenix studio, the blue trim and door on the sports hall, the glazed 1960s range with its red panels, and the tiled blocks with blue windows. Its pages on [creative arts rooms](https://www.lordwilliams.oxon.sch.uk/creative-arts-rooms/78929.html) and [sports facilities](https://www.lordwilliams.oxon.sch.uk/sports-facilities/78928.html) place the studio and sports hall at the Lower School. The photographs are not captioned, so matching them to individual blocks relies on their shape, height and surroundings. No photographs or people are included.

These parts are estimates:

- window and door positions on walls that the photographs do not show, including the whole youth centre
- the extent of the paving and tarmac between buildings
- the colours of the temporary classrooms and flat roofs

The studio’s entrance foyer, the covered walkways, the shade canopy and the outdoor furniture are missing because they would change the walking grid. The site’s fences, gates and security arrangements are left out on purpose.

After `--test --render`, run `build/geo/bin/python -B check_schools.py`. It compares the roofs of the modelled schools with the outlines and the EA surface. The heights were read from that same surface, so this tests the fit and is not independent evidence.

### Lord Williams’s Upper School

[UpperSchool.swift](UpperSchool.swift) replaces nine generic buildings on Oxford Road with 76 blocks. Outlines are from OpenStreetMap and heights are from the 1 m Environment Agency surface model. The mapped footprints still control walking, so `Walk.lzfse` is unchanged.

The school moved here in 1879, according to its [history page](https://www.lordwilliams.oxon.sch.uk/history-of-the-school/2550.html). The south front of that building follows the [sixth form gallery](https://www.lordwilliams.oxon.sch.uk/sixth-form-image-gallery/183574.html) and the Foundation Centre photograph on the [hire page](https://www.lordwilliams.oxon.sch.uk/facilities-for-hire/2512.html). It has the canted bay, stepped gables, stone mullioned windows, chimneys and bell turret. The same galleries show the grey-clad science block with its brick piers, and the main teaching block with its canopy and red-panelled link. The photographs are not captioned, so the science and teaching blocks were matched by shape, height and slope. No photographs or people are included.

These parts are estimates:

- windows and doors on walls that the photographs do not show, including all of the southern classrooms
- the spacing of the windows, entrance and canopy on the main teaching block
- chimney and turret heights, which the 1 m survey only partly resolves
- the extent of the tarmac

Some differences from the real site remain:

- The canted bay projects 0.42 m, less than the real one, because the walking grid stops at the mapped wall.
- The glazed link in the science block and a strip along its east side are missing from the OpenStreetMap outline, so they are not modelled.
- Building `168206689` is still a generic block. The 2022 survey shows open ground there, but a current overhead view shows a building on the outline, so it is newer than the survey. Its height and roof are estimates.
- The shade sail, benches and trees by the lawn are missing or approximate. Fences and gates are left out on purpose.

### John Hampden Primary School

[JohnHampden.swift](JohnHampden.swift) replaces five generic buildings off Park Street with 44 blocks. Four outlines are from OpenStreetMap and the fifth is from OS OpenMap Local. Heights are from the 1 m Environment Agency surface model. The outlines still control walking. The new shrubs along the front block 75 cells or raise their cost, so `Walk.lzfse` was baked again.

The oldest part dates from 1837 and was the Royal British School, according to the school’s [history page](https://www.john-hampden.oxon.sch.uk/about-jhs/our-history/). Its front follows the photograph on the [head’s welcome page](https://www.john-hampden.oxon.sch.uk/about-jhs/heads-welcome/): a two-storey stone house between two lower schoolrooms, with slate roofs, white sashes, a green door, three lettered panels, trellis and shrubs. A photograph on the [home page](https://www.john-hampden.oxon.sch.uk/) shows the dark brick, corner windows and green lower panes of the later blocks. No photographs or people are included.

These parts are estimates:

- which of the later blocks appears in the home page photograph; all of them use its brick and windows
- windows and doors on every wall other than the stone front, and the brick of the rear schoolroom
- chimney positions and heights, which the 1 m survey only partly resolves
- the line of the front path and the extent of the tarmac

The survey shows a low strip along the south side of the infant block that is missing from the OpenStreetMap outline, so it is not modelled. Fences, gates and play equipment are left out.

### Barley Hill Primary School

[BarleyHill.swift](BarleyHill.swift) replaces nine generic buildings with 34 blocks. The site is mostly single-storey classrooms with crossing gables, around a hall and one two-storey block. Heights are from the 1 m Environment Agency surface model.

The OpenStreetMap outlines here sit up to 2.7 m from the surveyed roofs, and they miss two links and part of a temporary classroom. The game replaces them when it loads with outlines traced from the survey, so walking and collisions follow the corrected plan.

Photographs on the school’s [home page](https://www.barley-hill.oxon.sch.uk/) show orange-red brick gables and a window in a dark red surround. They do not show a whole building. These parts are estimates:

- the size and position of every window and door
- the brown roof tiles and the white temporary buildings
- the extent of the paving and playground

Two nearby survey outlines are left as generic buildings because it is not clear that they belong to the school. Play equipment, fences and gates are left out.

### St Joseph’s Church and School

[StJosephs.swift](StJosephs.swift) replaces four generic buildings on Brook Lane with 20 blocks. Heights are from the 1 m Environment Agency surface model.

The church was designed by John D. Holmes and opened in June 1997, according to [Taking Stock](https://taking-stock.org.uk/building/thame-st-joseph/). Its road front follows the photographs there and in [Patrick Comerford’s article](https://www.patrickcomerford.com/2025/10/saint-josephs-church-in-thame-has.html). They show the slate roofs, gabled windows with timber tracery, half-timbered gable, spirelet, entrance and red sign. Photographs on the [school’s website](https://www.st-josephs.oxon.sch.uk/) show the dark framed glazing and deep fascia of the main school block.

The survey shows a sloping-roofed wing at the south-east corner of the school that is missing from OpenStreetMap. Its outline is added from the survey.

These parts are estimates:

- the rear and end walls of the church, which repeat details from the road front
- the walls of the new wing, the smaller pitched building and the temporary classroom
- the spacing of the school’s glazing

The church entrance is drawn flat on the wall, although the real one is recessed. No photographs or people are included for either site.

### Allotments, picnic tables and fitness stations

The allotments south of the Phoenix Trail follow [OpenStreetMap way 40409842](https://www.openstreetmap.org/way/40409842). [allotments.py](allotments.py) measures the site from the 1 m Environment Agency terrain and surface grids and writes `allotments.json`:

- 60 sheds, from compact solid returns 1.4 to 2.7 m high
- 157 plots, from the slightly lower paths between areas of dug ground
- 798 taller plant groups and 27 cane frames, at their surveyed positions and heights
- boundary hedges, where the surface along the mapped edge is more than 1.1 m high

Part of the site lies outside the playable boundary and is scenery only. A 1 m grid cannot identify a small object, so some sheds could be water tanks, compost bays or dense shrubs. Shed designs, colours, crops, low planting rows and fallow plots are estimates. No photographs of this site were found.

Three picnic tables stand 2 m east of their mapped positions, where the survey records a return at table height. Their pattern and direction are estimated. Five fitness stations use mapped positions. The survey shows only one of them, and the map does not give their types, so the equipment is a representative set. Kingsey Road allotments are outside the ring road and are not drawn.

### Residential garages and Ireton Court

[Garages.swift](Garages.swift) uses the 13 individual garage buildings and two garage rows tagged in the local OpenStreetMap extract, © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright) under ODbL 1.0. [garages.json](garages.json) is derived from the same footprint and survey data as the housing layer. In Explore, select **15 Ireton Court** to walk down the service lane. Compare `build/ireton.png`, `ireton-back.png` and `ireton-door.png`. The two rows follow [way 734238650](https://www.openstreetmap.org/way/734238650) and [way 734238651](https://www.openstreetmap.org/way/734238651). Their front walls measure 22.92 m and 27.95 m and face the mapped service road. The fitted flat roofs sit about 2.40 m and 2.54 m above the local building datums. Eight and ten closed bays are estimated from these lengths.

Six Maple Road garages have mapped capacity for two vehicles each. The model interprets each as a pair of doors. Other opening counts, door directions, rib patterns, locks, colours and drainage details are estimates. Figure 60 on [page 63 of the council design code](https://www.thametowncouncil.gov.uk/wp-content/uploads/2024/05/8c.-Thame-Detailed-Design-Codes-LR-Publication-06032023.pdf#page=63) informed the range of painted doors in Lea Park. It shows a different group of garages. Compare `build/maple-garage.png` and `build/brook-lane.png` for the other roof forms. Some garages may have changed use since mapping. The player cannot open the shutters.

After updating the town, survey, street and garden data, run `build/geo/bin/python garages.py` with the original `thame.osm`. The script clips the estimated paving to keep roads, pavements, buildings, tree bases and sampled planting clear. The resulting 379.59 m² is a modelling choice. It does not establish access rights or surveyed drive boundaries. The built-in tests check movement clearance, metal shot impacts at all 42 door centres, paving heights, footstep material and 101 positions along the Ireton Court lane. After rendering, run `build/geo/bin/python -B check_garages.py` to check the packaged geometry and images.

The garage image check uses local contrast because tree shade changes the absolute brightness of the locks. For a stronger comparison, render a separate copy of the game with the lock furniture omitted in `Garages.swift` (from the 0.108 m lock plate through the last 0.169 m handle highlight). Save those captures separately, then run `build/geo/bin/python -B check_garages.py --without-handles path/to/control` with the normal captures under `build/`. This checks that removing the hardware brightens at least one pixel by more than 15 levels within each projected 7 × 7 pixel patch. All 38 sampled projections passed with the revised crowns. The smallest peak change was 23 levels. Local contrast on its own can also detect panel seams.

The M4 full-HD map test visited all 15 stops and presented all 768 frames at 51.56 fps. Sixteen intervals exceeded 25 ms. All travel confirmations took 18.97 ms from the preceding presentation. The 20-location camera tour presented 2,526 frames at 52.41 fps with 11 intervals over 25 ms, peaking at 75.89 ms. At Ireton Court, the arrival and all subsequent frames took 18.97 ms each.

The automated Lea Park combat replay on Cromwell Avenue cleared ten drones in 19 shots with 60 shield remaining. The first run averaged 51.26 fps with 48 intervals above 25 ms. An earlier build without the garage layer gave 52.32 fps and 13 such intervals, followed by 52.35 fps and 11 on a repeat with garages. This course is elsewhere in Lea Park. The direct rendering test for the garage rows is the Ireton Court rotation.

### Residential, office and town-centre windows

[HouseWindows.swift](HouseWindows.swift) renders 6,092 residential panes, 981 office and loading bay panes and 5,029 town-centre and other street-facing panes. The camera looks through each opening into an estimated room. The shader intersects the sightline with a shallow reveal, curtains or a blind, a light fitting and a room shell. A frame on the rear wall, the pendant and the curtain folds shift by different amounts as the player moves. The rooms and furnishings are fictional. They are confined to the window surface and cannot be entered. Close-up models of the timber frames, dividing bars, sloping header pattern and cream brick bands draw on the Chinnor Road photographs above. Roof courses now include the grey slate used along the terraces.

`Streetscape.jpg` stores three 96 × 96 views for each of 2,604 capture positions, totalling 7,812 images. Four cover the former bank and its low wing at 3 Cornmarket. Sixteen positions cover the two residential rows behind Swan Walk. Ten positions serve the Old Grain Store site. Eighteen positions serve Wellington Street. Sixteen positions serve the two Corbetts Way rows. Eighteen positions serve Westgate Court. Forty-six positions serve the Park Street terrace and Park Court. Twenty-six positions cover the terrace and Gas Alley. Fourteen cover the Cross Keys and adjoining homes. Twenty-nine positions serve Seymour Court. Four positions cover the lodge sashes and fourteen cover the adjoining court and terrace. Nine positions serve the individual Bertie Road loading units and three cover the high windows facing the car park. Ten positions serve the Town Hall side windows. The 1,296 residential views originate 0.52 m outside the wall and 2.67 m above ground. There are 13 additional rear views on Marston Road. A further 716 views cover selected façades within 440 m of the Town Hall. The selection uses nearby named road centrelines, the wall orientation and space in front of the building. A winding road or narrow yard can produce a false match. Eight more positions cover the supermarket, pharmacy, former Co-op and angled returns of the projecting bays. Nine dedicated positions cover the Bell Lane group, including one for each face of the projecting bay. Two positions cover the Greyhound Inn and adjoining court. Two more cover the Black Horse on Cornmarket and Rooks Lane. Six look out from the Barns Centre. Six cover the Church Road corner and the almshouse garden. Seven cover the Six Bells and its adjoining terrace. Seven cover the Birdcage frontage, lane, angled entrance and four side windows of the projecting bays. Nine cover the former Swan Hotel and Swan Walk. Seven more face out from the neighbouring Upper High Street shops and offices. Three more face outward from Nos. 107–109 across High Street. Five cover the next two plots and the three faces of the angled bay at No. 112. The offices use two positions on each of twelve walls, with vertical blinds and strip lighting. The town-centre shader uses the individual opening height rounded to the nearest 5 cm. `Streetscape.json` records the building order. A normal build loads both offline and checks that order against the game. Regenerate them with `bash build.sh --bake-homes` after changing the town geometry or lighting. The capture omits moving subjects and uses plain glass to avoid recursive reflections. The shader estimates reflected depth at 19 m. Nearby objects can slide and a single capture position can miss differences along a long terrace. The detailed panes drop out beyond 100 m from their 48 m cell centre, leaving simple glass in the building mesh.

The three captures for each window or shopfront sit next to each other in left, centre and right order. When a reflected ray passes 45° to either side of the centre view, both projections arrive at the same texture coordinate. The GPU filters across that boundary. Only the outside of the three images is clamped, with enough margin for the coarser mip level. This also keeps distant shopfronts from picking up colours from the next row. The captures represent fixed positions. A separate live pass adds the drone to nearby glass. The player remains absent from the reflections.

`ReflectionAtlas.checkJoins` uses the game’s shop and house materials on a test pane with three contrasting views. At 4 m, 28 m and 82 m, `check_windows.py` verifies that the left and right transitions preserve contrast without a single large step. It also checks that changing the next row from black to magenta leaves the result identical. On the M4, with a black backdrop and an 8-pixel-high sample, the largest channel step across the two central columns at 4 m fell from 74 to 3 levels for houses and from 122 to 9 for shops on an 8-bit scale.

In a separate 41-frame camera sweep on the M4, the test pane used the packaged Six Bells front reflection and shop probe 61. The camera turned by 0.00055 radians per frame on a 4 m arc centred on each join. The largest frame-to-frame change in the central 2 × 2 pixels fell from 17.5 to 2.25 levels for the Six Bells and from 19 to 17.5 for the shop. The latter view contains a sharp change in brightness near the join. These two examples were selected for high contrast and do not measure shimmer across the whole town.

#### Moving drone reflections

[DroneMirror.swift](DroneMirror.swift) reflects the camera across a window plane and tests where a line from the virtual eye to the drone crosses the glass. The search uses nearby 24 m grid cells and includes panes that could catch only a rotor. The game checks the path from the mirror point to the drone against the same physical cover used by pulses. Up to four nearby frontages share a Metal pass, each with a 256 × 256 perspective view of the drone alone. The body, warning lens and rotors reuse the shadow meshes and their live transforms. A small lookup table in the same texture tells each pane which view to use. The glass shader combines this with its street image before applying the reflection strength.

The mirror checks for a reflected drone on each combat frame. It clears the atlas on first use and when the last reflection disappears. While the glass stays empty the renderer can reuse that cleared texture. The depth attachment lives only for the pass on supported Apple GPUs, with a private texture as fallback. The colour atlas and its lookup table persist for the window shaders.

To compare with the previous path, run `build/Thame.app/Contents/MacOS/Thame --live-profile --full-hd --course 3 --controller-replay --crouch-replay --event-probe`, then repeat with `--always-clear-mirror`. This restores both repeated clears and private depth storage. The log counts populated and empty passes from startup, including warm-up. These counts can exceed the number of frames in the measured replay.

On the M4 the revised Museum Run replay skipped 1,428 repeat clears and encoded 25 mirror passes, including 21 with visible reflections. Reported depth backing fell from 1,327,104 bytes to zero. All eight window captures matched the prior build across 6,291,456 pixels. The revised and control runs presented every frame at 47.96 and 47.49 fps respectively, with 139 and 153 intervals above 25 ms. Median GPU time was 11.51 and 11.03 ms. These two runs establish a reduction in passes and storage. Frame pacing still varies.

The image fades between 16 and 21 m of total reflected path and below 3.8 m. The closest cutoff is 2 m. Adjacent panes using one capture share one mirror plane, which approximates projecting bays. The occlusion test uses the centre of the drone, so a narrow obstacle can hide the entire reflection or leave part of a rotor visible. Reflected lighting uses the sun direction and the drone’s own colours without sampling local shadows. Armour rings, fragments, other moving effects and patterned door glass are omitted.

The render checks put the drone behind the player facing a Chinnor Road sash and the High Street supermarket. Compare `build/mirror-home-left.png` and `build/mirror-shop-right.png` with the corresponding `-clear.png` images. The `-blocked.png` views insert a temporary collision cylinder behind the camera between the glass and the drone. The window check projects the warning lens independently using the 36° vertical field of view, measures its displacement and tests for an unobstructed sash rail. The blocked and empty images must match.

The four measured lens centres were within 3.9 pixels of the projection at 1024 × 768. With this pass enabled on an M4 at 1920 × 1080 with 2× MSAA and audio, High Street presented 858 frames at 51.39 fps and 873 at 52.52 fps on a repeat. There were 19 and three intervals above 25 ms respectively. Lea Park presented 1,781 frames at 52.53 fps with six intervals over 25 ms. All three simulated controller replays cleared the course with no skipped frames or Metal errors. These runs measure the game as a whole and do not isolate the cost of each mirror view.

After `--test --render`, run `build/geo/bin/python check_windows.py` in the survey environment. The script checks the original housing order, the extended manifest and the contrast of all 800 town-centre, 13 Marston Road rear, 24 office and 12 Bertie Road captures in three directions. The three `build/sash-*.png` renders move 1.30 m along a Chinnor Road terrace. The measured horizontal displacement places the frame 2.285 m away and the pendant 4.064 m away, against model values of 2.287 m and 4.062 m. The checker separately projects the appropriate street images onto the upper sash and compares blue minus red values with the final composite. Correlation ranged from 0.85 to 0.96. Substituting the next frontage in the atlas reduced the left view’s correlation to 0.51 and failed the test. Reusing the central image for every camera also failed the frame-position check. These checks cover one opening at three angles. They test the renderer, not the physical dimensions of a real room. The reflection comparison on that window leaves out the lamp, its cord and the picture inside the room, which used to lower the score of the centre view. The correct scene now scores 0.87–0.93 in the three views, and the best of 300 wrong scenes 0.90, 0.79 and 0.60 for left, centre and right. The limit is 0.80, up from 0.72. In the left view about a third of the wrong scenes passed even the old limit, so that view alone proves little.

After the town-centre extension, two live 1080p M4 tours with 2× MSAA presented all 2,011 and 2,019 submitted frames at 52.11 and 52.32 fps. Both had 11 display intervals over 25 ms. Seven in each run coincided with sunlight redraws on travel. Cuttle Brook had the largest gap on each tour, 132.82 ms on arrival and 75.89 ms during the repeat turn. Peak memory footprint was 2.44 GB on both tours. These timings show a remaining travel hitch. They do not isolate its cause.

The live Museum Run using a gamepad snapshot cleared eight drones in 15 shots with 80 shield remaining. All 1,511 frames presented at 52.60 fps, with three intervals above 25 ms and a 37.95 ms maximum. Median sampling to presentation was 36.66 ms in this session. The separate 60 fps replay is an offline recording and cannot establish the live rate.

### Roof meshes

Run `bash fetch-grid.sh` once and then `build/geo/bin/python roofs.py` after regenerating the survey. The checked-in roof database is derived from the same OSM, OS and Environment Agency sources under the licences above. The generator fits planes to interior surface samples using robust regression. It compares offset gables, hipped roofs, paired ridges and flat roofs in the footprint’s principal directions. Triangles are clipped to each plane and the union of the projected faces must match the source footprint to within 0.001 m². The app checks total area and boundary length after loading.

[Ordnance Survey’s OSTN15 transformation](https://www.ordnancesurvey.co.uk/documents/resources/guide-coordinate-systems-great-britain.pdf#page=38) aligns OpenStreetMap longitude and latitude with the British National Grid survey. [fetch-grid.sh](fetch-grid.sh) downloads the [PROJ grid derived from Ordnance Survey data](https://cdn.proj.org/uk_os_OSTN15_NTv2_OSGBtoETRS.tif) under the [BSD 2-Clause licence](https://opensource.org/licenses/BSD-2-Clause). The importer verifies its SHA-256 digest. The game runs offline without the grid. The old automatic transformation used a seven-parameter approximation on this Mac. The importer now selects the operation explicitly. The 1,406 supplemental survey outlines still use their original conversion in both directions so their roof samples stay aligned. Terrain, vegetation and those outlines have not been repositioned, so offsets between layers remain possible.

The change affected 1,120 roof meshes. Nine plots with inadequate coverage in the corrected fit retain a measured model from the previous registration. Run `build/geo/bin/python -B check_registration.py` to recreate the earlier fits and compare both versions at the same 39,868 reserved pixel centres on 1,157 OSM footprints. Median absolute height error fell from 0.486 to 0.318 m, mean from 0.997 to 0.886 m and 90th percentile from 2.705 to 2.588 m. Counting changes smaller than one micrometre as ties, 972 plots improved, 138 worsened and 47 were unchanged. The largest mean increase was 0.586 m on building 1038739067. These figures precede the custom landmark and shop meshes.

The current data contains 1,784 gables, 404 flat roofs, 147 hips, 132 double ridges and 116 estimated gables where the fit was unreliable. Three landmark models are separate. The nine High Street infill blocks use approximate ridges. Low eaves on shopfronts are raised to allow for a first floor, reducing the corresponding roof rise. A large footprint can still combine buildings with different rooflines. The shot test uses the same fitted triangles and gable ends as the renderer.

For multi-bay frontages the fitter also tests a ridge parallel to the street wall. Median heights in metre-wide strips must indicate a crest with falling heights on both sides. A replacement must reduce mean absolute error on the fitting samples by more than 4.5 cm, with individual errors capped at 1.8 m. On the 190 changed roofs, median absolute error over 5,063 reserved samples fell from 0.35 m to 0.17 m and mean error from 0.89 m to 0.78 m. Outline offsets and low extensions still cause some large errors.

The fitter reserves every fifth raster sample in a staggered pattern. Across 67,237 reserved samples on 2,757 roofs with comparable data, the median absolute error fell from 0.57 m for the former central peak to 0.24 m for the new planes. Mean absolute error fell from 0.96 to 0.67 m. The 90th percentile is 1.78 m. This measures the fitted height above ground before storefront adjustments. It uses the same survey as the initial estimates, which used all interior pixels. It does not validate field dimensions, and adjacent roof pixels can be strongly correlated.

With the corrected roofs and all four reflection atlases rebuilt, a simulated controller run on High Street at 1920 × 1080 on the M4 cleared six drones in six shots with 60 shield remaining. The replay presented 874 frames at 52.46 fps with three intervals above 25 ms. The map tour verified all 18 previews and arrivals at 52.65 fps with one interval above 25 ms. The replay used synthetic controller input and does not measure a physical controller’s latency.

#### Residential eaves and ridges

[Roof.swift](Roof.swift) follows the perimeter of 1,065 fitted residential gables. Sloping verge boards meet the horizontal eaves at mitred corners. The gutter follows level edges, leaving the triangular brickwork at the gable end continuous. A short return or tight corner reduces the usual 15.4 cm projection. Pale boards, dark gutters and rounded caps take their cues from figures 58–60 and 62–64 on [pages 63 and 65 of the Thame design code](https://www.thametowncouncil.gov.uk/wp-content/uploads/2024/05/8c.-Thame-Detailed-Design-Codes-LR-Publication-06032023.pdf#page=63). The colours, profiles and dimensions are estimates. The detail is decorative. Projectile impacts still follow the surveyed roof planes and end walls.

The mesh can split a ridge at internal triangle edges. Following connected edges shared by the roof slopes gives 1,066 separate runs, including two on the concave footprint of building 766651957. A single cap between its outermost points would cross a gap. The native tests check the corner projections and sample each run against the footprint. After rendering, run `build/geo/bin/python -B check_eaves.py` to inspect the gable ends on Marston Road and Glenham Road.

The net increase for the roof geometry was 78,136 triangles and 10,336,976 bytes of static mesh storage compared with `dd3e962`. The higher-resolution comparison image is generated only during the offscreen render test.

#### Hips, valleys and paired gables

The same perimeter treatment now reaches all 1,194 pitched roofs with a generated residential frontage. The additional 129 comprise 77 hipped roofs, 45 paired roofs and seven estimated gables, with 175 separate ridge runs between them. The 87 flat roofs retain their existing fascia. Look at `build/double-goffe.png` for the two brick gables at Goffe Close, `build/hip-pair.png` for Broadwaters Avenue, and `build/hip-wykeham.png` for Wykeham Park. The higher cameras in `build/hip-roofs.png` and `build/double-ridge.png` show the back slopes. [Figure 159 of the Thame design code](https://www.thametowncouncil.gov.uk/wp-content/uploads/2024/05/8c.-Thame-Detailed-Design-Codes-LR-Publication-06032023.pdf#page=130) illustrates a local hip on an outbuilding. The photographs on pages 63 and 65 show the trim and changes in roof pitch in residential streets. They are references for local details, without a camera match to these houses.

[Roof.swift](Roof.swift) uses the normals on both sides of each interior edge to distinguish a hip from a join within one slope. Caps follow descending hips, with a lap about every 38 cm. The two sides of each valley lining follow the adjacent pitches. The dark gutters stop at sloping verges. In a reference render made before changing the geometry, the horizontal gutter at Goffe Close covered all 416 sampled pixels under the two gables. All 416 now show brick. The new trim adds 73,702 triangles and 6,832,380 bytes of static mesh storage. It leaves the playable boundary, collision surfaces and underlying roof planes unchanged.

After `--test --render`, run `build/geo/bin/python -B check_folds.py` with the survey rasters and OSTN15 grid. The checker recovers the fitted planes from the building outline and heights, intersects each pair, then clips the resulting lines to the original footprint. It compares those lines with the paths exported in `build/roof-folds.csv` before the small decorative overhang. The geometric intersections total 2,219.749 m on hips and 484.767 m in valleys. The game follows 2,219.632 m and 484.767 m respectively, skipping fragments shorter than 15 mm. This comparison checks the geometry against the fitted model.

The underlying model has larger uncertainties. On the staggered one-fifth sample of Environment Agency raster cells, the median absolute height differences were 0.323 m on 1,647 hip samples, 0.547 m on 1,021 paired-roof samples and 1.935 m on 180 estimated-gable samples. The latter seven roofs lacked a reliable fit.

#### Broadwaters Avenue

The OS outline for plot 9000001366 covered the whole depth of the house and its extensions. In the one-metre Environment Agency surface above terrain, the street ridge reaches about 7.2 m. Behind it the western wing stays close to 3.2 m and the eastern wing rises to about 4 m. A strip between them drops to ground level. [broadwaters.py](broadwaters.py) retains the street frontage and outer rear corners, with an inferred 5.54 m deep main range and a 3 m gap between the wings. The split removes about 20 m² from the solid footprint. The garden windows, doors, roof trim and materials are estimates without a matching photograph.

With the source rasters in place, run `build/geo/bin/python -B check_broadwaters.py` after the test render. This compares both models on the same 27 staggered samples inside the original outline, including the newly exposed ground. Median absolute height error fell from 1.248 m to 0.165 m and mean error from 1.685 m to 0.444 m. The largest remaining difference is 3.012 m in a one-metre cell whose centre falls within 1 cm of the inferred rear wall. That cell may include both the building and the ground. The earlier error and a view of the full surface informed the reconstruction. Independent confirmation would require a separate survey.

The native tests fire downward at each roof and through the gap, check movement along the court and trace a shot back to the main wall. The Python check also samples the five upper windows and the brickwork below them. Use `--test --render` to compare `build/broad-front.png` and `build/broad-garden.png`.

#### Roof surfaces at street level

[Ground.swift](Ground.swift) loads Rob Tuytel’s [Roof Slates 03](https://polyhaven.com/a/roof_slates_03) and [Red Slate Roof Tiles 01](https://polyhaven.com/a/red_slate_roof_tiles_01) under [Poly Haven’s CC0 licence](https://polyhaven.com/license). The diffuse and DirectX normal JPEGs are the original 2K files. The latter scan is a visual proxy for the plain clay tiles in the game. The coverage, colour and weathering of individual roofs are estimates.

[World.swift](World.swift) measures along the eave and down the slope. The normal maps perturb the lighting in those directions. A repeated band between two tile laps excludes each scan’s ridge flashing. The sampler uses gradients from the continuous roof plane, including where the next band starts at a different horizontal offset. The slate courses are spaced at 207 mm and the clay courses at 99 mm. The clay palette includes the darker variants at the Six Bells and Church Road. A separate sample of the stone texture varies the mineral staining. On the M4, the two extra colour and packed normal pairs add about 65 MiB of resident surface textures.

Compare `build/barns-seat.png` with the [venue courtyard photograph](https://www.thamebarnscentre.co.uk/media/anfpzhjm/img_2126-2500x1875.jpg). In the unobstructed central roof band the mean red, green and blue values moved from (154, 91, 71) to (141, 98, 79). The photograph averages (136, 102, 85). Lighting, exposure and perspective differ. These figures describe the appearance of the images, not measured reflectance.

After `--test --render`, run `build/geo/bin/python -B check_tiles.py`. The test takes four views along the eave at 45 mm intervals. It projects each row through the camera onto the measured slope to predict the shift. Across the three moves the weakest intensity correlation rose from 0.988 to 0.997. The number of visible horizontal laps in the fixed test band rose from 25 to 32. The standard deviation of intensity increased from 9.76 to 20.45 on a 0–255 scale. Mean absolute error against the corresponding 3 × 3 pixel averages from a higher-resolution render also increased, from 0.79 to 1.57 levels. The test checks one strafe at close range. It cannot rule out aliasing on other roof slopes.

[check_eaves.py](check_eaves.py) compares 1,100 interior slate pixels in `build/glenham-west.png` against the corresponding 3 × 3 pixel averages from `build/glenham-supersample.png`. Each material is compared with its own higher-resolution render at the same camera pose. At this grazing angle mean absolute intensity error fell from 3.67 to 0.72 on a 0–255 scale. The 95th percentile fell from 8.93 to 2.04. The separate Croft Cottage check still reports a mean error of 0.6 courses against the reference photograph.

With the new roof materials, the 1080p Museum Run replay (1,515 frames) and map tour (912 frames) both averaged 52.70 fps on the test Mac. Neither recorded a frame interval above 25 ms. Median time from software gamepad sampling to presentation was 36.18 ms during Museum Run. This excludes physical controller and display latency.

#### Individual slate courses and kerb joints

The geometric courses at Wellington Street, Gas Alley, the Old Grain Store, the Old Union lodges and selected ranges at Seymour Court use the same slate scan. Each lap follows a modelled edge, including on the two slightly different pitches of the Wellington Street roof. The 141 mm vertical course step is retained. The lower edge now rises about 13 mm off the underlying surface. That thickness, the staining and individual slate colours are estimates. Other pitched roofs continue to use their existing material mapping.

Compare [the oblique Wellington Street reference](https://media.rightmove.co.uk/property-photo/3afcc462d/130382315/3afcc462de52d6efcec8f9ed0b15a2cf.jpg) with `build/wellington-doors.png`. Two bands along the eaves avoid chimneys and flashing. Subtracting horizontal Gaussian averages at 3 and 13 pixels separates medium-scale variation from the sharp horizontal laps. The standard deviations divided by mean brightness were 0.9% and 0.9% at `fc907b3`, 3.3% and 2.5% with individual slates and 3.7% and 3.6% in the photograph. The rendered roof remains darker. The two bands measure local contrast in this view and do not establish matching lighting or individual stone placement.

The 73.06 km of kerb edges flagged in `streets.json` carry a continuous distance along each run. Both the front and top use the same distance at each corner and ramp. The shader estimates joint coverage within the pixel as the paving recedes. The 914 mm spacing and 16 mm joint width are visual approximations. The wall triangles, walking surfaces and collision heights are unchanged.

Run `build/geo/bin/python -B check_slate_kerbs.py` after `--test --render`. For the comparison above, supply `--before` with a directory containing the earlier oblique render and `--photo` with the original 1024 × 768 photograph. The kerb test follows the surveyed slope in `build/wellington-photo.png` and checks colour, perspective spacing and agreement between the top and front edges.

On the M4, the first 1080p tour with these materials recorded 215 intervals over 25 ms. Moving the texture derivatives and kerb colour decoding into the material branches left both Wellington comparison images pixel-identical. This version presented 7,401 of 7,401 frames at 51.18 fps with 218 intervals over 25 ms and 9.07 ms median GPU time. All 127 Wellington Street frames arrived within 25 ms. A subsequent control tour at `fc907b3` recorded 175 long intervals and 8.64 ms median GPU time at 51.43 fps. Both used audio and 2× MSAA. The new materials cost GPU time in this comparison. Long interval counts vary substantially even across runs of the same build.

### Wenman Road

The [Thame Business Park brochure, pages 1–2](https://s3-eu-west-1.amazonaws.com/agents-society-assets-files/d7d811c9ef75e37b9bf9132fadb892da-thame-thame-park-business-centre-brochure.pdf) supplied an oblique aerial reference and unit layout. Explore stop 7 faces the row of blue loading doors from Bertie Road. The three office roofs use hipped profiles, and the newer blocks by Wenman Road use flat profiles. Industrial cladding, rooflights, glazing, shutters, unit divisions and paving are illustrative. Parking stripes and parked cars are arranged around the mapped service lanes. No reference photo is bundled.

#### Bertie Road loading bays

On **05 Business Park**, turn left at the end of Bertie Road. [BusinessPark.swift](BusinessPark.swift) replaces the two original OpenStreetMap outlines ([north](https://www.openstreetmap.org/way/220455259), [south](https://www.openstreetmap.org/way/220455258)) at runtime with the corresponding OS OpenMap Local SP corners transformed with OSTN15. The northern frontage moves back 2.6–3.4 m. The car park paving extends to meet the new wall. The northern ridge rises from 83.30 to 84.11 m ODN at the junction between units 15 and 16. The southern roof has a shorter ridge at 83.68 m ODN with steeper hips than its main pitches.

The brochure above shows units 9–17 along the north side and 18–20 opposite. The northern bay widths start from the proportions in the page 2 diagram. The brick divisions at 10/11 and 16/17 follow the visible downpipes between loading doors. I used the page 1 aerial to place the large openings and separate pedestrian entrances. Unit 12 appears to have blue-framed glazing under a pale sign. Unit 16 has a pale shutter with three small lights, beside the striped blue shutter at 17. The five lights in the stripes, the shutter slats, brackets, lamps and details of the glazing are interpretations. The trees obscure the west end, particularly Unit 9. The doors stay shut. Parking stripes follow the revised entrance sides and avoid the four beds around surveyed trees.

The aerial also shows vehicles grouped at the western end, beside the central trees and below the long bank of windows at Units 15–16. Eight parked cars represent these groups. The models, orientation, colours and exact parking spaces are illustrative. Vans and delivery traffic visible in the photo are omitted. The hedge lengths, clipped heights, bed edges and planting under the four mapped trees are estimates. In `build/bertie-parking.png`, look for two open bays between a dark car on the left and a pair on the right. The hedge behind those bays stops short of both pedestrian entrances.

[check_cars.py](check_cars.py) measures 2.23 m minimum clearance from the eight vehicle envelopes to the mapped road edges. It checks mirrors against the painted bays and the four tree islands. Native tests sample the approach to each of the nine entrances and nine large openings at 10 cm intervals from 1.1 to 7.9 m out from the wall.

With the forecourt populated, two 1920 × 1080 Metal controller replays on the M4 cleared all nine drones in 20 shots. The standard run finished with 80 shield and the early tap run with 60. They presented 1,480 and 1,493 frames respectively, both averaging 52.67 fps with one interval above 25 ms each. Median input sample to presentation was about 55 ms. These measurements use scripted input and exclude physical controller and display latency.

For the comparison in [check_bertie.py](check_bertie.py), use the 2932 × 1846 embedded aerial and crop 1300 × 400 pixels starting at (1200, 465). The west corner, roof step and east corner project near columns 53, 822 and 1212. The checker uses these three marks to map distances along the wall to horizontal image coordinates. It assumes the openings are in the façade plane and ignores the small horizontal component of vertical lines. On the eight measurable units, the mean absolute column difference for the large openings fell from 82.22 to 0.41 pixels. The corresponding pedestrian entrance difference fell from 25.12 to 0.03 pixels. Both sets of marks informed the model. The residuals show how closely it reproduces the chosen image coordinates and cannot establish the position of individual doors to subpixel accuracy. The photo is a visual reference only and is not included in the game.

After `--test --render`, run `build/geo/bin/python -B check_bertie.py` with the OS extract, OSTN15 grid and Environment Agency surface model. On the 3,688 northern and 4,057 southern points at least 1 m inside both old and revised outlines, mean absolute roof error fell from 35.1 to 1.4 cm and 28.0 to 2.2 cm respectively. These are residuals against the same surface used for fitting. They do not measure the absolute accuracy of the survey. Native tests check roof contacts on each pitch, eight shutters, nine entrance approaches, the glazed frontage and metal versus glass impacts across the eight small panels. Inspect `build/business-park.png`, `build/bertie-unit.png`, `build/bertie-glazed.png`, `build/bertie-pair.png`, `build/bertie-lights.png`, `build/bertie-east.png` and `build/bertie-west.png`.

The image checks project each pane on Units 12, 16 and 17 and compare it with the surrounding paint or fascia. The two blue shutters at 14 and 15 measure 4.59 m across in the render. On the M4, 1080p held-trigger and early-tap replays cleared Business Park in 20 shots each. They presented all 2,975 frames at 52.70 and 52.67 fps, with one interval over 25 ms. Median input sampling to presentation was 54.92 and 54.89 ms respectively. Both used scripted gamepad input.

#### Business Park entrance

The same aerial photograph shows brick across the east end of units 18–20, high windows, a hedge, a perpendicular row of parking spaces and a small detached building with dark doors. These are visible on the left at the start of **05 Business Park**. The hedge is modelled with 24 overlapping clusters. The exact window count, downpipe spacing, door details and the division into 16 parking spaces are estimates. Six spaces are occupied. The closest car envelope including mirrors clears the mapped access lane edge by 1.19 m. The hedge blocks movement, and shots can pass between its stems.

The detached building uses a 5.23 × 7.17 m rectangle fitted to the raised patch in the Environment Agency first returns. These extend beyond the smaller original footprint. A shallow roof falls about 12 cm towards the loading yards. [check_bertie.py](check_bertie.py) samples the exported triangles at least half a metre inside the new outline. At the 11 sample locations shared with the old model the mean absolute height difference from the fitted survey falls from 27 cm to 1 cm. The roof fit cannot establish the use of the building or the exact shape of the walls beneath it. Compare `build/start-5.png`, `build/bertie-cabin.png`, `build/bertie-court.png` and `build/bertie-gable.png` with the page 1 photograph.

#### Field edge and housing south of Wenman Road

Inspect `build/wenman-west.png`, `build/wenman-east.png`, `build/wenman-homes.png` and `build/fringe-south.png` after a test render. The houses and field are scenery across the road from the player. The limit still follows the centreline. Four of the seven lamp columns are on the playable side. Their bases block movement and a metal contact cylinder covers each shaft. The projecting arms and lanterns are decorative.

[David Lally’s 2008 eastward photograph](https://commons.wikimedia.org/wiki/File:Wenman_Road_Looking_East_-_geograph.org.uk_-_952215.jpg) and [Whatlep’s 2009 view](https://commons.wikimedia.org/wiki/File:Fields_By_Wenman_Road_-_geograph.org.uk_-_1449212.jpg) show the post-and-wire fence, rough grass, arable ground and a low tree line. [Richard Vince’s 2019 westward view](https://commons.wikimedia.org/wiki/File:East_end_of_Wenman_Road,_Thame_-_geograph.org.uk_-_6075494.jpg) shows later housing and lamp columns. These [CC BY-SA 2.0](https://creativecommons.org/licenses/by-sa/2.0/) images are visual references only. The game cameras stay on the playable side, so the viewpoints differ. The scenes omit overhead wires and some signs. Grass, crop colour, cultivation marks, lights and fence construction are estimates based on those views.

[wenman.py](wenman.py) uses [farmland way 1291175017](https://www.openstreetmap.org/way/1291175017), [Wenman Road way 8118451](https://www.openstreetmap.org/way/8118451) and the surrounding estate network. It keeps the crop at least 7.7 m from the road centreline and cuts back the older field polygon where it overlaps a more recent OS footprint. The edge has 51 posts over 157.48 m. Estimated lamp spacing is 34 m. [wenman.json](wenman.json) is derived in part from © OpenStreetMap contributors under ODbL 1.0, with OS OpenMap Local, OS Open UPRN and Environment Agency data as credited in the survey notes.

The 39 additional exterior footprints each contain at least one address point. Twenty-one use the 90th percentile of elevated last returns within the footprint after removing ground and extreme samples. The other 18 use a 7.98 m median ridge height from 26 nearby reference buildings. Eaves, roof axes and façade layouts are approximate. The 63 entrance positions across the estate use clear routes to mapped paths and lanes. They do not identify individual addresses. The upper windows use fixed glass colours. The street network and doors remain outside the playable boundary.

To reproduce, prepare the inputs for `fringe.py`, the local `thame.osm` extract and the coordinate-only `build/thame-points.csv` from `fetch-homes.sh`. Run `build/geo/bin/python -B wenman.py`, rebuild the reflection atlases and render the test views. Run `build/geo/bin/python -B check_wenman.py` to check the plans, access paths, pavement clearance, lamp setbacks and visible fence posts. The maximum difference from the source building outlines is 7 mm in the local projection. This measures rounding during mesh generation, not real-world positional accuracy.

#### Bertie Road offices

[Offices.swift](Offices.swift) replaces the three office outlines and roof meshes when loading the map. The original OpenStreetMap ways 220455260–262 extend into the eastern bank. Each replacement uses a four-plane fit to the 2022 Environment Agency surface model. The same geometry drives rendering, the map, movement and shots. The fit constrains the length between ridge ends to 13 m. Wall width, depth and the 70 cm eave projection are estimates from the roof extents and photographs. Ridge elevations for the three ranges from north to south are 83.565, 84.135 and 83.900 m ODN.

The [Unit 4 particulars, pages 1, 5 and 7](https://s3-eu-west-1.amazonaws.com/agents-society-assets-files/pdf/569447b6a5bde32b110ca7059a74b1f9.pdf) and [Unit 3 particulars, pages 1, 3 and 4](https://media.onthemarket.com/properties/16824317/1539757107/document-1.pdf) show the buff brickwork, burgundy frames, soldier courses, blue numbers, common entrances, forecourt lamp and planting. The northern range has four narrower entrances. Units 1–2 use the middle pair as a template. The sides, backs, lighting, paving, shrubs and furnishings are approximate. Temporary letting signs and tenant logos are omitted. The six canopy posts block movement, while shots pass through the gaps and hit the canopy overhead. The windows simulate depth. The offices have no playable interiors.

After rendering, run `build/geo/bin/python check_offices.py` with the survey rasters. The median absolute vertical residuals over 481, 480 and 472 surface samples are 1.2, 1.3 and 2.2 cm respectively. These are in-sample roof plane residuals. Absolute survey accuracy, the eave positions and the façade measurements have separate uncertainties. Compare `build/unit-4-photo.png` with the cover photograph rendered at 1,250 px wide and cropped to 1,224 × 716 at (13,13). The script locates the actual window groups and unit number in the game image. Across the ten complete window groups the median horizontal offset was 6 px and the maximum was 12 px. The number centre was 16.6 px from the reference. The canopy and parking stripes still differ in perspective. The same photograph informed the camera and modelling. Other playable views are in `build/unit-3.png`, `build/unit-6.png` and `build/start-5.png`.

A 1080p M4 test after the office rebuild presented all 2,032 frames of the 16-stop tour at 52.70 fps, with no displayed intervals above 25 ms. A simulated controller completed Business Park with 20 shots, nine drones cleared and 60 shield left. That run presented 1,481 frames at 52.67 fps with a single 37.95 ms interval. Median input sampling to presentation was 50.81 ms, compared with 36.68 ms on the tour. This measure includes the display queue and excludes physical controller latency. Timing varies between runs.

### Upper High Street opposite the Swan

In Explore, choose **18 Upper High Street** and look southwest across the road. [UpperRow.swift](UpperRow.swift) gives nine mapped buildings their own fronts in place of generated ones. From the corner of Rooks Lane they are a double-gabled office on brick piers, a stone Gothic church, the Old Nags Head, a wide white building, Smarts, a brick shop with a blue shopfront, a row of brick cottages, and a house with stone bays and a timbered gable at the corner of Nelson Street. The map divides that last house in two. The grass between the mapped footway and these fronts is now pavement.

- **Measured:** the front lines come from OpenStreetMap. The eaves and ridges follow the Environment Agency lidar, taken in one-metre steps behind each front.
- **Estimated:** openings, colours, signs, chimneys, the church's windows, porch and pinnacles, and the wall and railings in front of it. I judged them by eye from Google Street View, partly from 2022 images. No image was copied, measured or stored.
- **Not checked:** the rear walls, and the side of the corner house along Nelson Street, which keeps generated windows. The office may have a different occupier now, so it has no sign.

### Northeast side of Upper High Street

In Explore, choose **18 Upper High Street** and look northeast. [UpperNorth.swift](UpperNorth.swift) gives thirteen mapped buildings their own fronts in place of generated houses. From left to right they are a cream house, a long brick house with wide blue doors, a tall narrow house with a stone bay, a low tiled row with a café, a flint and brick pair, a white house, a brick house with a white shopfront, a flint house with a pillared door, a three-storey building beside a gabled flint house, a bakery with a second shop beside it, an office with white arched doors, and a newer brick block that turns the corner over a gated passage. The strip between the mapped footway and these fronts is now pavement.

- **Measured:** the front lines come from OpenStreetMap and, from the three-storey building onwards, OS OpenMap Local. The eaves and ridges follow the Environment Agency lidar.
- **Estimated:** openings, colours, chimneys, dormers, the bay, the awning, the gable and the kerb along the service lane. I judged them by eye from Google Street View, mostly from 2023 images. No image was copied, measured or stored.
- **Least certain:** scaffolding hid the right half of the brick house with the white shopfront, so its openings there are a guess. Vans hid parts of the three-storey building and the gabled house. The views of the bakery, office and corner block were blurred, and scaffolding covered part of the office.
- **Compromise:** flint walls use the game's limestone texture in a flint colour. The shop windows show generic displays, and there are no shop names. The roof of the corner block has a plain hip fitted to the mapped outline, which is only approximate at the passage.
- **Not checked:** the rear walls.

### Upper High Street car park

In Explore, open the map with **M** and choose **18 Upper High Street**. Look across the first rows towards the entrance to Swan Walk. The eight aisles connect to the service lane in front of the shops. The game shows an ordinary parking day. The [Tuesday charter market](https://www.thametowncouncil.gov.uk/events/locations/upper-high-street-car-park/) would change this space considerably.

The [town council aerial photograph](https://www.thametowncouncil.gov.uk/wp-content/uploads/2024/08/Thame-aerial-shot-1.jpg) shows the transverse parking rows and taper towards the eastern end. Figure 36 in the [Thame Design Codes](https://www.thametowncouncil.gov.uk/wp-content/uploads/2023/06/Thame-Design-Codes-March-2023-PDF.pdf#page=49) shows parked vehicles in front of the Swan. The images are visual references only. Compare the game’s `build/upperpark-plan.png`, `build/upperpark-swan.png`, `build/upperpark-east.png`, `build/upperpark-west.png` and `build/upperpark-aisle.png`.

The [parking outline](https://www.openstreetmap.org/way/37992314), [service lane](https://www.openstreetmap.org/way/95463128), [first aisle](https://www.openstreetmap.org/way/1035876476) and aisles 359269815–359269821 come from the town extract. Eight mapped trees locate the ends of the double rows. Their direction follows [aisle 359269815](https://www.openstreetmap.org/way/359269815). The game fits 98 spaces at 2.49 × 4.83 m, narrowing from nine to two per side. These are estimated markings within the mapped lot. They do not establish its official capacity. Sixty vehicles occupy the rows, leaving a pair of empty bays across each row. Colours, facing directions and occupancy are illustrative.

The movement test runs the eight aisles both ways and crosses all eight pairs of empty bays. `check_cars.py` projects the source nodes independently, verifies each occupied position against the boundary and parking polygon, checks clearance to trees and aisles, then samples the appearance of occupied and empty bays in the overhead render. The nearest vehicle envelope is 3.26 m from an aisle centreline. That envelope includes the mirrors and both plates.

At 1080p on this M4, all 18 map confirmations took a single refresh. The 912-frame map tour had one 56.92 ms gap before the first opening. The Upper High Street preview correlated at 0.966 with the arrival render. A separate 25-site camera tour presented 3,167 frames at 52.56 fps with nine gaps over 25 ms. Arriving at Upper High Street took 37.95 ms, then the remaining 125 frames at this stop each took one 18.97 ms refresh. The Business Park controller replay presented 1,481 frames at 52.67 fps with one 37.95 ms gap. It cleared nine drones in 20 shots with 80 shield. The camera tour and combat replay switched to direct presentation during these tests.

### Parked vehicles and the eastern service yard

[Vehicles.swift](Vehicles.swift) builds 193 parked cars in bays, on drives and at the business park. The cars along the streets are described [separately](#cars-parked-along-the-streets). Twenty-five sit on residential drives. Four line Church Road near the almshouse. Sixty are in Upper High Street, ten occupy mapped High Street bays and six occupy charging bays at Southern Road. The remaining 88 use the illustrative parking layout at the business park. The cars share a 2.62 m wheelbase with three roof and grille profiles and two wheel designs. Their paint, fleet markings, dimensions and exact occupancy are fictional. Compare `build/parking.png`, `build/hatch-nose.png`, `build/projector.png`, `build/hatch-front.png`, `build/hatch-tail.png`, `build/hatch-side.png`, `build/alloy.png` and `build/start-5.png` after rendering.

[Parking.swift](Parking.swift) follows the 27 individually outlined bays in the local OpenStreetMap extract. Seven are in the [central High Street row](https://www.openstreetmap.org/way/95928373), eight in the [street-side row](https://www.openstreetmap.org/way/1038782281) and twelve at [Southern Road](https://www.openstreetmap.org/way/1559129772). The road generator bridges the roughly 40 cm gap between the estimated carriageway edge and the High Street lay-by. Compare `build/bays-west.png` and `build/bays-east.png`.

The [district council lists twelve charging points](https://www.southoxon.gov.uk/south-oxfordshire-district-council/parking/car-parks/car-parks-in-thame/southern-road-car-park-thame/) at Southern Road. The six dual cabinets use the [council’s Park & Charge photographs](https://www.southoxon.gov.uk/south-oxfordshire-district-council/parking/park-and-charge-ev-charging-sites-in-our-car-parks/) as equipment references from another site. Each pair faces opposite rows, centred between the nearest four mapped corners. Cabinet locations, numbers, protective posts and paint designs are estimates. The other spaces at Southern Road lack individual outlines in the extract. Inspect `build/bays-charge.png`, `build/bays-post.png` and `build/bays-plan.png`. The game checks the two service aisles and High Street approach for movement clearance and tests metal impacts on all six cabinets and twelve posts.

Each car rests on a plane fitted to its four wheel positions. [yard.py](yard.py) samples the one-metre Environment Agency ground model on a two-metre grid across a 90 × 170 m patch by the eastern embankment. The patch blends into the town mesh over eight metres. The coarser ground grid had spread the slope onto six parking bays. At the 38 car centres inside the patch with at least two metres of clearance from its edges, the 95th percentile absolute difference from the source fell from 53.7 cm to 2.3 cm. The largest difference fell from 67.1 cm to 2.7 cm. These figures measure agreement with the source used for reconstruction. The positions of the bays have no independent survey.

The body mesh follows the bonnet folds into the front wings. Wipers follow the curved glass, and each mirror has a rounded housing, a gasket and a recessed reflective surface. Paired projectors sit inside light guides that wrap onto the wings. The wheels have bevelled spokes, fixed calipers and recessed brake discs. The material shader uses wheel-local coordinates to shade sidewall ribs and the machined surface of the disc. The illustrated vehicles are original designs. They do not reproduce the cars present on a particular date.

The parked cars have right-hand-drive cabins with two rows of seats, headrests, an instrument hood, a steering wheel, a centre screen and an interior mirror. The fit follows the three roof profiles. These details are illustrative. The glass draws the far pane first to tint the street behind the car, then combines the near pane with its local reflection. The wing mirrors use a curved reflection normal and the same street capture. Neither mirror provides a live rear view. The window tint is an approximation.

The renderer sorts all 181 cars by horizontal distance from the camera, with vehicle ID breaking ties. Each car’s two glass layers draw together before the next closer vehicle. The main view, Explore preview and offscreen captures share this ordering. This approximates depth using the centre of each car. Oblique views through two nearby cars can still show errors.

To check repeatability, run `--test --render` in two fresh launches, saving each set of PNGs in a separate directory. Run `build/geo/bin/python -B check_mesh_views.py before after --surfaces` with those directories. This covers all 19 Explore stops and 16 other views. Two runs of the prior executable differed by more than six colour levels at 1,737 pixels on Upper High Street. With distance ordering, the two Upper High Street views matched exactly. Only three of 25,952,454 pixels differed across the full set, by at most three levels.

While crouching you can see through the windows. The glass still stops shots and interrupts drone tracking. The seats have no separate collision and cast no additional street shadows. The closed matte cars used to bake the reflection atlas omit cabin furniture. No new photographs or mapping data were needed for this change.

After `--test --render`, run `build/geo/bin/python -B check_cabins.py` and `build/geo/bin/python -B check_cars.py`. The first compares four pairs of renders with the nearest cabin shown and hidden. It measures the visible seat backs and the darker steering wheel on the UK driver's side. The second checks mapped positions, slopes, reflections, tyres, lights and registration plates. The native tests also check that shots hit the side windows on both sides of all 181 cars.

At 1920 × 1080 on the M4, the simulated gamepad crouch replay on High Street cleared six drones in six shots and presented 903 of 903 frames at 52.53 fps. Three intervals exceeded 25 ms. Median GPU time was 10.71 ms and the 95th percentile was 13.11 ms. The town tour presented all 3,269 frames at 52.16 fps. Of 29 intervals over 25 ms, 21 involved rebuilding sunlight after travel. The longest interval was 94.87 ms. Upper High Street took 56.92 ms to enter and held 18.97 ms intervals during the subsequent turn.

The 181 parked vehicles have distinct fictional registrations. The layout follows the [DVLA INF104 diagrams and dimensions on pages 3 and 9](https://assets.publishing.service.gov.uk/media/6694e379fc8e12ac3edafc60/inf104-vehicle-registration-numbers-and-number-plates.pdf#page=9). The existing 520 × 111 mm white front and yellow rear panels share the same lettering. Characters are 79 mm high by 50 mm wide, with a narrower 1, 11 mm spacing and a 33 mm group gap. The typeface uses reshaped Helvetica Neue Bold outlines, so strokes and glyph contours are approximate. A Q in each final group marks the fictional fleet. The strings are generated from placement indices. No photographed registrations are used.

[Vehicles.swift](Vehicles.swift) builds an eight-column greyscale texture with filtered smaller versions at launch. Each 512 × 128 cell includes mounting caps and blank margins. The 181 marks fill 23 rows. Including padding and mip levels the texture occupies about 15.3 MiB. The native test checks the plate identifiers and all 28 two-digit combinations used for the year and half-year. [check_cars.py](check_cars.py) checks seven glyphs, gaps, orientation, enclosed spaces, colour and front-to-back agreement in `build/plate-front.png` and `build/plate-rear.png`. Compare `build/hatch-nose.png` and `build/stop-18.png` for views from farther away.

With the new lettering at 1920 × 1080 on the M4, the High Street controller simulation cleared six drones in six shots with 60 shield remaining. All 874 frames presented at 52.40 fps with five intervals over 25 ms. The camera tour presented 3,261 frames at 52.03 fps with 34 intervals over 25 ms. The longest interval was 75.89 ms. Upper High Street took 56.92 ms to enter and 18.97 ms per frame during the turn. These are single runs on a 52.7 Hz display.

For visibility and shot impacts, the game first checks the 20 m spatial index, then the horizontal distance to the shot segment, then individual triangles of the body, glazing, mirrors and wheels. Wipers, spokes, brake hardware, handles, lamp covers and plates have no separate collision. Player movement uses the same spatial index and five overlapping circles per car. The build test checks both doors and wheel faces, the roof, bonnet, both mirrors, both lower bumper lips, movement exclusion and a clear ray under each car. The cars are stationary with opaque reflective glass and no interiors or damage simulation.

`Vehicles.jpg` stores six square 128-pixel views at each of the 312 positions in `Vehicles.json`. The capture hides the receiving car and draws neighbouring vehicles with matte surfaces. The material reflects the local scenery and sunlight with a separate response for paint, glass, metal and lamps. Reflected distance is an estimate. Moving actors are absent, and close details can slide. Normal offline builds use the checked-in captures. After changing the parking layout, rerun `bash build.sh --bake-cars` before the water and window captures. If rebuilding the terrain from source, run `build/geo/bin/python yard.py` after `survey.py`. After `--test --render`, run `build/geo/bin/python -B check_cars.py` with the terrain sources present to verify the height samples, 27 bay outlines against the source map, 76 town-centre vehicle placements, tyre clearance, capture statistics, projector lenses, grille slats, visible brake discs, alloy spokes and rendered colours. A conservative 4.288 × 2.202 m rectangle around each of the 76 cars includes both mirrors and plates. These rectangles have at least 18 cm clearance from each other.

The vehicle meshes contain 1,526,562 triangles including the cabins and trim. The glass uses the same geometry for both faces. With the earlier 90-car scene on the M4 at 1080p, simulated controller runs cleared High Street in six shots and Business Park in 20, each with 60 shield remaining. High Street presented 875 frames at 52.58 fps and Business Park presented 1,479 at 52.60 fps. Two and three intervals respectively exceeded 25 ms. Median input sampling to presentation was about 36.7 ms on both runs, excluding physical controller latency. Two 16-stop tours averaged 52.47 and 52.50 fps on this roughly 53 Hz display. Both had a 75.89 ms interval during a jump that refreshed sunlight maps, first at Chinnor Road and then at the play area. All submitted frames were presented without Metal errors. Travel hitches remain visible even when the average frame rate tracks the display. Use `bash replay.sh 5` for the separate 60 fps offline recording.

#### Cars on residential drives

[drive_cars.py](drive_cars.py) checks the 405 wide approaches already modelled on residential plots. It samples the Environment Agency’s one-metre surface minus terrain along the drive and on both sides. A candidate needs a central rise, lower flanks and lower ends. The fitter also requires at least three individual surface cells 0.6–2.0 m above ground inside the car body and rejects tall first returns that suggest branches above the drive. The 22 accepted positions are illustrative. The survey cannot distinguish all vehicles from garden objects, identify models or establish current occupancy. The fictional cars face the street when the sampled profile falls towards it. All centre lines depend on estimated door positions and drive widths.

The vehicle envelope includes plates and both mirrors. The tightest wall clearance is 1.656 m and the nearest edge of a modelled road or pavement is 0.215 m away. A 94 cm wide passage runs from near the door along one side of each car. The native test checks the player's collision radius at intervals of 8 cm or less on this route. The wheels follow a plane fitted at four points on the 53 mm raised paving. The largest deviation from those four modelled support heights is 5.8 mm. This measures wheel fit inside the game. Absolute terrain accuracy depends on the underlying survey.

The rendered checks project the plate at the road end of each car using the fitted slope and test its colour and contrast. Compare `build/drive-car-160.png`, which shows a rear plate, with the front plate in `build/drive-car-163.png`. Views blocked by a garden hedge or a car parked at the kerb are skipped.

Run the fitter after preparing the OSTN15 grid, survey rasters, homes, street lights, bus stops and garden boundaries. The lighting generator considers the original 160 vehicles. Driveway parking then avoids those lamps. Rebuild all four sets of reflections in order after changing the fleet.

```sh
build/geo/bin/python -B drive_cars.py
for pass in cars water glass homes; do bash build.sh --bake-"$pass"; done
build/Thame.app/Contents/MacOS/Thame --test --render
build/geo/bin/python -B check_drive_cars.py --renders
build/geo/bin/python -B check_cars.py
```

The M4 gamepad replay at 1920 × 1080 cleared Chinnor Road in 12 shots with 100 shield. All 1,434 frames presented at 52.48 fps with six intervals over 25 ms. The first map tour failed the presentation audit. Frame 828 at Upper High Street took 193.60 ms on the GPU and two frames were skipped. A repeat presented all 960 at 51.73 fps with 11 long intervals. The previous 160-car build presented 960 at 51.84 fps with eight long intervals and a maximum GPU time of 93.71 ms. A final run of the 173-car build presented 960 at 52.21 fps with seven long intervals. The occasional preview stall remains unresolved. Recorded scenery residency rose by 14.1 MiB.

## Vegetation and the Cuttle Brook corridor

The [Environment Agency first-return surface](https://environment.data.gov.uk/dataset/df4e3ec3-315e-48aa-aaaf-b5ae74d7b2bb) is a 2022 one-metre composite, © Environment Agency copyright and/or database right 2022. All rights reserved. It is available under the [Open Government Licence](https://www.nationalarchives.gov.uk/doc/open-government-licence/version/3/). The first and last returns often differ where a pulse travels through foliage. The generator looks for local height peaks with neighbouring returns separated by more than a metre, excludes roads, mapped buildings and streams, and fits crown radii to likely vegetation. It keeps 8,466 estimated crowns inside the boundary and 461 in a 16 m scenery strip beyond it. Only 12 tree locations are directly mapped. A crown may include multiple trees or an unmapped structure. Canopy positions are estimates of trunk locations. The foliage uses procedural leaf clusters, distance-dependent geometry and projected shade.

### Directional tree crowns

[The survey generator](survey.py) uses [crowns.py](crowns.py) to estimate the shape of trees at least 6 m tall with an estimated radius of at least 2.2 m. For each of eight sectors clockwise from east, the fitter balances coverage of likely vegetation against spill into gaps, with a penalty for departing from the initial radius. It uses the 65th percentile of the outer sector’s measured heights to estimate the top of a bough. An empty sector defaults to 72% of the peak. The `crowns` array in `survey.json` follows the same order as `trees`. Each populated row holds eight pairs of radial reach in centimetres and height as a percentage of the tree peak. Empty rows use the original small-tree model.

[Foliage.swift](Foliage.swift) places 4,235 of the 4,247 profiles after scene clearance and local overrides. Near and distant meshes share a central crown and eight boughs. Each bough has a tapered stem and two crossing planes of leaves to give it volume from the side. The closest mesh adds smaller sprays. Compare `build/rec-rail.png` with the [council’s Southern Road photograph on page 35](https://www.thametowncouncil.gov.uk/wp-content/uploads/2023/06/Thame-Neighbourhood-Plan-MaSterplanninG-Report-March-2023-PDF.pdf#page=35). The far tree line now varies in width and height, although the game still shows larger gaps below it. The photograph is a visual reference, with no surveyed camera match.

Run `build/geo/bin/python -B check-canopy.py` with the three survey rasters. It compares idealised crown footprints with likely vegetation above 3 m at one-metre intervals inside the playable boundary. Across town, the intersection over union rose from 60.90% for round crowns to 67.67% for directional crowns. The latter covered 72.9% of the likely vegetation samples. The directional fit improved all six 101 m square samples, including Southern Road (77.23% to 85.96%) and Elms Park (71.23% to 82.91%). The town total counts overlapping sample areas once.

These figures measure fit to the same data used to estimate the crowns. They do not measure rendered pixels or validate individual trees. Branch structure, leaf colour, species and clearance below each crown remain estimates. Overlapping crowns can contribute to one another’s size and height. The test includes all fitted survey profiles and woodland clusters before the renderer applies local placement rules.

The static mesh upload increased from 502,494,282 to 539,750,994 bytes. The revised sunlight index has 42,781 draws for 53,918 references in 3,818 occupied squares. Both GPU projections matched the full scan at all 21 test positions. The 1080p M4 tour presented 2,665 frames at 52.67 fps with two intervals over 25 ms. All 127 frames at Southern Road Rec and all 127 in the brook woodland presented at 18.97 ms intervals. The map replay presented all 816 frames at 52.58 fps. A simulated controller cleared Business Park in 20 shots with 60 shield remaining. The combat replay presented 1,481 frames at 52.67 fps with one interval over 25 ms. These timings describe individual runs.

### Leaf detail at Cuttle Brook

The tree, hedge and undergrowth meshes share one 768 × 768 leaf texture. The generator keeps the original fork sequence and builds paired shoots with tapered leaves, a lighter folded face and a fine central vein. The spray is an artistic approximation of broadleaf growth. Individual leaves and twigs have no survey measurements. The bark geometry, tree positions and collision tests are unchanged.

When viewed along a branch, a flat spray used to compress the leaves into a narrow vertical streak. The material now measures distortion from the two screen derivatives of the texture coordinates. For a strongly compressed spray the shader reveals more of the crossing branches underneath. The transition follows patches fixed to each spray and fades out between 10 and 20 metres. The material uses 2× anisotropic filtering. Static sunlight uses the same leaf texture without the view-dependent adjustment. Consequently, a gap seen at a grazing angle can still cast shade. The overlapping surfaces can still be apparent from some angles.

Run `build/Thame.app/Contents/MacOS/Thame --test --render --check-leaves --check-sunlight` and then `build/geo/bin/python -B check_leaves.py` and `build/geo/bin/python -B check_bark.py`. The first image check uses the fork, bank and path cameras, followed by 21 eye-level views 24 mm apart looking up into the same tree. It checks canopy coverage, sky openings, local contrast and changes between frames. The original fork view must match the centre frame exactly. The motion check covers a 48 cm lateral pass at one tree and does not establish temporal stability across town.

In the 85 × 230 pixel patch above the fork, the ratio of horizontal to vertical green-channel differences fell from 3.39 to 1.16. Changing the leaf texture and filtering alone gave 3.48. Thinning by plane angle alone left that value essentially unchanged. With the projection-based adjustment, the ratio stayed between 1.00 and 1.37 over the pass. The green share in the central canopy region changed by less than 0.1 percentage points per step. Across the fork, bank and path images the mean absolute green-channel difference from a 1.35-pixel Gaussian blur rose from 5.39, 4.80 and 4.82 to 6.07, 5.59 and 5.67 respectively. This measures local image detail. Species remain estimates. At the fork, 1,385 of 1,680 sampled upper branch hits were behind green pixels.

The 60-stop M4 tour at 1080p with audio and 2× MSAA presented all 7,615 frames at 52.66 fps. Six intervals exceeded 25 ms, five of them on arrival. Median GPU times for Cuttle Brook, Phoenix Trail and Brook woodland were 9.51, 9.55 and 7.17 ms, respectively. Their previous values were 10.50, 9.18 and 7.43 ms. Median GPU time across the tour changed from 8.37 to 8.42 ms. The previous run switched to direct presentation and the new one stayed on the initial path. Median sampling to presentation increased from 35.89 to 54.86 ms. These two runs do not isolate the effect of the foliage on frame pacing. A separate Lea Park controller simulation cleared ten drones in 19 shots with 60 shield remaining. All 1,791 frames presented at 52.53 fps with six intervals over 25 ms.

### Tree cover and bark

The main trees have tapered trunks with an uneven root flare, continuous shading around the collar and branches that bend towards the fitted crown. The survey constrains the crown envelope. The bark, position of individual roots and bends in the wood are artistic estimates. Smaller decorative trees and leaf sprays remain permeable to shots. Walking still uses a round obstacle at the foot of each solid tree, with 32 cm allowed for the player.

For shots and drone visibility, [Contact.swift](Contact.swift) tests the bark triangles of each registered tree or woody shrub. The spatial index covers the full branch spread. The exact mesh positions are shared between grid cells. A shot through a fork can continue to a target, while a shot above the old 3.8 m trunk limit can strike a branch.

Run the game with `--test --render` from the repository root, then run `build/geo/bin/python -B check_bark.py`. The native test samples one face from both sides of each tree. The image check compares projected first hits with warm pixels in three 1200 × 800 views at Cuttle Brook and near St Mary’s. Distant trees and leaves can change the pixel colour independently of the first solid surface. This checks alignment in the game and cannot establish the real shape of an individual tree.

The native test found 11,324 matching contacts across 5,662 trees and woody shrubs, including 4,118 contacts above 3.8 m. A horizontal chord at 2.1 m and 93% of the former radius cleared 3,586 full-height obstacles. That comparison excludes verge shrubs and the pollard radius. Across the exposed trunk and fork regions, 121 of 126 predicted edges fell within two pixels of a red–green colour transition. The upper fork is a separate check, with green foliage in front of 1,457 of 1,680 hits.

Static mesh upload grew from 820,136,464 to 865,617,010 bytes. The 829,860 bark triangles also use 39,833,280 bytes for CPU positions before array and grid overhead. In 1080p replays of courses 1 and 6 and the map tour, Metal presented all 3,547 frames at 52.16–52.61 fps with 19 intervals over 25 ms. These are individual runs on this Mac.

### Southwest scrub and playing-field sightlines

The two bypass verges omit the 2,506 m southwestern section of the boundary. The outer scenery starts 18 m beyond it. [scrub.py](scrub.py) samples a strip 18 m either side of that section in the Environment Agency one-metre grids used by [fringe.py](fringe.py). It excludes existing crown centres and allows clearance for OpenStreetMap roads, paths, pitches, car parks, streams and OS OpenMap Local buildings. The new [scrub.json](scrub.json) is a derived database under the same ODbL terms as the town data. Regenerate it with `build/geo/bin/python -B scrub.py` after rebuilding the fringe and verges with the local map extract available.

A first return above 0.9 m and nearby gaps greater than 0.55 m between first and last returns suggest vegetation. The fit searches for groups on three scales, choosing a disc 1.5–3.65 m in radius and taking the 83rd percentile height of its supported samples. The result adds 113 clumps inside the boundary and 254 as scenery outside it. Tall clumps on clear ground inside play use branching stems with collision. Lower brush is passable. All clumps contribute to shade and ambient sound. Their shapes and species are estimates. Neither the movement limit nor the route changes.

[check_scrub.py](check_scrub.py) checks one in five grid cells omitted from the new fit. Earlier tree layers used the same survey, so this measures incremental coverage against a laser-derived vegetation estimate. Of 6,566 reserved candidate cells, the original crown discs covered 3,312 and the combined discs covered 4,449. Coverage of other reserved cells rose from 158 to 379. The discs approximate the rendered leaf clusters.

For a visual comparison, run the executable with `--test --render --no-scrub`. Save `build/rugby.png`, `build/scrub-south.png` and `build/scrub-west.png` in a separate directory. Repeat without `--no-scrub`, then pass the directory to `build/geo/bin/python -B check_scrub.py --before`. The checker projects the first returns from 10–350 m into each 1200 × 800 view and compares the top silhouette in 120 strips. The rugby posts remain in the image. Differences include foreground occlusion, the smoothed terrain and survey age.

| Camera | Mean absolute skyline error before | With scrub |
|---|---:|---:|
| Rugby posts | 12.52 px | 11.67 px |
| South across the rugby pitch | 8.83 px | 7.67 px |
| Across the football pitch | 8.50 px | 7.34 px |

With scrub enabled, two live Touchline controller simulations at 1920 × 1080 on the M4 cleared all twelve drones in 26 shots with 100 shield. Before the reflection refresh the game presented all 1,709 frames at 52.28 fps, with six intervals over 25 ms and a 113.84 ms maximum. The 26-site camera tour presented all 3,269 frames at 52.18 fps, with 24 intervals over 25 ms. After rebuilding all four reflection textures the Touchline run presented all 1,705 frames at 52.24 fps. Thirteen intervals exceeded 25 ms and the longest was 56.92 ms. Median sampling to presentation was 36.53 ms on the 52.7 Hz display. These separate runs do not isolate the cost of the new vegetation.

### Scenery beyond the ring road

The walking limit is unchanged. The original ground mesh stopped 39 m past the southernmost playable point, well inside the 370 m fog distance. [fringe.json](fringe.json) extends ground coverage to 3.70 × 2.75 km. It preserves all 69,975 original elevation values, including the shared outer row and column on each side. The three finer terrain patches still override the coarse grid. Six stream reflection heights changed by 9–52 cm where a segment ran beyond the old grid.

[fringe.py](fringe.py) uses the same Environment Agency one-metre composites, OS OpenMap Local SP building outlines and OpenStreetMap-derived roads described above. The wider British National Grid rectangle runs from easting 468750 to 472550 and northing 204400 to 207250. With the survey environment, `build/os.zip` and `thame.osm` in place, run `bash fetch-fringe.sh` to refresh it. The additional downloads are about 144 MiB. For an offline regeneration with these inputs already present, run `build/geo/bin/python -B fringe.py`. Rebuild the reflections in vehicle, water, shop and home order after changing the scenery.

Between 18 and 360 m outside the perimeter the model places 4,640 tree and hedge clusters using local maxima and evidence of separated laser returns. It fits 201 of 400 candidate building outlines to last-return heights. Small footprints, insufficient samples and inconsistent roof heights limit coverage. The roof axis follows the minimum enclosing rectangle. Gables, window spacing, colours and species are estimates. These distant objects have no gameplay contacts. The Wenman Road pass described above adds a field and 39 outlines beyond this set. Other fields and newer buildings remain incomplete.

After a test render, run `build/geo/bin/python -B check_fringe.py` with the wider survey available. It checks the shared grid, clearance to the fog limit and exclusion of the new scenery from play. It also compares elevation angles along 121 outward rays at each of four sites, using the same laser returns as the fit. Rays start 25 m away to omit the foreground verge and end at 350 m. With approximate crown shapes and the fitted roof triangles, mean absolute angular error falls from 2.86° to 0.54° at the northwest bend, 1.37° to 0.22° on Wenman Road, 4.75° to 1.07° on the east side and 0.38° to 0.16° near Oxford Road. The baseline uses bare terrain. This is a geometric consistency check. It cannot verify leaf transparency, fog, individual buildings or seasonal changes.

Inspect `build/fringe-west.png` and `build/fringe-south.png` after a test render. Both camera positions are also included at the end of the live tour. The checker projects the first-return grid into the 1024 × 576 Wenman Road view and compares it with the top of the visible terrain and trees in 128 eight-pixel strips. Against first returns alone, the median error is 3.54 pixels and the 90th percentile is 21.50 pixels. The older data shows open land in 14 strips now covered by a newer OS building. Including the projected roof triangles in those strips gives a 2.86 pixel median and a 17.46 pixel 90th percentile. This second check verifies how the estimated roof is drawn. It does not independently confirm its height. The colour threshold can miss faint trees through fog.

### Western Bypass and ring road verges

The A418 has two continuous white margins over about 1.77 km between the approaches to the Oxford Road and Aylesbury Road roundabouts. The 120 mm paint width, 390 mm inset, line ends and extent of longer grass are estimates. The lines follow the mapped carriageway with up to 17 cm of smoothing at bends. The playable boundary stays on the original centreline.

Compare the following test renders with the two Geograph photographs, both licensed under [CC BY-SA 2.0](https://creativecommons.org/licenses/by-sa/2.0/). The photos are references only and are not bundled with the game.

| Render | Reference | Camera distance from recorded location |
|---|---|---|
| `build/bypass-4097009.png` | [Steve Daniels, The Thame Bypass (A418), 25 May 2014](https://commons.wikimedia.org/wiki/File:The_Thame_Bypass_(A418)_-_geograph.org.uk_-_4097009.jpg) | 3.4 m |
| `build/bypass-3021386.png` | [Peter Whatley, Rush hour on the Thame bypass (A418), 19 June 2012](https://commons.wikimedia.org/wiki/File:Rush_hour_on_the_Thame_bypass_(A418)_-_geograph.org.uk_-_3021386.jpg) | 6.2 m |

Both views face southwest. I moved the cameras into the left lane and fitted lateral position, eye height, pitch, yaw and field of view to the left stripe at 5% image-height intervals starting at 60%. On six intervening rows per image, the median horizontal error was 0.38% of image width in both views. The maximum was 1.30% and 1.66% respectively. This checks a single line using the same photographs as the fit. The verge still looks too short in the distance, the field horizon is sparse and the moving traffic in the older photographs is absent.

[verges.py](verges.py) uses the Environment Agency 2022 one-metre ground and first and last surface composites cited above, plus the OpenStreetMap-derived road geometry. [verges.json](verges.json) stores 1,956 estimated sections of hedgerow and scrub, with 1,021 roots inside the boundary and 935 just outside. The fitter samples both sides of the major roads at 2.2 m intervals and looks for vegetation 6–16 m from the centreline. Returns must exceed ground by 85 cm and have nearby evidence of laser penetration. It rejects overlaps with mapped road and path surfaces, building footprints and parking areas, and skips centres close to existing tree crowns. A section represents a patch of foliage. Individual stems and species are illustrative. Only its central woody stem blocks movement and shots inside play.

Run `build/geo/bin/python -B verges.py` after regenerating the woodland data. After a test render, run `build/geo/bin/python -B check_verges.py` with the survey downloads present. The checker repeats the fit, checks clearance, compares the photographs’ stripe coordinates with the rendered pixels and samples halfway between the original stations. Of 18,180 samples with vegetation evidence, estimated plan coverage rises from 53.3% to 79.2%. For 5,723 samples below 3 m, it rises from 13.4% to 62.5%. Of newly covered samples, 82.2% have vegetation evidence. These figures use simplified crown footprints and share the same one-metre source cells as the fit.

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

### Cuttle Brook entrance maps

Three timber-framed boards face paths at [Spring Path](https://www.openstreetmap.org/node/5592539848), the [Phoenix Trail](https://www.openstreetmap.org/node/5592540370) and the [playing fields](https://www.openstreetmap.org/node/5615082704). To find the last one, start at Explore stop **16 Southern Road Rec**. Follow the path west-southwest for about 65 m, then turn right and continue northwest for 85 m. Look left of the junction for the board. The board is about 131 m west-northwest of the starting point. The [reserve’s directions](https://cuttlebrook.org.uk/how-to-find-us/) and [town council leaflet, page 2](https://www.thametowncouncil.gov.uk/wp-content/uploads/2018/09/Cuttlebrook-Leaflet-2018.pdf#page=2) informed the location names, the wooden frame at the playing fields and the connections between the entrances. The actual dimensions, material at the other two locations, orientation and present condition are unverified. These three mapped boards represent a subset of the [nine reserve entrances](https://www.thametowncouncil.gov.uk/cuttle-brook-nature-reserve/).

[Brook.swift](Brook.swift) generates original north-up maps. The dark paths come from the game road network clipped to the reserve, the stream uses the same fitted bank centres as the Explore map and the orange line follows the Phoenix Trail. A red ring marks the current board. The 1.19 m printed panel and posts 1.36 m apart are estimates. Spring Path’s 1.8 m wide modelled path overlaps the map node, so the frame sits 36 cm farther back. The two other frames use the mapped coordinates rounded to millimetres. Generated undergrowth leaves a gap in front of the Phoenix Trail board. The leaflet artwork is excluded from the build.

```sh
build/Thame.app/Contents/MacOS/Thame --test --render >build/boards.log
build/geo/bin/python -B check_brook_boards.py build/boards.log
```

The Explore simulation walks forward against each frame, then reverses. Impact checks distinguish the timber posts, metal panel and opening below it. The image check projects the three source coordinates into the 1440 × 960 close views. The marker centres were within 0.71 pixels of the projections and the printed 100 m bars measured 81 pixels against 82.2 expected. This verifies the map rendering and source registration, without establishing the accuracy of the real-world survey. An initial render had leaves covering 61% of the sampled lower-right paper patch on the trail board. The cleared version had none. Inspect `build/brook-5592540370.png` and `build/brook-5592540370-plan.png` together.

The signed M4 build at 1920 × 1080 presented all 876 High Street replay frames at 52.70 fps, clearing six drones in six shots. The 19-destination map tour presented all 960 frames at 52.54 fps with three intervals above 25 ms. Neither live test specifically measures the frame cost of approaching a sign.

### Watkins Bridge and moving water

With the app built, run `bash brook.sh` to make `build/Thame-Brook.mp4`. This silent 12-second preview crosses Watkins Bridge, looks down the brook and visits the Phoenix Trail arch and steps. It renders 720 frames offline at 1920 × 1080. The script uses FFmpeg on the shell path or the imageio-ffmpeg installation in the replay environment.

The inner two points of [Watkins Bridge](https://www.openstreetmap.org/way/40467392) set the 10.25 m span. The reserve volunteers’ [view towards Cox’s Wood](https://cuttlebrook.org.uk/wp-content/uploads/photo-gallery/DSC_0006.JPG) and [winter view](https://cuttlebrook.org.uk/wp-content/uploads/photo-gallery/cuttlebrook_0022_comp.JPG) informed the raised timber deck, diagonal bracing, central cross and sign. Compare `build/watkins.png` and `build/watkins-deck.png`. The game uses summer foliage. The photos are reference only. The wood grain follows each member using Rob Tuytel’s [Rough Wood](https://polyhaven.com/a/rough_wood) 2K diffuse scan from Poly Haven, [CC0](https://polyhaven.com/license).

Ground returns near the banks informed the modelled deck ends at 62.90 and 63.06 m above Ordnance Datum. Trees obscure the deck in the surface model. The 19 cm rise above the straight grade, 1.87 m width, nine bays, 76 boards and roughly 1.09 m rail height are estimates. The walking surface follows the camber. Tests cross in both directions and check shots against the rails, braces and gaps.

In Explore choose **04 Cuttle Brook**. Look along the stream from the deck. Over 63.18 m around the bridge the water now follows the depression in the Environment Agency one-metre ground model. [banks.py](banks.py) samples 253 cross-sections along four mapped segments and estimates the centre from the lower ground in each section. Six obstructed sections use interpolation. The largest lateral correction is 3.49 m. The fitted widths range from 2.68 to 5.04 m. A 60 × 80 m half-metre terrain grid joins the coarser landscape at the edges. The estimated summer surface starts at 62.55 m above Ordnance Datum and falls by about 6 cm. It blends back into the ordinary streams at both ends. Sedge clumps and the root positions of two overhanging trees are illustrative.

After downloading the terrain sources, run `build/geo/bin/python banks.py` to regenerate `banks.json`, then `build/geo/bin/python check_banks.py` to compare the triangulated ground with the source at 725 raster pixel centres within 5 m of the fitted channel. Median absolute height error fell from 29 cm to 2 cm. The 95th percentile fell from 64 cm to 24 cm. The largest remaining difference was 50 cm. These are comparisons with the same data used to create the terrain. They cannot establish the true water depth or seasonal shoreline.

[Water.swift](Water.swift) blends two nearby views along each section of [Cuttle Brook](https://www.openstreetmap.org/way/143917471) and the other mapped streams. The atlas holds five 96 × 96 views at each of 539 positions above the water, including five at the reserve pond. Moving ripples change the reflection angle and the amount of reflected light. The renderer measures time from launch so long Mac uptimes retain sub-frame precision. Only static scenery appears in reflections. Estimated reflection distances can make objects slide. The usual 3.8 m strip width, bank edges, water levels and current are approximate. The railway channel has a separate grade and width. Seams can appear at bends and channel joins.

After changing scenery or light, rebuild the vehicle reflections and then run `bash build.sh --bake-water` before rebuilding the two window atlases. Run `build/Thame.app/Contents/MacOS/Thame --test --render` followed by `build/geo/bin/python check_water.py` to check 255 stream segments outside the railway channel, sample both crossings and measure ripple motion against stationary rails and trees. See `build/brook.png` and `build/rail-brook.png`.

Before refining the banks, one 1080p M4 tour presented all 2,017 frames at 52.24 fps with 14 intervals over 25 ms. Peak process footprint was 2.21 GB. A simulated controller run through Museum Run cleared eight drones in 15 shots, retaining 80 shield. It presented all 1,511 frames at 52.57 fps with four intervals over 25 ms. Both runs used the roughly 53 Hz display.

With the fitted channel, a 1080p M4 tour presented 2,023 frames at 52.42 fps. The Cuttle Brook and Phoenix Trail camera turns held 18.97 ms between frames after a 37.95 ms arrival at each site. Seven of the tour’s nine intervals over 25 ms occurred on arrival at a new site. The longest was 75.89 ms on Chinnor Road. Peak footprint was 2.59 GB. Museum Run with simulated controller input presented 1,507 frames at 52.39 fps and cleared eight drones in 15 shots with 80 shield remaining. Eight intervals exceeded 25 ms. Median input sampling to presentation was 55.70 ms on that run.

### Reserve pond and Thame Meadows drainage basins

The [mapped pond](https://www.openstreetmap.org/way/587865754) lies south of [the footpath](https://www.openstreetmap.org/way/587863735) in Cuttle Brook nature reserve. The 2022 Environment Agency ground model gives a median of 62.95 m ODN at least three metres inside the perimeter. The model uses that level with a 6 mm rendering offset, five reflection cameras and a half-metre terrain grid. The [reserve management plan](https://cuttlebrook.org.uk/wp-content/uploads/2024/12/Cuttle-Brook-plan-2020-4-2.pdf) describes the fen feeding the main pond and the clearance of reeds near the dipping platform. The [reserve volunteers](https://cuttlebrook.org.uk/news/) report low water by the pond platform. Water level varies, and the platform’s precise position is unresolved. The model estimates submerged depth, rush density and the transition from wet soil to open water. The still pond has no running-brook audio. Shots throw droplets and leave no scorch mark. The native tests fire 2 cm inside every mapped edge and onto the dry bank outside it. The walking grid blocks all 1,426 interior cells. The 23.5 m straight crossing from the northern path to the opposite bank is blocked, and the tested detour is 34.2 m.

The [western basin](https://www.openstreetmap.org/way/729723939) near Saxon Square and [eastern basin](https://www.openstreetmap.org/way/729723943) near Weavers Branch use one-metre terrain. Both are walkable grass in the game. This is a dry-weather interpretation. I checked six western and seven eastern interior pixel centres on each of eight dates between November 2024 and September 2025. None of the 104 observations had a positive green versus near-infrared water index or the Sentinel scene class for open water. The 10 m pixels and 20 m scene classes can miss narrow channels, shallow puddles, water under vegetation and flooding between acquisitions.

Contains modified Copernicus Sentinel data (2024–2025) accessed through the [Sentinel-2 cloud-optimised GeoTIFF collection](https://registry.opendata.aws/sentinel-2-l2a-cogs/). [check_basins.py](check_basins.py) lists the exact scenes, reads small raster windows over the network and reports vegetation and water indices. The game ships no satellite imagery. [wetlands.json](wetlands.json) includes a derived database © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright), ODbL 1.0, and Environment Agency elevation data under the Open Government Licence.

Rebuild with the local map extract, ground raster and OSTN15 registration grid. Run the satellite audit separately with `build/geo/bin/python -B check_basins.py`.

```sh
build/geo/bin/python -B wetlands.py
bash build.sh --bake-all
build/geo/bin/python -B check_wetlands.py
build/Thame.app/Contents/MacOS/Thame --look pond-n:-368,168.56,-367,181,1.67,-0.16,60 basin-w:-892,-302,-906,-328,1.67,-0.16,58 basin-e:-846,-272,-844,-304,1.67,-0.18,61
```

At 839 raster centres around the pond outside the shaped bank, median absolute elevation error fell from 10.7 cm to 0.4 cm. Across 9,571 centres around the basins it fell from 15.8 cm to 0.7 cm. These figures measure reproduction of the source raster. They exclude the blended seams and cannot establish the survey’s absolute accuracy.

### Thame Park Road over the Phoenix Trail

From **17 Chinnor Bridge** in Explore, continue west on the Phoenix Trail for about 420 m to pass under Thame Park Road. The [footpath](https://www.openstreetmap.org/way/105280854) joins on the left just before the bridge. To cross above the trail, follow Thame Park Road south from the High Street end of town. The deck carries the road and two pavements. The parapets stop movement and shots, and firing upwards from underneath hits the vault.

The [bridge endpoints](https://www.openstreetmap.org/way/105280857) and [trail centreline](https://www.openstreetmap.org/way/40467390) set the axes in [Chinnor.swift](Chinnor.swift). At their intersection the old ground mesh was at 75.01 m ODN. The new trail bed is at 72.19 m, with 40 mm of paving. The road surface is at 78.52 m, compared with a median of 78.51 m across 39 surface returns. Over 38 m of trail the median absolute difference between the bed and the ground survey is 4 mm and the largest is 5 cm. These are checks against the source grids. They do not measure real-world survey accuracy.

[Roger Templeman’s Geograph record of the western parapet](https://www.geograph.org.uk/photo/3691297) identifies brickwork and double yellow lines in October 2013. No photograph is bundled. The arch profile, masonry details, exact extent of paint, vegetation and 77.49 m crown height are estimates based on the cutting, nearby railway architecture and space below the deck. The airborne survey does not show the soffit.

Regenerate the half-metre terrain inset with `build/geo/bin/python -B parkroad.py`. After running the game with `--test --render`, use `build/geo/bin/python -B check_parkroad.py` to check the source ways, terrain seams, levels and west arch silhouette. Inspect `build/parkroad-west.png`, `build/parkroad-east.png`, `build/parkroad-arch.png`, `build/parkroad-path.png` and `build/parkroad-deck.png` for the two approaches, lining, footpath junction and road. The movement replay covers both directions on each pavement, the carriageway, three tracks beneath the arch and the footpath junction.

### Chinnor Road bridge and Phoenix Court steps

In Explore, select **17 Chinnor Bridge** on the map for the west approach along the trail. For the upper route, follow Chinnor Road southeast to Phoenix Court. The pavement on the left leads to the steps. At the bottom turn right onto the Phoenix Trail to go under the road. Staying on Chinnor Road instead takes you over the trail to Garden City. The Phoenix Trail map stop is at the other crossing, near Cuttle Brook.

[Thame Town Council’s historic walk, stops 14–16](https://www.thametowncouncil.gov.uk/visit-thame/town-trails/historic-walking-trail-3-part-1/) confirms the route. Compare its [bridge photograph](https://www.thametowncouncil.gov.uk/wp-content/uploads/2018/07/Bridge-Phoenix-e1615983008168.jpg) with `build/chinnor-east.png` and `build/chinnor-west.png`. The shape of the arch, brick ring, parapet courses, dark lining and bank planting use the photo as a visual reference. The photos are not bundled. The views differ in position, season and lighting.

[Chinnor.swift](Chinnor.swift) locates the crossing at the intersection of the [B4445 bridge](https://www.openstreetmap.org/way/105280331) and the [disused railway alignment](https://www.openstreetmap.org/way/40467390). The two paths cross at an angle. A player enters the upper level from either end of the road. The lower route stays beneath the arch, including when aiming overhead. The parapets, arch lining, stair treads and rails participate in shot tests. The camera follows a continuous grade over the treads. The two flights, 34 steps, thicknesses, finishes, 9.88 m opening along the road and 78.48 m crown elevation are estimates. Lidar cannot measure the underside from above.

Run `build/geo/bin/python -B chinnor.py` after regenerating the survey to rebuild `chinnor.json`. The 70 × 60 m patch samples the one-metre ground grid at 0.5 m intervals, opens the cutting, beds the two flights and matches the coarse terrain along the edges. After `--test --render`, run `build/geo/bin/python -B check_chinnor.py` to check the joins, source ways, height fit and the visible edge of the arch. The earlier single surface crossed at 74.76 m above Ordnance Datum. The trail bed now crosses at 73.22 m with a 40 mm paved layer. The carriageway is at 79.51 m. The median of all 39 road surface samples is 79.59 m. The 22 returns in the 79.0–79.8 m band have a median of 79.53 m. The band reduces the influence of tall returns such as vehicles. Along 38 m of trail the median absolute difference between bed and terrain returns is 5 cm. These comparisons use the same survey as the model.

The runtime checks walk both directions along the carriageway, each pavement, three lines under the arch, and the full stepped connection. They test overhead clearance, road impacts, parapet contact and the height of every tread. The image check projects 31 points along the west arch and looks for a transition from the brickwork to the darker lining. The views in `build/chinnor-deck.png`, `build/chinnor-arch.png`, `build/chinnor-up.png` and `build/chinnor-down.png` show the two levels and the bend in the stairs.

On this Mac the 1080p map replay presented 864 frames at 52.64 fps. All 17 confirmations took one display interval, and the bridge preview had a 0.981 correlation with the arrival view. The camera tour presented 3,048 frames across 24 locations at 52.70 fps without an interval over 25 ms. All 127 frames at the bridge, including arrival, took 18.97 ms each. The separate Chinnor Road controller replay cleared eight drones in 12 shots at 52.67 fps with one interval over 25 ms. These timings reflect a roughly 53 Hz display.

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

### Wind at Pearce Gardens and the Swan

Look up at the flagpole by the memorial or at the shorter angled pole over Swan Walk. Run `bash brook.sh --wind` after building to make `build/Thame-Wind.mp4`, an eight-second, 1080p60 close-up of both flags using the game renderer. Without the option, `bash brook.sh` still renders the reserve.

[WindFlags.swift](WindFlags.swift) fixes the full hoist to each pole and integrates 64 equal-length segments along the centre of the fabric. A travelling wave changes their direction. A slower gust alters the sag and a small twist rotates the cross sections towards the free edge. Both use the same local game clock, with a different phase at each site. This is a prescribed wind animation. The direction, strength, cloth dimensions and stiffness are estimates. The fabric does not interact with projectiles or simulate tearing.

The visible fabric and its light-space silhouette read the same positions and triangle indices. A 256 × 256 height map covers four metres around the active flag, independently of the moving drone shadow. The sites are far enough apart for only one to be within the 84 m update radius. Leaving both areas clears the texture once. The fabric disappears beyond 78 m and reflections capture its initial pose.

Run `--test --render` and `build/geo/bin/python -B check_wind.py`. Each site has 241 sampled poses over ten seconds and 25 Metal shadow readbacks. Checks cover both ties, the centre and outer edge lengths, surface normals, changing shadow coverage and clearance at the edges of the shadow map. The two sets of `build/wind-*.png` show the same camera at four times and a return to the initial pose. Maximum measured edge strain was 4.08% at the Swan and 3.96% in the garden. The free corners moved up to 22.3 cm and 17.3 cm from their initial positions, respectively. The halyard lies on the northwest side of the garden mast, so the fabric now extends towards the memorial in the road view.

The 1080p M4 map tour presented 912 frames at 52.70 fps including visits to both locations. No interval exceeded 25 ms. The Business Park controller replay presented 1,481 frames at 52.67 fps with one interval over 25 ms. That replay exercises combat away from both flags.

### Checking for omissions across town

After a native test, run `build/geo/bin/python -B audit_footprints.py` with the survey downloads present. The audit compares 2,429 OS OpenMap Local SP outlines of at least 20 m² inside the boundary with 2,754 game outlines from the two main data files, The Crescent, Park Street, the Old Union, the entrance lodges, the Priest End court, Seymour Court, East Street, Gas Alley, the Cross Keys, Park Court, Westgate Court, Corbetts Way, Wellington Street, the Old Grain Store, the Michaelis Road terrace, two pairs on Moat’s Crescent, the Hazelton Close cottages and neighbouring houses, Mercian Road, the southern bend of Cromwell Avenue, Sharman Beer Court, the outbuilding near The Poplars, the two rows behind Swan Walk, Oxford House and both blocks by Summerbee Court. It allows 1.5 m for registration and eaves. It writes the resulting 361 separate areas of at least 50 m² to `build/footprint-review.csv`, including OS identifiers, approximate nearest street and the distribution of surface heights above ground. Elevations come from the EA composites. The source list includes the Open Government Licence credits.

These areas need review. Some are open space enclosed by a generalised outline. The footprint files also omit some procedural infill and projecting features. Near Welply Way the largest candidate has almost no height in the older survey, so newer imagery is needed. No remaining area covers over 80% of its OS outline while also having a 15th percentile surface height of at least 2.2 m. This filter can include dense tree crowns and miss buildings around open courtyards. The large outline near Clarendon Drive has a median height of 4.69 m but a 15th percentile of only 7 cm. On the Park Street feature below, the largest remaining area outside the tolerance is 138 m² with a median height of 1.79 m.

### Between Summerbee Court and Pearce Court

In Explore, follow Windmill Road south from the Elms Road junction and turn into Summerbee Court. The long red brick elevation is on the south side. Walk between the buildings to the east to find the low buff brick gable, timber chairs and washing lines. The road label follows the map spelling. [Thame and District Housing Association](https://www.tdha.co.uk/our-housing) calls its scheme Summersbee Court and identifies Pearce Court on the same site.

[Summersbee.swift](Summersbee.swift) uses the north wall of OS OpenMap Local SP feature `2C0A7035-CBF4-4A14-A235-23AB55E42679` as its axis. The OS polygon includes an inner ring. The game preserves a 310 m² open garden within the wings. The inner garden is enclosed and the doors are fixed. The seating area in the **east** garden is accessible from outside. Nine intersecting gabled roofs follow the Environment Agency surface model, including the two offsets towards the east and the drop to one storey at the end. See the OS and EA credits above.

The housing association’s garden photograph guided the red brick, soldier courses, white casements and dark downpipes. The garden views in [Tim Russ’s Summersbee Court listing](https://timruss.co.uk/property/windmill-road-summersbee-court-ox9-2/) guided the buff brick return, low gable, double doors, trellises, flagstones, table, chairs, bollards and airers. The source photographs remain external. The division between the two schemes, hidden elevations, entrance positions, planting and furniture dimensions are estimates.

Run `build/geo/bin/python -B check_summersbee.py` after `--test --render` with OS and EA data available. The model covers 774 m², including 731 m² of the 838 m² OS outline. The largest differences are at the corners, the interior offsets and the southern return. The audit checks the projection of all 36 roof triangles and takes the upper slope where ranges cross. At 613 cell centres at least 65 cm inside the walls, the median absolute height difference is 0.18 m and the 90th percentile is 0.80 m. The closest wall is 0.91 m from mapped pavement and 2.51 m from carriageway. The native tests check 126 pavement positions, all nine ridges and twelve glass contacts.

Compare `build/summer-photo.png` with the Tim Russ garden photograph showing the two gables. I fitted an approximate viewpoint and vertical field of view to the 1,024 × 681 photograph. Eight corresponding corners and other landmarks differ by 2–14 pixels. A separate skyline check locates the two apexes in the rendered image, 6.3 and 3.0 reference pixels from the photograph. This measures the fit from one angle. The sun direction, fence length and garden furniture differ, and the rear block has simpler windows and roof details. The other views are `summer-front.png`, `summer-east.png`, `summer-garden.png` and `summer-roofs.png` in `build`. The garden view looks inside the enclosed block.

The 39.4 m approach from Summerbee Court to the east terrace stays 2.49 m or more from surveyed stems and wall polygons. The game checks 48 positions along the stone path, the fence, timber tabletop and metal bollard. The earlier 30-stop M4 tour at 1920 × 1080 presented all 3,760 frames at 52.01 fps. It recorded 41 intervals over 25 ms and a maximum of 75.89 ms. Arrival at Summerbee Court took 37.95 ms. The 126-frame turn ran at 52.70 fps with no interval over 18.97 ms.

### Summersbee Court on Windmill Road

From Windmill Road, turn west into Summerbee Court. The first block on the left has buff brick walls and a dark band of brick between the floors. Walk to its far end and face east to see the porch under the stepped gable. The path beside the porch leads south to the shared garden.

[Windmill.swift](Windmill.swift) replaces the flat roof and eight-sided outline of survey building `9000001274` at load time. The baseline stays in `survey.json` and `roofs.json` to allow a direct comparison. The replacement uses the OS OpenMap Local SP feature `FEEB0FC5-0C73-4980-B0F2-473F097114FD` and the Environment Agency surface model in the same coordinate system as the western court. See the OS and EA credits above. Six sections cover the entrance range, long roadside wing, shallow northern roof, hipped garden projection, lower link and projecting stair.

The entrance and reverse garden views in [Tim Russ’s listing](https://timruss.co.uk/property/windmill-road-summersbee-court-ox9-2/) guided the gable steps, timber porch, white casements, brick band, chimneys, downpipes, stair enclosure and garden doors. Compare the renders `build/windmill-front.png` and `build/windmill-garden.png` with these photographs. The other views are `build/windmill-road.png` and `build/windmill-aerial.png`. The two sides facing the streets have less photographic coverage. Their window positions, the shallow roof above the north end, planting and minor details are estimates. The doors are fixed. No source photographs ship with the game.

After `--test --render`, run `build/geo/bin/python -B check_windmill.py` with the survey downloads present. The overlap with the 730 m² OS outline increases from 648 to 683 m². The area covered by just one of the two outlines falls from 164 to 90 m². The audit projects the native triangles into the EA grid and uses the highest surface at each crossing. Across 537 cells at least 65 cm inside both footprints, mean absolute height error falls from 0.50 to 0.19 m. Across the new roof alone the median error is 0.15 m and the 90th percentile is 0.42 m.

The closest wall is 45 cm from the pavement and 2.05 m from the carriageway. The native tests check 211 positions along 42 m of pavement and 51 positions towards the entrance. They check glass on both floors of seven bays and the two porch posts. The roof comparison excludes thin trim, the porch canopy and chimneys.

I fitted the reverse garden camera using both ends of the terrace and the roofs behind it. The five projected corners on the garden return and stair are 7–23 pixels from the reference at 1,024 × 681. The check also finds the vertical corner above the bench in the rendered image. It lands at horizontal pixel 348 against 345 in the photograph, after scaling to the same width. This tests that specific viewpoint. The rear stair and the size and position of the washing lines remain visibly different.

The M4 tour at 1920 × 1080 presented all 3,920 frames over 31 stops at 52.46 fps. Eighteen intervals exceeded 25 ms and the longest took 37.95 ms. Windmill Road presented 127 frames at 52.70 fps. Entry and the longest turning interval both took 18.97 ms.

### Oxford House at Fish Ponds Lane

From **02 St Mary’s Church** in Explore, follow Priest End southwest past Michaelis Road. Look to the right as Fish Ponds Lane joins from the left. The two brick stair towers have tall bronze-framed windows beneath shallow stone arches. Take the opening in the low boundary wall into the court for a close view of the western stair. The game models the exterior only.

[Oxford.swift](Oxford.swift) registers the office to the 33.98 m edge of OS OpenMap Local SP feature `4B2537A2-0B8F-44EC-BADE-29EF6BDC6029`. The Environment Agency surface model separates the long hips, two projections facing the road, the lower link across the court and the return behind it. The ground falls towards the drive. The model uses a common floor datum for the connected building and steps the paving and wall along the ground. See the OS and EA credits above.

The two exterior views in [Fields Commercial’s Suite 3 listing](https://m.search-prop.com/suite-3-oxford-house-thame) guided the massing, red tiled slopes, dormers, skylights, green fascias, stone lintels, brick piers and landscaping. The [suite plan](https://s3-eu-west-1.amazonaws.com/agents-society-assets-files/5c956eff2c5de4a06655367bb337df97-suite-3-oxford-house-floor-plan.pdf) provides context for the stepped outline. It covers part of one floor. No listing images or plans are included in the game. Rear window spacing, planting, stair details and wall heights are estimates. The 933 m² model overlaps 866 m² of the 1,027 m² generalised outline. The largest differences are around the entrance court and the ends of the wings.

Run `build/geo/bin/python -B check_oxford.py` after the native `--test --render` run with the OS archive, OSTN15 grid and EA rasters present. It checks the footprint and every projected roof triangle for gaps or overlaps. It compares elevations at EA cell centres at least 65 cm inside the walls, excluding dormers and tile lips from the structural mesh. Compare `build/oxford-photo.png` with the aerial listing photograph. The lens, position and pitch were fitted using the building itself, so the photograph checks projected proportions and gives no independent measurement of geographic accuracy. Other views include `build/oxford-street.png`, `build/oxford-court.png`, `build/oxford-door.png`, `build/oxford-roofs.png` and `build/oxford-nadir.png`.

The native mesh differs from the EA surface by a median of 0.22 m across 804 samples. The 90th percentile is 0.69 m. Six projected corners at the towers and central eaves differ from the scaled photograph by 3.5–11.6 pixels in a 1,100 × 733 frame. The closest wall is 0.85 m clear of the service road. The frontages and dormers add 22 reflection captures with three viewing directions each. Blue-grey panes behind the reflected glass preserve the window pattern past the 100 m cut-off. The street, court and doorway tests also check the amount of visible brickwork in the centre of each image to catch cameras obstructed by foliage.

The 56 m pavement test follows the surveyed footway past the Cuttle Brook flag. The route passes 61 cm from the post centre. The native tests check 494 player positions along the pavement and through the two gates, six stair glazing contacts, four ridge junctions, the low wall and two entrance bollards. Oxford House and the Old Union use the same path triangles for rendering, stone footsteps and impact sounds. The tests cover the four Old Union approaches too.

The 29-stop M4 tour at 1920 × 1080 presented 3,649 frames at 52.27 fps. The Oxford House turn presented 127 frames at 52.70 fps, with a longest interval of 18.97 ms. Across the town, 22 intervals exceeded 25 ms and 15 of those coincided with sunlight updates. The worst interval was 94.87 ms. The simulated controller replay cleared 13 Crescent Circuit drones in 28 shots with full shields, presenting 2,825 frames at 52.46 fps. Its 12 intervals over 25 ms included one shot frame. Median input sample to presentation time was 55.52 ms, compared with 36.52 ms on the previous build. This measures software timing under the current display conditions. A repeatable cause for the extra display interval has yet to be established.

### Old Union and Michaelis Road

In Explore, start at **02 St Mary’s Church**. Follow Priest End southwest towards Oxford Road. Turn right into Michaelis Road and look northwest along the short approach. The white door between two tall windows is at approximately 51.75010° N, 0.98520° W. The crossing path behind the building connects College Close to Old Union Way.

[Thame Town Council’s walking trail](https://www.thametowncouncil.gov.uk/visit-thame/town-trails/historic-walking-trail-2-part-1/historic-walking-trail-2-part-2/) identifies the former workhouse and Rycotewood College site. Peter Higginbotham’s [Thame history, 1898 plan and photographs](https://workhouses.org.uk/Thame/) informed the octagonal hub, transverse wings, taller end ranges and roof lantern. [Philip Halling’s 8 August 2026 view from Michaelis Road](https://commons.wikimedia.org/wiki/File:Former_Thame_Union_Workhouse_-_geograph.org.uk_-_8386010.jpg) on Geograph ([CC BY-SA 2.0](https://creativecommons.org/licenses/by-sa/2.0/)) guided the present entrance, canopy, cornice, windows, hedges and verge posts. The historic chimney is absent from that view. No reference photograph or scanned plan is packaged with the game.

[College.swift](College.swift) uses the long edge of OS OpenMap Local SP feature `075E933E-8487-4CB1-8A6D-71440021F63D` and the Environment Agency one-metre surfaces credited above. The OS polygon covers 1,529 m² and includes part of a path. Sixteen separate roof meshes cover 1,308 m², of which 1,243 m² overlaps that outline. The footprint includes the separate range towards Old Union Way. The low roofs, rear elevations, window counts, lantern dimensions, planting and courtyard paving are estimates. Exterior walls stop the player. There are no playable interiors here.

Run `build/geo/bin/python -B check_college.py` after the native `--test --render` run, with the OS archive, OSTN15 grid and EA survey rasters present. It measures the wall clearance from rendered street triangles, checks the boundary and compares the exported roof triangles with EA surface cells at least 70 cm inside each roof plan. The test excludes small raised details such as the lantern from the base mesh. It also checks the contrast between the door and both sashes in two projected views. The native tests check roof contacts, the glass and timber, verge posts and 603 positions on the Michaelis Road approach and the crossing path.

The game mesh and EA surface differ by a median of 0.18 m across 899 samples. The 90th percentile is 0.58 m. The range beside Old Union Way has the least certain end block, with a median difference of 0.82 m. The closest new wall is 0.39 m beyond a pavement edge and 2.00 m beyond the roadway. The window atlas adds 38 captures in three directions each.

Compare `build/union-photo.png` with Halling’s view. The window centres span 15.2% of the rendered frame width and approximately 14.8% of the photograph. The height from the threshold to the central roof, divided by that spacing, is 0.99 in the render and about 1.07 in the photograph. The approach camera and lens are estimates chosen to match this view. The tree silhouettes, pavement, parked cars, lamp and signs still differ. The other views are `build/union-door.png`, `build/union-court.png`, `build/union-west.png`, `build/union-roofs.png` and `build/union-nadir.png`.

On the M4 at 1920 × 1080 the 28-stop tour presented 3,505 frames at 51.95 fps. The Old Union turn presented 125 frames at 52.28 fps with a 37.95 ms entry. Across the tour, 42 intervals exceeded 25 ms, including 23 when the sunlight maps were redrawn. The slowest interval was 75.89 ms. The simulated controller replay cleared all 13 Crescent Circuit drones in 28 shots and presented 2,791 frames at 52.46 fps with 11 intervals over 25 ms. Neither run lost a submitted frame or reported a Metal error.

### Michaelis Road lodges and the Priest End courtyard

From Priest End, look up Michaelis Road between the two octagonal lodges. Walk through and turn around to see the blue doors. Compare `build/lodge-pair.png` and `build/lodge-photo.png` with the 1898 plan and the photograph of the gatehouse from the northwest in [Peter Higginbotham’s history of Thame Union](https://workhouses.org.uk/Thame/). The photograph dates from 2000. It served as a visual reference only.

The [left lodge](https://historicengland.org.uk/listing/the-list/list-entry/1180932) and [right lodge](https://historicengland.org.uk/listing/the-list/list-entry/1047944) are absent from the generalised OS outlines used here. Historic England describes their octagonal plans, brickwork above rubble plinths, eight-pane sashes and lead ridges. [Lodges.swift](Lodges.swift) places the two centres 1.73 m and 0.34 m from the respective listing references, at small peaks in the EA surface model. Tree cover limits the precision of the roof heights. The 3.22 m width across opposite walls, door and window sizes, paint and finials are estimates. The game uses a regular stone texture on the plinths. The visible blue door occupies 49% of the threshold-to-finial height in the comparison render and about 42% in the historic photograph. The camera distance and lens in the photograph are unknown. The short brick pier beside the door and the precise background vegetation remain unmodelled. The pavement mesh extends beneath both foundations, with 0.88 m and 1.13 m between the walls and the road surface. The two footways and drive are traversable.

Continue northeast along Priest End to the opening between the taller gables. The separate OS OpenMap Local SP outline `1869164B-7971-487D-93AD-0A9B6B2D1061` covers 801 m². The six sections in `build/priest-roofs.png` follow the EA ridges and leave the centre open. They cover 651 m², including 592 m² inside the OS outline. The largest connected area left uncovered after the audit’s 1.5 m allowance is 39 m². Window layouts, doors, brick colours, garden surfaces and paths are inferred. The lodge photograph does not establish those details.

Run `build/geo/bin/python -B check_lodges.py` after the native `--test --render` pass with the same survey files as the Old Union check. Across 478 one-metre cells at least 0.65 m inside the six sections, the median absolute roof difference is 0.12 m and the 90th percentile is 0.74 m. The low connecting range and the southern tall gable each have a median difference of 0.49 m. The native tests check 649 points on the drive, footways and court route, all eight roof centres and the material hit on each lodge door and sash.

On the M4 at 1920 × 1080 with 2× MSAA and audio, all 4,191 frames of the 33-stop tour were presented at 52.69 fps. Both new stops presented 127 frames each at 52.70 fps. One arrival elsewhere took 37.95 ms, the only interval over 25 ms. Median input sampling to presentation was 54.79 ms. This automated pass had no controller attached.

### East Street, Gas Alley and the Cross Keys

From the Upper High Street roundabout take East Street, keeping the white gable of [the Cross Keys](https://www.crosskeysthame.co.uk/) on your right. The terrace on the left ends just before the mouth of Gas Alley. Follow the path towards Wellington Street and look left for the black enamel plaque and blue garage door. The [town council trail](https://www.thametowncouncil.gov.uk/visit-thame/town-trails/historic-walking-trail-3-part-1/) puts Gas Alley at stop 6. Its description of Tythrop Terrace at stop 9 refers to a different row farther along East Street.

[GasAlley.swift](GasAlley.swift) uses the rear baseline of OS OpenMap Local SP feature `34A647D9-03AD-4C32-844F-163F0DB0A8E9`. Its 782 m² outline covers gardens as well as roofs. The EA surface profiles distinguish the main slate ridge, a higher pair at the end, six rear returns, a house facing south and the slope over the garage. OS Open UPRN point spacing supports ten bays on the long ridge, two on the raised section and one house beside the garage. No property numbers are used. The rendering omits one tree candidate on the long ridge. Doors, opening sizes, brick colours, back garden boundaries and the placement of chimney pots remain estimates.

The [council’s photograph](https://www.thametowncouncil.gov.uk/wp-content/uploads/2018/07/Gas-Alley-e1530786055908.jpg) shows the street plate, rounded coping, trellis, climbing plants, garage panels and opposite brick wall. Compare the 720 × 960 render in `build/gas-photo.png`. Both sides of the lane use the fitted centreline of [OSM way 98157797](https://www.openstreetmap.org/way/98157797). The wall lengths and heights beyond the pictured section are estimates. The native tests run the full alley in both directions on the centre and two offset tracks. They also sample 1,306 positions on the short approaches and test hits on the walls, openings and roofs.

[CrossKeys.swift](CrossKeys.swift) replaces the single roof over [OSM way 164246168](https://www.openstreetmap.org/way/164246168) with five sections. The white gable faces the roundabout and the lower wing follows East Street. A long ridge follows Park Street behind the pub, with seven adjoining bays estimated from OS Open UPRN points. Compare `build/keys-photo.png` with the [front view on Bob Denton’s East Street page](https://bobdenton.com/thame/east-street/) and `build/keys-junction.png` with [Bill Boaden’s wider junction view on Geograph](https://www.geograph.org.uk/photo/1740136) (CC BY-SA 2.0). Both photographs informed the proportions of the gable, attic window, lettering, keys, flowers and black trim. All cited photographs served as references only. The game uses original geometry and lettering. It does not reproduce the photographed traffic or establish the present signs and planting.

Run `build/geo/bin/python -B check_gas_alley.py` and `build/geo/bin/python -B check_cross_keys.py` after the native `--test --render` pass. The scripts use the survey downloads and `build/thame-points.csv`. Roof statistics measure the fit to the same EA surface used for modelling. They exclude the outer 0.65 m of the combined structural footprint. Chimney pots, gutters and dormer details are excluded from the prediction.

The ten northern sections cover 586 m², including 581 m² inside the original OS outline. The largest connected area left uncovered after the audit’s 1.5 m allowance is 10 m². Across 462 EA samples the median absolute roof difference is 0.05 m and the 90th percentile is 0.39 m. The well-defined long ridge dominates those statistics. The small returns have only four to twenty samples each. The garage and plaque centres in the rendered image differ from the council photo by 14 and 20 pixels, respectively. Foliage, coping weathering and shadow coverage differ more visibly.

On the opposite corner, 124 cells are at least 0.65 m inside both the original and revised roof areas. The median absolute height difference there fell from 0.75 m to 0.13 m, and the 90th percentile from 1.76 m to 0.48 m. Across all 261 new samples the figures are 0.21 m and 0.62 m. Shifting the gable to the survey ridge clears the mapped pavement by 0.57 m. The old footprint touched it. The game checks 502 walking positions along both sides of the corner, plus the apron, openings and roof heights.

At the 480 × 360 scale of the front photograph, the intersection of the rendered gable slopes differs by 8.76 pixels and the centre of the dark doorway by 11.67 pixels. Camera pose and field of view are estimates. Upper window sizes, the splayed corner paving, brackets, side entrances and rear elevations have less evidence than the front gable.

On the M4 at 1920 × 1080 with 2× MSAA and audio, the 38-stop tour presented all 4,824 frames at 52.68 fps. East Street, Gas Alley and Cross Keys each presented 127 frames at 52.70 fps. Two intervals elsewhere exceeded 25 ms, with a maximum of 37.95 ms. Median sampling to presentation was 54.81 ms. The automated test ran without a physical controller.

### Park Street and Park Court

Follow Park Street southeast from the Cross Keys, keeping the pub on the left. About 95 metres from the pub, turn left through the signed passage. Compare `build/court-street.png`, `build/parkcourt-west.png`, `build/drive-40409829.png`, `build/park-garden.png` and `build/court-aerial.png`. Both sides of the street are now modelled on this stretch.

[ParkCourt.swift](ParkCourt.swift) follows the long edge of OS OpenMap Local SP feature D692D835-DFF6-4530-B8BC-0AE525C91A20. Eleven street ranges and five rear additions cover 903 m², including 515 m² of that 647 m² outline. The row continues northwest beyond the outline towards the pub. EA surface returns guide the breaks between roof heights and the offset of each frontage. The roof crosses [OSM way 40409829](https://www.openstreetmap.org/way/40409829). The way has no covered tag. The passage is an inference from the continuous elevated surface and the drive, with an estimated 3.5 m opening. The sign, clear height, street windows, brick colours and door positions are illustrative. In-game travel implies no right of access.

The courtyard model replaces one generalised building with six pieces. The [Park Court listing](https://www.rightmove.co.uk/properties/164186612) shows the central brick bay, two different dormer widths, a lower wing on the left, a recessed wing and a projecting entrance. The garden views informed the planting and brick-edged circular lawn. The lawn’s position, the layout behind the front wing and the connection between the drive and the entrance are estimates. The reference photographs are not distributed.

After `--test --render`, run `build/geo/bin/python -B check_park_court.py` with OS and EA downloads present. It measures the exported roof triangles against the one-metre surface grid at least 65 cm inside each joined footprint. These comparisons use the same source data as the reconstruction. Native tests traverse the passage, check headroom and both side walls, check three courtyard openings, and sample 891 positions along the pavement.

Across all 944 samples the median absolute height difference is 0.38 m and the 90th percentile is 0.91 m. At the 198 locations shared by the old and new courtyard buildings the mean absolute difference falls from 0.97 m to 0.55 m. The canopy has only one sample inside the inset. The survey cannot resolve the dormer trim. The 28.45 m² passage leaves less than 0.005 m² of overlap between the modelled walls and the rounded road mesh. There is no overlap with the mapped pavement.

In a 690 × 463 version of the [front photograph](https://media.rightmove.co.uk/property-photo/cd24324b7/164186612/cd24324b7ca2fa65795f30c891bd61bf.jpeg), the two main ground-floor window centres and entrance are at columns 171, 310 and 424. Their rendered positions differ by 1.5, 1 and 8.25 pixels. The first four dormer peaks are within 5.5 pixels horizontally, but sit 31.5, 14.5, 14.5 and 12.5 pixels lower in the render. The fitted view uses an estimated camera pose. Vertical differences can come from camera perspective as well as building heights. This comparison checks the same photograph used to model the elevation.

The 40-stop tour on the M4 at 1920 × 1080 with 2× MSAA and audio presented all 5,079 frames at 52.69 fps, with no Metal errors. One interval exceeded 25 ms, reaching 37.95 ms. Each new stop presented 127 frames at 52.70 fps with a longest interval of 18.97 ms. Across the tour, median GPU time was 8.47 ms and median sampling to presentation was 54.81 ms. The automated test used no physical controller. The approximately 53 Hz display limits the result.


### Westgate Court on Croft Road

From Chinnor Road turn into Croft Road. Look left after about 62 metres, before Croft Close. A white upper storey spans the drive beside a brick gable with iron railings. Walk through to see the garages. Compare `build/westgate-photo.png`, `build/drive-1062618090.png`, `build/westgate-yard.png`, `build/westgate-garages.png` and `build/westgate-aerial.png`.

[Westgate.swift](Westgate.swift) uses the street edge of OS OpenMap Local SP feature 4A1BC3B6-C8C4-4BCC-BAA2-C7F8CDFB7CD0 and the service road tagged as a [building passage](https://www.openstreetmap.org/way/1062618090). The roadway continues under the roof between separate solid walls. The estimated clear width is 4.44 m over a 3.5 m road. The low curved garden walls block movement and shots. The drive is private in real life.

The [Hamnett Hayward listing](https://www.hamnetthayward.co.uk/properties-for-sale/property/1517-croft-road-thame) provided a [full frontage](https://cdns3.estateweb.com/assets/9795/of/4/pro/34931696/23.jpg), a [nearer view of the gable](https://cdns3.estateweb.com/assets/9795/of/4/pro/34931696/1.jpg) and a [garage photograph](https://cdns3.estateweb.com/assets/9795/of/4/pro/34931696/24.jpg). The two garage roof strips follow the EA surface returns. Their total of eleven doors, the rear window pattern, the paving, the planting and the passage details are estimates. The game simplifies the narrow pedestrian bay beside the pier. No listing imagery is bundled.

After `--test --render`, run `build/geo/bin/python -B check_westgate.py` with OS and EA downloads present. This compares the exported geometry with the original survey and the estimated camera view. The photo used to place the gables also supplies the comparison points.

The comparison uses an estimated viewpoint on the opposite pavement and a 78.021° vertical field of view. In an 835 × 557 copy of the full frontage photograph, the median error of seven projected roof corners is 6.5 pixels and the largest is 16.1 pixels. The rendered brick gable peaks at (591.2, 123.7), compared with (594, 119) in the photo. The four central window centres are between 2.45 and 6.1 pixels left of their reference positions. These checks cover one view. Lighting, planting, window finishes and neighbouring buildings still differ.

The two raised strips under the upper floors have 130 height checks. All eleven garage thresholds have asphalt contact checks. The first strips left a visible gap under the raised edges. The green-pixel fraction in a 900 × 215 crop of the passage floor fell from 1.06% to zero after adding the risers and continuing the asphalt beneath them.

The five modelled roofs cover 491 m², including 318 m² of the 334 m² OS outline. At 392 one-metre cell centres at least 65 cm inside the joined footprints, the median absolute difference in height is 0.21 m and the 90th percentile is 0.59 m. The closest solid wall is 0.32 m from the road mesh by the garages. The mapped passage axis has 2.22 m of clearance on either side. Native tests check a continuous walk and unobstructed sightline through the drive, both sides and ceiling, five ridges, six street panes, eleven garage doors and 291 pavement points.

The first pavement check failed at eight consecutive points beside an automatically placed post. The street photograph shows no lamp there. [lamps.py](lamps.py) now excludes the photographed frontage from estimated post placements. One inferred post moved to the opposite kerb, where its position remains uncertain. Both OSM-mapped posts are unchanged.

The new window captures use 18 more positions. The previous drone mirror bound stopped at key 2,559 even though the three 1,024-pixel lookup rows can hold 3,072 entries. [DroneMirror.swift](DroneMirror.swift) now checks the row against the allocated texture height. The four live reflection views and the texture allocation are unchanged.

The M4 tour covered 42 stops with audio and 2× MSAA at 1920 × 1080. All 5,332 frames were presented at 52.69 fps overall, with two intervals over 25 ms and a maximum of 37.95 ms. Each Westgate stop presented 127 frames at 52.70 fps with a longest interval of 18.97 ms. Median GPU time was 8.51 ms and median sampling to presentation was 54.82 ms. The display ran at approximately 53 Hz. No physical gamepad was attached.

### The Old Grain Store, 46a North Street

From Wellington Street head north towards Friday Court. Look right for a blue-grey name board spanning the first two bays of a three-storey warehouse. The gate at the south end is closed. For the courtyard approach, continue north and turn right into the lane opposite Friday Court. The four saved views are `build/grain-photo.png`, `build/grain-north.png`, `build/grain-yard.png` and `build/grain-aerial.png`.

[GrainStore.swift](GrainStore.swift) splits OS OpenMap Local SP feature 8BF7A4F9-88A2-4AD7-8BB5-18C0FB16C378 into the warehouse and a lower neighbour. [P L Chadwick’s Geograph photograph 5619055](https://www.geograph.org.uk/photo/5619055) identifies the former warehouse and six flats. Its subject grid reference is approximate. The [North Street local guide](https://bobdenton.com/thame/north-street/) shows the fascia and pale dressings. The [street view](https://media.rightmove.co.uk/property-photo/fb3fdeafc/156586979/fb3fdeafc61ae61999737f491c4112e5.jpeg) shows the vent slots, four bays, canopy and iron gate. The [courtyard view](https://media.rightmove.co.uk/property-photo/08318219b/163733405/08318219b0ef00e2cc3aa8caa8dd12b9.jpeg) and [oblique rear view](https://media.rightmove.co.uk/property-photo/ffdc2c248/42621447/ffdc2c24889030660b902afd4b7fdc20.jpg) show the central gable and paired balconies. Reference photographs are not included in the repository.

The game covers 174.6 m² of the 222.7 m² generalised outline. The footprint follows the recesses beside the balconies and the break between the two roofs. Eight distinct OS Open UPRN positions fall inside the main building and two inside its neighbour. These counts do not establish dwelling numbers. The neighbouring openings, extent of paving, side gates and rear roof junction are approximate. The rebuilt footway keeps a continuous 72 cm strip in the game and leaves at least 1.21 m between the buildings and carriageway. The native test checks the two ridges, twenty windows, two doors, name board, gate and walls. They sample 261 pavement positions and 196 positions from the access lane to the court.

Run `build/geo/bin/python -B check_grain_store.py` after `--test --render` with OS and EA downloads in place. The height and photograph checks use the same survey and street view as the model, with an estimated camera pose. Across 122 samples at least 65 cm inside the roof outlines, the median absolute difference is 11 cm and the 90th percentile is 43 cm. The lower roof has a skewed ridge that follows the survey. Its median difference fell from 38 to 10 cm across 18 samples. In the 800 × 524 street view the centres of the twelve windows differ by up to 3.64 pixels. The adjacent street scenery, roof weathering, cables and parked vehicles differ from the photograph.

The courtyard check measures foliage in three regions of the rendered entrance. With ordinary hedge widths, leaves covered 70.5% of the central region. The narrower shrubs leave that region clear, with 83.4% and 86.0% coverage in the two flanking regions.

The M4 tour at 1920 × 1080 with audio and 2× MSAA presented all 5,967 frames across 47 stops at 52.69 fps. Two display intervals exceeded 25 ms and the maximum was 37.95 ms. Median input sampling to presentation was 35.93 ms. The two Grain Store stops each presented 127 frames at 52.70 fps including arrivals of 18.97 ms. These measurements describe a single run.

### Hazelton Close and Burgage Place

From Southern Road, follow Hazelton Close towards the short spur at Burgage Place. Look for the dormers and pairs of timber porches across from the lower brick gable. Compare `build/hazelton-photo.png` and `build/hazelton-wall.png` with the photographs of 19 and 16 on [Rightmove’s Hazelton Close page](https://www.rightmove.co.uk/house-prices/ox9/hazelton-close.html). The photographs and plans guided the stepped roofs, door and window spacing, garage doors, garden return and roof windows. The first view uses a fitted camera and the second is a free comparison. No listing images are distributed with the game.

[Burgage.swift](Burgage.swift) follows three OS OpenMap Local SP outlines. Four property points along `678BBBD1-47A4-43BB-8B1B-0FFF81046169` and the change of ridge position match the four cottages. Two ranges replace a single generic building. Their walls cover 120.0 of the 146.5 m² generalised outline. The separate garage follows the lower ridge beyond the end wall. Its internal divisions and the garden layout are approximate.

The omission reported near Burgage Place is across the road from the cottages. On `3D5A10B9-8164-41EE-BCDA-DCD5144E3A74` the long ridge turns into a lower gable at the lane. The walls cover 112.3 of 134.4 m². On `1B56F94C-C4AB-460E-AD39-2E1C1E3CF7DF`, the main roof and smaller wing cover 62.4 of 97.0 m². The surface height drops sharply inside that rectangle, so the model leaves the low edges open. The two outlines contain three distinct OS Open UPRN points. Their elevations, doors and landscaping are interpretations. The nearby detached houses pictured under Burgage Place have different footprints. The game uses the nearest street for navigation and makes no assignment of house numbers here.

[roads.py](roads.py) keeps the road centre line and tapers the inferred road and pavement widths beside the gable. Road clearance is 0.51 m and the nearest pavement clears the wall by 1.59 m. The pavement on the cottage side stays continuous. The apron, planting and connecting drive can be seen in `build/burgage-aerial.png` and `build/burgage-place.png`.

Run `build/geo/bin/python -B check_burgage.py` after the native `--test --render` pass with OS and EA downloads in place. Across 249 surface cells at least 65 cm inside the combined footprints, the median absolute difference from the exported roof triangles is 0.07 m and the 90th percentile is 0.26 m. The same survey informed the fit. The roof comparison excludes dormers, chimneys and porch trim. The two dormers and kitchen windows in the fitted view differ from the photograph by 7.2 to 10.4 pixels at 620 pixels wide. Native tests check roof contacts, 12 panes, six doors, three garage bays and 909 walking positions, including clearance from planting at both court entrances.

The M4 tour at 1920 × 1080 with audio and 2× MSAA presented all 6,603 frames across 52 stops at 52.70 fps. Both new stops presented 127 frames each with a maximum interval of 18.97 ms. One sunlight redraw elsewhere reached 37.95 ms. Median GPU time was 8.43 ms, and median input sampling to presentation was 54.84 ms. No physical gamepad was connected.

### Moat’s Crescent

Follow King’s Close onto Moat’s Crescent. On the left by the service lane, look for the pair with a white garage door and a low tiled porch. Continue to the turning head and look across the shared drive for a blue door and a timber gate. The doors stay closed. Both the service lane and the approach from the turning head are walkable.

[Moats.swift](Moats.swift) uses two separate local axes from OS OpenMap Local SP. On feature `BE7253E5-9912-41B9-B0C7-59BE8F66EF3C`, the main roofs step back beside the porch. Three low roofs cover the porch and rear additions. The walls cover 134.5 of the 145.8 m² generalised outline. All four distinct OS Open UPRN points fall inside the main roof. The property points alone do not establish the number of dwellings.

The second pair came to light in the aerial comparison. Feature `168AA8C3-1A2B-4053-9D17-9961D5FE4194` has a low 15th percentile height because its outer rectangle includes open garden. The end pair and its two low additions cover 135.3 of the 207.5 m² outline and contain both distinct property points. This example shows why the height filter above cannot identify every omission.

Compare `build/moats-photo.png` and `build/moats-end.png` with the photographs of 2 and 10 on [Rightmove’s Moats Crescent page](https://www.rightmove.co.uk/house-prices/ox9/moats-crescent.html). The aerial and garden views in the second listing show the drive, chimneys, rear glazing and angled side addition. The photographs were visual references only. The camera fits use roof and opening positions and allow a different eye height from gameplay. The first pair’s five upper window centres differ by 2 to 12.5 pixels at 740 pixels wide. The largest error is the recessed upper window. The two windows above and beside the blue door differ by 1.6 and 2.8 pixels at 690 pixels wide. The wider `build/moats-aerial.png` view places the first ridge end and three junctions within 11 pixels at 1024 pixels wide. These are checks of fitted views. Garden boundaries, plant size, rear openings and finishes are approximate, and the wider aerial scene still lacks many garden divisions and outbuildings.

After the native `--test --render` pass run `build/geo/bin/python -B check_moats.py` with OS and EA downloads in place. The check compares the actual roof triangles with one-metre surface samples at least 65 cm inside each combined footprint. Median absolute errors are 0.13 m for 119 samples at the service lane and 0.06 m for 102 at the turning head. The 90th percentiles are 0.32 and 0.52 m. The surface data also guided the roof fits. The native tests check eight roof sections, 14 windows, three doors, a garage, fixed barriers and 747 walking positions.

On the M4 with audio, 2× MSAA and a 1920 × 1080 render target, the 50-stop tour presented all 6,349 frames at 52.69 fps. Both new stops held 18.97 ms per frame including entry. Two sunlight redraws elsewhere reached 37.95 ms. After the first long interval, the number of earlier frames awaiting display went from one to two. Median time from input sampling to display rose from 35.91 to 54.85 ms across those periods.

All seven controller replays completed on the same build with 66 drones cleared in 126 shots. Across the 11,858 frames, five intervals exceeded 25 ms. Median GPU time was 7.57 ms. Shot polling to display took 54.83 ms at the median and 74.11 ms at worst. There were no Metal errors. These runs used a writable controller snapshot. The timings exclude physical controller latency and the wait for the next poll.

### Michaelis Road terrace

In Explore, start at **02 St Mary’s Church**. Follow Priest End southwest, turn into Michaelis Road between the lodges and continue towards the Old Union. Look for three red brick houses stepping up the lawn. The new path connects the downhill lane with the footpath at the upper end.

Compare `build/michaelis-photo.png` and `build/michaelis-east.png` with the photographs of numbers 10 and 12 on [Rightmove’s Michaelis Road page](https://www.rightmove.co.uk/house-prices/ox9/michaelis-road.html). They show paired ground-floor windows, two cross gables, stepped eaves, a dormer, two chimney stacks and an uphill side bay. The photographs served as references only. The rear windows, porch dimensions, colours and planting are estimates. Doors stay closed. The lower view is camera-matched and the upper one is a free comparison.

[Michaelis.swift](Michaelis.swift) fits five roof sections to OS OpenMap Local SP feature `C102ADA4-1389-4944-98C3-4B18F736E000`. The walls cover 151.7 of its 158.3 m² and enclose all three distinct OS Open UPRN positions. The projections at the uphill bay and canopies are trim. The 1.4 m slope across the row affects the door levels and skylines. [roads.py](roads.py) tapers the inferred road width and pavement around the downhill corner. The mapped centre line stays fixed. Six EA surface cells within 1.5 m of a generated 4.14 m tree rose at most 7 cm above the terrain. The game substitutes a low shrub based on the garden view.

Run `build/geo/bin/python -B check_michaelis.py` after the native `--test --render` pass with OS and EA downloads present. For 115 one-metre cells at least 65 cm inside the combined footprint, the median absolute roof error is 0.18 m and the 90th percentile is 0.55 m. The comparison uses the survey that guided the fit. It excludes chimney pots and the dormer from the model surface. Native checks cover all five ridges, 13 window and three door impacts, three solid thresholds and 306 walking positions.

In the matched downhill view, the eight upper window centres were within 7.4 pixels of the reference at 690 pixels wide. This checks the fitted camera and visible glazing together. The 48-stop M4 tour at 1920 × 1080 with 2× MSAA and audio presented all 6,095 frames at 52.70 fps with no Metal errors. One sunlight redraw took the display interval to 37.95 ms. The Michaelis Road stop presented 127 frames with a maximum interval of 18.97 ms. Across the tour, median input sampling to presentation was 35.91 ms. No physical controller was connected.

### Wellington Street cottages

From North Street turn into Wellington Street. Look left for the slate roofs, the street sign beside the first sash window and a green lamp between the brick cottages. The higher roof starts near the sixth party wall. Renders are in `build/wellington-photo.png`, `build/wellington-west.png`, `build/wellington-east.png` and `build/wellington-aerial.png`.

[Wellington.swift](Wellington.swift) models OS OpenMap Local SP feature 7C01A8E2-8906-4F3E-B9F9-B3EBD5B699A1. Six OS Open UPRN points fall under the lower roof and three under the higher roof. The blocks follow the change in alignment at the height step. The two plans cover 233.7 m² of the 260.6 m² OS outline. The game retains 1.07 m minimum clearance to the carriageway. The footway follows the front walls and accommodates a continuous 72 cm strip curving around the lamp. The native tests check 360 walking positions, lamp contact, both ridges, nine doors and eighteen windows.

The [Wellington Street property index](https://www.rightmove.co.uk/house-prices/ox9/wellington-street.html) identifies the [western frontage](https://media.rightmove.co.uk/property-photo/96f6dec2d/143497685/96f6dec2deb0bd0797c57fa31cecce2c.jpg), [view past the painted house](https://media.rightmove.co.uk/property-photo/3afcc462d/130382315/3afcc462de52d6efcec8f9ed0b15a2cf.jpg) and [central cottages](https://media.rightmove.co.uk/property-photo/80e07d2a2/65617628/80e07d2a2f0aa33e1fece4d668cdb311.jpg). The paint colours vary between photographs. The model uses the white third frontage and slate door in the western view. The window divisions, guttering, chimney positions and lamp dimensions are estimates. The last three houses and rear elevations use inferred openings and materials. The photos are reference only and are excluded from the build.

The wider photograph looking past the painted house also informs `build/wellington-doors.png`. The first house now has four columns of glazing on both floors, two patterned door lights, a silver knocker, lever and letter plate. The second keeps its brass furniture. A pair of narrow pipes forks at the change to white paint, and the upstairs window has horizontal blinds. The fourth door has a pale recessed lower panel and six small panes. Shots on these doors distinguish the new glazing, timber bars and metal plates. The patterns, hardware profiles and blind spacing are estimates. Temporary sale signs, bins and the hedge at the western edge are absent.

The second view uses a 1024 × 768 frame and a nominal focal length of 550 pixels. With that lens fixed, a least-squares fit to the horizontal centres and vertical limits of the first eight ground-floor openings placed the camera at local (3.069, 13.461), 1.731 m above the base of the low row, pitched down 1.77°. The four rendered door centres differ from the photograph by +6.5, −10, −2.5 and +1 pixels, from left to right. These offsets include the uncertainty of the camera fit. They describe the rendered alignment at that viewpoint only.

After `--test --render`, run `build/geo/bin/python -B check_wellington.py` with the OS and EA downloads in place. The same one-metre elevation data informed the ridge and eave fits. The photograph comparison uses an estimated camera pose. Both checks measure consistency with the references.

Across 185 samples at least 65 cm inside the roof outlines, the median absolute height difference is 6 cm and the 90th percentile is 33 cm. The two ridges diverge from the midpoints of their eaves. The initial centred version differed by 22 cm at the median.

The western and middle views show two TV aerials over the first two shared stacks. The new geometry includes the clamps, transverse rods, unequal booms, taller brickwork and clay pots. The second cottage has divided casements with a shallow upper light, low vents and a brass threshold. The white cottage has a vertically boarded door with a diamond light, a low black letter plate and a blind over the lower sash. Two worn yellow lines follow 17.98 metres of the modelled road edge. Their width, spacing and endpoints are estimates from the views. The paint does not establish current parking restrictions.

The two smaller stacks to the west appear behind the end of the row in both views. The model puts them on the neighbouring roof, survey building 9000001052. The roof follows its original five corners. Its eaves are 5.09 m above the local building datum, with a 7.65 m ridge skewed across the plan. Both window levels remain. The fit uses the Environment Agency surface model and the photos. Across 150 one-metre cells at least 85 cm inside that footprint, median absolute error decreased from 65 to 35 cm and the 90th percentile from 2.36 to 1.56 m. This is a fit to the same data used to choose the slope. The large residuals, the precise chimney positions, the neighbouring frontage and the verge remain uncertain.

The native tests check stone hits on both western stacks and metal hits on the two aerials. The Python check compares the roof triangles with the height samples and the footprint, checks both paint strips against the carriageway and detects two distinct stripes in four parts of the render. It checks both aerial silhouettes, the top of each of four chimney groups, the first three letter plates and the three corresponding upper windows. The photo camera is estimated. The first three horizontal door offsets are 6, 5 and 10 pixels at 690 pixels wide. The upper windows differ by at most 5 pixels. At the original 800-pixel width the four groups of chimney pots differ by up to 38 pixels horizontally and 22 pixels vertically. The check also resolves the casement rail, diamond border and twelve slats in the game view.

With the revised doors and blinds, the 1080p M4 tour presented all 7,558 frames at 52.27 fps with audio and 2× MSAA. Wellington Street had 127 frames, 8.19 ms median GPU time and no intervals over 25 ms. The full tour recorded 63 intervals over 25 ms. Some image checks ran concurrently during the first part of this tour. These results describe one run and cannot establish a performance change.

The updated 60-stop M4 tour at 1080p with 2× MSAA and audio presented all 7,553 frames at 52.23 fps. The 127 Wellington Street frames ran at 52.70 fps with an 18.97 ms arrival and worst turn interval. Across the town, 66 intervals exceeded 25 ms, including 32 of 59 jumps between stops. The longest arrival took 56.92 ms. This was a scripted tour without a physical controller.

The earlier 45-stop 1080p M4 tour with 2× MSAA and audio presented all 5,675 frames at 52.33 fps. The renderer switched to direct presentation after eight busy acquisitions. The median time from input sampling to presentation was 36.41 ms. Across the town, 39 intervals exceeded 25 ms and 27 of those coincided with sunlight redraws. The maximum was 56.92 ms. At Wellington Street entry took 37.95 ms and the subsequent turn held 52.70 fps across 126 frames. The tour includes abrupt jumps between distant streets.

### Corbetts Way

From Windmill Road follow Corbetts Way west, then turn north towards the green. Look to the left for a pair of houses with a projecting gable, next to three townhouses. Continue around the green for the shorter row. The street, rear gardens and aerial view are in `build/corbetts-photo.png`, `build/corbetts-north.png`, `build/corbetts-garden.png` and `build/corbetts-aerial.png`.

[Corbetts.swift](Corbetts.swift) uses OS OpenMap Local SP outlines 7971A12B-8074-4AD5-A8D4-F983AA6FA3F3 and 62B2A1BD-80BE-4040-8BD9-1C164883A2CC. Five property points line up with the southern row. Its ridge steps forward by a metre between the third and fourth homes. The two valleys meet behind the projecting gable. The smaller northern row contains three property points and follows a separate ridge.

The [five-home street photograph](https://media.onthemarket.com/properties/13505478/1464061051/image-0-1024x1024.jpg) and a [nearer view of the garages](https://media.onthemarket.com/properties/16353922/1527029598/image-0-1024x1024.jpg) informed the southern elevation, including the garage and door sequence, solar panels, three dormers and trees. The identification is based on the distinctive roof profile and the row layout. A [townhouse description](https://www.onthemarket.com/details/14294770/) places the first-floor balcony above the garden doors. The rear elevations, planting and fences are estimates. The [other houses on this development](https://www.onthemarket.com/details/9749223/) supplied brick, joinery and dormer references for the northern row. Its exact openings remain uncertain. No reference photographs are distributed with the game.

After `--test --render`, run `build/geo/bin/python -B check_corbetts.py` with OS and EA downloads present. The height check compares the exported roof triangles with the same one-metre survey used to fit them. The gable comparison uses the photograph used for modelling and an estimated camera pose. It measures internal consistency.

The model covers 240.1 m² of the 281.7 m² southern outline and 114.8 m² of the 117.9 m² northern outline. Across 294 interior roof samples the median absolute difference was 8 cm and the 90th percentile was 29 cm. Four structural corners projected within 7.5 to 18.5 pixels of their estimated positions in the 800 × 522 photograph. The script also measures the visible gable, dormer tips, central shutters and foliage in the rendered view. The three visible tips differed by 4.5 to 7.2 pixels and the two garage centres by less than 4 pixels horizontally. The leftmost tree is farther left in the render than in the photograph. The driveway cars and loose garden pots are absent.

The inferred pavement crossed the south end wall. Tapering it removes 8.85 m² of paving while keeping the carriageway unchanged. A continuous 64 cm strip fits around the narrow side of the row in the game. The exact kerb position is uncertain. Native checks sample 520 positions along the three walks, test the three tree trunks and trace impacts against all eight doors, five garage shutters, eight panes and three ridges.

The 44-stop M4 tour at 1920 × 1080 with audio and 2× MSAA presented all 5,588 frames at 52.70 fps. One interval reached 37.95 ms. Each Corbetts stop presented 127 frames with no interval above 18.97 ms. Across the tour the median GPU time was 8.56 ms and the median from input sampling to presentation was 54.74 ms. The latter was 36.14 ms in the earlier run before the last foliage and roof edits. The runs do not isolate the cause of the extra display interval.

### Seymour Court and the former fire engine house

Follow Park Street southeast from the centre towards Chinnor Road. Opposite the end of Victoria Mead, look for a projecting ivory gable with a weather vane over a wide glazed screen. The drive just beyond the paired brick gables leads into the courtyard. See `build/seymour-photo.png` from across Park Street and `build/seymour-walk.png` from the drive.

[Beechcroft’s Seymour Court history and photographs](https://www.beechcroft.co.uk/retirement-homes/oxfordshire/thame/seymour-court/) identify the engine house conversion and the development of 21 homes. I used the June 2018 [street](https://beechcroft.adidocdn.dev/retirement-homes/oxfordshire/Seymour%20Court/SC-MiscExt-June18-013.jpg) and [court](https://beechcroft.adidocdn.dev/retirement-homes/oxfordshire/Seymour%20Court/SC-MiscExt-June18-062.jpg) images for the clay and slate roofs, canted bays, doors, railings, skylights and window divisions. The photographs are reference material only. The game contains original geometry. The nine structural sections represent the outside of the complex. Individual dwellings and interiors are not mapped.

[Seymour.swift](Seymour.swift) uses the northeast edge of OS OpenMap Local SP feature `5B2E891D-5A13-42D6-9AE5-F573D57FCF8F` as its baseline. The OS polygon groups several roof types into one 805 m² outline. The EA surface profiles resolve the engine house ridge perpendicular to Park Street, two broader flat-topped roofs, the lower courtyard wings and a small lean-to behind the western wing. The structural footprints exclude projecting bays, canopies and garden beds. The rear fenestration, paving extents, garden planting and roof details hidden from both photographs are estimates.

After the native `--test --render` pass run `build/geo/bin/python -B check_seymour.py` with the survey downloads present. The comparison uses the uppermost exported structural triangle at each EA cell centre at least 0.65 m inside the combined footprint. The gameplay checks sample 730 player positions along the pavement, drive and court. They also verify four blocked bay interiors, three glazing hits, a timber door hit and six roof heights. The middle courtyard chimney stands over one test ridge, so the height ray samples the same ridge 1.7 m away from the stack.

The nine sections cover 744 m², including 708 m² inside the original OS outline. With the audit’s 1.5 m allowance, 4.8 m² of the outline remains uncovered. Across 606 EA samples the median absolute roof difference is 0.18 m and the 90th percentile is 0.75 m. The highest median difference is 0.36 m on the short link. The flat-topped block near the drive has a 90th percentile error of 1.11 m. The walls clear the existing pavement by at least 0.82 m and road triangles by 0.39 m.

The comparison view uses an estimated camera pose and focal length. In the 1,160 × 507 street image, the four outer gable peaks have a median image-plane difference of 14.94 pixels and a maximum of 21.40 pixels. The central engine house is excluded from that measurement because its weather vane breaks the skyline. Its base appears lower in the frame and its façade taller than in the photograph. The bright side light in the photograph also differs from the game’s daylight. A separate pixel check verifies that seven upper windows remain visible through the street and courtyard gable geometry.

The 35-stop M4 tour at 1920 × 1080 with 2× MSAA and audio presented all 4,444 frames at 52.69 fps. Engine House and Seymour Court each presented 127 frames at 52.70 fps. One sunlight redraw elsewhere took 37.95 ms between presentations, the only interval over 25 ms. Median sampling to presentation was 54.87 ms. The automated test ran without a physical controller.

### Park Street from Upper High Street

Choose **06 Elms Park** in Explore. Follow Park Street northwest towards the town centre, keeping the park on your left. About 90 m from the gate, look for the pointed gable and striped doorway of Hog House. The walk continues to the mini-roundabout with East Street. The performance tour includes a full turn opposite the projecting bay.

[ParkStreet.swift](ParkStreet.swift) restores a missing row along the 144.58 m northeast edge of OS OpenMap Local SP feature `23CA3869-82D4-4134-9963-B07EE300FE8D`. The usual importer discards a whole OS feature if it overlaps an existing building by more than 0.5 m². Here [OpenStreetMap way 331922862](https://www.openstreetmap.org/way/331922862) covers 37.04 m² of the feature. Its footprint and roof remain in place. The twelve additional ranges on either side cover 1,065.52 m². The combined footprint overlaps 1,025.31 m² of the OS generalisation. The remaining area includes gaps between ranges, garden space and lower rear extensions. The park-side wings and individual gardens remain incomplete.

The street photograph on page 1 of [Hamnett Hayward’s Hog House particulars](https://media.onthemarket.com/properties/1357041/doc_0_1.pdf) informed the two-storey projecting bay, six upper and lower sashes, patterned arch heads, corner stones and adjoining two- and three-storey brick houses. [Thame Town Council’s third historic trail](https://www.thametowncouncil.gov.uk/visit-thame/town-trails/historic-walking-trail-3-part-1/) identifies a former Baptist chapel on this side of Park Street. The transverse roof in the elevation data suggests a possible location. Its circular light and entrance are inferred. House divisions, window and doorway sizes, chimneys, rear elevations and colours outside the photograph are approximate. No estate agent or council images are distributed with the game. The OS and Environment Agency datasets carry the Open Government Licence credits in the source list above.

Run `build/geo/bin/python -B check_park_street.py` after `--test --render` with the OS archive, OSTN15 grid and EA survey rasters. The checker recovers the street axis from the OS source, verifies that the ranges remain within the game boundary and measures their distance to the rendered pavement and carriageway. It compares the main roof planes at their game elevations with surface returns at 778 one-metre cell centres. Median absolute vertical error is 0.35 m and the 90th percentile is 1.00 m. These are fit residuals using the same survey that informed the roofs. The check excludes a 70 cm edge strip. Chimneys and the small projecting gable are omitted from the predicted planes. The larger residuals near the recessed houses show the limits of this pitched-roof approximation.

Compare `build/park-hog.png` with the photograph. Five horizontal landmarks are within 0.5–4.1% of the house width when measured from the left corner. These are the two front bay window axes, upper side window, gable light and doorway. Perspective, the recess of the entrance and the depth of the bay limit this comparison. The checker samples the sashes, stone piers and alternating jamb colours in the game view. It also checks the two slopes of every main roof in `build/park-nadir.png`. Use `build/park-corner.png` and `build/park-terrace.png` for opposing street views and `build/park-ridges.png` for the view across the road into the park.

The game tests the four projecting sash panes, doorway, iron railings, twelve roof ridges, twelve paved approaches and 551 player positions along the pavement. The 24 new frontage and rear captures each use three viewing directions. The original No. 82 uses its own capture and exposed brickwork. Individual slate courses on the street slopes are visual detail. For projectile impacts and visibility the main pitched surfaces remain continuous.

At 1920 × 1080 on the M4 the 27-stop live tour presented all 3,389 frames at 52.10 fps, with 30 intervals over 25 ms and a longest interval of 75.89 ms. The Park Street turn presented 124 frames at 52.28 fps. Entry took 56.92 ms and the slowest interval during the turn was 37.95 ms. The live controller snapshot replay on Crescent Circuit cleared thirteen drones in 28 shots with 100 shield. It presented all 2,828 frames at 52.50 fps with eleven intervals over 25 ms. The display ran at 52.7 Hz. Other CPU workloads were active during this development session, so timing differences from earlier builds cannot be attributed to geometry alone.

### Elms Park

In Explore choose **06 Elms Park**. Face the stone piers across Park Street and enter through the pedestrian opening to the right of the closed iron gates. Follow the lamps to the open field. The multi-use courts are to the west, across the grass. Each court has a gap halfway along its outer sideline.

The [council site appraisal, PDF page 19](https://www.thametowncouncil.gov.uk/wp-content/uploads/2021/09/5.-Appendix-A-Thame-Community-Youth-Center-Feasibility-Study.pdf#page=19) shows the street entrance, a view along the path and the park plan. Compare these with `build/elms-gate.png`, `build/elms-path.png` and `build/elms-courts.png`. The two nearest corners of [the mapped park](https://www.openstreetmap.org/way/332294627) set the 9.75 m entrance span. The photograph informed the spacing of the four piers, paired gates, railings, clipped planting and lamps along [the footway](https://www.openstreetmap.org/way/40409820). The street half of the adjoining OS footprint reaches about 9–11 m on the surface raster. Its modelled ridge is 10.86 m above the local ground reference. The side wall, brick elevation, 3.28 m pier heights, sign text, gate state, path width and lamp spacing are approximate. The side opening stays level for play. The game does not model a possible low step in the photograph.

OSM ways [331922868](https://www.openstreetmap.org/way/331922868) and [585167938](https://www.openstreetmap.org/way/585167938) define adjoining enclosures of about 29.9 × 13.9 m each. The [town council facilities description](https://www.thametowncouncil.gov.uk/thame-town-council/parks-and-play-areas/#elms_park) confirms basketball posts. See `build/elms-hoop.png`. Court colours, markings, goals, backboards, mesh heights and access gaps are estimates. Four benches and five bins use mapped positions with inferred orientations and designs. The running track and most of the outer park fencing remain unmodelled.

Movement uses solid spans across railings and mesh. Impact rays use the individual rendered bars, including the spaces between them. The test walks through the side entrance, checks a gate bar and a gap, verifies the neighbouring roof, checks both court entrances and the central divider, and traces shots to two backboards. The court perimeter must have consistent winding and cover both playing areas.

### Elms Park play area

Follow the lamp-lined path south from Park Street. The entrance is on the left between two benches. The fence in [Playground.swift](Playground.swift) follows [OSM way 40409824](https://www.openstreetmap.org/way/40409824). The 51.38 by 25.82 m rectangular approximation places the corners and centre of the entrance within 6.5 cm of the five source vertices. This is a check against the map data. Ground accuracy depends on the underlying mapping and the local projection.

The [council’s opening photograph](https://www.thametowncouncil.gov.uk/wp-content/uploads/2025/11/Elms-Park-Open-3-24.5.24-scaled.jpeg) guided the timber uprights, red bars, crenellated panels, telescope, curved tube slide, lower chute and three colours of rubber surfacing. Compare it with `build/play-castle.png`. The [opening montage](https://www.thametowncouncil.gov.uk/wp-content/uploads/2024/06/Elms-Park-Now-Open.png), [proposal illustrations](https://www.thametowncouncil.gov.uk/wp-content/uploads/2024/04/elms.jpg) and [post-installation review](https://www.thametowncouncil.gov.uk/wp-content/uploads/2025/01/8.-Elms-Park-Post-Project-SWOT-Analysis.pdf#page=1) informed the other equipment, separated swings, hedges and fence. The source photographs are excluded from the build. See `build/play-wide.png`, `build/play-climb.png` and `build/play-gate.png`. The hopscotch shown in `build/play-hop.png` uses colours based on the opening montage.

The survey predates the 2024 refurbishment. The equipment grouping, orientation, dimensions, access widths, extent of rubber surfacing and hedge locations are estimates. Some smaller play items and markings are omitted. The equipment is static. Rounded movement barriers keep players outside the equipment while sight and impact tests use the rendered geometry. The build checks the approach, pedestrian opening, footpath clearance, fence, equipment collisions, rope pyramid mast and slide height.

The two lower tower openings now have solid reveals around open space. A shot through either opening can continue into the structure. Rounded barriers still keep the player outside. The large tube ends in a steel apron with a folded lip, a timber support and four curved mounting plates. The smaller chute curves towards the entrance and has a solid steel bed between rounded dark sides. The red overhead climber follows an oval. The two slide exits sit over dark rubber.

After `--test --render`, inspect `build/play-photo.png` alongside the council’s opening photograph. The other views are `build/play-panel.png` and `build/play-chute.png`. Save the original 2560 × 1920 council JPEG locally as `build/play-ref.jpg` and run `build/geo/bin/python -B check_castle.py`. The test uses eleven hand-picked landmarks on the original model and assumes a viewing distance of 10 m along the normal to the main tower. The 1050 × 787 camera fit has a median landmark discrepancy of 26.6 pixels, reaching 83.1 pixels at the far upper post. The reconstructed equipment and the camera are both approximate. The photograph informed the model, so this is a check against the design reference and cannot establish dimensions or placement on the ground.

The slot edges in the photograph are at columns 797 and 803, compared with 797 and 802 in the render. The lower opening spans columns 788–816 in the photograph and 784–815 in the render. The steel on the smaller slide measures 42 pixels across the sampled rows against 55 in the photograph. The folded apron measures 105.5 pixels against 115. The verge, swings and background trees still differ from the photograph.

The main tower uses six uprights around a timber deck. Five visible caps and four feet in the opening photograph constrain a regular hexagon in the unchanged camera. The resulting radius is 1.085 m, the top is 4.236 m above the local ground datum and the platform sits at 2.12 m. These are model dimensions. The sixth corner, the hidden side panels and the back of the slide connection are inferred. The nine points used in the fit have a median projection error of 5.1 pixels and a maximum of 6.4 pixels. The older eleven-point camera fit above covers a different set of landmarks.

The curved front rail and panel below it provide a second comparison in the same picture. The red rails appear at rows 175 and 289 in the photo, 156 and 270 in `0d359cd`, and 174 and 292 in the revised view. The pale panel spans 98 pixels in the photo and previously spanned 123 in the game. Its shaded edge makes the measured width sensitive to the brightness threshold. At thresholds of 110 and 130 on a 0–255 scale, the new render spans 100 and 95 pixels respectively. The mean absolute discrepancy across four panel edges and the two rails ranges from 1.7 to 3.2 pixels, down from 19.5 to 19.7. These measurements describe one viewing angle.

The slide starts perpendicular to the tower side, passes through a circular collar and curves into the existing exit. The game checks the six post caps, timber posts, deck, ten rail bars, all eleven openings between the posts and bars, and the slide throat. The tube and tower use the same positions for movement barriers, rendered geometry and pulse impacts. The barriers include clearance for the player’s body.

## Street comparison and reconstruction

The northwest Town Hall view in `build/hall.png` was compared with [Spud’s Daily Photo, April 2015](https://spudsdailyphoto.blogspot.com/2015/04/t-is-for-thame.html) and pages 2, 16 and 18 of the [2024 council condition survey](https://www.thametowncouncil.gov.uk/wp-content/uploads/2024/06/9b.-Town-Hall-Building-Condition-Survey.pdf). The market-facing gable uses the central stacked sash windows, stone panels, banded brick piers, paired lamps and entrance surround seen in the survey. Those views also informed the dormers, telephone box, clock faces, spire and chimney silhouettes. The building is simplified and the camera placement is approximate. No reference photograph is distributed.

The northwest view in `build/hall.png` uses a 53° vertical field of view to keep the vane and market paving in frame. The council condition survey also informed staining at the brick base and the entrance plaque. The rendered side elevation remains more regular than the photograph, and the opposite terrace, traffic and illumination still differ.

#### Clock and weather vane

Compare `build/turret.png` and `build/hall-vane.png` with [Tom Bastin’s September 2011 west view, uploaded and adapted by MrPanyGoff](https://commons.wikimedia.org/wiki/File:Thame_Town_Hall.jpg) ([CC BY 2.0](https://creativecommons.org/licenses/by/2.0/)). The clock now has pale infill between dark braces, twelve divided lights around each dial and an outer minute track. Above it, the flared apron carries a tapered square spire with raised seams, a turned finial, paired iron scrolls and a compass oriented to map north. The hands stay at nine. The unseen letter shapes, metal finishes, reverse of the pennant and its fixed bearing are interpretations. The large roof sections block shots, and hits on the dial fittings and vane register as metal.

Run `build/geo/bin/python -B check_turret.py` after `--test --render`. Ten case and dial marks in a 1,137 × 890 preview give a local camera fit with 2.74 px RMS error. The model’s existing 2.52 m case width supplies the scale. The photo suggests a pin tip around 23.6 m above the market datum, compared with 20.74 m in the previous model. The revised 23.65 m tip, crossbar, finial and cap project within two vertical pixels of the marks used to set their heights. These are fitted estimates. The crop, camera position and physical scale remain uncertain. The separate render checks sample both dials, the north–south bar, open scrolls, finial width and pin. The fixed southeast comparison crop in `build/hall-photo.png` excludes the very top of the vane.

Two live 1920 × 1080 High Street replays on the M4 with simulated controller input, crouch and event probes cleared six drones in six shots with 60 shield. All 757 and 750 submitted frames presented. Rates were 43.88 and 43.52 fps, with 152 and 158 intervals above 25 ms. Median GPU times were 11.44 and 11.09 ms. The previous build (59d9460) immediately afterwards recorded 41.33 fps, 196 long intervals and 11.42 ms median GPU time. All three switched to direct Metal presentation. This comparison does not isolate a speed change from the model. Frame pacing remains uneven.

### Mays Field and The Crescent

Follow Elms Road southeast and take the fork on the left before Elms Park. The road and villas are absent from the bundled OSM extract. The park ground model comes from an earlier flight. [crescent.py](crescent.py) registers the three October 2026 OS OpenMap Local SP road features and three building polygons through OSTN15. The original envelope covers 2,244.87 m². Its six courtyard openings remain clear. After separating the entrance recesses, thirteen solid ranges occupy 2,110.23 m². A single old canopy sample lay inside a garage and is omitted at load time. The ring road boundary is unchanged.

The 252.25 m of playable road includes a short tie to the OSM Elms Road axis. The OS line clipped the western block and came within 1.38 m of the southern garages. A bend on each branch keeps the estimated 4.2 m shared carriageway clear of walls. Maximum departures from the mapped line are 1.85 m at the junction, 2.49 m east and 3.63 m west. The closest wall is 2.16 m from the new axis. Three paved garage approaches cover 381.04 m² including 134.64 m² of entrance recesses. Private access in the game is fictional.

[Crescent.swift](Crescent.swift) uses the developer’s [park panorama](https://thecrescent.co.uk/wp-content/uploads/2023/10/02_CRESCENT_HERO_A_FINAL-1-scaled.jpg) and [balcony detail](https://thecrescent.co.uk/wp-content/uploads/2024/08/05_CRESENT_EXTERIOR_B_FINAL.jpg) as visual references for pale masonry, projecting two-storey bays, slim dark frames and the upper parapet. Both are architectural visualisations. No marketing images are bundled. The 9.65 m and 3.24 m roof heights, garage doors, bay spacing, courtyard divisions and paths around the buildings still need an as-built survey. The model represents the shared external ranges and omits interiors and transparent balcony glass. The hedge lines and party walls are estimates.

I compared the park elevation with [The Country House Department’s photos of 19 Mays Field](https://thecountryhousedepartment.com/properties/19-mays-field-thame/). The [oblique view](https://d14rtfi1ffo1ae.cloudfront.net/wp-content/uploads/2026/03/12110739/19_May_Field_Q50-71-1920x1080.jpg) shows six groups of upper windows behind the projecting pale band on the long arc. The model uses six bays here, a 1.62 m projection and a low hedge. The [aerial view](https://d14rtfi1ffo1ae.cloudfront.net/wp-content/uploads/2026/03/12110543/19_May_Field_Q50-69-1920x1080.jpg) shows a fork in the pale path across the lawn. The [roof detail](https://d14rtfi1ffo1ae.cloudfront.net/wp-content/uploads/2026/03/12110635/19_May_Field_Q50-70-1920x1080.jpg) shows three detached roof plates on the road side of that arc. The model follows those separate roofs on the south arc and simplifies the garden screens. These comparisons are qualitative. The camera positions and lens parameters of the photographs are unknown.

For a fresh import use the same OS archive and OSTN15 grid as the survey. Run `build/geo/bin/python -B crescent.py` against the existing town origin, then run `map.py` and `roads.py` in order. The Mays Field features in [crescent.json](crescent.json), [town.json](town.json) and [streets.json](streets.json) contain OS data © Crown copyright and database right 2026 under the [Open Government Licence](https://www.nationalarchives.gov.uk/doc/open-government-licence/version/3/). Rebuild the reflection atlases after geometry changes.

Run `build/geo/bin/python -B check_crescent.py` to test the rendered road triangles against buildings and inspect OS-to-game distances at 2 m intervals across town. Sampling in this direction found a gap of over 100 m here. The report also includes named streets represented by wider area meshes or separate pedestrian surfaces. Those need individual review. Native `--test` walks each road segment, checks asphalt, the HUD name and four roof impacts. `--test --render` writes `build/crescent.png`, `build/mays-field.png` and `build/mays-west.png`. The meadow blade camera moved 40 m north within the same grass polygon because its old position is now inside a villa.

#### Garden terraces at The Crescent

Stand on the lawn and look south. The six pairs of upper windows, three narrower lights, blank eastern end wall above the low link and lower patio divisions follow the [oblique photograph of 19 Mays Field](https://d14rtfi1ffo1ae.cloudfront.net/wp-content/uploads/2026/03/12110739/19_May_Field_Q50-71-1920x1080.jpg). The narrow piers, dark channels at the balcony edges and upper screens also use the developer’s visualisations linked above. The two shorter ranges use the same construction details by analogy. The size of each opening, 1.49 m wall height before coping, 4.46 m terrace depth, metal fence spacing and hedge height are visual estimates. Each terrace steps with the ground. The higher slabs meet at the angle bisector between adjacent walls.

The fences stop the player at the garden edge. Shots can pass between the uprights. Native tests trace a post, a gap and the projecting balcony on every bay and check impacts on all fifteen garden dividers. After `--test --render`, run `build/geo/bin/python -B check_gallery.py`. It reconstructs the terrace boundary from the OS wall segments and checks clearance to both the paths and the challenge. The nearest path edge is 2.20 m away and the nearest course segment is 3.26 m away. These distances refer to the modelled garden boundary. The hedge foliage extends beyond the fence.

Compare `build/gallery-photo.png` with the oblique photograph and `build/gallery-walk.png` with the ground-level architectural view. The oblique camera uses a pinhole fit to 17 manually selected roof corners and balcony junctions in the 1920 × 1080 reference. The fit assumes zero roll and puts the camera 8.32 m above the lawn with a vertical field of view of 61.01°. The control points have a 16.4 pixel RMS error. Taking the upper openings off centre reduced the projected RMS error for their six centres from 25.2 to 4.8 pixels. Those centres informed the offsets, so this measures agreement with the design reference. The five interior divider tips were left out of the fit. Their image errors range from 16 to 69 pixels. The easternmost divider shows the largest discrepancy. Height assumptions, the simplified OS chords and the uncalibrated lens all contribute uncertainty.

The overhead view in `build/terrace-plan.png` shows how the seven dividing and end walls of the southern range meet the hedge. The render tests check visibility in these model views. They do not measure registration error against a calibrated photograph.

The scene now has 7,935,886 triangles, an increase of 9,376 including the hedge changes. At 1920 × 1080 on the M4, the live extended gamepad snapshot replay finished Crescent Circuit with 28 shots and 100 shield. Metal presented all 2,826 frames at 52.41 fps on the 52.7 Hz display. Median GPU time was 7.06 ms and the 95th percentile was 10.81 ms. Thirteen presentation intervals exceeded 25 ms and the longest was 56.92 ms. The map tour presented 960 of 960 frames at 51.95 fps and verified all 19 rows.

#### Garage frontage on the south arc

From the fork in Mays Field take the eastern branch. The [view across the drive](https://d14rtfi1ffo1ae.cloudfront.net/wp-content/uploads/2026/03/12110453/19_May_Field_Q50-67-1920x1080.jpg) shows three pairs of garage doors with four windows above each pair. The [end elevation](https://d14rtfi1ffo1ae.cloudfront.net/wp-content/uploads/2026/03/12111022/19_May_Field_Q50-9-1920x1080.jpg) shows the lower connecting roof, pale masonry and darker coping. The [garage interior](https://d14rtfi1ffo1ae.cloudfront.net/wp-content/uploads/2026/03/12110950/19_May_Field_Q50-7-1920x1080.jpg) shows a sectional door. The game uses those references for the spacing, proportions and materials. The three upper floors, 5.94 m main and 3.04 m connecting roof heights, exact entrance depths, door furniture and planting are estimates. The eastern and western arcs still use simplified one-storey garages. The skylights on the villa roof and partitions within the gardens are omitted.

The OS polygon encloses both buildings and entrance space. [crescent.py](crescent.py) preserves the mapped rear edges of all three pairs, sets the front corners along the OS polyline and leaves four paved recesses between the street and entrance doors. [roads.py](roads.py) joins the recesses to the forecourt. The building index, roof traces and map use the same thirteen revised ranges. [check_crescent.py](check_crescent.py) reconciles the floor area with the original envelope, tests the paths to all entrances and checks the six courtyard openings.

The native tests walk from four street positions to the thresholds and verify that the walls stop the player. They trace the six metal doors and twelve upper windows independently. Use `--test --render` to capture `build/coach-street.png`, `build/coach-entry.png`, `build/coach-aerial.png` and `build/coach-roofs.png`. Run `build/geo/bin/python -B check_coach_views.py` to inspect the separate roof surfaces in the overhead frame. The checker also projects the six doors, twelve panes and six brick piers into the oblique aerial render. It checks the contrast between the openings and the adjacent walls, including on the two angled end buildings.

#### Crescent Circuit

Eleven of the thirteen drone positions follow the reconstructed footpaths described below. The other two take the player back across open grass. The course and the drone movements are fictional. The map preview draws the paths, trees and buildings from the same data used by Explore.

Run `build/geo/bin/python -B check_circuit.py` after `--test --render`. The 276.96 m route stays inside the game boundary and clears modelled walls by at least 4.02 m. For each drone the check samples 360 positions and tests the area between the previous anchor and the flight path against buildings and tree trunks. It also checks the start and all thirteen markers in both menu sizes. The native simulation checks sightlines in 3D. At 30, 60, 120 and 144 Hz, the automated controller cleared the course in 28 shots with two recharges and full shield. The replay waits for a closer alignment on this course to track the faster climbs. Players control aiming, firing and dodging themselves.

At 1920 × 1080 on the M4 with a 52.7 Hz display, the live extended gamepad snapshot replay finished with 28 shots and 100 shield. Metal presented all 2,734 frames at 52.47 fps. Twelve intervals exceeded 25 ms and the longest was 37.95 ms. Median GPU time was 7.51 ms and the 95th percentile was 11.42 ms. The route stays at least 278.7 m inside the modelled perimeter. Use `bash replay.sh 7` to capture a separate offline 60 fps run with sound.

#### Walking through The Crescent

Take the path between the west and south ranges from the Mays Field junction. At the central fork, turn right across the lawn to reach the eastern drive, or bear left for the low garden pavilion. The two branches around the trees end at the pavilion terrace and the northern edge of the lawn. The game makes no claim about public access on the real estate.

[crescent.py](crescent.py) fits a rotation, uniform scale and translation to eight roof corners visible in the [overhead photograph](https://d14rtfi1ffo1ae.cloudfront.net/wp-content/uploads/2026/03/12110543/19_May_Field_Q50-69-1920x1080.jpg) and the corresponding OS building outlines. The scale is 0.171 metres per pixel in a 960 × 540 reference. The root-mean-square residual is 3.07 m and the largest is 4.09 m. These are control-point residuals. Unknown camera tilt, building height, roof overhangs and generalised OS outlines limit the absolute accuracy. The positions of both street entrances come from the road nodes. The two forks and the pavilion placement are photographic estimates. The [view across the roofscape](https://d14rtfi1ffo1ae.cloudfront.net/wp-content/uploads/2026/03/12110453/19_May_Field_Q50-67-1920x1080.jpg) informed the flat roof and glazed garden elevation. The 3.36 m height, cladding, exact door configuration, gravel finish and 2.1 to 2.3 m path widths are inferred.

The five path sections total 235.44 m. [roads.py](roads.py) joins the bends into a continuous surface, rounds both forks, adds the 95 mm edging and cuts the pavement at the street and entrance. The mesh covers 573.8 m², including the terrace. The nearest tree centre in the terrain survey is 5.74 m away. The path mesh controls grass exclusion, stone footfalls and projectile impacts. The in-game map uses the same centre lines.

Run `build/geo/bin/python -B check_crescent.py` for connectivity, clear width, overlaps and the ring road boundary. The native tests walk from each drive through the central fork, including both northern branches. With `--test --render`, inspect `build/crescent-junction.png`, `build/crescent-lawn.png`, `build/crescent-room.png` and `build/crescent-overview.png`. Run `build/geo/bin/python -B check_park_views.py` to project the path axes and neighbouring grass onto the overhead render. At 384 stations spaced 40 cm apart in the visible sections, the path was brighter than the average of both verges in all 384 samples. This checks alignment of the rendered mesh with the game coordinates, including in shade. The roof-corner residuals above describe how closely those coordinates relate to the photograph.

The M4 build with the park paths and revised garage frontage presented all 1,794 frames in the 1080p combat replay at 52.68 fps. It cleared ten drones in 19 shots. One presentation interval exceeded 25 ms, with none on shot frames. The 19-stop map run presented all 960 frames at 52.38 fps with six intervals over 25 ms. Neither run reported Metal errors. These replays test combat and travel elsewhere in town. The three continuous park walks, four entrance approaches and eight camera views test the new area separately.

### Market entrance to Town Hall

Stand by the red telephone box and look up towards the clock. [TownHall.swift](TownHall.swift) models the round stone columns and stepped bases, capitals with carved leaves, tapered finials, segmental brick arches, divided sidelights, bronze council plaque, notice case and iron light brackets. The [April 2024 council survey](https://www.thametowncouncil.gov.uk/wp-content/uploads/2024/06/9b.-Town-Hall-Building-Condition-Survey.pdf#page=2) shows the whole frontage on PDF page 2 and a close view of the plaque, plinth and adjacent window in photograph 17 on PDF page 18. Compare the rendered `build/hall-market.png` with page 2 and inspect `build/hall-entry.png` and `build/hall-capital.png` at walking height. The survey shows the doors open. The game keeps them closed. The upper inscription, relief patterns, colours and light fittings are interpretations. The weathering and entry interior remain unmodelled.

Run `python3 market_camera.py` with NumPy and SciPy to reproduce the comparison. Render PDF page 2 at 3,000 pixels high, then crop 1,780 × 1,218 pixels starting at (214, 620) to compare with the game frame. The script records clicks relative to a smaller crop within that image. Fourteen points on the original building determined a fixed camera with an estimated 79.1° vertical field of view. The camera fit has a median residual of 18.5 pixels and a maximum of 44.0 at the left eaves. Across 14 other approximate landmarks, including the column ends and plaque centres, median projected error fell from 45.1 to 17.9 pixels, with a maximum of 26.8 after revision. Those landmarks informed the geometry. The figures compare projected design coordinates in one perspective and do not measure texture quality, lens distortion or independent survey accuracy. The reference image stays outside the game. With Rasterio installed, add `--render` to the comparison command after the game’s `--test --render` pass to check the actual column widths and positions, door head and both plaque areas in the rendered frame.

Both shafts and plinths stop movement and shots. The door returns timber impacts, the right plaque metal, and the notice case and sidelights glass. The decorative relief, small lamps and joints remain outside the shot mesh. The automated test checks material contacts, both columns, pavement clearance and the two close camera positions.

#### Seating and fittings on the Town Hall apron

Compare `build/hall-seat.png`, `build/hall.png` and `build/hall-flowers.png` with [Tom Bastin’s September 2011 west view, uploaded and adapted by MrPanyGoff](https://commons.wikimedia.org/wiki/File:Thame_Town_Hall.jpg) ([CC BY 2.0](https://creativecommons.org/licenses/by/2.0/)) and the [Mynt Image portrait](https://www.myntimage.co.uk/s/cc_images/cache_40510944.jpg). The reference photos stay outside the app. The 2011 view shows a low arched seat, banded bin, flagstaffs, a high wall light and two no-entry signs. The portrait shows bare poles. The [2024 condition survey cover](https://www.thametowncouncil.gov.uk/wp-content/uploads/2024/06/9b.-Town-Hall-Building-Condition-Survey.pdf#page=2) shows neither pole. The game depicts the summer arrangement with bare poles and flowers. The light is an unlit daytime fitting. The tablet lettering remains a simplification.

The [bench](https://www.openstreetmap.org/node/5604270650) and [bin](https://www.openstreetmap.org/node/5604270649) retain their OpenStreetMap centres. The visible bench in the portrait falls elsewhere. Intersecting its apparent seat centre at pixel (276, 553) with a plane 0.64 m above the market datum gives local east/south coordinates (−18.43, −12.75) m, about 5.5 m from the mapped (−14.29, −16.38) m. Camera fit, ground level, date and identification of the seat are uncertain. The game uses one seat here. Its five timber slats, footplates and iron rings follow the nearby Buttermarket model. The orientations, pole lengths and sign locations are estimates.

The seat blocks walking along its length. Shots can pass under the slats and through both support rings. The native tests also check the bin, sign discs, clearance below the discs, both flagstaffs and the upper light. Run `build/geo/bin/python -B hall_flowers.py` after the render test to check the flagstaffs in the fitted portrait view.

Using the existing 576 × 768 portrait fit, projected pole endpoints differ from four hand-picked reference points by 2.1 to 15.9 pixels. The projected light centre differs by 1.1 pixels. The fittings were designed from this image. A separate scan in the game render finds the shafts 4.5 and 4.0 reference pixels from their predicted lines. The earlier view failed this check. All four reflection atlases were rebuilt.

With the revised apron, the 1080p M4 course 1 controller simulation cleared six drones in six shots with 60 shield remaining. All 873 frames presented at 52.52 fps with three gaps over 25 ms. The overlay tour presented all 960 frames at 51.63 fps with ten gaps over 25 ms, five during selection. All 19 confirmations took a single refresh. These runs used simulated input.

#### Hanging baskets on the market and Cornmarket elevations

Compare `build/hall-flowers.png` with the [Mynt Image Thame photograph](https://www.myntimage.co.uk/s/cc_images/cache_40510944.jpg) on its [venue page](https://www.myntimage.co.uk/events/thame/). The image was used for visual reference only and is not distributed with the game. The two pairs of flowers above the kiosk and council plaque and the two pairs facing Cornmarket use the existing iron scrolls. The side view foreshortens the planting. The number of individual bowls, their depth, the hanging wires, petunia colours and flower density are estimates for summer. The test fires through leaves below the front bowls and checks metal impacts on all eight bowls.

Run `build/geo/bin/python -B hall_flowers.py` after `--test --render`. Optionally pass the local path of the original 576 × 768 JPEG to reproduce the flower measurements. The camera fit uses 17 masonry and window points, excluding flowers. Median error is 6.4 pixels. The original calibration point at the gable peak projected about 32 pixels high and 10 pixels left. The roof comparison below keeps this pose and measures the top of the projecting stone lip. The foreground cars, bench position, sign and street surface also differ.

The checker measures the median position of pink pixels in each planting, using the same colour rule for the photograph and the double-resolution render. The blue channel must exceed 38% of the red value to exclude the no-entry sign. From left to right the centre differences were 2.5, 6.5, 7.6 and 2.8 pixels at photo scale. The flowers informed the model, so this measures alignment with that photograph. The far group contains just 13 qualifying photo pixels. `market_camera.py --render` also checks the two boundaries of each entrance shaft at four heights against the projection of a 290 mm cylinder, including the shadow from the new planting.

### Town Hall telephone kiosk

The [Grade II listing](https://historicengland.org.uk/listing/the-list/list-entry/1047986) identifies the K6, its iron construction, dome, crowns and margin lights. The model uses a [typical restored K6 size](https://www.thetelephoneboxes.com/buy-original-k6-telephone-box-restored.html) of 0.91 m square by 2.54 m high. The front photograph on [page 2 of the 2024 survey](https://www.thametowncouncil.gov.uk/wp-content/uploads/2024/06/9b.-Town-Hall-Building-Condition-Survey.pdf#page=2) shows the placement beside the entrance pier, door handle on the left and narrow panes flanking wider central panes. [Clerks & Councils Direct, November 2024](https://www.clerksandcouncilsdirect.co.uk/content.asp?id=18) reports the conversion to house a defibrillator. [OpenStreetMap node 9344997012](https://www.openstreetmap.org/node/9344997012) also records that use.

The mapped centre falls at (−8.95, −11.69) m in town coordinates. The model moves it 0.40 m to clear the projecting window sill and stone pier. The door faces the market. The lettering, crown relief, interior cabinet, paint and exact position are estimates. The door stays shut and the cabinet is scenery. No operating status is implied.

Inspect `build/kiosk-door.png`, `build/kiosk-side.png` and `build/kiosk-glass.png` after `--test --render`. [Kiosk.swift](Kiosk.swift) checks impacts through the centre of all 72 panes, on the metal rails and uprights, on the solid rear and across the dome. The glass remains intact and stops a shot. The player collides with the square footprint. Tests also walk towards the door, check muzzle clearance, sample the path to the Town Hall entrance and verify the old location is clear. Small trim such as the handle has no separate impact surface.

### Town Hall from Cornmarket

Compare `build/hall-rear.png` with the [street photograph on Komoot](https://www.komoot.com/highlight/4444510) and `build/crossing.png` with [Sandy Gemmill’s southeast view](https://www.geograph.org.uk/photo/3795503). The two intermediate vertices on [OSM way 220669954](https://www.openstreetmap.org/way/220669954) are about 2.88 m from the southeast corners. The Environment Agency surface model minus ground returns approximately 3 m over this strip and about 12 m along the ridge behind it. The model uses a low brick extension, a recessed gable with three upper lights, a blind panel, five side bays and a raised chimney with a circular vent. `build/hall-annex.png` shows the extension directly. Its far half is partly obscured in the photographs. The repeated doors, blue paint, window details, lamp positions, chimney dimensions and opposite side are interpretations. The photographs show different door colours and periods. Temporary scaffolding and stalls are omitted.

Run `build/geo/bin/python hall_camera.py` with NumPy and SciPy to reproduce the camera used for `build/hall-photo.png`. The source is the [768 × 576 Komoot photograph](https://d2exd72xrrp1s7.cloudfront.net/www/000/1k6/1f/1fwtbqsu37s5n480xhpmc83g746hgixbj-uhi49916526/0?crop=true&height=576&width=768). Twelve manually picked points fit the camera. Eight further features excluded from the original camera fit had a median projected error of 7.4 pixels and a maximum of 16.4 pixels. The original fit had a residual of about 23 pixels at its roof apex anchor. This comparison covers approximate architectural coordinates in one perspective. It does not establish survey accuracy or whole-image similarity.

The dormers and chimneys in [TownHall.swift](TownHall.swift) use the rooftop views on [page 16 of the council’s condition survey](https://www.thametowncouncil.gov.uk/wp-content/uploads/2024/06/9b.-Town-Hall-Building-Condition-Survey.pdf#page=16) and the street views above. Look up from the shelter side or inspect `build/hall-dormer.png` and `build/hall-stack.png`. Both sides have staggered slate courses, ball finials, three stone-framed sashes, curved chimney shoulders, lead flashing and a round vent. The profiles are mirrored estimates. The survey shows weathering, moss and slipped tiles that the game does not reproduce. The clock has a raised rim, minute divisions, shaped hands, louvre posts, eaves brackets and spire seams. These details are interpretations. The hands remain fixed at nine.

The shot mesh includes the dormer bodies, pitched roofs, masonry shoulders and caps. The test fires through the face and upper triangle from each side, then checks the open space above the slope, beside the shaft and above the cap. Fine trim, including the ball finials and hands, has no separate impact surface. The vehicle, shop and upper-window reflections were regenerated with the revised geometry.

The chimney vent and cap positions in the southeast Komoot photograph subsequently informed a 0.37 m shift towards the eaves and a 0.23 m reduction in cap height. These two points now project within 0.4 and 5.6 pixels of the measurements. After `--test --render`, run `build/geo/bin/python -B hall_camera.py --render` to check the red masonry in the finished image. At eight separately sampled rows from 65 to 120, the mean absolute horizontal edge error fell from 11.38 pixels at `d550159` to 4.81 pixels. The largest error rose from 15 to 16 pixels at the curved shoulder. This colour test can exclude the pale coping or include weathered stone. It covers one view of one stack.

#### Town Hall ridge and gables

The Environment Agency surface and terrain rasters give a 29.84° pitch and a 12.33 m ridge above local ground from 60 one-metre cells between the dormers and chimneys. The fitted centreline lies 5 cm towards Cornmarket from the game centreline. The OS OpenMap Local SP outline of the main hall gives 4 cm in the same direction and a width of 9.76 m. Using OSTN15 explains the 1.51 m offset previously measured with the approximate transformation. The 9.70 m OpenStreetMap footprint and the surrounding street furniture have stayed in place. These residuals measure local agreement between models, not absolute positional accuracy.

The slate rises from 9.03 m at the eaves to 12.24 m at the ridge over 5.05 m, giving a 32.4° pitch. The previous roof rose from 8.45 to 12.65 m at 39.8°. The new heights balance the survey against the photographed eaves and gable tips. The visible coping sits 8 cm above the slate. The brackets, gutter sections and slate stop at the two dormers. The native test checks 57 heights against the shot mesh.

Run `build/geo/bin/python -B check_hall_roof.py` with `build/os.zip`, `build/surface.tif`, `build/ground.tif` and the images from `--test --render`. With the OSTN15 grid, mean absolute roof height error fell from 0.299 to 0.225 m across all 60 samples. Registering both roof versions to the OS centreline gives 0.297 and 0.227 m.

The three camera scripts retain the original calibration anchors. The table compares the top outer edge of the stone coping with the same marked points in each photograph, in pixels at the reference size. These photographs influenced the reconstruction. The checker also samples the rendered brickwork below the coping and the lower panes and sill of the dormer.

| View | Gable tip error before | After | Eave corner errors before | After |
|---|---:|---:|---|---|
| Mynt Image, `hall-flowers` | 41.2 | 23.1 | 8.6, 2.1 | 16.4, 9.0 |
| Council survey, `hall-market` | 46.1 | 20.6 | 44.0, 43.4 | 17.1, 28.4 |
| Komoot, `hall-photo` | 31.0 | 12.7 | 6.5, 17.5, 8.3 | 21.5, 11.9, 5.2 |

All three gable tips are closer. Both Mynt Image eaves and the nearest corner in the Komoot view are farther from the marked points. That roof comparison predates the separate clock and weather vane revision above.

### Marked stops and East Street Health Centre

The 21 December 2026 Oxfordshire extract of the Department for Transport’s [NaPTAN dataset](https://www.data.gov.uk/dataset/ff93ffc1-6656-47d8-9155-85ea0b8f2251/naptan) contains 33 active marked on-street boarding points inside the playable boundary. Two already have Town Hall models. For the other 31, [bus_stops.py](bus_stops.py) converts British National Grid positions with OSTN15, matches the recorded direction of travel and finds a raised footway on the bus’s left. The pole positions differ from the source points by a median of 2.00 m. The two largest shifts are 7.96 m at Upper High Street and 7.31 m at Thame Park Road. A boarding point need not coincide with a pole. The [DfT definitions](https://beta-naptan.dft.gov.uk/article/how-to-name-bus-stops-in-na-ptan) allow road markings alone. These models assume a flag at each marked point and omit customary and hail-and-ride locations. The printed sheets are illustrative. No live service information is implied.

[Thame Town Council’s 2018 installation report](https://www.thametowncouncil.gov.uk/2018/08/03/new-bus-stops-installed/) and [East Street photograph](https://www.thametowncouncil.gov.uk/wp-content/uploads/2018/08/Health-Centre-bus-stop.jpg) guided the proportions of the bus symbol, green name band, timetable case and pole. East Street also has a recessed bench, hedge and white casements. The other locations share the sign design with their own NaPTAN names. Individual installations, the side of each pole carrying the flag and current street furniture are uncertain. The photo is excluded from the build.

The [Health Centre footprint](https://www.openstreetmap.org/way/98168987) clips the street gables, cross ridges and raised rear roof. Across 1,000 Environment Agency surface samples, median absolute height error fell from 0.72 m to 0.27 m and the 90th percentile fell from 2.97 m to 1.66 m. These are fitting samples. The photograph shows more of the rear clerestory and a more tightly trimmed hedge. Compare the street view in `build/stop-340001619OUT.png` after `--test --render`.

With the project’s geospatial environment, grid and surface raster in place, the following commands reproduce the checks. The public extract changes over time. Review inventory differences before updating the snapshot.

```sh
curl -fLsS 'https://naptan.api.dft.gov.uk/v1/access-nodes?dataFormat=csv&atcoAreaCodes=340' -o build/oxfordshire.csv
build/geo/bin/python -B bus_stops.py build/oxfordshire.csv
build/geo/bin/python -B check_clinic.py
build/geo/bin/python -B check_bus_stops.py
```

The M4 live runs at 1920 × 1080 presented all 3,899 submitted frames. Chinnor Road and Museum Run cleared eight drones each with 100 shield using controller replays. Chinnor Road averaged 52.30 fps with nine intervals over 25 ms. Museum Run averaged 52.50 fps with five. Both recorded 55.47 ms median input sample to presentation. The 19-destination map tour averaged 51.89 fps with eleven long intervals. Physical controller feel remains unverified.

NaPTAN contains public sector information licensed under the [Open Government Licence v3.0](https://www.nationalarchives.gov.uk/doc/open-government-licence/version/3/).

### Cornmarket bus shelter

The [southeast photograph on Komoot](https://www.komoot.com/highlight/4444510) shows six uprights along the road, a dark information case, a shallow curved canopy, a divided litter bin and a stop flag. The [Oxford Bus Company view looking southeast](https://www.oxfordbus.co.uk/adventures-along-400-route) shows the shelter from the opposite direction. I interpreted the long glazed wall as facing the road. Approach along the pavement beside Town Hall to enter the open side. The five long-wall panes and two short end panes each have different reflections from inside and outside, with one shared collision plane. Shots hit the glass and leave it intact.

The stop point in OpenStreetMap marks the kerb. The shelter centre is estimated at 3.77 m along the kerb and 2.40 m towards the building from that point. The outer posts span 4.76 m and the returns are 0.94 m deep. The timetable case, seat, bin and signs are approximations. The printed town plan is an original guide derived from game geography and includes a 50 m scale. The photographs do not establish the current information displayed inside the shelter. The [Traffic Signs Manual marking diagram](https://en.wikisource.org/wiki/Traffic_Signs_Manual/Chapter_5/2009/17) informed the lettering order. The painted bay follows the existing pavement mesh. The road appears wider in the game than in the reference from this angle, so the end of the bay remains uncertain.

Compare `build/hall-photo.png` with the 768 × 576 reference. The `stop_posts` function in [hall_camera.py](hall_camera.py) scans columns 287–451 below the middle rail, at rows 420–454. The core of each post must cover at least 90% of the scan so the interrupted support seen through the glass does not count as another upright. The reference and render each show six posts. The outer pair guided the span. The revised render has a mean horizontal error of 1.0 pixel for the four inner posts and a maximum of 2.0 pixels across all six. This measures the view used to adjust the model. The printed map check uses the scale bar and compares the symbols for Waitrose, Thame Library and the Birdcage with their building centres. Inspect `build/hall-stop.png`, `build/hall-bay.png`, `build/hall-inside.png`, `build/hall-board.png` and `build/hall-post.png` for the pavement and signs. The movement test approaches from both sides. Impact tests cover the seven panes, canopy, bin, stop pole and no-entry sign.

On the M4 at 1920 × 1080 the first Museum Run replay during other checks recorded 51.80 fps with 26 intervals above 25 ms. A separate replay recorded 52.22 fps with 14 such intervals. All 1,503 submitted frames presented in the second run, but median sample-to-presentation time rose to 53.44 ms with two earlier frames usually waiting at input polling. Both runs cleared eight drones in 15 shots with 100 shield. The 18-stop map tour recorded 52.47 fps with four intervals above 25 ms. These measurements do not isolate the effect of the shelter geometry.

### Town Hall side windows and brick piers

The [council’s condition survey, page 18, photographs 15 and 16](https://www.thametowncouncil.gov.uk/wp-content/uploads/2024/06/9b.-Town-Hall-Building-Condition-Survey.pdf#page=18) shows a wide brick foot, stone mullions, inset painted sashes and three rows of panes below the meeting rail. The lowest panes obscure the view of the vertical blinds. The [southeast photograph](https://www.komoot.com/highlight/4444510) shows the brick arch rings, stepped buttresses, curled brackets and floodlights. The model omits temporary scaffolding, market stalls and the small paper notice. No photograph is packaged in the game.

Each of the ten side bays now has an outward reflection capture shared by its two arched openings. The window shader uses slats 21 cm behind the glass and a blurred street reflection in the stippled bottom row. These depths, materials and the repeated details on the less visible Buttermarket side are estimates. Shot tests trace 100 paths across both sides, checking the position and material of the glazing, painted bars, sandstone mullions, brick piers and metal brackets. The windows remain closed.

Inspect `build/hall-sash.png`, `build/hall-upper.png`, `build/hall-pier.png` and `build/hall-scroll.png` after rendering. The `hall_camera.py --render` check measures the three lower sashes and distinguishes the vertical blind seams from the frosted row. In the 768 × 576 Cornmarket comparison it averages columns 354–394 along the slope of the window rails. The peaks in the photograph are at rows 218, 237 and 253. The same bay informed the new rail heights, so this measures agreement with the reference used for modelling. The old render gave 213, 230 and 248. The revised render gives 216, 236 and 253, reducing the mean absolute error from 5.67 pixels to 1 pixel.

### Town Hall cycle parking

[OpenStreetMap node 6763792194](https://www.openstreetmap.org/node/6763792194) marks an uncovered cycle stand area with capacity for 16 bicycles. [Figure 37 on page 49 of the council’s design code](https://www.thametowncouncil.gov.uk/wp-content/uploads/2024/05/8c.-Thame-Detailed-Design-Codes-LR-Publication-06032023.pdf#page=49) shows bikes, a rail with notices and three silver hoops on the Buttermarket side. It also shows a blue door facing the lane, a green bin and a one-way sign. The annex now has a window in the previously inferred third door position facing Cornmarket.

[CycleParking.swift](CycleParking.swift) interprets the capacity as eight two-sided stands, with one dark stand at the mapped point. The three silver stands share two base rails near the annex. Spacing of the dark stands, rail details, bin shape and four parked bikes are illustrative. The tyres follow the levels of the paving under their respective axles. Movement uses simple barriers. Projectile and visibility queries test the actual triangles of the nearby parts, leaving gaps between the bars open. The bicycles are stationary scenery.

Run `build/geo/bin/python -B check_cycles.py` after `--test --render` with the local `thame.osm` extract. Compare `build/cycle-photo.png` against figure 37. Fifteen architectural anchors fit the camera with a median residual of 11.2 pixels and a maximum of 44.1 pixels at the roof apex in a 739 × 825 crop. Inverting the projection at pavement level gives the approximate positions of the outer silver stands. The six visible legs have a mean absolute horizontal offset of 3.75 pixels from the photograph. This measures the fit to the same photograph used for placement. It does not establish dimensional accuracy. The fitted camera height is a comparison parameter, independent of player eye height. The walkable views are `build/cycle-row.png`, `build/cycle-side.png`, `build/cycle-front.png` and `build/cycle-corner.png`.

### Streets, junctions and pedestrian refuges

[streets.json](streets.json) is derived from © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright) under [ODbL 1.0](https://opendatacommons.org/licenses/odbl/1-0/). Use the same `thame.osm` extract as `map.py`. After rebuilding town.json, survey.json and paving.json, run the commands below. The checker uses the OS OpenMap Local archive supplied by `fetch-survey.sh`. Offline game builds use the checked-in geometry.

```sh
build/geo/bin/python roads.py
build/geo/bin/python check_roads.py
build/geo/bin/python check_passages.py
build/geo/bin/python check_footways.py
bash build.sh --bake-all
swiftc -O check_atlases.swift -o build/check-atlases
build/check-atlases
```

Run the full bake in a clean working copy with a private build directory. It overwrites the generated files in that copy. The script compiles once, signs the app before each capture, and packages each new atlas before starting the next pass. It runs vehicles, water, shop glass and residential windows in that order, then generates the walking grid, verifies the final signature and runs the native tests. The individual options `--bake-cars`, `--bake-water`, `--bake-glass`, `--bake-homes` and `--bake-walk` remain available. The atlas comparison requires the ASTC resources generated with Xcode’s textureconverter.

The scenery build with Church Meadow and the tennis courts refreshed 11,736 reflection views. The walking grid and capture positions reproduced exactly. The lower outbuildings expose more of the skyline in the residential glass. Thin overhead wires can break into dots in a 96-pixel water reflection. The 14 compressed mip levels used 244,645,888 bytes on the M4, compared with 984,367,104 bytes for the decoded textures.

All four reflection captures call [ReflectionAtlas.swift](ReflectionAtlas.swift) before writing. If more than 0.1% of the uncompressed pixels are bright magenta, the export fails and preserves the existing atlas. SceneKit can draw this colour when a material fails to compile. The test suite checks a red control image and a deliberately corrupted sample. This catches widespread shader failures but can miss a small affected surface.

After rendering, the checker also reads `build/courses.json`, exported from the live simulation data. All 863 points sampled at one-metre intervals along the four additional routes land on asphalt. The lines lie inside the game boundary and the largest sampled offset to a corresponding OpenStreetMap road axis was 1.58 m. Comparing with the same named OS road gave median offsets of 0.23 m on Chinnor Road, 0.59 m on the Museum Run and 1.37 m along Cromwell Avenue. Bertie Road had no matching OS name. The median distance to the nearest OS road axis was 2.36 m, so the Business Park comparison is less conclusive. These distances refer to the route between drone anchors, not the player’s actual path.

The generator omits centre dashes on ways marked `lane_markings=no`, including [Park Street at Elms Park](https://www.openstreetmap.org/way/72455473). The short double yellow lines here follow the entrance photograph. Their extents are estimated.

The generator joins 818 motor-road ways, rounds corners and subtracts carriageways, parking and detailed market paving from raised footways. It uses 65 explicit sidewalk tags, including changes of side, and estimates the rest from road class. One-way streets are narrowed and lose their footways unless listed. Churchill Crescent, Hampden Avenue and Broadwaters Avenue keep a full width and a pavement on each side, as street-level views show. The 314,832 m² of road and 118,071 m² of raised footway include scenery beyond the play boundary. The joined pedestrian paths are measured separately. Widths, entrances, line lengths and pavement edges are approximate. The southern terrain grid extends to 1,140 m from the origin to cover the full Wenman Road edge. The play boundary is unchanged.

The asphalt mesh originally overlapped 88 mapped building footprints inside the boundary. Trimming road buffers against the walls removes about 208 m². The remaining 139 m² runs through six covered drives in five buildings. The source is the bundled OpenStreetMap extract, specifically ways [1035876453](https://www.openstreetmap.org/way/1035876453), [1035876461](https://www.openstreetmap.org/way/1035876461), [1035876510](https://www.openstreetmap.org/way/1035876510), [1038748874](https://www.openstreetmap.org/way/1038748874), [1038773716](https://www.openstreetmap.org/way/1038773716) and [1236327645](https://www.openstreetmap.org/way/1236327645). The last three carry private access or vehicle restrictions. In-game traversal implies no right of access.

The entrances follow shared building and driveway vertices. Clear widths of 2.56 m for the one-way pair and 2.90 m elsewhere, ceiling levels, beams, lighting and finishes are inferred. The checker intersects all 22,269 shipped asphalt triangles with the solid portions of the mapped and survey buildings. Native tests traverse each drive and check sightlines, side walls and overhead collision. After `--render`, run `build/geo/bin/python check_passages.py --renders` to check exit visibility and floor shadows in the six `build/drive-<way>.png` images and the reverse view in `build/drive-high-street.png`.

Seven mapped mini-roundabouts use white discs and clockwise arrows. Their 2.52 m diameter is an estimate within the range in the [Department for Transport guidance](https://assets.publishing.service.gov.uk/media/5a75806ae5274a1622e224ab/mini-roundabouts-report.pdf#page=9). [Figure 33](https://www.thametowncouncil.gov.uk/wp-content/uploads/2024/05/8c.-Thame-Detailed-Design-Codes-LR-Publication-06032023.pdf#page=47) and [figure 86](https://www.thametowncouncil.gov.uk/wp-content/uploads/2024/05/8c.-Thame-Detailed-Design-Codes-LR-Publication-06032023.pdf#page=81) of the design code informed the Bell Lane frontage paving and roundabout treatment. The surrounding façades, hatch markings and exact kerb lines still differ. The eight mapped crossings tagged with a refuge have paired bollards. The islands, ramps and buff tactile flags use inferred dimensions. Flags require enough continuous pavement. The detailed market crossing has its own layout.

The checker sampled the bundled motor-road axes every 5 m inside the boundary. All 11,306 points intersected the asphalt mesh within 2 mm and none fell on its raised footways. This checks internal continuity. For 7,325 samples on named roads at least 5 m wide, the distance to the nearest OS OpenMap Local road axis had a median of 1.20 m and a 95th percentile of 5.41 m. This comparison can match a nearby road. The largest discrepancy was 50.70 m on Marston Road. Restricting the comparison to matching names left 6,922 samples on 162 names and gave a median of 1.22 m and a 95th percentile of 15.00 m. The greatest same-name discrepancy, 438.48 m on Howland Road, was 2.24 m from another OS axis. The two sources differ in coverage and naming. No automatic alignment was applied.

The Mac tests verify ramp heights, bollard collision, pavement impacts, one-sided paving on Southern Road and open space around the mini-roundabouts. After rendering, inspect `build/double-mini.png`, `build/north-circle.png`, `build/cornmarket-mini.png`, `build/bell-lane.png`, `build/upper-high.png` and `build/refuge.png`.

#### Mini-roundabout approaches

[Roads.swift](Roads.swift) adds 22 metal posts and 57 painted blocks at the seven OpenStreetMap mini-roundabouts. In Explore follow Cornmarket past the bookshop toward the Black Horse, or walk the paired High Street junctions by the museum. Figure 86 in the town design code shows a dark post at the yellow frontage. The game uses dark posts around Cornmarket and the museum, with galvanised finishes farther out. Individual post positions, finish, mounting height, brackets and wear are estimated. The three western service-road signs are inferred from the mapped junction type, without street-level confirmation.

[Chapter 3, section 4.6](https://assets.publishing.service.gov.uk/media/5c78f895e5274a0ebfec719b/traffic-signs-manual-chapter-03.pdf#page=37) informed the 600 mm blue plate, clockwise arrows and left-side placement. [Chapter 5, figure 6-3](https://assets.publishing.service.gov.uk/media/5c4ace6ded915d38a0611abc/traffic-signs-manual-chapter-05.pdf#page=65) shows the single entry line. The [diagram 1003.3 dimensions](https://www.legislation.gov.uk/uksi/2016/362/images/uksi_20160362_en_241) give 700 × 500 mm blocks separated by 300 mm. Contains public sector information licensed under the [Open Government Licence v3.0](https://www.nationalarchives.gov.uk/doc/open-government-licence/version/3/).

The generator follows each approach bend and excludes the one-way exit onto Rooks Lane. Posts stand 42–52 cm from the asphalt. It aims for a sign 1.5 m before each entry line. At East Street by King’s Road it moves the post back and the paint forward to keep the dropped kerb and [island](https://www.openstreetmap.org/node/9767513570) clear. Along the mapped road axes the resulting distances range from 1.32 to 6.04 m. These are measurements of the game geometry.

After `--test --render`, run `build/geo/bin/python -B check_mini_signs.py`. The checker reads incoming directions directly from `thame.osm`, verifies every block against the asphalt triangles and all 16 island bollards, and measures the three arrow centres on the rendered sign. For the optional image comparison save the chapter 3 PDF as `build/signs.pdf` and run

```sh
pdftoppm -f 37 -l 37 -singlefile -scale-to 5600 -x 1740 -y 3490 -W 510 -H 540 -png build/signs.pdf build/plate
build/geo/bin/python -B check_mini_signs.py --plate build/plate.png
```

Measured on a 250-pixel disc, the arrow centres were within 3.5 pixels of figure 4-24. The intersection over union of the arrow masks was 0.793. The test removes perspective foreshortening by scaling the plate to a circle and excludes the white rim. Native tests check metal impacts from both sides, empty space beside the post, walking clearance and the painted approaches. Inspect `build/mini-face.png`, `build/mini-back.png`, `build/mini-corn.png`, `build/mini-museum.png`, `build/mini-park.png`, `build/mini-east.png` and `build/mini-service.png`.

On the M4, simulated controller replays of Cornmarket and Museum Run at 1920 × 1080 presented all 1,132 and 1,514 frames respectively at 52.70 fps. Neither run had a frame interval over 25 ms. Median input sampling to presentation was 36.35 and 36.12 ms. Both finished at full shields. These tests exercise rendering and simulated input on this Mac. They exclude physical controller and display response time.

### Street lighting along mapped lit roads

Start **04 Lea Park** and follow Cromwell Avenue around the bend. The new tapered posts have road-facing brackets, a maintenance hatch, an identification strip and a bevelled head with twin diffusers. The lamps are unlit in daylight. They cast shadows, block movement and intercept shots on the shaft, bracket and housing. The empty space under the arm stays open. See `build/column-26.png` and `build/column-26-head.png` for the street and underside views.

[lamps.py](lamps.py) uses the local OpenStreetMap extract, generated kerbs and obstacles. Only [node 13006865988](https://www.openstreetmap.org/node/13006865988) and [node 13006865991](https://www.openstreetmap.org/node/13006865991) provide individual post locations within the boundary. The remaining 113 are visual estimates along named road sections explicitly tagged [lit=yes](https://wiki.openstreetmap.org/wiki/Key:lit). The tag describes road lighting and gives no individual locations, heights or spacing. No restricted council asset coordinates are used.

| Road | Mapped posts | Estimated posts |
|---|---:|---:|
| Cromwell Avenue | 0 | 35 |
| Croft Road | 0 | 12 |
| Vane Road | 0 | 10 |
| Oxford Road | 0 | 22 |
| Tythrop Way | 0 | 33 |
| Western Bypass | 2 | 1 |

[Oxfordshire’s lighting standards, Annex A](https://mycouncil.oxfordshire.gov.uk/documents/s78327/CA211025%20Part%20Night%20Lighting%20ANNEX%20A2_Electrical%20Procedure%2017.01.19_V2.0%201.pdf#page=10) guided nominal heights of 6, 8 and 10 m. Actual equipment may predate these standards. The estimated layouts alternate sides where possible at a target spacing of 4.6 times the column height. Each proposed post stands 54 cm beyond the modelled half-width. The fitting process shifts the post along the road, tries the other side or skips it to avoid obstacles. On the bypass it keeps posts on the playable side. The two mapped posts retain their source locations to within a centimetre in the game projection. One is partly screened by vegetation. The older Wenman Road and Church Road models remain separate.

Run `build/geo/bin/python -B lamps.py` after rebuilding the roads, surveyed buildings, vegetation, parking and bus stops. Rebuild the app and reflection atlases after changing the placement file. The audit checks source tags and positions, the direction of the brackets, separation from carriageways, clear approaches and rendered diffuser contrast in 12 close views. It verifies model registration and visibility. It cannot establish the true count or location of the inferred columns.

```sh
build/Thame.app/Contents/MacOS/Thame --test --render >build/columns.log
build/geo/bin/python -B check_lamps.py build/columns.log
```

Ten columns are within 7 m of the Lea Park route. The M4 live 1920 × 1080 controller replay cleared ten drones in 19 shots with 60 shield. It presented all 1,795 submissions, with median sample to presentation of 36.36 ms. The 19-destination map tour presented all 960 submissions. Both runs averaged 52.70 fps with no intervals over 25 ms. These are individual runs with simulated controls.

### Road and pavement materials

[Materials](Materials) contains the original 2048 × 2048 diffuse and DirectX normal maps from Poly Haven, released under [CC0](https://polyhaven.com/license). [Asphalt 02](https://polyhaven.com/a/asphalt_02) by Rob Tuytel covers 3 m per side. [Asphalt 04](https://polyhaven.com/a/asphalt_04) by Sergej Majboroda and Jenelle van Heerden covers 4.04 m per side. The scans show generic surfaces. Wear, cracks and repairs are illustrative. The flagstones keep their own colour, joints and dimensions and borrow fine surface detail from the second scan. The simulation uses dry daylight, so the road lacks the wet reflections visible in the northwest Town Hall photograph.

The renderer uploads four shared mipmapped textures as the world loads. [Ground.swift](Ground.swift) blends rotated samples in town coordinates so adjacent meshes share a continuous finish. Paint and gutter channels sample the same aggregate as the carriageway. The fine normals affect direct light while the original mesh still determines shadow positions, walking height and collision.

[Parking.swift](Parking.swift) and [BusinessPark.swift](BusinessPark.swift) use the same car park polygons and painted strips for rendering and ground impacts. The 19 mapped lots include Upper High Street, which retains its darker road finish. The remaining lots and the four broad yard surfaces on Bertie Road use a lighter asphalt finish with the 3 m scan for aggregate and a second sample of Asphalt 04 spread over 17.3 m for uneven weathering. Worn bay paint lets some of the aggregate show through. The tones and wear are illustrative. The aerial establishes the extent and general appearance of the paved yards but cannot resolve the position of individual cracks.

Previously the standard 50 mm road height placed impacts 36 mm above the business park yard and 16 mm above ordinary parking surfaces. In the affected grid cells the game now checks mapped roads, drives, paths and parking surfaces in descending height order below the existing raised paving. Seven vertical test shots check the two parking finishes, the 49 mm paint surface, a 50 mm lane crossing a car park and the 40 mm footpath above the adjacent parking surface. The two overhead cameras in the northern car park straddle [footway 1038793794](https://www.openstreetmap.org/way/1038793794). The local OpenStreetMap extract gives no surface tag for that path or for [footway 40521403](https://www.openstreetmap.org/way/40521403) at Southern Road. Their width and the lighter finish are estimates. The tolerance is 0.26 mm against the digital mesh. These checks do not measure real paving thickness.

At Southern Road the mapped centreline of 40521403 cuts across bays 1559129773 and 1559129774. The game retains both aisle junctions and bends the crossing 2 m towards the roadside kerb. This is a local interpretation of the conflicting geometry. The nominal 1.8 m strip clears both bays by at least 18 cm. The adjoining raised footway and road cover part of that strip, so its exposed width varies. The charging spaces use brighter 100 mm lines. The native test samples the route and two parallel tracks 50 cm either side for clearance and ground height at intervals of at most 8 cm. [check_cars.py](check_cars.py) reprojects the original and revised crossing into `build/bays-plan.png` to check the visible change beside the plug marking.

After `--test --render`, inspect `build/aggregate.png`, `build/flags.png`, `build/hall-bay.png`, `build/bertie-parking.png` and `build/kerb.png`. Run `build/geo/bin/python -B check_ground.py` to check two overhead views of each surface. Moving the camera about 7 cm east should shift the road, forecourt, car park, footpath, slab and sett detail 32 pixels west in the centre of each image. The test measures the displacement and correlation of high-frequency detail at six locations.

The six measured shifts were all 32 pixels, with correlations from 0.962 to 0.997. The least visible charging bay edge improved from 35% of the projected samples in the first textured build to 90% after moving the crossing and brightening the lines. The median was 95%. Two scripted 1080p Business Park replays on the M4 presented all 2,975 frames at 52.70 fps without an interval over 25 ms. Both recorded about 55 ms median input sample to presentation. This excludes the physical controller and display.

### Cornmarket and High Street paving

[paving.json](paving.json) derives from the same © OpenStreetMap contributors extract as town.json, under ODbL 1.0. Use `build/geo/bin/python paving.py` from the repository root with `thame.osm`, the corresponding `town.json` and the Python environment from fetch-survey.sh. The generator records ten OSM way IDs, checks the selected endpoints, unions adjoining pedestrian areas, preserves the opening into the car park and checks triangle areas. The game loads the result offline. After an OSM update, revisit edge selections if the assertions fail.

The mesh includes 5,836 m² of raised surfaces, 1,816 m² of carriageway and 441 m of detailed kerb. The figures include estimates. The Town Hall island and northeast pavement follow mapped pedestrian polygons. The southwest strip uses a 3.4 m offset from the road centreline and an estimated 8.1 m depth. At No. 12 Cornmarket a 29 m² extension finishes the strip at the mapped corner of the building. The continuous asphalt replaces the earlier dashed markings alongside the hall. The nominal 95 mm step, flag sizes, joints, bitumen finish, channel and drain positions are illustrative. The Cornmarket crossing is modelled separately. Other dropped crossings, road markings and the ends of the street still need survey work. Some paving extends beneath buildings.

The collision query uses the triangulated walking surface for ground impacts, with a short smoothing interval for the camera when stepping up and down. Fine details such as kerb bevels and drain grilles have no independent collision. Build tests walk over the edge in both directions, check the pavement below the telephone box and bench, and verify ground contact and all six challenge positions. Inspect `build/kerb.png` after rendering for the bend and drainage channel at the market-facing corner.

The flagstone and brick paving shader projects each pixel onto both course axes before staggering the rows. It filters the dark central joint and pale worn edges separately, then blends the tones of adjacent slabs at their boundaries. This keeps the long joints continuous when viewed nearly edge-on. The dimensions are illustrative. The flagstones use a 762 × 508 mm module and the smaller blocks use 205 × 104 mm.

Run `build/geo/bin/python -B check_flags.py` after `--test --render`. Two Town Hall cameras 41 mm apart each render at 900 × 600 and 2700 × 1800. The test averages each 3 × 3 reference patch and measures brightness error on the paving, excluding the road and building. It checks reference contrast and verifies the staggered joint positions in both overhead registration views. Against the same pre-change high-resolution captures, root mean square error in the grazing strip fell from 7.64 to 2.44 and from 7.62 to 2.43 on a 0–255 scale. The near strip improved from 4.50 to 1.41 and from 4.53 to 1.43. The automated test uses fresh references from the current build. These checks cover two still positions, with no direct measurement of temporal shimmer.

### Shop glazing and Cornmarket

The glass pass covers 283 panes at 60 capture positions across shops, shelters and the telephone kiosk. Two positions serve the pharmacy. The generator samples each candidate's outward centreline every 27 cm to 2.7 m against the full footprint index. At the diagonal entrance to No. 6 the test checks the line of sight from the capture point to the inset glass. Where the café bay faces the passage wall, the test follows the open court instead and checks two rays to the glass. This excludes the recess behind the infill at [way 152497805](https://www.openstreetmap.org/way/152497805) and the shared wall between [way 1038773710](https://www.openstreetmap.org/way/1038773710) and [way 1038773711](https://www.openstreetmap.org/way/1038773711). The test checks the opening at the centre only. It cannot confirm shop occupancy or the full frontage width. Display cases sit behind the wall plane, with depth reduced near footprint corners. Shelving, stock, clothing, lights and signs are illustrative. Shops remain closed to the player. The existing footprint walls still stop movement and shots, so glass cannot be broken and the shallow rooms cannot be entered. At 48 m from each 20 m rendering cell, small goods switch to coloured front faces and labels. These disappear at 155 m. The shelves remain. The full stock uses 51,180 triangles and the distance model uses 8,268. Compare `build/stock-full.png`, `build/stock-flat.png` and `build/stock-empty.png`. At the fixed Superdrug camera, summed absolute RGB error relative to full detail was 27.1% of the error with empty shelves. This tests the meshes at one angle, without measuring transition timing. The display cases do not represent surveyed interiors.

[Shops.swift](Shops.swift) and [HighStreet.swift](HighStreet.swift) furnish the Superdrug, Boots, Morrisons Daily and Sainsbury’s shelves with cartons, jars and bottles. Ten-sided profiles give the bottles shoulders and separate caps. A common material draws three abstract paper and ink designs in package coordinates. The flat versions retain the cap shape, shoulder slope and print. The products, colours and arrangement are illustrative. No inventory or label artwork was taken from the shops.

[check_windows.py](check_windows.py) measures the printed bands on a Superdrug bottle in both shelf meshes. It also checks the cap width and the contrast between the oval label and blue plastic in the supermarket close-up. The fixed views test whether these details remain visible through the glass. They do not measure real-world product dimensions.

On the M4 with 2× MSAA at 1080p, the High Street controller replay ran at 43.20 and 43.37 fps with the new stock and 44.84 fps with the previous build between them. The corresponding median GPU times were 12.10, 11.73 and 11.57 ms. The two revised runs both had more intervals over 25 ms than the control (163 and 161 versus 135). These short runs suggest a possible performance cost. They include the whole scene and cannot isolate shelf rendering. Museum Run presented all 1,413 frames at 48.23 fps.

#### Measuring the cost of shelf detail

Run `build/Thame.app/Contents/MacOS/Thame --profile-shelves` from the repository root, followed by `build/geo/bin/python -B check_shelves.py`. The app saves 24 images and `build/shelves.csv`. The six route cameras face the next High Street target anchor from the start and each preceding anchor. Two more cameras look at the same supermarket window from 2.7 m and 19 m away.

Each 1080p view uses 2× MSAA and the gameplay contact shading pass. The three modes switch to flat goods at 48 m (current) or 28 m (early), or hide the shelf stock entirely (empty). Baked reflections stay fixed. Six warm-up rounds at each camera precede 36 measured rounds cycling through all six possible orders. The checker compares GPU command times within each round, excluding image readback. The 216 route pairs per comparison exclude the two supermarket checks. These offscreen measurements omit the weapon, live drone, input, HUD and display queue. Use the live replay for frame pacing.

On the M4, switching to flat goods at 28 m shortened the median paired route render by 0.006 ms and 0.013 ms in two runs. The middle half of the paired differences spanned roughly −0.35 to +0.36 ms. Hiding all merchandise saved less than 0.001 ms in the first run and 0.073 ms in the second. The earlier switch changed five route views by more than six channel levels, with up to 633 affected pixels per frame. The game retains the 48 m switch. These measurements provide little evidence that shelf detail explains the live slowdown.

`Reflections.jpg` contains 249 views rendered by this game, including nine for the kiosk and 18 for each of the two bus shelters. Each frontage uses three 90° views at 512 × 512 pixels, taken just outside the glass with the player, targets and reflective surfaces absent. The material reflects the viewing direction into those views and blends the result over the physical display. It assumes a nominal 22 m distance for lateral parallax. Nearby objects can slide in the reflection. The live drone pass adds the target separately. The player remains absent. Rebuild the atlas after changing shop order, geometry, lighting or scenery with `bash build.sh --bake-glass`. Normal builds copy the existing file. Run `build/geo/bin/python check_windows.py` to flag unusually flat reflection captures. Inspect `build/boots.png`, `build/display.png` and `build/terrace.png` after rendering.

[Figure 39 of the Thame design code, page 51](https://www.thametowncouncil.gov.uk/wp-content/uploads/2024/05/8c.-Thame-Detailed-Design-Codes-LR-Publication-06032023.pdf#page=51) shows two pale Sainsbury’s frontages with different eaves and a pair of dormers on the left. Compare `build/supermarket.png`. Both sides now carry the shop name. Profiles through the Environment Agency surface model at roughly two-metre intervals along the frontage show peaks around 8.3 and 9 m above local ground. Two supplementary roof ranges rise 2.01 and 2.72 m over the 6.301 m roof model for OSM way 158796971. Rendering and shot contacts share these planes. The dormers, chimneys and shop frames are visual details. The original flat fit remains under both ranges and in the roof statistics. The market stalls, adjoining buildings, foreground surfacing and camera location differ from the photograph.

[OSM node 5615082850](https://www.openstreetmap.org/node/5615082850) identifies a button-operated pelican crossing at the starting position. Version 3 in the local extract dates to 23 March 2023. Its coordinates (51.7473002° N, 0.9781420° W) project to (14.0905, 36.6212) m in the game grid. The crossing centre is rounded to (14.09, 36.62) m. This checks registration against the map, with no independent measurement of pole locations. See `build/crossing.png` and `build/buttons.png`. The [Department for Transport crossing diagram on PDF page 144](https://assets.publishing.service.gov.uk/media/656ef4271104cf0013fa74ef/know-your-traffic-signs-dft.pdf#page=144) informed the stud rows and zig-zags. Pole positions, stop lines, paint lengths, signal heads, kerb ramps and tactile paving are approximations. The walking and standing figures, angle of the button box, round poles, visors and button travel are modelled by hand. Reflections show the unlit hardware. Build checks cover both ramp heights, pole collisions and a clear route between the pavements.

The Explore interaction follows the [Camden Council description of a pelican crossing](https://www.camden.gov.uk/en/road-safety-pedestrian-crossing) and the [traffic modelling guidelines, section 6.4](https://www.eastleigh.gov.uk/media/8588/cd49.pdf#page=40). The in-game timings are estimates. After a request, traffic has two seconds of green, three of amber and one of red before the green walking figure appears for six seconds. Flashing amber and flashing green follow for four seconds. The game has no moving road traffic or audible crossing signal. The type and timing of the current Thame installation have not been verified on site.

Run `build/geo/bin/python -B check_pelican.py` after `--test --render`. The two cameras in `pelican-post-*.png` and `pelican-road-*.png` face opposite kerbs. The test samples the traffic lamps, both pedestrian displays, WAIT lettering and button movement across eight stages including reset. See `pelican-prompt.png` for the pavement view.

### Swan Walk, 9 Upper High Street

From Town Hall, head southeast along High Street to the Upper High Street car park. Look for the white Swan lettering above the carriageway on the northeast side. Walk beneath the hotel, follow the bend through the paved shopping court and turn right into the second covered passage to the service lane.

[Swan.swift](Swan.swift) follows the two ends of each mapped opening through [the hotel](https://www.openstreetmap.org/way/1035876449) and [the rear wing](https://www.openstreetmap.org/way/1035876496). The [pedestrian area](https://www.openstreetmap.org/way/1035876459) supplies the paving edge, including the shop recesses. The rear wing uses two ridges fitted to the lidar surface. The hotel uses its surveyed footprint with separate ridges guided by the lidar surface and the street photograph. The contact geometry uses the two separate ground-floor wings, lined passage walls and soffits. The 1.64 m and 1.75 m trims along the wall edges, ceiling heights of 3.08 m and 2.43 m relative to each building base, and 132 mm paving rise are estimates. The rear opening wraps around two corners, so the clear width is smaller than the sum of its trims.

Compare `build/swan-hotel.png` and `build/swan-market.png` with [Fields Commercial’s street photograph](https://as-images.imgix.net/b73f777b7f5f47a55e1b4bc0e602cccc-IMG_3582.JPG?fit=crop&h=1260&w=1890). The asymmetrical central bay, lettering, plinth and window layout use that view. [Historic England entry 1047908](https://historicengland.org.uk/listing/the-list/list-entry/1047908) describes the brick colours, sash divisions, carriage doors and casements. Contains public sector information licensed under the [Open Government Licence v3.0](https://www.nationalarchives.gov.uk/doc/open-government-licence/version/3/). [Chandler Garvey’s Unit 9 particulars](https://propertylinkassets.estatesgazette.com/images/20241023/22-116264950.pdf) describe nine retail units and the covered access. Individual shop positions, finishes and open gates are interpretive. The chimney, brick colours and individual fired headers are estimates. The location of every brick is not known. No reference photograph is bundled.

For a closer comparison use `build/swan-photo.png`. I estimated the camera from the corners, roof and carriage opening in the 1,890 × 1,260 Fields Commercial photograph. The camera lies at (133.975, 99.321) in local east and south metres, 1.65 m above the hotel’s terrain datum, with a vertical field of view of 41.52°. This is a fitted viewpoint. The original focal length, possible lens correction and precise camera position are unknown.

[check_swan.py](check_swan.py) looks for the widest continuous white sill bands in nine strips through that view. It scales the 1,200 × 800 render back to the photograph’s pixel grid. The mean absolute vertical difference fell from 57.02 to 4.17 source pixels. The same image informed the window placement. This tests the fit of those sills in one projection and leaves differences in the roof, street furniture, vehicles, lighting and brick weathering.

In `build/swan-iron.png`, look up at the two-sided enamel sign, scrolls and support wires. The swan is drawn from curved strips. The small Union flag shares its pattern with the flag at Pearce Gardens. The cloth moves in the wind and projectiles pass through it. The metal board, hangers and rail use their rendered triangles for impact tests. Two entries on the directory board come from [Thame Town Council’s shopping guide](https://www.thametowncouncil.gov.uk/visit-thame/eat-drink-shop/). The lettering and directory combine references from different dates.

The mapped route is 53.72 m long, with covered sections of 8.48 m and 7.52 m and a 127.51 m² courtyard. Run `--test --render` to exercise continuous first-person movement in both directions, check six lines of sight, wall and ceiling impacts, and save the street views plus `build/swan-inside.png`, `build/swan-court.png` and `build/swan-rear.png`.

At the rear of Swan Walk, [the mapped footway](https://www.openstreetmap.org/way/1035876435) runs from a corner of the opening to the centreline of the service lane. In the stored OSM extract the way has no surface or gradient tag. The game uses the existing 1.75 m opening cuts and the actual asphalt edge in `streets.json`. The 3.80 m wide join, stone courses and 82 mm drop over the last 0.98 m are inferred. The hotel photograph documents the other end of the walk.

The previous covered path extended 40 cm past the opening at exactly the same height as the outdoor footway. The two surfaces could compete for the same pixels. The stone landing replaces that overlap and follows the bend in the wall. The two terrain batches contain 5.8473 m² of upward-facing paving. The native test checks the final vertex elevations, projected area, and 399 ground and impact heights across the slope. Walking, footsteps and shot contacts use the same gradient.

Compare `build/swan-rear.png` from the lane with `build/swan-exit.png` from inside the rear opening. The landing test in `check_swan.py` projects the service-road edge from the exported road mesh and finds the asphalt-to-stone transition in each image. Across 39 and 71 samples respectively, maximum errors were 0.51 and 0.85 pixels. This measures agreement with the game’s road mesh. There is no independent survey of the landing.

The automatic gable gave a 7.055 m wall height that concealed much of the dormer. The hotel now keeps a separate 6.38 m eave height for both wings, with a higher centre over the carriage opening. The left ridge runs parallel to the street, 3 m behind the façade. The central and right hips run back towards Swan Walk. A lower ridge follows the angle of the courtyard return. The game checks five downward hits against these roofs and the dormer, along with the passage clearance tests.

Run `bash fetch-grid.sh` once if needed and `build/geo/bin/python -B check_swan.py` after rendering. The check compares `build/swan-shell.json` with the Environment Agency surface at 140 pixel centres at least 0.8 m inside the hotel perimeter. With OSTN15 registration, mean absolute height errors are 0.860 m for the automatic model, 0.570 m for the previous hand-built shell and 0.352 m for the revised shell. The 90th percentile fell from 1.297 m on the previous shell to 0.709 m. The same lidar informed the model, so this measures agreement with the survey. It cannot verify current conditions or heights beneath the roof.

The photograph check also samples the skyline every 30 source pixels from x = 360 to x = 1500. At each position it takes the median of five adjacent columns where sky gives way to warm tile or dark trim. Across 39 positions the mean absolute vertical difference fell from 23.33 to 10.21 source pixels. The largest remaining difference is 57 pixels near the dormer. The sky threshold can miss light trim and the original camera pose remains approximate. These results apply to the calibrated street view only.

#### Swan Walk challenge

Course 8 follows five mapped footways and the first bend in the service lane. The route preview cuts openings through both building outlines using the same wall plans as player collision. Explore and combat label the passages and courtyard **Swan Walk**. The source data spells the adjacent service road “Swann Walk”. Flight paths, armour and the order of the encounters are game design choices.

Run `build/geo/bin/python -B check_swan_course.py` after `--test --render`. It reconstructs the path from the exported roads and checks all ten markers at both menu sizes. The sampled maximum centreline deviations are 0.18 m on the footway and 0.40 m on the lane. These measure how closely the straight segments between encounters follow the map, independent of survey accuracy. The route stays at least 534 m inside the game boundary.

The native check tests visibility from the previous station and samples the rotor sweep at 48 phases per drone, at two heights and 16 bearings. The fourth drone climbs over the narrow shop returns. Inspect `build/walk-hotel.png`, `walk-shops.png`, `walk-turn.png`, `walk-passage.png` and `walk-lane.png` for views from the controller replay.

On the M4 at 1920 × 1080, the held-trigger, early-tap and mouse-drag replays each cleared nine drones in 19 shots with 100 shield. They presented all 2,269 frames at 51.27–51.81 fps, with 48 intervals over 25 ms. These are scripted tests on the local display. Physical gamepad feel and human completion times remain unmeasured.

#### Houses across the service lane

Leave the rear passage and look across the narrow road. [SwanLane.swift](SwanLane.swift) replaces two rectangular buildings with six attached homes in two rows. The stepped frontages follow the changes in roof depth in the Environment Agency 1 m surface model. Three longer slopes come down to single-storey eaves on the courtyard side. The two OS OpenMap Local SP outlines (IDs beginning 0434962B and 5A35FD29) contain three distinct OS Open UPRN positions each, one in each new plan. The split between neighbours is approximate. The address points do not locate the front doors.

The model occupies 109 of the western outline’s 126 m² and 108 of the northern outline’s 161 m². In the excluded areas, at least 0.5 m from the edges, the median surface was 0.42 m above ground on the west and 1.24 m on the north. The footprints omit these areas. Low structures may still be missing. The kerb follows the game road mesh, whose width is estimated.

The [end terrace photograph](https://media.rightmove.co.uk/property-photo/e6274f28a/173790698/e6274f28a0c233c080d80722e31d319b.jpeg) and [reverse garden view](https://media.rightmove.co.uk/property-photo/494ed6c54/173790698/494ed6c545fff298326baeb1b385df7f.jpeg) from [the Swan Walk listing](https://www.rightmove.co.uk/properties/173790698) informed the stepped pair of frontages, window frames, gable trim, low brick arches, paved patio, hedge and curved rendered wall. The [Tim Russ brochure, page one](https://app-street-live-public.s3.eu-west-1.amazonaws.com/properties/brochures/25006174/swan-walk-thame-ox9_ZFsDppOSqZEE_2025-03-06-15-33-44.pdf#page=1) shows related materials elsewhere on the street. These photographs are visual references only. None are packaged as textures.

For the photographic check, the camera is at local (6.65, 10.25) on the Swan Lane axes, 1.20 m above the surveyed end house datum, with a 45° vertical field of view. The camera fit is approximate. At 830 × 554, the three upper window centres in the render differ horizontally from the photograph by +11.5, +4.5 and −23 pixels. The image informed the geometry as well as this comparison. The terrace now has a timber lattice, a climber over the entrance, a flower box, two tapered pots and ivy following the curved wall. The lattice and containers receive impacts. Leaves let shots through. The planters constrain movement while the path to the door stays open.

Compare `build/lane-garden.png` with the reverse garden view above. [check_swan_garden.py](check_swan_garden.py) uses the left post, wall ends and lower window corners to estimate a second camera on the Swan Lane axes at (8.528, 15.704), 1.434 m above local ground. A pinhole fit reached the chosen upper limit of 89° vertical field of view, so the lens and distance remain uncertain. With the window width and position adjusted using this view, ten projected architectural points have a median discrepancy of 13.5 pixels and a maximum of 24.9 pixels on a 640 × 426 reference. The three projected planter centres fall within 26 pixels of the estimated photo centres. These are fits to the source photograph. They cannot establish real-world centimetre accuracy. The native tests check planter and trellis contacts and 46 walking positions across the patio. Run `build/geo/bin/python -B check_swan_garden.py` after rendering to repeat the projection and check foliage in four image regions. Plant species, container dimensions, seasonal growth and the layout behind the wall are inferred.

The assignment to the north row is inferred from the step in the roof, the wall on the right, and the red building behind it. The taller returns in the survey also follow this bend. Of nine surface cells within 0.75 m of the garden wall and below local north coordinate 18 m, eight stand more than 1 m above ground. Some may be foliage. The exact door recesses, colours, west row, rear elevations and access path across the road remain estimates. The opposite L-shaped building uses brick and two storeys based on the garden view. Its window spacing and the route from the door to the asphalt remain procedural.

Across the lane the corrected plan follows OS OpenMap Local SP feature 31211DEC-0F5B-4849-B037-946C7BB8FCB2 with a 99.29% intersection over union. The former automatic roof showed two parallel gables from the garden. The revised ridge follows the lane and turns into the long rear wing. It drops approximately 0.64 m toward the far end. On 235 EA samples at least 0.65 m inside both plans, mean absolute height error fell from 0.763 m to 0.279 m. The revised roof still overestimates height along parts of the far eave. Its 90th percentile error on the new interior is 0.74 m.

Run `build/geo/bin/python -B check_swan_lane.py` after the native tests with the OS data, registration grid and EA survey in place. It compares exported main roof triangles on cells at least 0.65 m inside the plans. On 66 cells shared with the original west roof the mean absolute error fell from 0.446 m to 0.064 m. On 60 shared north cells it fell from 1.171 m to 0.260 m. Across all 160 interior samples the 90th percentile error was 0.24 m. The revised end roof reaches 0.92 m further toward the court, consistent with the stepped frontage. The previous shorter version had 0.21 m error at the 90th percentile on 157 samples. These measurements describe the fit to the source survey and exclude the small gables over the windows.

Inspect `build/lane-photo.png`, `lane-garden.png`, `lane-wall.png`, `lane-east.png`, `lane-roofs.png`, `lane-west.png`, `lane-north.png`, `lane-doors.png` and `swan-exit.png` after `--test --render`. The native test checks the six ridge heights, four upper windows, glass and wood impacts, garden wall cover, entrance approaches and walking routes through the court.

With the planted garden and revised casement in the scene, the M4 held-trigger and early-tap replays at 1920 × 1080 presented all 1,546 frames at 52.64 and 52.70 fps. One presentation interval exceeded 25 ms. Each run finished with 19 shots, nine drones and 100 shield.

#### The shopping courtyard

Walk north from the hotel entrance, then look back towards Upper High Street. [SwanCourt.swift](SwanCourt.swift) follows the bends and recesses in the mapped walls. The two tiled wings have separate ridges, with the longer western ridge rising to 6.11 m above the building datum. The 2.92 m eaves replace the automatic 3.465 m eaves and raised gable edges. The former hotel’s court side has dark timber framing, lime-coloured infill and an upper gable aligned to the skew of its roof.

The [Chandler Garvey brochure for 6 Swan Walk](https://s3-eu-west-1.amazonaws.com/agents-society-assets-files/pdf/208276da91b991c64ed57d42a5cb8eba.pdf#page=2) shows the wall returns, brick window bases, dark gutters, pitched roofs, display boards and paving. The nine units and their signs also draw on [Bob Denton’s Swan Walk directory and photographs](https://bobdenton.com/thame/swan-walk/). The sources show different periods. The signs are a historical approximation, with estimated bay assignments, furnishings and colours. They do not establish current occupancy. The references were used for visual comparison only. The game draws its own geometry, lettering and window displays.

Compare `build/swan-shops.png` with the lower photograph on page two. The estimated camera is at (167.54, 79.95) in local east and south metres, 1.67 m over the paving, facing (161.30, 93.59) with a 48° vertical field of view. At 1,800 pixels on the long side of the PDF page, the reference crop starts at column 753 and row 495 and spans 485 × 315 pixels. I marked the lamp shaft and two high casements at columns 165, 265 and 264. The corresponding horizontal offsets in the render were 0.71, 1.95 and 4.57 reference pixels. These features informed the fit. Horizontal alignment in that camera cannot verify absolute lamp position, roof pitch or the depth of the passage. The exact window divisions, board and planter positions and heights of the timbers remain estimates.

Run `build/geo/bin/python -B check_swan.py` after the native rendering test. It intersects the exported roof triangles in `build/swan-walk.json` with vertical lines through 329 Environment Agency surface cells at least 0.6 m inside the rear wing. Mean absolute error fell from 0.541 to 0.317 m and the 90th percentile from 1.156 to 0.599 m. The surface informed the ridges, so these are fit errors. The test also measures the edge contrast of fabric rolls, property cards and salon stock in `build/swan-court.png`. The native test checks the nine projecting bays, 37 glass impacts, collision with a metal lamp, two wooden boards and three planters, and both walking directions. The shop interiors are shallow window effects and cannot be entered.

### Upper High Street beside the Swan

At Explore stop **18**, look either side of the Swan. [SwanRow.swift](SwanRow.swift) follows seven OpenStreetMap frontage segments at Nos. 5–8, 10, 12 and 13. The pavement uses the hotel kerb line extended along those plots. Its exact width away from the hotel is an estimate. The doorways are scenery, including the dark recess beside The Chippy. The route through Swan Walk remains open.

Compare `build/swanrow-west.png` and `build/swanrow-east.png` with [Bob Denton’s Upper High Street photographs](https://bobdenton.com/thame/upper-high-street/). The 2024 guide informed the dark framing and gridded sashes at Mint Velvet, the florist’s cream canopy and buckets, La Caravella’s sign between the upper windows, Rumsey’s white hoods and blue shopfront, The Chippy’s display grids and the five bays and steps at No. 13. The [Fields Commercial photograph](https://as-images.imgix.net/b73f777b7f5f47a55e1b4bc0e602cccc-IMG_3582.JPG?fit=crop&h=1260&w=1890) shows No. 10 with AGA signage. The model combines that pointed doorway and window arrangement with the dental practice identified in the guide. The photographs span different years. Signage, colours, joinery and displays are interpretations. The glass combines street reflections with simulated interiors. In [HouseWindows.swift](HouseWindows.swift), the view ray meets the hanging clothes or chocolate boxes 0.52 m behind the pane and a counter 1.65 m back. No reference photos are distributed.

The front pitches follow the Environment Agency 1 m surface model, with the original mesh retained at the back. After `--test --render`, run `build/geo/bin/python -B check_swanrow.py` to compare the exported game roofs and the original `roofs.json` meshes with survey returns within 3.5 m of each frontage and at least 0.65 m inside each footprint. After moving the front ridges back to match OSTN15, mean absolute height error across 145 pixel centres is 0.123 m. The previous hand-shaped profiles gave 0.971 m at those coordinates and the current automatic models give 1.377 m. The first metre of several roofs is a shallow transition to keep the eaves above the upper sashes. This measures agreement with the same survey used to fit the profiles. The game also checks roof impacts, both kinds of canopy, the stair and pedestrian clearance.

The image checks sample the brickwork between windows and warm-coloured display stock in the Mint Velvet and Rumsey’s renders. Two 1920 × 1080 map tours on the M4 each showed 17 intervals over 25 ms in 912 frames, including 13 during map opening. The longest interval was 37.95 ms. The stop 18 preview and arrival correlation was 0.963 in both runs. The Business Park controller replay averaged 52.63 fps over 1,481 frames with two intervals over 25 ms and a median of 64.54 ms from synthetic event to display. No physical gamepad was connected.

### Greyhound Walk and the former Greyhound Inn

In Explore, go to the northwest end of Town Hall and look across High Street for the green Waitrose sign beside Biagio. The rectangular opening leads through to the paved court. [Greyhound.swift](Greyhound.swift) splits [building 1038773734](https://www.openstreetmap.org/way/1038773734) around the two shared nodes of [passage 1038773727](https://www.openstreetmap.org/way/1038773727). The centreline is 11.56 m long. The walk continues along [footway 98228646](https://www.openstreetmap.org/way/98228646). The 3.62 m opening along the frontage, 2.76 m soffit above the entry terrain and 167 mm paving rise are estimates. The rear court follows facing parcel edges. The trunk stays at the survey location and the canopy has been shortened from below to clear the path.

The [listed building photograph](https://s3.britishlistedbuildings.co.uk/lbimg/101/194/272/101194272-116139-800.jpg) and [Closed Pubs photograph](https://www.closedpubs.co.uk/oxfordshire/thame_greyhound2.html) show the parapet, two contrasting brick colours, arched window heads and the central projecting bay. The 2022 surface model gives a median of about 10.2 m above terrain in the strip 2 m behind the façade. The new ridge reaches 10.27 m there. The rear range retains a simplified flat roof. [Bob Denton’s Greyhound Walk photographs](https://bobdenton.com/thame/greyhound-walk/) informed the jeweller’s windows, signs and timber-framed gables. The photographs show different periods. The inner unit positions, displays, passage lining, lamps and boundaries of the paving are inferred. Some decorative fittings and upper projections have no separate collision.

In the courtyard, the café and optician divide the 14.61 m parcel edge equally. Denton’s [Gloria’s photograph](https://bobdenton.com/wp-content/uploads/2024/01/Glorias_W.jpg) shows two angled bays flanking a white door, an asymmetric floral arch and a plaque to the right. [Ivan R Cammack](https://bobdenton.com/wp-content/uploads/2024/01/Ivan-R-Cammack_W.jpg) shows the sign on two lines over the entrance to the left of the displays. The café windows project 68 cm in the model. The projection, shop division, contents, notices and lettering are estimates. The game uses original geometry and system fonts and does not include the photographs. Neither image establishes current occupancy.

Use `build/glorias.png`, `build/cafe-return.png` and `build/cammack.png` to inspect the court at eye height. The four angled panes have independent three-direction reflection captures. The outermost one faces the passage wall at close range. The native tests check both the camera’s line to the pane and a standing view from the court. They also cast rays through all 11 window and door openings to verify glass impacts and check that movement stops at both projecting bays.

The passage return needs a different reflection check. Capture 145 points directly at the brick wall, 36 cm from the camera. Its narrow range of colours fails the open-view contrast test. [check_windows.py](check_windows.py) retains that test for the other 239 images. For the wall it checks colour, texture and the perspective change in mortar spacing predicted from the mapped wall, camera angle and 78 mm courses. The test projects each column onto the centre plane of its ten-pixel strip before averaging, so slanted mortar lines stay aligned in shade. Seven of eight strips matched within 1.5 pixels. The eighth had a stronger peak at 27.9 pixels than the expected 22.7 pixels. The test rejected both a blank image and the earlier capture taken 34.6 cm out from the glass. The revised camera is 9.5 cm out.

Run the app with `--test --render`, then run `build/geo/bin/python -B check_greyhound.py`. Compare `build/greyhound.png`, `build/walk-in.png`, `build/walk-north.png`, `build/walk-out.png` and `build/greyhound-court.png`. The built-in checks walk both directions, cast six sightlines, test wall and ceiling contacts at eleven positions and check clearance at 200 samples on the next two footway segments. The central paving is lit using the same two footprints as player collision.

[check_greyhound.py](check_greyhound.py) locates the pale window frames below the notices, then measures each clear opening relative to the distance between bay centres. The reference is the 227 × 170 photograph, with manually marked inner edges. These measurements were used to size the windows. The camera, low resolution and projection of the two bays limit the precision of the comparison.

| Opening as a fraction of bay spacing | Photo | Render |
|---|---:|---:|
| Left width | 0.222 | 0.226 |
| Right width | 0.229 | 0.224 |
| Left height | 0.381 | 0.387 |
| Right height | 0.387 | 0.387 |

The optician check looks for two lines of red lettering and six shelf edges on each of three racks. Only the sign layout and general position of the displays come from the reference. The shelf check catches missing or obscured models.

The image check maps the upper wall in each view to a unit square using manually marked corners. It locates six groups of glazing by colour in the render. Relative to the hand-picked photograph centres, the mean absolute horizontal offset fell from 2.47% to 0.44% of wall width and the vertical offset from 4.13% to 2.17% of upper wall height. The projecting bay introduces parallax. This comparison measures alignment in a single view. It cannot establish the exact dimensions of the building.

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

#### Lightfoots, 1–3 High Street

From Cornmarket, walk past Sainsbury’s towards the postbox. The [firm’s contact page](https://lightfoots.co.uk/contact-lightfoots-solicitors/) identifies the office. I used [Bob Denton’s High Street page](https://bobdenton.com/thame/high-street/) and its [small street photograph](https://i0.wp.com/bobdenton.com/wp-content/uploads/2024/01/Lightfoots_W.jpg?w=640&ssl=1) as visual references only. The photograph is excluded from the repository and app. The 7.85 m street edge is the existing High Street infill estimate. The two broad arched lights alternate with three narrow display cases above a weathered stone base. A blue alarm sits on the right projecting bay. The white door has two unequal panes and sits to the left inside the arch.

Compare `build/lightfoots.png`, `build/office-door.png` and `build/office-stone.png` after `--test --render`. The two door panes and five window faces use the existing street reflection capture. The model uses the game’s limestone scan, with inferred weathering, wedge joints, glazing patterns, notices and lettering. The approximately 0.6 m recess and the position of the brass pull are estimates. The street sign obscuring part of the window in the photograph was excluded from the fit. The office stays closed. Shots distinguish glass, the wooden door rail, the metal alarm, plaque and pull, and the stone base.

Run `build/geo/bin/python -B check_lightfoots.py`. For the earlier view, supply `--before` and a directory containing `oriels.png` rendered at `275619b`. The checker reads six dark openings above the transoms in that same camera view and compares their horizontal centres with manual measurements in the 227 × 136 pixel photograph. Each view is normalised to the frontage width between its two edges. Mean absolute error fell from 1.78% to 0.30% of the width, with the largest discrepancy falling from 3.47% to 0.67%. These are fits to a single image with different perspective and a few pixels of measurement uncertainty. They do not measure true dimensions or establish the present appearance of the office.

#### Projecting supermarket bracket

Look up over the hanging Sainsbury’s sign nearest the twin bays. In the council image, a ring sits between the upper brace and the rail. One floral crest grows from the brace and a second from the rail, just before a downward curl and a spear point. Compare the street view in `build/ironwork.png` with the closer views in `build/forge-east.png` and `build/forge-west.png`. The latter two use a narrow 21° field of view from pavement height to inspect the silhouette. They do not reproduce the council camera position. The photograph is a visual reference only and is not included in the game.

I estimated a 2.48 m projection and a rail height of 5.97 m above the façade base. The smaller scrolls, stock thickness and wall anchors are interpretations of a single oblique view. The game uses the rendered metal surfaces for pulse impacts. The native tests check strikes on the rail, flower stem, point and hoop as well as clear paths through the assembly in both directions. After `--test --render`, `build/geo/bin/python -B check_high_street.py` checks the open spaces and outline of the two crests, the hanging curl and the rail tip. These tests detect changes to the model and do not establish its physical dimensions.

I estimated a common building line from the surface model and moved the supermarket’s three front vertices about 2 m back, retaining the shared corner with Bayfields. The upper bays project 0.62 m and the doorway recedes about 0.64 m. The three adjoining ranges have modelled ridge heights of 9.98 m, 9.61 m and 11.94 m above each plot’s base. Window sizes, building divisions, rear roofs, materials and signs are interpretations of photographs from different dates. Shop names describe the references and may have changed. The new tests check shared corners, roof hits, both projecting bays, the entrance recess and the postbox. Most small fittings, window bars and hanging signs have no separate collision geometry. The office entrance and projecting supermarket bracket have additional contact surfaces.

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

#### Postboxes and sorting office

Walk past the supermarket towards the museum to see the High Street pillar, or start at **18 Upper High Street** and cross towards the shopfronts opposite The Swan. At Brook Lane look across the junction towards the Six Bells. The six close-ups are `build/postbox-high.png`, `postbox-upper.png`, `postbox-brook.png`, `postbox-wellington.png`, `postbox-victoria.png` and `postbox-sorting.png` in the same folder.

[Postboxes.swift](Postboxes.swift) uses five locations from the local extract, © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright), ODbL 1.0. Four pillars use the coordinates rounded to local centimetres. The wall box moves 0.51 m onto the face of [building 1038773725](https://www.openstreetmap.org/way/1038773725). The sixth box retains the position beside the modelled High Street Post Office. It is 8.78 m from the PostboxMap pin and its exact location remains uncertain. The local extract contains 19 postbox nodes inside the game boundary. These six sites follow photographs. The other 13 are described in the next section.

| Site | Location | Photographic reference on PostboxMap | Model |
|---|---|---|---|
| High Street | Post Office shopfront | [CheshamUnitedFan, 29 October 2026](https://postboxmap.co.uk/postbox/6ae37aae19f08a34c1633bd5) | Elizabeth II, narrow pillar |
| Upper High Street | [1394735919](https://www.openstreetmap.org/node/1394735919) | [CheshamUnitedFan, 3 November 2026](https://postboxmap.co.uk/postbox/6ae9ebf419f08a34c164b03e) | Fluted rim and short black base |
| Brook Lane | [491471339](https://www.openstreetmap.org/node/491471339) | [postboxesofinsta, 14 November 2026](https://postboxmap.co.uk/postbox/6af8cbf5f0490a89c96671ed) | George V, narrow pillar |
| Wellington Street | [1394735922](https://www.openstreetmap.org/node/1394735922) | [postboxesofinsta, 14 November 2026](https://postboxmap.co.uk/postbox/6af8cb5ef0490a89c96671b0) | Broad pillar, stepped lid |
| Victoria Mead | [488787533](https://www.openstreetmap.org/node/488787533) | [postboxesofinsta, 14 November 2026](https://postboxmap.co.uk/postbox/6af8cccdf0490a89c9667255) | Broad pillar, sloped lid |
| Sorting office | [1394735909](https://www.openstreetmap.org/node/1394735909) | [CheshamUnitedFan, 29 October 2026](https://postboxmap.co.uk/postbox/6ae37b3919f08a34c1633bf2) | Two letter slots under a sash window |

The photographs informed the original geometry and are excluded from the build. Peter Longstaff Tyrell’s [article on cylindrical pillar boxes](https://www.sussexias.co.uk/wp/wp-content/uploads/2024/04/SIAS-NEWS_153.pdf#page=17) gives nominal heights of 1.63 m and diameters of 0.49 m for Type A and 0.39 m for Type B. Orientations, individual dimensions, lettering, badges, collection cards and the sorting office surround are approximations. The slots are dark metal surfaces. The boxes do not open. [roads.py](roads.py) joins the existing walk to two mapped building edges at Brook Lane and Upper High Street, adding about 89 m² of estimated paving. The carriageways, bays and painted lines are unchanged.

Run `build/Thame.app/Contents/MacOS/Thame --test --render >build/postbox.log`, then `build/geo/bin/python -B check_postboxes.py build/postbox.log` with the local `thame.osm` extract. The native test checks the metal faces, cap heights, blocked centres and clear approaches. The Python check reads the coordinates back from the native test, measures the rendered barrels at a common distance and checks their slots, plates and bases. It also checks both sorting-office apertures and pavement coverage within 70 cm of each of the two new approaches.


#### Crossings, postboxes, benches and bins

Start at **18 Upper High Street** or walk along Aylesbury Road from the town centre. [Furniture.swift](Furniture.swift) draws eight mapped crossings: four zebras with striped posts and amber globes, three sets of signals, and a plain painted zebra in the car park off Southern Road. It also adds 13 postboxes, 12 benches, 11 litter bins and six dog bins. Another 28 mapped benches and bins were already drawn with the parks, so the game skips them.

[furniture.py](furniture.py) takes each position from OpenStreetMap, © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright), ODbL 1.0, and writes [furniture.json](furniture.json). It moves an item off the road, out of a wall or clear of the middle of a footpath where needed. The largest move is 4.6 m, for the Aylesbury Road postbox, which the map places on the road. The Market Place is left out because its seats and bins come from photographs.

I looked at seven of the crossings and six of the postboxes in Google Street View to see their kind. Nothing was traced or measured from it. The sizes, the spacing of stripes, studs and zigzags, the direction each bench faces and the kind of the other postboxes are estimates. The signals always show green to traffic and their buttons do not work. Guard rails seen beside some crossings are not drawn. Where the map records tactile paving, the kerb drops and the paving is laid. Parked cars keep off the zigzags.

The native tests check that each crossing can be walked, that its kerbs drop, that nothing stands on it and that shots hit each fitting. To rebuild the positions, run `build/geo/bin/python -B furniture.py` and then `kerb_cars.py` with `thame.osm` present.

### 6–9 High Street and the Southern Road passage

From Boots, continue northwest past the glass bus shelter to the passage before Costa. [Cooperative.swift](Cooperative.swift) uses the **existing** three-part frontage visible in the [Fields Commercial marketing photograph](https://as-images.imgix.net/d59ab1f7cbfa3997c6df87deb790394c-All%20Windows%20Situ.jpg?fit=crop&h=1260&w=1890). The [town council report of 29 April 2025, pages 1, 2 and 5](https://www.thametowncouncil.gov.uk/wp-content/uploads/2025/04/6.-Report-P25S0868FUL-6-8-High-Street.pdf) records the supermarket’s 2023 closure, the travel agency’s move to Buttermarket and the proposed alterations. The game depicts the pre-redevelopment building. The window graphics and letting notices are illustrative. [Bob Denton’s High Street photographs](https://bobdenton.com/thame/high-street/) informed the funeral premises, Costa, the alley and pavement tables. The precise state of the property today is unverified. No source photographs are packaged.

The street end of [way 158796972](https://www.openstreetmap.org/way/158796972) moves back about 1.6–2.3 m. The fitted street line turns about three degrees at Boots. The three front sections span 10.46, 11.29 and 10.10 m. The model leaves a 2.51 m passage beside the café. The build checks centreline clearance in 10 cm steps over 13.9 m, including the approach. The rear footprint, adjoining yards, shop interiors and onward link to the car park remain approximate. Dormer cheeks and attached signs have no separate impact geometry.

The additional four profiles in `build/parade-roofs.csv` use the same vertical shot test as the first five. Across 222 cells, median absolute difference was 0.103 m and the 90th percentile was 0.677 m. This measures fit to the survey used to select the ridge positions and rear slope heights. No. 6 has a 0.032 m median but a 0.446 m mean, with greater differences around the dormers and changes of roof height. The model ridge of No. 7 stands 0.40 m above the highest median one-metre strip. The comparison includes both slopes within a strip around the crest.

Compare `build/parade-photo.png` with the marketing photograph scaled to 840 pixels wide. This is a manually aligned level camera, 23.5 m from the wall and 4.67 m above shop ground. The photo includes added advertising and people. The check compares horizontal placement only. The three dark panels are within 3 pixels of their reference centres. The four upper windows are 11–12.5 pixels farther right. The shelter posts fall within 3 pixels of the reference. The camera height, cropping and perspective are estimates. For eye-level views see `build/parade.png`, `build/co-op.png`, `build/high-stop.png` and `build/alley.png`.

The High Street shelter sits 2.88 m from the façade with a 5.62 m span between outer posts. Its approximate position follows the photograph and a group of raised laser returns in front of No. 6. The bench, glass, posts, canopy, cabinet and bin stop shots and the shelter has an open boarding side. The yellow road markings follow the modelled kerb. Their dimensions and positions are estimates.

### Church Road and the almshouse at 69 High Street

Look left just beyond the start of **03 Museum Run**. [ChurchCorner.swift](ChurchCorner.swift) retains two OS OpenMap Local outlines and replaces the generic elevations. On the west side the Environment Agency surface model shows a short cross ridge facing High Street and a longer ridge running back along Church Road. The white sashes, brick colour and stacks follow the terrace at the left of the [High Street photograph](https://britishlistedbuildings.co.uk/101047958-the-almshouse-thame/photos/116062). The short end wall, door positions, low western returns and individual window divisions are estimates. The motor road narrows the space for a pavement towards the far end of this range.

On the east side, [Historic England’s listing for the almshouse](https://historicengland.org.uk/listing/the-list/list-entry/1047958) and the High Street photograph guide the projecting storey, oriel, leaded lights and pierced verge trim. The [garden photograph](https://britishlistedbuildings.co.uk/101047958-the-almshouse-thame/photos/314887) guides the half dormers, chimneys and black-framed white panels. The [listed bandstand](https://historicengland.org.uk/listing/the-list/list-entry/1047979) uses the centre of [OSM way 313068304](https://www.openstreetmap.org/way/313068304) with eight open bays and a curved roof built from rings. Its proportions, braces, metalwork and finial are estimated from the [closer view](https://britishlistedbuildings.co.uk/101047979-bandstand-approximately-15-metres-south-west-of-masters-court-thame/photos/116061). The garden walk, railings, planting and gate are approximate. The garden is private property. In-game routes do not establish public access. Photographs serve as visual references and are not packaged with the game.

Run `build/geo/bin/python -B check_corner.py` after `--test --render` with the survey raster available. At 348 one-metre pixel centres at least 74 cm inside the brick range, mean absolute vertical error falls from 1.205 to 0.796 m. At 90 such points on the almshouse it falls from 0.450 to 0.360 m. These are in-sample comparisons of the exported roof planes, excluding separately drawn chimneys and dormers. The test also checks paving continuity and compares the two lower front uprights with the photograph after approximate perspective correction. The native tests check both brick roof ridges, glass, door and timber impacts, unobstructed passage through the bandstand, and hits on posts, metal panels and canopy. The ten `build/north-*.png` renders cover both streets and the garden. The two upright centres differ from the photo estimates by 0.6% and 4.3% of the gable width.

Compare `build/north-photo.png` with [Jerry’s photograph uploaded in 2014](https://britishlistedbuildings.co.uk/101047958-the-almshouse-thame/photos/116062). The dedicated camera uses the photograph’s 4∶3 crop. It fits nine points on the almshouse and the top of St Mary’s tower with 7.31 px mean image distance at 800 × 600. This estimates the viewpoint from the model. It does not measure surveyed positional accuracy. The visible belfry starts four pixels higher than the photograph, and the lower window runs about ten pixels to the right. The lighting, greenery and more distant buildings still differ.

The projected bend in the yellow lines guides the local pavement widening in [roads.py](roads.py). The road centreline stays fixed. In five scanlines between rows 493 and 571 at 800 × 600, mean absolute horizontal displacement of the double line from the photo estimate fell from 74.9 px with the uniform road buffer to 19.5 px after the adjustment. The street mesh follows the new kerb with individual stones, two worn lines and a two-part utility cover. `build/north-paint.png` shows the return and `build/north-cars.png` looks up Church Road from street level. Four cars approximate the photographed row. Their positions do not indicate legal parking spaces or present-day restrictions. [check_cars.py](check_cars.py) checks their full rectangular envelopes against the asphalt and reserves a continuous 3 m strip beside the cars over 29 m of road.

With the revised Church Road bend and parked cars, a 1920 × 1080 live Metal gamepad replay cleared Museum Run in 15 shots with 100 shield. It presented 1,513 frames at 52.67 fps with one interval above 25 ms. Median input sampling to presentation took 36.02 ms, including 24.06 ms from GPU completion to display. The map tour presented 912 frames at 52.65 fps with one interval above 25 ms during a sunlight update. The controller used a software snapshot. These measurements do not include physical controller latency.

### Thame Barns Centre, Church Road

Continue north from the almshouse towards St Mary’s. [Barns.swift](Barns.swift) replaces the flat roof and continuous western block of [OSM way 1120776796](https://www.openstreetmap.org/way/1120776796) at runtime. The original source outline is retained in `town.json`. The western strip in the Environment Agency surface model contains a narrow high return along Church Road and open ground behind it. The median of 46 interior returns here is only 7 cm above terrain. The game treats this strip as a yard with a stone wall. OS OpenMap Local gives the U-shaped centre, and the surface model also shows a small roof on the north-west corner. The same geometry drives shadows, visibility, impacts and the walkable gaps.

The [venue’s courtyard view](https://www.thamebarnscentre.co.uk/media/anfpzhjm/img_2126-2500x1875.jpg) shows St Mary’s above the connecting roof, the dark boarded entrance, a circular brick seat and pale stone paving. The [rose walk](https://www.thamebarnscentre.co.uk/media/zywbasyh/16990049458_cf3332bfb2_k.jpg) shows the stepped hall roof, rooflights and metal bench. The [entrance arch](https://www.thamebarnscentre.co.uk/media/icvjayx5/img_2105-2500x1875.jpg) and [wider view](https://www.thamebarnscentre.co.uk/media/sqkobsue/download8.jpg) guide the low garden walls and lawn. These photographs are reference material only. Compare `build/barns-seat.png`, `build/barns-roses.png`, `build/barns-entry.png` and `build/barns-hall.png`. On a 900 × 600 comparison grid the rendered belfry starts at row 55 against row 58 in the courtyard photograph. Its centre sits 23 px to the right of the photographic estimate. The two views use different aspect ratios, so this is a framing check. The court layout, masonry, planting, signage, doors, roof intersections and elevations hidden in those views are estimates. The game depicts the exterior only. Its paths do not indicate public access.

Run `build/geo/bin/python -B check_barns.py` after `--test --render` with `build/os.zip` and `build/surface.tif` available. Footprint intersection over union with OS rises from 0.622 to 0.882. Mean absolute roof height error against the survey falls from 0.750 to 0.141 m over the same 347 pixel centres at least 74 cm inside both outlines. Across 405 such samples on the new footprint the mean is 0.156 m. These are fits to the source data. The check also tests the runtime outline against the play boundary, neighbouring buildings, roads and footways. Native tests cover impacts on all five ridges, entrance glass and garden furniture, plus walking and sightlines in the yard and through the arch.

After this rebuild, the 1080p Museum Run gamepad replay cleared eight drones in 15 shots with 100 shield. Both the 1,515-frame run and the 912-frame map tour presented at 52.70 fps with no interval over 25 ms. Median input sampling to presentation in the replay was 36.30 ms. The replay uses a software controller snapshot.

### The Six Bells and adjoining terrace, High Street

At the start of **03 Museum Run**, look right towards the first drone. [SixBells.swift](SixBells.swift) models 43–44 High Street on [OpenStreetMap way 1120521237](https://www.openstreetmap.org/way/1120521237). [Historic England entry 1180609](https://historicengland.org.uk/listing/the-list/list-entry/1180609) describes the two-storey frontage, later addition, false timber framing, casement, three 12-pane sashes and three bow windows. [Thame Town Council’s photograph](https://www.thametowncouncil.gov.uk/wp-content/uploads/2021/06/The-Six-bells-2-1000x750.jpg) informed the green sign, hanging flowers and spacing of the doors and windows. [Figure 7 of the council’s March 2023 report](https://www.thametowncouncil.gov.uk/wp-content/uploads/2023/06/Thame-Neighbourhood-Plan-Materplannin-Report-March-2023-PDF.pdf#page=27) shows the gable, lane windows and adjoining buildings. The [view from the other end](https://mediaim.expedia.com/destination/2/9b5c1a6e3096ec87cc9c573660eae99d.jpg) shows the sign’s three rows of brass bells. The photos are references only and show different vintages of the signage. The game uses a mixture of those details. Interior views, rear openings, pots and trim are estimates. Doors remain closed.

OS OpenMap Local groups the pub with a further 20.36 m of red brick frontage. The terrace joins the OSM party wall to the far OS corners using the OSTN15 transformation. The four homes are an estimate based on nearby OS Open UPRN point spacing and photographs. Individual doors, paint, chimneys and rear windows are inferred. The pub has a skewed street ridge, a short lane crest and a lower oblique wing behind. The terrace has its own pitch and two shorter rear returns. Movement, bullet contacts, shadows and the pavement follow the revised outline. Along a 38.98 m line 91 cm out from the frontages, 38.02 m is pavement and 0.96 m crosses the lane.

After `--test --render`, run `build/geo/bin/python -B check_bells.py` with the OS extract, OSTN15 grid and Environment Agency surface model in place. Across the same 260 survey points, mean absolute roof height error was 0.94 m for the generic pub roof, 0.76 m for the previous custom roof and 0.23 m for this version. The terrace averages 0.31 m over 130 points. At the 118 points common to both terrace outlines, error fell from 1.09 m to 0.31 m. These numbers measure fit to the data used to design the roofs.

The check pairs the dark jambs around each of the four upper windows in `build/bells-front.png`. Their centres agree within 6 cm under an approximate rectification of the council photograph. A second camera in `build/bells-photo.png` fits the oblique street view from 11.5 m out, clear of the opposite gate. The median pink pixels in seven basket and three window box regions fall within 43 pixels of their counterparts in the 1000 × 750 reference. The perspective, flower density and lighting still differ. Neither view establishes survey-grade dimensions. Inspect `bells-east.png`, `bells-west.png`, `bells-lane.png`, `bells-sign.png`, `bells-row.png` and `start-3.png` in the same folder. Native tests cover both roof ranges, all six bells, basket hardware, bow glass and player clearance, doors and terrace approaches.

### Gail’s, 3 Cornmarket

In Explore, start at **08 Cornmarket** and look immediately left of the Birdcage when facing its timber gable. [Bakery.swift](Bakery.swift) follows [OpenStreetMap way 950078076](https://www.openstreetmap.org/way/950078076). The same polygon includes a white, low-roofed wing and the taller former bank. The former bank name in the map extract and the [earlier Green & Partners photograph](https://www.greenandpartners.co.uk/UserFiles/Properties/1082/particulars/Thame_3_Cornmarket_Street.pdf#page=1) predate the shopfront shown in the [September 2025 Acuitus brochure](https://www.acuitus.co.uk/uploads/122-5503/Brochure-A13085-Thame.pdf?dt=20250829124000#page=5).

Compare the brochure’s pages 4, 5 and 7 with `build/bakery-corner.png`, `build/bakery.png` and `build/bakery-wing.png` after `--test --render`. The two red awnings, four main display windows, stone bands and stepped roof follow the street views. The projecting sign above the low wing appears in the oblique views on pages 6 and 7. The small lettering, shop displays, door construction and rear roof slopes are estimates. The doors stay closed. The photographs serve as references only and are excluded from the build.

For the former bank entrance, compare `build/bakery-entry.png` with the close view on page 4 and `build/bakery-skyline.png` with the wider view on page 9. The three upper sashes turn around a shallow bay. The side dormer, end stack, angled parapet, diamond, fluted brackets and projecting sign follow these views. The depth of the bay and the carved ornament are visual estimates. The shield uses simplified coloured fields because the heraldry is hard to resolve. The native tests fire into all three glass planes and verify the surface normals, depth and material. They also check the stone bracket and both sides of the timber sign and metal support.

Run `build/geo/bin/python -B check_bakery.py` with the Environment Agency surface raster and OSTN15 grid present. It samples 172 first returns at least 70 cm inside the original footprint. Measured from the pavement end of the shared wall with the next building, the main roof step is 8.39 m along the frontage. The low roof has a short ridge, a flat back and a higher return towards the former bank. The taller range has a hip and a second ridge towards the rear. The fitted roof reduced mean absolute error from 2.495 to 0.396 m on the 66 low-wing samples and from 2.698 to 0.357 m on the 106 former bank samples. Overall error fell from 2.620 to 0.372 m. These are residuals against the observations used for fitting. The roof mesh excludes decorative stacks, dormers and parapets.

The image check locates four upper window frames in the rendered view. With the page 5 street photograph scaled to 895 pixels wide, I marked the ends of the principal brick elevation at columns 204 and 590 and the window centres at 241, 340, 425 and 510. Mapping the rendered positions onto that interval gives a maximum difference of about 6.4 pixels. This is a framing check with estimated perspective and shared reference marks. The game checks the glazed openings, the metal-framed awnings, the corner approach and two pavement tables. The path test follows a nine-metre line 1.72 m out from the wall. The layout of the loose chairs and tables is illustrative.

For the corner, the same script finds three lower lights in the new bay and the four flutes on each bracket in the 1,200 × 800 entry render. I marked the bracket centres at columns 476 and 571 and the three window centres at 490, 524 and 565 on the 1,120-pixel page 4 photograph. On this bracket scale, the outer lights spanned 91.7% in the first version, 79.5% after narrowing the cheeks and 78.9% in the photograph. The three centre offsets after adjustment are 3.7, 0.2 and 3.1 reference pixels. The camera angles differ slightly. These figures measure fit to the reference used to build the model, with no independent measurement of physical bay depth.

On an M4 at 1920 × 1080 with audio and 2× MSAA, two scripted runs of `--live-profile --full-hd --controller-replay --course 1` cleared six drones in six shots each. The rebuilt street ran at 44.03 and 45.52 fps against 45.12 fps in one run of the preceding build. All submitted frames reached the display, but 144 and 120 intervals exceeded 25 ms, including ten of twelve shot frames across the two runs. These short runs show a continuing pacing problem and cannot resolve small differences in scenery cost. For early trigger presses use `--course 5 --tap-replay --early-taps` with the same profiler and controller flags. Course 1 has no armoured targets and the profiler rejects that combination. Course 5 cleared nine drones with 20 shots from 20 taps at 49.88 fps. These are synthetic inputs.

After rebuilding the bay and reflection textures, the same M4 course 1 replay at 1080p cleared six drones in six shots and presented all 825 frames at 49.52 fps. Median sampling to presentation was 55.03 ms. Of the 53 intervals over 25 ms, three included shots. This single run still shows uneven presentation.

### The Birdcage, 4 Cornmarket

In Explore choose **08 Cornmarket** and look for the tall black and white gable across the square. [Birdcage.swift](Birdcage.swift) fits three roof heights to [OpenStreetMap way 950078075](https://www.openstreetmap.org/way/950078075). The corner entrance cuts diagonally across the ground floor. Players can walk under the projecting storey and up to both closed doors. Shots distinguish the timber frames, glazing and metal sign.

[Historic England entry 1047982](https://historicengland.org.uk/listing/the-list/list-entry/1047982) informed the crossed braces, projecting storey, windows and door layout. [Colin Smith’s street photograph](https://commons.wikimedia.org/wiki/File:The_Bird_Cage_Inn,_Thame._-_geograph.org.uk_-_138013.jpg) shows the stepped street elevation. [Steve Daniels’s corner photograph](https://commons.wikimedia.org/wiki/File:The_Birdcage_in_Thame_(geograph_1698053).jpg) shows the exposed joists, projecting lane windows and roof over the entrance. [Bob Denton’s Cornmarket photographs](https://bobdenton.com/thame/cornmarket/) informed the dark plinth and entrance lettering. These photographs span different years and are for reference only. The sign artwork, glazing details, interiors, doorway depth, chimney layout and rear range are estimates.

The lane windows project from the first floor. Each narrow side light has a separate reflected view, timber arch and diamond leading. The hanging brackets and window box follow details in the corner photographs. Flower colours and growth are seasonal estimates. The game checks shots against the side glass, planter, baskets, main roof slopes and lean-to behind the tower. It also checks clearance beneath both bowls and along the door approach.

The terrace follows [Stonegate’s photograph of the Birdcage](https://www.stonegatepubpartners.co.uk/news/the-birdcage-inn%3A-a-new-era-begins-CedPWnGTjzXKvBvXfdIE) and [Acuitus’s 2025 view along Cornmarket](https://www.acuitus.co.uk/uploads/122-5503/Brochure-A13085-Thame.pdf?dt=20250829124000#page=8). Three open and four folded parasols stand over slatted picnic tables. The street side has two groups of wheeled timber planters and a short return. The freestanding white post carries a sign facing along the pavement. The two signs use original cage motifs. The furniture moves between photographs, so its dimensions, positions, planting and the mix of open and folded parasols represent one estimated arrangement. The scene uses the existing mapped apron and leaves the kerb and road unchanged. No source photograph is bundled.

Compare `build/bird-photo.png` with the Stonegate view after `--test --render`. The camera uses the gable, windows and door as alignment marks. Its horizontal field is wider than the photograph. The signpost initially appeared in front of the jetty from this angle. Its final position lines up with the right-hand seating area. See `build/bird-terrace.png` for the whole frontage, `build/bird-planters.png` for the caster boxes and `build/bird-aisle.png` for the door approach. The game tests 59 positions along the centre aisle and 121 along the kerb, as well as the existing diagonal entrance and side lane routes. The movement hulls include the benches. Pulse tests use the individual slats, wheels, trestles, stays and sign faces. Flowers and umbrella fabric let pulses through. The front of the post base takes a metal hit while a shot from the side first strikes a timber leg.

In the image check, the inner planter edges give an apparent opening of 2.37–2.38 m across three rows of the frontal view. The post centre projects to column 447 on a 960 × 720 comparison crop, against approximately 451 in Stonegate’s photograph. The camera fit uses the same photograph, so this measures alignment in that view only. For the extended shot test, the terrace build returned 6,482 hits from 8,544 rays, with exact agreement between indexed and full scans in all four passes. Two scripted M4 course 1 replays at 1080p with sound and 2× MSAA cleared six drones in six shots each at 52.28 and 52.29 fps. The signed release presented all 873 frames, with seven intervals over 25 ms and 55.32 ms median input sampling to presentation. This is a short test on one display.

Run `bash fetch-grid.sh` once if needed, then `build/geo/bin/python -B check_bird.py` after `--test --render`. With OSTN15 registration the comparison uses 150 Environment Agency cell centres at least 74 cm inside the original footprint, with no additional local translation. Across those same cells the previous hand-built roof averaged 0.520 m absolute height error and the revised one averages 0.360 m. Moving the main ridge 41 cm towards the lane and lowering the eaves reduced error on 27 gable samples from 1.045 to 0.679 m. The 40 samples on the lower street roofs remain at 0.286 m. The short rear lean-to reduced the remaining 83 samples from 0.461 to 0.291 m. The checker also compares the flat automatic baseline. These figures measure fit to the survey used for modelling. The main gable remains a compromise between the survey crest and the centre of the photographed timber frame.

The image check locates the peak, eaves, projecting floor and canopy beam in the front render. Relative to the distance from peak to canopy, the two intermediate beams differ from Smith’s photograph by 1.1 and 2.9 percentage points. The viewing angles differ and the projecting floor sits nearer the camera, so this is a check on proportions. The script also samples both arms of each crossed brace against the light infill. Inspect `build/bird-front.png`, `bird-west.png`, `bird-corner.png`, `bird-lane.png` and `bird-sign.png`.

### Florence Nightingale, 5 Cornmarket

In Explore choose **08 Cornmarket** and look immediately to the right of the Birdcage terrace. The paired windows over the pink doors and a gabled oriel over the second shop window identify [No. 5](Nightingale.swift). The landing is accessible from the pavement. The doors stay shut. There are separate shot surfaces for the glazing, handles, stonework and white railing.

The 7.10 m frontage follows [OpenStreetMap way 950078074](https://www.openstreetmap.org/way/950078074). The two fascias, brick piers, projecting window, eaves, double entrance and small raised forecourt follow the cover photograph in [Fields Commercial’s particulars for 5 Cornmarket](https://s3-eu-west-1.amazonaws.com/agents-society-assets-files/9d480cd699c62508943269ca3f5d60b3-5%20Cornmarket%20V235.pdf#page=1). The pub photographs above also show the railing and the left edge of the shop. The signs and clothes are original approximations. The display, projection depths, access step and colours are estimates. This represents the photographed tenancy. The reference images are not distributed with the game.

After `--test --render`, run `build/geo/bin/python -B check_nightingale.py` with the Environment Agency surface raster and OSTN15 grid installed. The street ridge rises to 8.78 m above the local ground datum at 3.07 m behind the façade. Mean absolute roof height error fell from 0.325 to 0.113 m across 27 one-metre cells on the street range and from 0.464 to 0.380 m across 72 cells on the whole footprint. This measures the fit to the survey used to design the roof. The check excludes the outer 70 cm of the footprint and verifies that the sampled rear roof beyond 6.32 m is unchanged.

Compare the cover with `build/nightingale-row.png`. At an equivalent image width of 850 pixels, the centres of the three upper window pairs lie 4.5, 2 and 5 pixels to the right of their estimated photographic positions. The door bottom and finial tip appear 17 and 19 pixels lower. The camera fit uses the same photograph and the roof corners. These residuals describe the alignment of one view. The terrace furniture differs between photographs. See `build/nightingale.png` and `build/nightingale-shop.png` for direct views. The extended collision test includes this frontage and the neighbouring café among 16 landmarks.

### What’s Cooking, 6 Cornmarket and Pump Lane

From **08 Cornmarket** walk southeast past the Birdcage and No. 5. Turn left at the green door under the dark fascia. [Deli.swift](Deli.swift) follows the 8.03 m front and 9.39 m return of [OpenStreetMap way 950078073](https://www.openstreetmap.org/way/950078073). [Thame Town Council](https://www.thametowncouncil.gov.uk/business-directory/9928/whats-cooking/) identifies the café at No. 6. The [shop’s entrance photograph](https://whatscookingthame.co.uk/_/img/hero-contact-new.jpg) shows the glazing bars, numbered doors and diamond pattern. Its [interior photograph](https://whatscookingthame.co.uk/_/img/hero-delicatessen-new.jpg) informed the tiled wall, pendant lights, slatted counters and coffee machine. [Bob Denton’s Cornmarket page](https://bobdenton.com/thame/cornmarket/) and a [corner photograph on Tripadvisor](https://dynamic-media-cdn.tripadvisor.com/media/photo-o/0d/98/63/89/what-s-cooking.jpg?h=2000&s=1&w=2000) show the lane plate, square post, recessed step, dark awnings and projecting upper windows. The signs, interior stock, upper storey and rear extension are original approximations. The doors stay closed. The photographs serve as references only.

Run `build/geo/bin/python -B check_deli.py` after `--test --render` with the Environment Agency surface raster and OSTN15 grid installed. A ridge 9.82 m above the local ground datum runs 2.55 m back from Cornmarket. The low roof behind the main building rises towards the adjoining property. For the 49 one-metre cells at least 70 cm inside the footprint, mean absolute elevation error fell from 2.497 to 0.251 m. On the 31 street roof cells it fell from 1.486 to 0.167 m and on 18 rear cells from 4.240 to 0.395 m. These are residuals against the survey used for fitting. The narrow transition between the two ranges falls between samples.

Compare `build/deli-corner.png` with the corner photograph at 960 × 540. The camera fit uses the pier and sill lines. The two internal window dividers project one pixel to the right of their estimated photographic centres. The right edge of the lane window is 17.5 pixels left of the photograph and the post centre is 6 pixels left. This is a match to one view. The camera and window proportions use that same image. The freestanding board and awning extension represent one possible arrangement. The road furniture and buildings further down the street differ from the photograph.

See `build/deli-front.png`, `build/deli-door.png`, `build/pump-lane.png` and `build/deli-awning.png` for the other views. The native tests sample 12 m along the lane, 8 m along the shop and both paths around the post. They distinguish glass from the wooden divider, handle the post and letter plate separately, and check the menu, front ridge, awning roller and rear roof. On the 13-landmark café build all four extended passes returned 7,743 hits in 10,080 rays with exact agreement on hit positions, normals and materials between the two search methods.

### The bookshop row, southeast Cornmarket

In Explore start at **08 Cornmarket** and follow the pavement past the green door at Pump Lane. Look for the yellow takeaway, the white bookshop with two display windows and the blue entrance beyond. [Bookshop.swift](Bookshop.swift) retains separate OpenStreetMap ways [950078072](https://www.openstreetmap.org/way/950078072), [950078071](https://www.openstreetmap.org/way/950078071) and [950078068](https://www.openstreetmap.org/way/950078068). Nos. 9a and 9b share a ridge 2.62 m behind the façade and 8.69 m above the local terrain. The southeast building changes bearing and has a lower ridge at 7.62 m.

[Oxfam’s shop page](https://www.oxfam.org.uk/shops/oxfam-bookshop-thame/) identifies No. 9b. The [listing for Nos. 9a and 9b](https://britishlistedbuildings.co.uk/101047981-chans-oxfam-thame) and its [oblique photograph](https://britishlistedbuildings.co.uk/101047981-chans-oxfam-thame/photos/116406) informed the sash and dormer count, bracketed shopfront, eaves, chimney and roof. [Bob Denton’s Cornmarket photographs](https://bobdenton.com/thame/cornmarket/) show both book displays, white entrance rails and the red brick and blue paint at Coral. The signage mixes dates. The takeaway uses the name in the local map extract, while the older listing names Chans. The game makes no claim about current occupancy. The interior layouts, book jackets, menu, posters, rear walls and recess depths are estimates. No reference photograph is bundled.

After `--test --render`, run `build/geo/bin/python -B check_books.py` with the Environment Agency surface model and OSTN15 registration grid installed. Across 145 cells at least 70 cm inside the footprints, mean absolute height error fell from 0.971 to 0.185 m. The per-building figures are 1.947 to 0.226 m for the takeaway, 1.081 to 0.222 m for the bookshop and 0.119 to 0.108 m for the southeast building. The comparison reproduces the previous minimum wall height and roof compression. It measures the fit of the primary roof surfaces against the same survey used for fitting. It excludes the separate dormer and chimney geometry.

The game draws 132 original two-word titles and illustrations together on one texture. The check compares image detail across the shelves in both `build/book-jackets.png` and `build/book-east.png` to catch covers disappearing at an angle. For the latter view I estimated the camera position, roll and lens from the listing photograph using the shopfront edges and eaves. At 800 × 600, the median offset of the four first-floor sash centres and three dormer windows from the photograph was 22 pixels right and 2 up. After removing that common shift, each centre was within 10 pixels. This is a framing and spacing check on a reference used for modelling. The chimney is less visible behind the first dormer in the game and the adjoining buildings differ from the photograph.

### The Black Horse, 11 Cornmarket

In Explore choose **08 Cornmarket**, face the bank and turn left past Mr Mend. At the corner of Rooks Lane, look up at the hanging sign. The façade follows the 11.42 m edge of [OpenStreetMap way 587863718](https://www.openstreetmap.org/way/587863718). [Node 5604270645](https://www.openstreetmap.org/node/5604270645) identifies the pub. [Historic England entry 1047983](https://historicengland.org.uk/listing/the-list/list-entry/1047983) describes the white rendered walls, hipped tiled roof, four bays, first-floor sashes with 16 panes each and bracketed door hood. The [operator’s corner photograph](https://cms.heartwoodcollection.com/blackhorsethame/wp-content/uploads/sites/17/2026/06/the-black-horse-thame-2026-refurb-home-002-1920x1151.jpg) informed the window spacing, dark trim, Rooks Lane lettering, hanging baskets, two planted boxes and sign position. The horse silhouette is original artwork. The photograph is not bundled.

The roof now turns the corner, with a second ridge along the lane and a lower rear range. The game uses the fitted triangles for shot impacts. Individual tile edges, lettering, small lights, flowers and the hanging sign are decorative. The entrance is closed. The rear elevation, window interiors, chimney placement, sign design and planting are estimates. Near the back of the building, the laser survey suggests a setback of about two metres from the mapped lane wall. The footprint remains as mapped pending stronger evidence of the wall position.

At the entrance, look under the stepped hood for the recessed nine-light door, brass knob and letter plate, right-hand bell and stone threshold. Five tapered baskets hang from three stays apiece. The sign bracket attaches to the strip of wall left of the third upper sash. Both faces have a projecting lamp rail. The pub photograph guided these details. The 30 cm glazing setback, individual mouldings, materials, lamp dimensions and flower colours are interpretations. The footprint still limits player movement at the closed entrance. Shots pass through the opening to the recessed panels, glass and fittings.

The entrance check uses the same corner photograph at 1,000 pixels wide. I marked the opening at columns 625 and 682 and the threshold at row 481. The checker maps these points onto the wall using the two end heights, then projects them into the 1,200 × 800 frontal game view. This ignores the small depth difference between the step and the wall. The original door met its sill at row 697, about 24 pixels below the reference projection. The new sill meets the door at row 673, against 673.2 projected. The two sides of the dark opening fall at columns 477 and 578, against 477.8 and 577.1. These are checks on the fitted image, with uncertainty from the original point selection and assumed wall height. The close view also checks the two vertical and two horizontal bars dividing the nine panes. Eight native contact tests check surface depth and material across the door, fittings, step, post and neighbouring wall.

The generic road width had placed 10.39 m² of Rooks Lane inside the footprint. The generator now trims the carriageway, adds the narrow pavement, and widens the junction towards the Cornmarket kerb shown in the photo. The kerb positions are estimates. The OSM street axes are unchanged. The road test follows a continuous 60.27 m offset line on the pavement and the native test checks player clearance along both walls.

Run `build/geo/bin/python -B check_horse.py` after `--test --render`, with the Environment Agency surface raster available. The script compares the original and fitted roofs at 352 pixel centres at least 74 cm inside the footprint. Mean absolute height error fell from 1.54 to 0.77 m overall and from 2.06 to 0.66 m on the Cornmarket range. The same survey informed the fit. The script also compares the four sash centres in `build/horse.png` against horizontal positions rectified from the photograph using the relative heights of the two ends of the wall. This tests the spacing used in the model. It does not establish absolute dimensions from the photograph. Inspect `horse-angle.png`, `horse-porch.png`, `horse-sign.png` and `horse-lane.png` for the roof corner, doorway, bracket and side elevation.

### 12 Cornmarket

Face the former bank at Explore stop 08 and turn left towards the white shop sign. [OSM way 950078057](https://www.openstreetmap.org/way/950078057) supplies the 9.86 m street edge and identifies the business as Mr Mend Shoe Repairs. [Historic England entry 1194170](https://historicengland.org.uk/listing/the-list/list-entry/1194170) informed the red brick, plain tiles, ridge stack left of centre, two three-part horned sash windows, flat arches and double carriage doors. The ground floor follows the white fascia, red lettering, twin displays and recessed entrance in [Bob Denton’s Cornmarket photograph](https://bobdenton.com/thame/cornmarket/). The photo is a visual reference only. The stock, lettering beyond the business name, gate colour, chimney pots and recess depth are estimates. This represents the photographed business, with no claim about current occupancy.

The Environment Agency surface model minus terrain gives median heights of 6.23, 6.95, 8.14, 7.96, 6.96 and 6.12 m at depths of 1 through 6 m from the frontage. The model fits a transverse roof with a ridge 8.24 m high at 3.55 m depth and blends into the original rear roof by 8.5 m. The tiled recess extends 1.02 m behind the façade. Players can step up to the closed glazed door. The gate and shop interior remain closed.

The display fronts sit 1.64 m apart at the pavement. The two angled sides narrow to 1.18 m at the closed door. The entrance centre lies 17 cm towards the Black Horse from the fascia centre. The walking boundary, landing and shot contacts follow this taper. The native tests check both edges of the approach, 18 side contacts and the metal pull. The side posters have an opaque backing and use the glass contact plane. The front windows and door use a weaker reflection at normal incidence to keep the goods visible, increasing towards grazing angles. The glass finish and shallow view of the service counter are estimates.

Look for shoe care bottles, buckled belts and shoes on stacked boxes on the left. On the right are a watch display and rows of key blanks. The stock is original geometry suggested by the pattern of light and dark objects in the photograph and the services offered. The product dimensions, quantities and arrangement are illustrative. I omitted the loose bins on the pavement, whose placement could change.

Run `build/geo/bin/python -B check_mend.py` with the survey rasters after `--test --render`. Use `--photo` followed by a local copy of the original 227 × 121 JPEG to remeasure the six vertical white strips across rows 31–70. The former comparison included the right rear door frame in place of a front post. The revised check pairs the four display posts and two recessed door frames separately, measuring horizontal position as a fraction of the distance between the outside posts. The photograph is small, slightly oblique and also informed the fit. This checks alignment in a single view. The two inner display posts differed from the corrected reference by 4.74% and 0.62% of that span before the change. The new offsets are 0.12% and 0.13%, with the recessed pair within 0.61%. The upper left display’s mean RGB level divided by that of the white trim fell from 0.73 to 0.43. It remains brighter than the reference ratio of 0.24. Exposure, light direction, stock and reflected scenery differ between the views.

The fitted roof profile differs from the six survey medians by at most 0.28 m. The checker locates the chimney and sash divisions in `build/mend.png`. Inspect `build/mend-shop.png` for the six frames, `build/mend-door.png` and `build/mend-side.png` for the recessed entrance and `build/mend-row.png` for the adjoining former bank. The close views `build/mend-leather.png` and `build/mend-watches.png` test the display details at projected positions from the pavement cameras.

### 13–14 Cornmarket

In Explore, open the map and choose **08 Cornmarket**. Walk under the large arch on the right to look back across the street. The model uses the 13.40 m frontage of [OSM way 950078058](https://www.openstreetmap.org/way/950078058), next to No. 15. The [Historic England entry for Nos. 13–14](https://historicengland.org.uk/listing/the-list/list-entry/1368761) describes the two Dutch gables, five upper bays, smaller arch at the left, door fanlight and carriage arch. Figures 8 and 42 in the council design code ([page 29](https://www.thametowncouncil.gov.uk/wp-content/uploads/2024/05/8c.-Thame-Detailed-Design-Codes-LR-Publication-06032023.pdf#page=29) and [page 51](https://www.thametowncouncil.gov.uk/wp-content/uploads/2024/05/8c.-Thame-Detailed-Design-Codes-LR-Publication-06032023.pdf#page=51)) informed the relative bay widths, decorative brickwork, circular windows, shop next door and historic lettering. The extract marks the former bank as vacant. The lettering depicts the photographed period. No reference photo is bundled.

The 2022 Environment Agency surface rises to about 11 m between one and three metres behind the bank façade, with a 12.4 m sample near the right stack. The former longitudinal gable projected through the visible front slope. [World.swift](World.swift) now lowers its street-edge vertices beneath the slates and keeps the rear ridge. The model of the front range has a transverse ridge 2.60 m back and 10.65 m high before capping. Two short cross-gables descend to that ridge behind the 11.86 m Dutch gables. [Bank.swift](Bank.swift) also models the pierced cresting, stepped stacks, paired pots, gutter and the skew party line adjoining No. 15. The pot rims reach 12.08 and 12.19 m. Their depths, concealed valleys, cresting pattern and slate colour are interpretations. The roof and chimney impacts use the same triangles as the visible model. These additions are separate from the automatic roof statistics.

After `--test --render`, inspect `build/bank-photo.png`, `build/bank-angle.png` and the rear view in `build/bank-roofs.png`. With the council PDF saved locally as `build/design.pdf` and the survey rasters present, run

```sh
pdftoppm -f 29 -l 29 -singlefile -scale-to 1100 -png build/design.pdf build/figure8
pdftoppm -f 51 -l 51 -singlefile -scale-to 1250 -x 580 -y 243 -W 600 -H 556 -png build/design.pdf build/figure42
build/geo/bin/python -B check_bank_roof.py --figure42 build/figure42.png
```

The check interpolates 8,645 vertical shot traces at 81 one-metre survey cells. The mean absolute height difference fell from 0.736 m in `1a46c1e` to 0.592 m, with a maximum of 2.544 m. The 31 cells in front of the ridge still average 0.826 m, compared with 0.447 m across the other 50. The traces use a common ground datum at the façade. The survey subtracts terrain at each cell. The 10 cm ray spacing can miss thin trim.

At the unchanged figure 8 camera, mean vertical error across the 71 central ridge columns fell from 6.48 to 0.70 pixels. The two chimney tops were previously 20 and 31 pixels low and now each sit one pixel high. Projecting the sampled contacts into the figure 42 crop gives a mean ridge difference of 3.93 pixels and a right stack difference of 2.64 pixels. Figure 42 appears to repeat the same street scene. These comparisons measure fit to the modelling sources and do not independently establish real dimensions.

The arch depth of 4.75 m, closed gate, ribs, fine stonework, refuge geometry and colour palette are estimates. The island position comes from [OSM node 1133965976](https://www.openstreetmap.org/node/1133965976). The passage is accessible up to the gate. There is no through route or accessible banking hall.

The foreground keep-left sign is too far left in the figure 8 comparison. The blue disc projects near column −3, while the photograph places it around column 144. The fitted camera uses the bank façade, and errors in its position have a larger effect on nearby objects. I kept the crossing on the mapped centreline pending a second view or a lateral survey.

The small parking plate and dark litter bin to the right of the bank passage follow figure 8. Their offsets from the façade are estimates of 3.30 m and 3.24 m. The sign carries a parking symbol and indistinct strokes where the photograph cannot resolve the lettering. The drum, fluting, openings and domed lid approximate the silhouette. Neither the parking restrictions nor the present-day street furniture have been verified. The native tests check strikes on the post, plate, drum, lid and recessed mouth, and sample the walk to the arch every 12 cm.

After rendering and extracting figure 8 above, run `build/geo/bin/python -B check_bank_pavement.py`. In the fixed 1100 × 778 view the plate’s left, right, top and bottom edges measured 770, 794, 511 and 528 pixels in the photograph and 769, 794, 512 and 528 in the game. The bin’s visible right edge falls at column 781 in the photo and 780 in the render. This measures agreement with the modelling image. It cannot verify depth or the obscured side of the bin.

Next door, the two lower shop-window sections follow [the mapped edges of No. 15](https://www.openstreetmap.org/way/950078059). The building spans 6.83 m along the chord between their ends. Figure 8 places the high white frontage on the first 4.94 m. A lower roof covers the remaining 1.90 m. The 2022 Environment Agency surface shows a crest close to 9.5 m at 1–2 m depth, then a fall towards the rear. The lower range reaches about 8 m at 3 m depth. The ridge caps, chimney, gutters, pale sash frames, sign and shop windows are modelled separately. The photograph cuts off before the lower bay, so its finish and door are inferred. The rear beyond 5.7 m retains the earlier estimate. The sign depicts the photographed period.

The native tests strike both ridges, the chimney cap, the slope at the former ridge location, eight panes, the upper sash rails, the sign and the metal lamp. With the source grids and the page image below available, run `build/geo/bin/python -B check_petcare.py` after `--test --render`. It interpolates 3,933 vertical traces from the game at 40 raster centres across the two roof ranges. On the high section, mean absolute height difference fell from 1.025 m to 0.453 m over 28 samples. On the lower section, it fell from 1.614 m to 0.328 m over 12 samples. The baseline uses the old two roof planes. The new traces include projections such as the chimney. These are comparisons to the same survey used to shape the roof. Ground height can vary across the plot, while the game uses a single datum for the front roof.

The photograph also informed the placement of the three panes of the first-floor casement and the two attic sashes. In the unchanged bank camera, the mean absolute horizontal error at the five window centres decreased from 57.2 pixels in `10d7f73` to 2.1 pixels at 1100 × 778. The chimney edges at rows 135–150 were each within one pixel of the photograph. The test samples the red channel to distinguish the blue reflected sky from the pale frames. This is a registration check against the modelling reference. See `build/petcare.png` from across the street and `build/petcare-east.png` looking back along the row.

The shop at No. 15 has three glazed displays set into the two mapped edges. The cases extend 78 cm inside the wall and the glass stands 17.4 cm outside it. Figure 8 shows blue trim, paw signs, a pair of pale-edged boards and a diagonal light in the upper casement. The lower paw and lettering are offset about 34 cm towards the narrow return. In the unchanged figure 8 view, the distance between the centres of the photographed and rendered teal paw marks fell from 25.73 pixels in `c583c87` to 2.83 pixels. Both small panels on the upper sign are within 1.2 pixels of their photographed centres. These are checks against the same image used to place the signs. A parked car obscures most of the stock. The pouches, feeding bowls, hanging leads, shelving and text on the side badges are illustrative. The smaller lettering below the name describes the shop in place of the photographed phone number. The letter plate and lever on the inferred side door are also estimates.

The native checks trace 36 shots at the three display panes from different angles and heights. They also check the raised badges, letter plate and lever. The glass stops the shot. Compare `build/pet-display-full.png` and `build/pet-side-full.png` with the corresponding `-flat` and `-empty` images after `--test --render`. The same `check_petcare.py` command projects the middle bowl from its position 47.1 cm behind the glass. In the oblique view it lands about 52 pixels to the left of the equivalent point on the glass. The close and distant models share a shelf position but the distant model omits small label details, loops and curved surfaces. Across the two views the colour difference between the models was about 23% of the difference from removing the goods entirely.

After rendering, compare `build/bank-photo.png` with figure 8. The revised arch centres, measured from the façade midpoint towards No. 15, are −4.91, −1.96, 0.19, 2.36 and 5.14 m. Back-projecting the photographed outer arch courses suggested moving the carriage opening 0.36 m towards No. 15. The adjacent mapped party wall recedes about 1.60 m along the frontage in 11.76 m of depth. The passage now angles 0.45 m away from the shop over its 4.75 m depth, leaving just over 0.12 m of wall at the rear corner. This is an estimate of the interior. Automatic window frames are suppressed on that common wall.

Run `build/geo/bin/python bank_camera.py` to reproduce the two pinhole comparisons. Figure 8 uses the 1100 × 778 page image. The camera is fixed by eight hand-picked landmarks on the original model. The projected median discrepancy at ten other points fell from 8.0 to 3.2 pixels and the maximum from 22.2 to 7.7 pixels. The revised model used the same photograph to adjust the openings and circular windows. These points are no longer independent checks.

Figure 42 uses a separate fit to the four visible upper windows, fascia and right edge of the building on the 1250 px wide page. For eight points on the gables and arches outside that fit, the median discrepancy fell from 6.5 to 3.3 pixels and the maximum from 15.5 to 7.8 pixels. Both views assume a centred lens, no roll or distortion and a camera height between 1.3 and 2.1 m above the façade base. Both fits reached the lower bound. The second view is sensitive to perspective assumptions. An exploratory unconstrained planar fit extrapolated poorly above the windows and gave a worse median for the revised geometry. The figures indicate alignment under the stated camera model. They cannot establish survey accuracy or whole-image similarity.

Inspect `build/bank-stone.png`, `build/bank-crown.png` and `build/bank-entry.png` for the projecting sash rails, carved fans and flowers, stepped gable caps and fluted keystones. The carving patterns and depths interpret small details in the photographs. Run `build/geo/bin/python -B check_cornmarket.py` to check the circular window centres, jambs and rails in the Metal render and look for intrusive windows on the passage wall from both directions. The app tests the sloping passage footprint, paving, gate, vault, ribs and both walls with movement and shot traces. Use `build/passage.png` for the view looking back from the gate.

#### Cornmarket window display and entrance

Compare `build/bank-display.png` and `build/bank-entry.png` with [figure 8 of the council design code](https://www.thametowncouncil.gov.uk/wp-content/uploads/2024/05/8c.-Thame-Detailed-Design-Codes-LR-Publication-06032023.pdf#page=29). The central opening has a pale display with green edging. The neighbouring window has a darker upper section, and small notices and two bright handles interrupt the dark entrance. The model uses four suspended sheets, a short blind, a glazed transom, two glazed door leaves, metal pulls and a plate on the left pier. The fixings, blind construction, plaque material, number of sheets and patterns on the notices are interpretations. The photograph shows a van reflected in the left window. The game reflects its own street. The former bank remains closed.

The game tests the depth and material of all 11 rectangular panes on this façade, both handles, the timber meeting stile, both downpipes and three points across the plaque. The display sheets sit behind the glass. The three entrance panes use the same reflection camera as the neighbouring windows. The curved fanlights remain an opaque approximation. The four reflection atlases were regenerated with the revised frontage.

To include the original photo in the image check, save the linked council PDF as `build/design.pdf` and run the following after `--test --render`. Without the image argument the check uses the recorded measurements.

```sh
pdftoppm -f 29 -l 29 -singlefile -scale-to 1100 -png build/design.pdf build/figure8
build/geo/bin/python -B check_cornmarket.py build/figure8.png
```

The comparison uses identical crops of the registered 1100 × 778 images. The measurements are arithmetic means of the RGB channels in the files, on a scale of 0 to 255. Exposure, shadows and the reflected vehicles differ. The relative contrast divides the difference between the two windows by the difference between the centre window and the door.

| Figure 8 detail | Photo | Previous render | Revised render | With directional skylight |
|---|---:|---:|---:|---:|
| Left display window | 100.24 | 120.88 | 112.77 | 112.49 |
| Centre display window | 146.37 | 115.52 | 152.05 | 150.45 |
| Door leaves | 33.19 | 30.30 | 51.67 | 50.90 |
| Relative contrast | 0.408 | −0.063 | 0.391 | 0.381 |

The revised display stands out from the left window as in the photo. The door is brighter than photographed. Directional skylight brings the absolute values closer to the photograph while moving the relative contrast slightly further from it. These three samples measure a local improvement only. In the closer game views the checker resolves the horizontal strokes on each of the four sheets and checks that the downpipe leaves the green plaque unobstructed. An earlier render failed that check where the pipe covered the middle 17 pixels of the plaque. The revised view has 48 contiguous green columns.

The 1080p M4 course 1 controller simulation cleared six drones in six shots with 60 shield remaining. All 865 frames presented at 52.10 fps, with ten intervals above 25 ms. The map tour presented 960 frames at 52.21 fps with nine such intervals, five while browsing. All 19 confirmations took one display interval. The Cornmarket preview correlated at 0.961 with its arrival view and at most 0.599 with any other arrival. These timings use simulated input.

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

Run `build/geo/bin/python -B check_museum.py` after `--test --render` with the survey downloads present. The overhead test checks all 21 standing seams on both sides of the lantern against their projected positions. A local contrast test distinguishes the narrow metal caps from broad highlights between seams. The check aligns the surface returns to the footprint by shifting them 0.86 m along the frontage and 2.36 m towards the rear, leaving the game map unchanged. This approximate local registration places the flat return and its raised central strip over the gallery. Relative to the entrance datum, 60 deck samples have a median height of 7.099 m and six central samples have a median of 8.815 m. Median absolute differences from the model’s 7.11 m deck and 8.85 m ridge are 0.026 and 0.035 m. These are in-sample height comparisons. They do not establish centimetre accuracy in plan. The overhead image test checks spacing and counts for 21 deck seams and 11 glazing bars on each side.

The same script rectifies the front wall in the museum photograph and the fixed render using four manually chosen corners. The centres of the three sashes and the door are marked in the photograph and detected from dark pixels in the render. In left-to-right order, the rendered centres lie 0.47%, 1.27%, 2.03% and 1.63% of the wall width to the right of the photographic marks. Part of the left edge is hidden by a tree in the photograph. The check compares horizontal placement only.

The player can climb the three main treads and four side treads to the closed doors. The renderer and stone footstep queries share the tread dimensions. Gunfire uses the structural triangles, including the gallery leadwork, lantern glass and framing. Small carved details and foliage are decorative. Build tests walk both approaches at 1 cm intervals and check impacts on the steps, gallery roof, lantern sides, street roof and in the clear air above the ridge.

### St Mary’s Church

Choose **02 St Mary’s Church** in Explore. Follow the left path to walk under the south porch as far as the closed plank doors. The tests walk this approach and check the bench, side pier, vault, door, tower and churchyard wall. The close views are `build/porch.png`, `build/vault.png` and `build/belfry.png`.

The [mapped plan](https://www.openstreetmap.org/way/97558663) and one-metre terrain and surface survey place the two offset transepts, 4.42 m wide porch, aisles, chancel and approximately 27 m crossing tower. [Historic England’s Grade I listing](https://historicengland.org.uk/listing/the-list/list-entry/1194053) informed the window divisions, stone dressings, tower, battlements, two vaulted bays, bench and upper niche. The inner doors mark the limit of the playable area here. The exact window tracery, masonry, figure, clock markings, north elevation and porch decoration are approximations.

Compare `build/church-photo.png` with [figure 55, page 60 of the town design code](https://www.thametowncouncil.gov.uk/wp-content/uploads/2024/05/8c.-Thame-Detailed-Design-Codes-LR-Publication-06032023.pdf#page=60). Run `build/geo/bin/python church_camera.py` to reproduce the camera fit. Eight points on the tower, transept and chancel give a median projection error of 4.7 pixels in the 670 × 652 reference crop. Six other points give a median of 5.75 and a maximum of 13.5 pixels. The same image informed the proportions, so these numbers measure registration only. The camera height reached the lower fit bound of 1.3 m above the church datum. The actual photographic position is uncertain. This fit places the camera inside the churchyard, losing the foreground wall. The second view below includes that wall. See `build/stop-2.png` for the playable approach.

#### East churchyard and chancel

Walk east around the chancel and look back towards the tower. John Lord’s [south-east view](https://commons.wikimedia.org/wiki/File:Church_of_St_Mary_the_Virgin,_Thame_-_geograph.org.uk_-_3877459.jpg) and [north-east view](https://commons.wikimedia.org/wiki/File:Church_of_St_Mary_the_Virgin,_Thame_-_geograph.org.uk_-_3877470.jpg) from 6 March 2014 show the east dial, the octagonal stair turret, and the five-light east window. Basher Eyre’s [April 2014 view](https://commons.wikimedia.org/wiki/File:St_Mary,_Thame,_April_2014_-_geograph.org.uk_-_3990889.jpg) helped identify the north face without a clock. All three are Geograph photographs under [CC BY-SA 2.0](https://creativecommons.org/licenses/by-sa/2.0/). The game uses original geometry and does not include the photographs.

The tower now has clocks on the east and south faces. The chancel has a plain parapet, stepped buttresses and a ten-petal stone rose above the five lights. Turret height, tracery, crosses and weathering are visual estimates. The eastern paths use low tree crowns from the survey with summer foliage and estimated pruning heights. The uninscribed markers are illustrative. No individual burial locations were inferred. The native test checks the tower and buttress geometry, counts 62 markers in the eastern test area and checks clearance at 204 points along the eastern paths.

After `--test --render`, compare `build/chancel-se.png` and `build/chancel-ne.png` with Lord’s photographs. Run `build/geo/bin/python -B chancel_camera.py` to fit nine points per view at 960 × 720, check both rendered dials and inspect the five openings and ten petals in `build/east-window.png`. See `build/east-clock.png` for the dial close-up. Median errors on seven further features were 2.0 and 2.7 pixels respectively. Raising the sill from 2.20 to 3.31 m above the local datum reduced the absolute vertical discrepancies from 27.5 and 20.9 pixels to 1.4 and 1.1. These photographs guided the geometry, so the results measure image registration. Camera position and ground height remain uncertain.

With the updated church and rebuilt reflections, the 1920 × 1080 Metal tour on this Mac averaged 51.95 fps across 26 stops. Of 37 presentation gaps over 25 ms, 20 coincided with sunlight redraws. The longest gap was 75.89 ms. The simulated controller replay of Museum Run cleared eight drones in 15 shots with full shields. All 1,495 submitted frames presented at an average of 52.01 fps with 19 gaps over 25 ms and a maximum gap of 56.92 ms. This run did not test a physical controller.

#### Church Road

Compare `build/church-road.png` with the same figure 55. The 1,340 × 1,304 render uses a second camera on the pavement, 1.68 m above the local terrain and about 1.54 m above the raised surface. This fit adds roll, the far end of the brick coping and both edges of the wall at three image rows. It retains the eight church anchors. Their median and maximum errors grow to 8.5 and 21.4 pixels in the 670 × 652 crop. The six other features give 6.2 and 10.4 pixels. Treat the position as an estimate. A small change to the assumed width of the wall or height of the camera shifts the near objects substantially.

The pavement now meets the mapped wall over its 19.7 m length, adding about 23 m² beside Church Road. The road checker samples six offsets at each of 197 cross-sections along that edge. All fell on raised pavement clear of the carriageway. The curved lamp sits outside the wall. Its height, offset and profile follow the photograph approximately. The lantern appears about 20 pixels farther left in the game. Shots distinguish its ironwork, glass and open spaces. The close rows of low markers use estimated positions from the view. They lean slightly around their bases, with no inscriptions or claims about individual graves. Shots use the tilted triangles, while movement uses circular obstacles. Worn edges on the coping bricks expose a recessed mortar bed. A 41 × 31 pixel sample of the wall below them averages RGB (140, 121, 107), compared with (146, 126, 114) in figure 55. The game still has less contrast in that patch.

The pollarded trees along the diagonal path retain their survey positions. The surface survey places the crowns higher than they appear in figure 55. To approximate the photographed pruning state, [Foliage.swift](Foliage.swift) uses three nominal heights of 2.78, 2.92 and 2.39 m along the path and preserves 43% of the surveyed deviations from 3.7 m. The five forks, swollen branch ends and leaf sprays are inferred. These are visual estimates from one view. The survey data itself is unchanged.

| Figure 55 comparison at 670 × 652 | Photograph | Previous render | Revised render |
|---|---:|---:|---:|
| Median green pixel row near the porch | 391 | 371 | 393 |
| Median green pixel row near the chancel | 410 | 385 | 404 |
| Green coverage in the 542 × 90 strip across the path | 37.0% | 42.7% | 38.2% |

The photograph informed the geometry, so these numbers measure the fit to that view. Colour thresholds also depend on lighting and season. The central trees still obscure less of the transept than in the photograph, and the church stone, tracery and tree species remain approximate.

After `--test --render`, run `build/geo/bin/python -B check_church_road.py`. It refits the camera and checks the brick band, wall colour, lantern, three foreground stones, leaf heights and four areas of foliage. To reproduce the reference measurements, extract `build/mary-sm.png` as described in [church_camera.py](church_camera.py) and pass `read('build/mary-sm.png')` to `foliage` and `crown_rows` from [check_church_road.py](check_church_road.py). The photograph is not packaged with the game.

The 1080p M4 camera tour presented all 127 frames at St Mary’s within one display interval each, including arrival. Median GPU time here was 6.99 ms. Across all 25 stops, 21 of 3,151 intervals exceeded 25 ms, including 17 of the 24 jumps. The separate Museum Run replay with simulated controller input cleared eight drones in 15 shots with 100 shield remaining. All 1,509 frames reached the display, with six intervals over 25 ms. These are single runs on the attached 52.7 Hz display.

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

#### Temporary colour and depth storage

On Apple GPUs, [ContactLight.swift](ContactLight.swift) requests memoryless multisample colour and depth textures. Both start cleared and finish in the SceneKit pass. The GPU resolves their samples into the drawable and a readable depth texture. The filter still reads that depth and the single-sample shade texture. Other GPUs and failed memoryless allocations use private storage. `--private-msaa` forces the previous allocation path for comparison.

On the M4 at 1920 × 1080 with 2× MSAA the four textures reported 44,777,472 bytes of backing storage with private allocations and 10,829,824 bytes with memoryless attachments. The 32.4 MiB saving applies to this set of textures. It excludes the drawable, other scene resources and any internal driver allocations.

Run the following on an Apple silicon Mac. `--audit-msaa` records width, height, samples, memoryless texture count, total allocated bytes and the portion allocated to multisample textures. [check_msaa.py](check_msaa.py) checks the two runs, the 1×, 2× and 4× capture paths and the window size changes. Keep contact shading on for these measurements.

```sh
app=build/Thame.app/Contents/MacOS/Thame
"$app" --live-profile --full-hd --course 8 --controller-replay --audit-msaa --private-msaa >build/private.log
"$app" --live-profile --full-hd --course 8 --controller-replay --audit-msaa >build/tile.log
"$app" --live-profile --controller-replay --resize-test --audit-msaa >build/resize.log
python3 -B check_resize.py build/live.csv
"$app" --test --render --audit-msaa >build/render.log
python3 -B check_msaa.py build/private.log build/tile.log --resize build/resize.log --render build/render.log
```

All 44 standard shaded views passed the comparison below. Across 26,904,960 pixels, 203 differed, by at most nine RGB levels. Among 918 captures, 5,673 of 768,462,141 pixels differed. The largest change was 82 levels on a distant car in `drive-1035876461.png`. All 49 pixels changing by over 20 levels there also varied between two previous private-storage captures, with corresponding colours within two levels. Small edge variations remain.

Four 1080p Swan Walk replays ran in private, memoryless, memoryless, private order. Each cleared nine drones in 19 shots with full shield. Median GPU times were 9.93, 10.32, 10.58 and 10.11 ms respectively. All 3,069 frames presented. The two memoryless runs held 52.70 fps with no interval over 25 ms. Median poll to display rose from 36.15 ms in the first run to 55.05–55.07 ms in the next three, including the final private run. Two earlier frames were awaiting display at almost every measured poll in those three runs. These results establish a memory saving. They do not establish an improvement in latency or frame rate.

#### Contact sampling offsets

[ContactLight.swift](ContactLight.swift) keeps screen coordinates and depth calculations at 32 bits. The shader works out how far it can move from the current pixel to each side of the viewport, limits those distances to 64 pixels and stores them as signed 16-bit integers. The search extends at most 48 pixels. Clipping each signed displacement before adding it back to the full screen coordinate preserves the sampling positions, including on the map preview boundary. The `--wide-contact` control uses 32-bit displacements in the same shader.

Run `swiftc -O check_contact_offsets.swift -o build/check-contact-offsets && build/check-contact-offsets` from the repository root. [check_contact_offsets.swift](check_contact_offsets.swift) reads the production shader and checks every byte in the two unfiltered shadow masks. Synthetic depth includes fine relief, steps, distant surfaces and broad planes. The test covers a full 1920 × 1080 texture and an offset 957 × 782 viewport with both forward and reversed depth. After four warm-ups it alternates execution order over 40 pairs. Each command runs the shadow pass three times. Reported GPU times are per pass and exclude readback, depth creation and the subsequent smoothing pass.

On the M4, all four unfiltered masks matched byte for byte, including a separate comparison against the shader from `ea9e812`. Across three runs at 1080p with reversed depth, the median GPU time for this pass was 0.732–0.739 ms with narrow offsets and 0.774–0.786 ms with wide offsets. In the 44-view town comparison against the previous build, 549 of 26,904,960 pixels changed with a maximum channel difference of nine levels. These captures include the entire renderer.

Six High Street controller replays alternated the offset widths in narrow, wide, narrow, wide, narrow, wide order at 1080p with 2× MSAA and audio. All 4,790 frames presented and AppKit reported the window visible at every submission. The narrow runs achieved 47.18, 46.37 and 45.03 fps. The wide runs achieved 49.91, 46.20 and 43.31 fps. The isolated GPU saving did not produce a consistent frame pacing improvement.

#### Paired contact samples

Each pair of opposite rays shares the rotated offsets at three distances. The shader rounds each offset once, then clips the positive and negative positions separately to the viewport. This matters at the edges of the small map previews. Each ray still has its own horizon and the filter still uses all nine neighbouring pixels.

For a visual regression check, save the shaded PNGs from `--test --render` before rebuilding, then repeat the same render with the new executable. Use a fresh reference directory and the same Mac, town data and camera settings.

```sh
mkdir -p build/shaded-before
cp build/*.png build/shaded-before/
# Rebuild and rerun --test --render before comparing
build/geo/bin/python -B check_contact_light.py --equivalent build/shaded-before
```

The check covers 19 street views, their 19 map previews, the compact map, gameplay, High Street, the museum and two views of The Thatch. A view fails if more than one pixel in a thousand changes or any RGB channel changes by more than ten levels out of 255. This allows isolated differences while detecting a broad brightness shift or local defects.

The 44 views had 334 changed pixels out of 26,904,960 and a peak channel difference of nine. Repeating the previous executable against its own reference changed 223 pixels in these views. Across the wider set of 890 captures, 5,675 of 747,023,117 pixels differed between releases. The largest change was on the paving behind Swan Walk in `swan-rear.png`, where 261 pixels changed within columns 491–693 and rows 638–676, by up to 28 levels. Both builds reproduced their own paving colours on a second render. Older captures also vary there. The subsequent [Swan Walk landing](#swan-walk-9-upper-high-street) removes an overlap between two paths at this location.

I ran Museum Run with `--live-profile --full-hd --controller-replay --course 3` on the M4 with audio, 2× MSAA and a 52.7 Hz display. The original and paired shaders used the same two-drawable presentation policy. All six replays cleared eight drones in 15 shots. Times below cover the entire GPU frame.

| Run | Original median GPU ms | Paired median GPU ms | Original gaps over 25 ms | Paired gaps over 25 ms |
| --- | ---: | ---: | ---: | ---: |
| 1 | 10.56 | 10.36 | 89 | 33 |
| 2 | 10.23 | 10.26 | 49 | 55 |
| 3 | 10.89 | 10.27 | 101 | 86 |

Results varied between launches. The paired version had fewer long intervals in two of the three comparisons. The packaged build presented all 1,446 frames at 50.14 fps, with 74 intervals over 25 ms and 55.06 ms median control sampling to presentation. The controller was simulated. Separate trials with three drawables produced only one or two long intervals but raised median sampling to presentation to 73–74 ms. The game now starts with two drawables and reserves a third for repeated stalls.

The 60-stop tour presented 7,559 of 7,559 frames at 52.28 fps. Of 62 intervals over 25 ms, 30 followed jumps between locations. No Metal errors or missing callbacks occurred in either packaged replay.

### Fine surface detail in motion

The daylight shader in [World.swift](World.swift) samples a fixed pattern on the model. The general surface grain uses 48 cells per metre, the green flecks 13 and the Elms Park rubber 209. At close range the shader estimates how much of a screen pixel lies in each of up to four adjacent cells. Beyond a footprint of 0.85 cells along the larger axis, the result progressively approaches the average, reaching it at 2.25 cells. At grazing angles this approximation removes some detail along the shorter axis. It uses no previous frames.

The rubber now uses integer coordinates to choose the brightness of each granule. The previous sine calculation had arguments above eight million at the park and the fine pattern was effectively absent on the test Mac. The dark base colour is separate from the granules so the surface keeps its tone as distance increases. These are illustrative material details. They do not measure the granule size or exact colour of the installed surface.

Run these commands from the repository root after building.

```sh
build/Thame.app/Contents/MacOS/Thame --grain-study --point-grain
build/Thame.app/Contents/MacOS/Thame --grain-study
build/geo/bin/python -B check_grain.py
```

[check_grain.py](check_grain.py) compares 800 × 480 images with 2400 × 1440 images averaged in linear light. Both modes use the revised rubber material. The point sample tests the same material with the filter disabled. The reference averages nine point samples per pixel and retains the renderer’s 2× MSAA. The motion test measures the difference between the two frames after subtracting the change in the reference views, with the camera moving 7 mm sideways. Lower values indicate less error. These numbers include scenery and silhouettes across each whole frame.

The M4 run before the castle revision measured these root mean square errors in brightness levels on a 0–255 scale. The still columns use the first frame of each pair.

| View | Still, point | Still, filtered | Motion, point | Motion, filtered |
|---|---:|---:|---:|---:|
| Elms Park rubber close up | 1.665 | 0.771 | 2.349 | 1.072 |
| Elms Park path | 3.967 | 3.367 | 5.111 | 4.130 |
| Elms Park slide and tower | 6.195 | 5.629 | 6.496 | 5.337 |
| Cornmarket bank entrance | 3.523 | 3.476 | 3.495 | 3.428 |

The black path averaged 57.2, 56.6 and 57.8 at the near, middle and farther samples. Close up, the standard deviation of adjacent pixel differences was 2.87 against 3.34 in the reference. The filter softens some of the fine detail. The bank comparison shows a smaller improvement because much of its surface uses separate scans of brick and stone.

The 1080p M4 Lea Park controller replay presented 1,790 frames at 52.56 fps. Five intervals exceeded 25 ms. Median GPU time was 8.39 ms, compared with 7.86 ms in the preceding build. These separate runs also include differences in system load. The map tour presented all 960 frames at 52.16 fps with ten intervals above 25 ms.

### The live picture

The game you play has a late, warm sun and a finished image. Tests, bakes and `--look` keep the plain light and sky that the model's colours were matched in, so every comparison with a photograph still measures the model itself. Nothing in the town moves or changes colour in the data. Start the game with `--plain-picture` to play with the plain image.

- **Light.** `Daylight` in [Finish.swift](Finish.swift) makes the sun stronger and warmer and the shade cooler in every surface shader. The sun's direction is unchanged, so the shadows are too. Leaves glow when the sun is behind them.
- **Surfaces.** Roads, paving, roofs, road paint, car paint and windows reflect the sun when you look towards it, and only where it reaches them. A window shows a glint where its baked view has open sky. How glossy each material is was judged by eye.
- **Movement.** [Life.swift](Life.swift) sways leaves within 36 m of the camera by up to about 12 cm, drops leaves under trees and adds red kites and swifts. The graphics processor works it all out from the scene clock. Trunks, tree shadows and collision stay still. Flight paths and numbers are invented. `--look --finish at:12 name:x,z,...` draws a view 12 seconds in.
- **Sky.** [afternoon.py](afternoon.py) paints `Afternoon.jpg`: cumulus lit from the sun's real position, high cirrus and a warmer horizon near the sun. The clouds are invented.
- **Finish.** The scene is drawn into an `rg11b10Float` texture, which is as large per pixel as before but keeps highlights above 1. The last pass adds glow, light shafts, haze that turns gold towards the sun, a filmic curve, a colour grade, a slight vignette and dithering. It also applies the contact shade, which the live game now samples at half resolution and blends along depth edges.

All of this is an artistic choice, not a measurement. The baked reflections in windows still show the plain sky and light.

`--look --finish name:x,z,...` draws a view with the finished image. `--cost-study --totals --finish` times it at four fixed views, and without `--finish` it times the plain one. [check_finish.py](check_finish.py) compares both kinds of picture.

I compared this with `main` at `373bfe2` in four alternating 1080p town tours on the M4. The new picture presented 49.85 and 49.67 fps, with 441 and 467 intervals above 25 ms. `main` presented 49.83 and 50.06 fps, with 447 and 414. Median GPU time was 9.15 and 9.02 ms against 9.24 and 9.33 ms, and 75% and 58% of frames were drawn at full internal resolution against 59% and 70%. The half-resolution contact shade pays for the finish. An earlier version without it lost about 0.5 fps.

### Haze and distant foliage

The game camera and reflection cameras share a 400 m far plane. The daytime atmosphere fades from 90 m to full haze at 370 m on a quadratic curve. The generated panorama uses the same pale blue as the fog below the horizon, with a gradual transition to cloud and sky above it. These settings are an artistic choice for visibility. They do not model local weather. The foliage shader applies its 0.43 coverage cutoff before fog and makes surviving samples opaque. This prevents translucent texture edges from leaving dark outlines around distant trees. Regenerate all four reflection atlases after changing the sky or atmospheric settings.

After `--test --render`, run `build/geo/bin/python -B check_haze.py`. It checks the sky, four elevated views, the trees beyond Town Hall and a nearby canopy at the business park. The test counts pixels more than 20 brightness levels darker than the median in a 5 × 5 neighbourhood. The five skyline regions had 7,196 such pixels before the change and 40 afterwards. This metric also catches some ordinary edges. In two fixed middle-distance regions, the standard deviation of mean RGB increased from 16 to 27 at the business park and from 9.5 to 16 over the terraces. The check guards against obscuring those details by increasing haze.

Two M4 Business Park controller replays with the revised atmosphere at 1920 × 1080 averaged 52.31 fps each. They presented all 2,945 frames. Both had an extended interval at the sunlight update around 6.98 s, measuring 75.89 and 37.95 ms. The second run’s longest interval was 56.92 ms at 0.68 s. Two 16-stop tours presented all 4,046 frames at 52.52 and 52.42 fps, with a worst interval of 132.82 ms at stop 09 on the repeat. A displayed frame can still arrive late. These runs show a timing problem during some lighting updates and do not isolate its cause.

### Building each frame from several

[SteadyPicture.swift](SteadyPicture.swift) combines the live frames, so edges, railings and leaves are smooth and still, and a scene drawn below full size regains fine detail. Each frame is drawn with a shift of less than a pixel. The depth of each pixel says where that point was in the last picture, and the two are mixed. No frame is held back, so the controls respond as before.

- **Trails.** Old colour is limited to the range around the pixel now. Thin lines and lettering keep more, but only where the last picture shows a surface at the same distance and nothing is being fired or broken. The drone's own movement is followed, and the weapon learns faster.
- **Effects.** Sparks, flashes, pulse light and marks are drawn afterwards at the size of the display and are never blended. Beams are part of the scene, so they are shown at once.
- **Samples.** Live frames now use one sample per pixel, because the combination smooths edges better than 2× MSAA did. Earlier measurements in this file used 2× MSAA.
- **Limits.** Leaves in the wind and moving shadows are not followed, only limited, so they can look slightly soft. Paving is a little softer while walking than when standing still.

Tests, bakes, `--look` and `--plain-picture` leave this out. `--no-steady` turns it off in the game. `--look --finish steady:24,0.82 name:…` combines 24 frames drawn at 82%, `pan:0.4,0.06` turns and walks during them, and `--look-combat --rolling` draws every step of a fight.

On the M4 at 1920 × 1080, eight tours a side gave 50.1 fps, 9.3 ms median GPU time and 60% of frames at full resolution, against 50.4 fps, 8.9 ms and 55% for `main` at `147ae77`. Sixteen simulated controller fights a side gave 51.1 fps for both, with 9.2 and 9.0 ms.

### Bounced light and tree shade

`Daylight.bounce` in [Finish.swift](Finish.swift) lights shaded walls from the sunlit surfaces in front of them, so a wall facing a bright pavement is lighter and warmer than one facing a dark yard. It has no baked data. It reads the sun maps that the live game already keeps.

- **Ground.** Three strips in front of the wall, out to 16 m, are tested for open sun. Each counts by how much of the wall's view it fills, so the light is strongest near the ground.
- **Fronts opposite.** Where buildings hide the sky, some light returns from them if the sun reaches the street between and their fronts are turned towards it.
- **Where it applies.** Walls in full sun skip it, and it fades out between 65 and 95 m.
- **Estimates.** One warm grey stands for all paving and one brick tone for all fronts. The strengths were set by eye, not measured. A second bounce is left out.

`Daylight.leafShade` and `Daylight.dapple` replace the hard patches of sun and shade on tree crowns. The sun fades with the depth of leaves above, and small groups of leaves look it up at slightly different points. The rate of fading is also set by eye.

Both are left out of tests, bakes, `--look` without `--finish`, and `--plain-picture`.

On the M4 at 1920 × 1080, eight tours a side gave 49.8 fps, 9.4 ms median GPU time and 59% of frames at full resolution with both changes and the combined frames above, against 50.2 fps, 8.8 ms and 58% for `main` at `147ae77`. Sixteen simulated controller fights a side gave 51.1 and 50.7 fps, with 9.3 and 8.9 ms.

### Directional skylight on buildings

[Sunlight.swift](Sunlight.swift) reuses the static opaque geometry to draw the town from overhead once at load time. A Metal compute pass scans 16 directions at 12 distances out to 27 m, looking for the steepest visible obstruction at 1 m and 5 m above the local terrain. The result stores the angular average and the first two directional coefficients of the sine of the horizon angle, together with the coarse survey elevation. The grid has one sample per metre. The two layers occupy 56.25 MiB. The temporary height buffer is released after loading.

[World.swift](World.swift) samples the grid 82 cm out from each near-vertical face to avoid treating its own wall and eaves as an obstruction. The shader interpolates between the two heights and estimates the loss of light on the outward side using a first-order cosine approximation. It reduces diffuse sky light by up to 56% while preserving the separately calculated direct sun. The effect fades above 5 m and beyond 78 m, reaching zero at 10 m above terrain or 120 m from the camera. Reflections use the same model. The coarse projection misses narrow features and ignores cutout foliage. It cannot resolve openings under roofs or reproduce indirect light from neighbouring surfaces.

Run `--test --render` and `build/geo/bin/python -B check_skylight.py`. The test reads the actual Metal output from `build/skyfield.bin`, compares the terrain channel to 69,440 survey locations and checks the direction and height response between the houses on Arnold Way. For matched images, first render with `--test --render --uniform-sky`, save `bell-passage.png`, `swan-court.png` and `arnold-centre.png` in another directory, then render normally and pass that directory to the checker with `--before`. The switch suppresses the wall adjustment while leaving the packaged reflections intact.

On the M4 the 1080p Lea Park controller replay spent 193 ms setting up the skylight, including 55 ms of GPU work. In paired renders the median fall in mean RGB value on the two Bell Lane passage walls was 24 and 22 levels on a 0–255 scale. The sky and paving control patches had no median change. The sunlit Arnold Way wall patch changed by less than one level. These comparisons isolate the effect of this shader and do not measure photographic exposure accuracy.

### Static sunlight

[Sunlight.swift](Sunlight.swift) draws the town into two 4096 × 4096 Metal height maps. Each texel records the highest surface along the sun ray and the height directly overhead. The 128 m and 512 m views use 128 MiB together, plus scene buffers. They shift in 32 m and 128 m steps. The projection stays aligned to the town grid, so a stationary street does not need to be redrawn into these textures on every frame. The build reads the ridge and projected clock turret back from the GPU and checks their heights across grid changes.

The renderer keeps a world point at a fixed texel address, wrapping around the edges of each texture. Crossing a single grid line retains three quarters of the old projection in place. Each projection covers a four-by-four grid of fixed world squares. At load time the renderer indexes each group of shadow casters by every square touched by its projected bounds. The index stores offsets into the geometry lists. Both sides include geometry exactly on a boundary. This preserves the same draw order and edge coverage as scanning the complete lists. The ground, vehicle, glove, grass, leaf and water shaders all use the same wrap convention. For batches with more than 4,096 triangles, the sunlight pass groups indices into 16 m squares. Each group keeps the full extents of the triangles and their projected shadows. Diagonal moves and longer jumps reuse every square still inside the new bounds. A jump with no shared area replaces all 16 squares of that map.

The earlier build with Pearce Memorial Gardens had 9,718 geometry groups, with 50,267 references across 3,827 nonempty squares at both scales. The same 4 MiB working texture renders each square at a local origin before copying it into the wrapped map. `--reference-sunlight` skips the index and scans the complete geometry lists per square. This is separate from `--full-sunlight`, which controls whether overlapping map regions are retained.

The renderer packs neighbouring groups from each mesh together in index memory. It orders 16 m squares by their containing 128 m and 32 m squares, including negative coordinates. On each sunlight projection it combines consecutive ranges from the same buffer into one Metal draw. Any gap, including an alignment pad between 16-bit index ranges, ends the draw. This changes neither the number of submitted triangles nor the shadow resolution. Before the directional crown update, the complete index covered 3,826 occupied squares and 9,854 geometry groups. The 50,747 group references took 41,481 draws across the index, a reduction of 18.3%. Each frame uses only the squares it needs.

Run `build/Thame.app/Contents/MacOS/Thame --test --check-sunlight` to validate all occupied squares. The test scans every geometry group for each square and verifies that the ranges expand to exactly the expected sequence of buffers, offsets, origins and index counts. It also compares both 4096² GPU maps byte for byte with uncombined full scans at the 26 camera tour locations. Add `--separate-casters` to a live tour for the indexed comparison with one draw per range. Keep the same executable for both runs so the index ordering and other settings match.

The current GPU check reads both 16-bit height channels of every texel in all 5,727 indexed 1024 × 1024 squares. It compares each result byte for byte with the full caster scan before testing complete maps, scrolling and preview reversals. The readback reuses the two complete-map buffers in groups of sixteen squares. The Town Hall to St Mary’s test also checks that six preview frames prepare nine tiles with paired submissions and six with single submissions.

#### Full map rebuilds during travel

Run the signed executable with `--live-profile --full-hd --tour`, then use `python3 -B check_frames.py build/tour.csv`. The 32-square arrival statistic covers jumps that draw every square of both sunlight maps on demand. Overlapping stops and cached squares have different costs. Timings cover the whole frame. The 26-location tour at `f2e00a8` had 17 full rebuilds among 25 jumps. Upper High Street took 75.89 ms to arrive, with 43.94 ms on the GPU. The corresponding 19-stop live map test had three preview changes over 25 ms. All three used nine cached squares and drew 23 more. All 19 travel confirmations took one display interval (18.97 ms).

Two experiments were discarded. A single render pass with 16 viewports per map failed the byte comparison against the original rasterisation. A second version used separate bounds for the sunlight and overhead projections, skipping instances outside a square. Both maps matched every reference, including preview reversals. Across all 5,727 candidate squares, submitted indices fell from 174,445,932 to 151,958,097 but draw calls rose from 54,244 to 56,022.

Four M4 tours at 1920 × 1080 ran in alternate, control, control, alternate order. The control submitted both instances. Each pair used the same executable. Across 50 arrivals per path, median GPU time increased from 17.32 to 19.21 ms with separate bounds. The 34 full rebuilds per path showed the same direction, from 18.44 to 20.38 ms. The two versions had 43 and 45 arrivals over 25 ms respectively. The longest gaps were 151.79 and 132.82 ms. The results varied between launches and did not establish a consistent benefit. The game retains the original paired draws.

A later experiment filtered individual triangles within each draw against the two projected tile bounds. It cut the index count from 174,610,500 to 75,635,010 across 5,727 squares but required another 23.6 MiB and 0.30–0.52 seconds at startup. The 26 tour stops matched the full-scan lighting. In four 1080p M4 tours in filtered, original, original, filtered order, median GPU time across 50 arrivals per path went from 19.54 to 19.14 ms. Intervals above 25 ms rose from 40 to 43 and the longest gap rose from 94.87 to 113.84 ms. The second filtered tour also failed the presentation audit on frame 1,637 during a turn at Greyhound Walk. The skipped frame reused the current lighting, so there is no evidence that filtering caused the skip. The game retains the grouped draws without this extra index buffer.

#### Testing layered sunlight rendering

One experiment rendered up to eight 1024 × 1024 squares into separate slices of a Metal texture array, then copied the slices into the two wrapped maps. It added 32 MiB of temporary storage. At both scales, the GPU results matched the serial reference byte for byte in all 5,727 occupied squares and at all 26 tour stops.

Four 1080p M4 tours ran in layered, serial, serial, layered order with the same executable. Each path made 50 jumps, including 34 that redrew all 32 squares. Layered rendering reduced median CPU time after drawable acquisition from 6.44 to 5.25 ms. Median GPU time rose from 18.34 to 18.53 ms overall and from 20.09 to 21.08 ms on complete rebuilds. Both paths had 30 presentation intervals over 25 ms on those 34 rebuilds. The game retains serial rendering.

For future comparisons, save the four successive `build/tour.csv` files from `--live-profile --full-hd --tour` and run `python3 -B check_travel.py candidate1.csv control1.csv control2.csv candidate2.csv`. The script audits each trace, matches tile counts by destination, and reports pooled timing and the change in each destination’s two-run mean. Use fresh launches in that order. The traces do not identify which executable produced them.

#### Earlier draw grouping measurements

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

Run `build/Thame.app/Contents/MacOS/Thame --test --check-sunlight` to compare each incremental update with a complete redraw at the same camera position. At all nineteen Explore destinations and the seven extra camera tour locations the test compares both projections with fresh maps rendered by scanning every group of casters. Two closed loops around the Town Hall cross all four edges in both maps. The test compares every byte of both height channels, including strip seams and previously populated areas that should have become empty. With all nine slots available the test also approaches four straight edges and two corners per scale on separate producer and display queues, checks the number of cache hits, and jumps to the business park. The same byte comparisons cover partially prepared previews, reversals, unexpected selections and jumps with no preparation time. The two 64 MiB readback buffers exist only during this check.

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

## Streets rebuilt for the web version

[thamefps-web](https://github.com/millarm/thamefps-web) shows this town in a browser. It rebuilt many streets on top of this game's scenery code, and those files now live here. `Streets.swift` and `StreetList.swift` call them from `World.swift`: `draw` replaces a building, `ground` adds paving, walls, signs and plants, `clear` drops a generated front and `fit` corrects a survey outline. A street file takes precedence over an entry in `areas/`.

Heights come from the lidar roofs. Lettering, colours and opening sizes are read by eye from photographs, so treat them as approximate. The [notes](street_notes) for each street say what is seen and what is inferred.

- **Buttermarket.** Twenty fronts, following photographs except Nos 4, 5 and 19 and the back of No. 20, which are inferred. The road width, pavements, yellow lines, lamps and signs are placed by eye. Shops change, and the photographs come from different years.
- **North Street.** Zen, Timpson, the barber's, the former Two Brewers with its two neighbours, No. 59 and the three cottages by Bull Lane follow photographs or listing texts. About 45 m of the east side is missing from OpenStreetMap. Its outline comes from OS OpenMap Local and its houses are inferred. So are the library front and the rest of the west terrace.
- **Elms Park.** Two unbroken hedges replace scattered bushes. The one along the northwest side, about 155 m, is visible in Esri World Imagery dated 29 April 2025 (0.34 m resolution). The one behind the Park Street gardens, about 65 m, is inferred: tree shade hides the ground there in that image, but the lidar shows low growth along most of the line. Positions and heights are estimates, guided by the lidar bushes that the game already had, because the image sits up to 2.5 m off the map. The hedge between the play area and the school was already in the game and matches the image. The bushes on the southwest side stand apart in the image, so they stay as they were.
- **Hedges across the town.** About 26 km, in `TownHedges.swift`. Positions follow Esri World Imagery. Heights, widths and the openings for riding through are estimates. The [notes](street_notes/TownHedges.md) say what was seen and what was inferred.
- **Wenman Road.** Sixteen buildings from the flats by Bertie Road to Kille House follow letting photographs and two oblique aerial views, with their forecourts, parked cars and a row of verge trees. Window counts, door positions and colours are read by eye. The four low units near the bend are seen only from the air, and the backs of the works are inferred. Which spaces hold cars is invented.
- **Youens Drive.** Both arms, Blackmore Close, the houses round the green and the group beside the Phoenix Trail path. The old fronts often sat on a side or back wall, because a front broken by a set-back garage was not recognised as one. About 56 outlines and 8 detached garages now face their road, path or green. Estate agents' photographs, one of them with a floor plan, show No. 10, No. 37, the terrace at No. 51, a three-storey pair and the linked houses facing the green. Many door and gable positions follow the game's own viewed notes. The other house types repeat those patterns and are inferred, as are the back walls, drives, garage doors, door colours and the lane along the west side of the green houses. Jane Morbey Road, John Fulkes Avenue and Staggs Road have no houses in the map data and are unchanged.
- **Priest End and The Prebendal.** From Rycote House and the farmhouse, past the Old Crown and up the lane to the lodge and gatehouse. Photographs show the fronts of the gatehouse, the battlemented lodge, Stribblehills, the Old Crown, Nos 1, 2, 10, 12 and 14, Priest End Farmhouse, 8 Rycote House, Weslans and one brick house in the field below the church. Window counts, spacing, colours and stonework are read by eye. The Prebendal house, chapel and solar stand behind trees, so only parts of them are seen in photographs: their stone, tiles, chimneys and the chapel's three east lancets are real features, the house roofs follow the aerial view, and most of the other windows and doors are inferred. The brick house behind Nos 1 and 2 is known from oblique aerial views. Backs, side walls that no photograph shows, wall heights, the farmhouse barn and the planting beside the lodge are inferred. The survey had taken the road end of No. 2 for a tree, so its position there is estimated from photographs.
- **Chinnor Road bridge.** The two blocks of flats at Phoenix Court, their car park, and the overgrown stores between the lane and the road. The south fronts and the lane side of the stores follow estate agents' photographs. The north fronts follow the game's own viewed notes. The ends, the west side, the shrubs on the bank, the railing's line and the parked cars are inferred. The survey had taken the creeper over the stores for a building with white walls that closed part of the pavement, so its outline is now narrower. That is an estimate from Esri World Imagery and the photographs.
- **Greyhound Lane and Greyhound Walk.** Waitrose, the row of shops at Nos 3 to 10 Greyhound Walk and the flats at Yeats Lodge. Photographs show the car park front of Waitrose, with its entrance gable, dormers, covered walkway, round corner and hearing clinic, and the shopfronts in the walk. The roof shapes and the places of the dormers and timber gables follow the aerial view, whose roofs lean a few metres because it was not taken from straight above. A planning report describes the lane side of Waitrose as a large blank wall, and a council report records a sign there; its gable, brick panels and door are inferred. So are the yard side, the trolleys and flowers, the windows beside the café at No. 2 and all heights. Photographs show the materials, gables and dormers of Yeats Lodge, but the order of its bays is approximate and its courtyard side is inferred. Shop names are those photographed about 2024, and No. 6 is shown without a name.
- **The estates south of Jane Morbey Road and Wenman Road.** Sixteen roads from Henry Blyth Gardens to Hode Garth, with 426 homes, garages, gardens and footways, in place of plain blocks. Roads follow OpenStreetMap. Buildings follow OpenStreetMap and Esri World Imagery. Street View showed the kinds of house on most roads, and a rule shares them out, so a single house may differ from the real one. Heights, windows, fences, trees and cars are inferred. See the [notes](street_notes/SouthEstate.md).

### Fitting them into this game

- Where both versions had moved a house, the later outlines from open lidar in this game are kept.
- The street files draw 164 of the homes that used to have a generated front, and 23 of the shop fronts. `LocalStreets.retire` takes away the old openings, doors and garden paths, so shots and movement meet what is drawn.
- Garden walls, hedges, posts and cars were moved or left out where they closed a mapped footpath, a drive, a door or a walking route. `LocalStreets.unpark` leaves out 38 added cars that would have stood in a wall, a building or a tree trunk. Added lamps and poles beside a house stand at the end of the front or between two houses.
- Trim narrower than 5 cm is hidden beyond about 80 m, and trim up to 13 cm wide beyond 190 m, where it covers about half a pixel or less at 1080p.
- On the M4 at 1920 × 1080, eight tours with these streets averaged 50.7 fps, a median GPU time of 8.9 ms and 56% of frames at full resolution. Eight tours before them gave 50.2 fps, 9.2 ms and 49%. Drawing the tiles from near to far is part of that gain.
- The estates south of Jane Morbey Road lie outside the ring road. They are there to be seen from it and cannot be entered.

### Sources for these streets

- [Esri World Imagery](https://www.arcgis.com/home/item.html?id=10df2279f9684e4a9f6a7f08febac2a9) (Esri, Vantor, Earthstar Geographics), looked at to see where the hedges are, what stands beside the Chinnor Road bridge, and how the roofs lie at Priest End, The Prebendal, Waitrose and Greyhound Walk, and to place houses south of Jane Morbey Road. No imagery is included here.
- Geograph photographs, used as references only and not included here, [CC BY-SA 2.0](https://creativecommons.org/licenses/by-sa/2.0/): David Lally [1146718](https://www.geograph.org.uk/photo/1146718), [1146727](https://www.geograph.org.uk/photo/1146727), [1146731](https://www.geograph.org.uk/photo/1146731), [1146737](https://www.geograph.org.uk/photo/1146737); Steve Daniels [1414299](https://www.geograph.org.uk/photo/1414299); Gordon Griffiths [1670262](https://www.geograph.org.uk/photo/1670262); Des Blenkinsopp [3329443](https://www.geograph.org.uk/photo/3329443), [3738428](https://www.geograph.org.uk/photo/3738428); Roger Templeman [3690236](https://www.geograph.org.uk/photo/3690236), [3691771](https://www.geograph.org.uk/photo/3691771); John Lord [3877450](https://www.geograph.org.uk/photo/3877450); Bill Nicholls [3921934](https://www.geograph.org.uk/photo/3921934), [3924925](https://www.geograph.org.uk/photo/3924925), [3924929](https://www.geograph.org.uk/photo/3924929), [3924937](https://www.geograph.org.uk/photo/3924937), [3924941](https://www.geograph.org.uk/photo/3924941); P L Chadwick [5612270](https://www.geograph.org.uk/photo/5612270), [5617880](https://www.geograph.org.uk/photo/5617880).
- Letting photographs of Wenman Road, viewed as references only and not included here: [Thame Business Park brochure](https://s3-eu-west-1.amazonaws.com/agents-society-assets-files/d7d811c9ef75e37b9bf9132fadb892da-thame-thame-park-business-centre-brochure.pdf), [4 Jefferson Way](https://www.fieldscommercial.com/s/properties/358213-4-jefferson-way-thame), [Kille House](https://www.fieldscommercial.com/s/properties/63922-kille-house-chinnor-road-thame) and [Samuel House](https://www.fieldscommercial.com/s/properties/63990-samuel-house-chinnor-road-thame).
- Sale listings for Phoenix Court, viewed as references only and not included here: [ground floor flat](https://www.rightmove.co.uk/properties/161718605) and [second flat](https://www.jnp.co.uk/property/flat-for-sale-phoenix-court-thame-ox9-id-jpr250168).
- Photographs of Priest End and The Prebendal, viewed as references only and not included here: British Listed Buildings pages for [The Prebendal](https://britishlistedbuildings.co.uk/101368778-the-prebendal-thame), [its solar](https://britishlistedbuildings.co.uk/101047943-solar-and-attached-wall-approximately-15-metres-south-west-of-the-prebendal-thame) and [chapel](https://britishlistedbuildings.co.uk/101180882-chapel-approximately-10-metres-south-of-the-prebendal-thame), [the Old Crown](https://britishlistedbuildings.co.uk/101047967-the-old-crown-thame), [Stribblehills](https://britishlistedbuildings.co.uk/101285250-stribblehills-thame), [No. 1](https://britishlistedbuildings.co.uk/101180823-1-priest-end-thame), [No. 2](https://britishlistedbuildings.co.uk/101047942-2-priest-end-thame) and [the farmhouse](https://britishlistedbuildings.co.uk/101180842-priest-end-farmhoue-thame); Geograph [4130183](https://www.geograph.org.uk/photo/4130183) by Stefan Czapski and [165555](https://www.geograph.org.uk/photo/165555) by Edward Farrow, [CC BY-SA 2.0](https://creativecommons.org/licenses/by-sa/2.0/); and estate agents' sale photographs of the houses.
- Photographs of Waitrose and Greyhound Walk, viewed as references only and not included here: [Bob Denton’s Greyhound Walk page](https://bobdenton.com/thame/greyhound-walk/), [Thame Town Council’s refurbishment notice](https://www.thametowncouncil.gov.uk/2025/05/29/waitrose-refurbishments/), the [letting details for 6 Greyhound Walk](https://s3-eu-west-1.amazonaws.com/agents-society-assets-files/pdf/9a3fef24300925943c56d5d28a6d8d33.pdf) and sale photographs of [Yeats Lodge](https://www.onthemarket.com/new-homes/developers/development/yeats-lodge-60943) ([second set](https://www.guildproperty.co.uk/property-for-sale/thame/ox9-3ly/4227588)). Written descriptions of the lane side: the [2016 police station appeal report](https://assets.publishing.service.gov.uk/media/5a7ffbf540f0b62305b8878d/16-01-20_DL_IR_Thame_Police_Station_SOxfordshire_2221828.pdf) and the [2025 signage report](https://www.thametowncouncil.gov.uk/wp-content/uploads/2025/05/1975-Policies-Key-Issues-Report.pdf).

## Work ahead

Review the southwest gameplay boundary with a local player, check roof shapes and canopy positions, and match façades against dated photographs. Improve moving-object lighting, road junctions, shopfronts and street furniture. Refine finger articulation, close interaction with decorative props and environmental audio. Playtest mouse and controller response, listen to the audio output and check pacing on 60 Hz and high-refresh displays before treating this as a release.

### Mercian Road

[Mercian.swift](Mercian.swift) follows the changing street bearing on three OS OpenMap Local SP outlines. Two OS Open UPRN points share the tall pair on `9C3DFC90`. The two detached houses are on `96CF8670` and `4548685B`. Look for a slate-coloured hanging tile gable beside a dormer, then a smaller red-roofed house beyond the drive. The house facing back across the road has a grey roof and a reversed bay. The four garage blocks include one replacement for a generic survey building. The drive past the tallest gable narrows to keep the mapped centre line and clear the wall.

The photographs for 6, 8, 10 and 23 on [Rightmove’s Mercian Road page](https://www.rightmove.co.uk/house-prices/ox9/mercian-road.html) informed the handedness, porches, bays and finishes. The addresses are inferred from the roof and driveway patterns. The photographs are not included. Rear openings, planting, the terrace wall and garage details are approximate. The southern outline is generalised and includes low returns and open space. The building and attached garage cover only the parts supported by the surface data.

Run `build/geo/bin/python -B check_mercian.py` after the native `--test --render` pass with the survey downloads present. The roof comparison uses the EA surface that informed the fit and excludes dormers, applied cross-gables, bays and porches. See `build/mercian-photo.png`, `build/mercian-west.png`, `build/mercian-south.png` and `build/mercian-aerial.png`.

All four property points fall inside the new plans. Road and pavement clearance are 0.35 m and 0.63 m respectively. Across 211 cells at least 65 cm inside the combined plans, the median absolute roof height difference is 0.04 m and the 90th percentile is 0.29 m. The single garage on the south side has only eight interior samples and a 90th percentile difference of 1.47 m. Its roof shape is particularly uncertain. In the fitted view of the pair, six window centres differ by 3.6 to 8.4 pixels at 510 pixels wide. Camera position and field of view are estimates. The neighbouring buildings, parked cars, streetlamp and landscaping still differ from the photograph. Native tests cover all eight ridges, window and door impacts, the four garage blocks and 684 walking positions.

The 54-stop M4 tour at 1920 × 1080 with audio and 2× MSAA presented all 6,858 frames at 52.70 fps with no interval over 25 ms. Both Mercian Road stops presented 127 frames with a maximum interval of 18.97 ms. Median GPU time was 8.48 ms. Input sampling to presentation took 54.83 ms at the median and 74.10 ms at worst. No physical controller was connected.

### Cromwell Avenue at the southern bend

From the Lea Park stop, follow the bend towards the junction beside the stepped brick terrace. [LeaTerrace.swift](LeaTerrace.swift) follows three OS OpenMap Local SP outlines with nine distinct OS Open UPRN points. The missing row on `BAA3B760` has three side entrances and a ridge that steps back by a metre. Across the access lane, two different roof heights mark the pair on `F97E82BB`. The shallower roof on `0F6A7DB1` spans four homes. The two latter blocks replace generic frontages. The new plans keep the two gaps between the rows open.

[Street photographs for OX9 3YE](https://www.rightmove.co.uk/house-prices/ox9-3ye.html) informed the side doors, brick porches, white boarding, garage doors and converted bays. See the views of 65, 69, 71, 73 and 77. The photographs are not bundled. The ordering is inferred from the street bend, row lengths, changes in roof pitch and property points. Individual addresses, conversions, finishes, planting and rear openings remain estimates.

Run `build/geo/bin/python -B check_lea_terrace.py` after the native `--test --render` pass with the survey downloads present. The comparison uses the EA surface that informed the fit and excludes the porches and garage projections. See `build/lea-photo.png`, `build/lea-turn.png`, `build/lea-porch.png`, `build/lea-pair.png`, `build/lea-drives.png` and `build/lea-row.png`.

All nine property points fall inside the five main roof plans. Including the projections, road clearance is 0.80 m and pavement clearance is 1.82 m. Across 243 surface cells at least 65 cm inside the combined main plans, the median absolute roof height difference is 0.02 m and the 90th percentile is 0.07 m. The native tests check ridge impacts, the nine entrances, both metal garage doors, two converted bays, solid porch interiors and 1,230 walking positions across the approaches, drives and gaps.

In the fitted view of the porch at number 77, the five measured window centres differ by 2.0 to 10.1 pixels at 800 pixels wide. This checks alignment using the same view that informed the window layout. The driveways use planted strips in place of low surface returns that overlapped the new garage fronts and doors.

The 56-stop M4 tour at 1920 × 1080 with audio and 2× MSAA presented all 7,111 frames at 52.70 fps. Each new Cromwell stop presented 127 frames with a maximum interval of 18.97 ms. One interval reached 37.95 ms when entering Upper High Street during a sunlight redraw. Median GPU time was 8.35 ms. Input sampling to presentation took 54.86 ms at the median and 74.03 ms at worst. No physical gamepad was connected.

### Sharman Beer Court and the garden outbuilding near The Poplars

Follow the access lane off Southern Road towards the two dormers and dark-framed windows. Across the lane the two bungalows have a one-metre stagger in the roofline. Turn into the main courtyard for a loop around the raised bed. [Sharman.swift](Sharman.swift) uses the surveyed bearings of OS OpenMap Local SP outlines `F956B386` and `ED4C837E` for the two pairs. All four OS Open UPRN positions fall inside the main walls. Eleven joined sections replace the generalised block on `396AA975`. The old building already had a courtyard, but encroached on 32.29 m² of the 24.8 × 20.1 m garden rectangle in the test. The new building clears it.

The [photographs of Sharman Beer Court](https://www.rightmove.co.uk/house-prices/ox9/sharman-beer-court.html) informed the brickwork, brown casements, tiled gables, raised beds, benches and lamps. See especially the views at 11, 19, 22, 24 and 57. The [smaller neighbouring pair](https://www.rightmove.co.uk/properties/90437643) also shows the side door and canopy on the taller building. No listing imagery is bundled. The camera, address correspondence, openings on less visible walls, furniture and garden layout are estimates. The courtyard and parking areas omit some planting and parked vehicles.

The separate OS rectangle `A313C15C` near The Poplars has no property point. The EA surface shows a low, regular pitched roof beneath a much higher crown at the rear. The game continues the visible slope to the mapped end. The building's use, brickwork, timber doors and windows are inferred. Its location near The Poplars does not establish ownership or a historic association.

Run `build/geo/bin/python -B check_sharman.py` after the native `--test --render` pass with OS and EA downloads present. The comparison uses the EA surface that informed the fit and excludes applied gables, chimneys, porch roofs and trim. The 118 cells across both pairs have a median absolute height difference of 0.024 m. The 29 exposed cells towards the front of the outbuilding have a median difference of 0.032 m. Across the entire outbuilding, overhanging trees bring the 90th percentile to 5.32 m.

Across the 996 interior cells shared with the old main block, the mean absolute roof height error fell from 0.836 m to 0.512 m. Over all 1,141 interior cells of the new main block the median is 0.201 m and the 90th percentile is 1.639 m. The taller junctions and the north return remain approximate. The four measured window centres at number 22 differ by 10.4–32.0 pixels in the fitted view at 1,024 pixels wide. Native tests cover 15 ridges, six glazed openings, four residential doors, double timber gates and 1,206 walking samples.

See `build/sharman-photo.png`, `build/sharman-pair.png`, `build/sharman-bungalows.png`, `build/sharman-garden.png`, `build/sharman-court.png`, `build/sharman-road.png`, `build/sharman-row.png` and `build/poplars-outbuilding.png`.

Two 60-stop M4 tours at 1920 × 1080 with audio and 2× MSAA presented all 7,542 and 7,538 frames at 52.16 and 52.12 fps. Both switched to direct Metal presentation during warm-up. Of 78 and 83 intervals over 25 ms, 32 and 31 coincided with sunlight redraws. The longest interval was 56.92 ms in each run. Median input sampling to presentation was 54.48 and 54.78 ms.

In consecutive Museum Run controller replays, the previous build and this revision both cleared eight drones with 15 shots and 100 shield. Both switched to direct presentation. The previous build presented 1,412 frames at 49.05 fps with 105 intervals over 25 ms. This revision presented 1,409 frames at 48.95 fps with 108 intervals over 25 ms, including four shot frames. Median GPU time changed from 9.93 to 10.20 ms. Frame pacing remains uneven in this display session. One replay per build cannot isolate a performance change. No physical gamepad was connected.
