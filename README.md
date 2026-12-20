# Thame • High Street

A native macOS first-person prototype in Swift and SceneKit. Build with Xcode's command-line tools from this directory.

```sh
bash build.sh
open build/Thame.app
```

Press **E** or controller **Y** at the start screen to explore without a weapon, targets or time limit. The display shows the nearest named road within 45 m, compass heading and ground elevation in metres above Ordnance Datum. Pause before switching modes. Switching resets your location to Cornmarket.

Click or press Return to start the challenge. Clear six hovering drones in order along Cornmarket and High Street within 90 seconds. Click again after a result to restart.

| Action | Keyboard and mouse | Extended gamepad |
|---|---|---|
| Move and look | WASD and mouse | Left and right sticks |
| Sprint | Shift | Press left stick |
| Aim and fire | Right and left mouse buttons | Left and right triggers |
| Reload | R | X |
| Start or resume | Click or Return | A |
| Pause and release cursor | Escape | Menu |
| Switch modes while paused | E | Y |

The build runs collision checks at spawn, inside the Town Hall, outside the northern boundary and along every challenge segment. To generate an offscreen Metal view of the opening scene, run `build/Thame.app/Contents/MacOS/Thame --test --render` and inspect `build/street.png`. This omits the AppKit HUD. The same command produces four additional camera views in build/ named hall.png, market.png, parking.png and cornmarket.png. The same checks exercise aimed shots and misses along the route, sightlines through the Town Hall from both directions and a shot into the terrain. Add `--profile` to the render command to time 60 synchronous 1280 × 720 snapshots after 12 warm-up frames. This includes readback and excludes the HUD and interactive event loop. Physical controller behavior and live frame pacing still need playtesting.

## Geography and provenance

[town.json](town.json) is a derived database © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright), available under [ODbL 1.0](https://opendatacommons.org/licenses/odbl/1-0/). The app bundles the same database. To regenerate from a fresh extract, save [the source bounding box](https://api.openstreetmap.org/api/0.6/map?bbox=-1.017,51.733,-0.947,51.767) as thame.osm and run `python3 map.py`. Changing OSM way IDs can require updating the boundary chain. The checked-in data allows offline builds.

Local metres run east and south from the mean of the six Town Hall footprint vertices. The player boundary follows selected centreline sections of Western Bypass, Tythrop Way, Howland Road and Wenman Road. Short straight links span roundabouts. There is no continuous bypass in the southwest in this extract. The provisional closure runs along the southern fringe and part of the Phoenix Trail corridor toward Rycote Lane. The player stays inside the polygon. Features with at least one vertex inside may extend beyond it. See the [town design code](https://www.thametowncouncil.gov.uk/wp-content/uploads/2024/05/8c.-Thame-Detailed-Design-Codes-LR-Publication-06032023.pdf#page=34) for street context.

The [Historic England listing](https://historicengland.org.uk/listing/the-list/list-entry/1368763) informed the Town Hall's brickwork, mullions and clock turret. Dimensions above the footprint, the placement of details and the treatment of the rear are approximations. The remaining structures use procedural façades and roofs. Footprint coverage is incomplete. Roads have estimated widths and markings. The central paving is approximate. No aerial textures or photographic assets are bundled.

## Elevation and building coverage

[survey.json](survey.json) is packaged alongside town.json. Run `bash fetch-survey.sh` to refresh it using Python 3 and the public source services. A normal build needs no Python packages or network. Source editions can change, so the checked-in JSON is the reproducible game input.

- The [Environment Agency ground model](https://www.data.gov.uk/dataset/01b3ee39-da3f-47b6-83da-dc98e73a461f/lidar-composite-dtm-2022-1m) and [surface model](https://www.data.gov.uk/dataset/cf3f1137-c12b-44a1-a835-e80fe4a60b92/lidar-composite-dsm-2022-1m) are 2022 one-metre composites. © Environment Agency copyright and/or database right 2022. All rights reserved.
- [OS OpenMap Local](https://api.os.uk/downloads/v1/products/OpenMapLocal) grid SP, October 2026 edition. Contains Ordnance Survey data © Crown copyright and database right 2026. See the [Open Government Licence](https://www.nationalarchives.gov.uk/doc/open-government-licence/version/3/).
- The combined database includes © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright) and is available under [ODbL 1.0](https://opendatacommons.org/licenses/odbl/1-0/).

The processor transforms the game grid to British National Grid, smooths ground samples with a 4 m Gaussian filter and stores centimetres above Ordnance Datum on a 10 m grid. Terrain, streets, player and drones share triangle interpolation. The grid spans 60.72–80.26 m, with an origin at 71.45 m. Projection, filtering and differing survey dates introduce error.

1,378 supplemental footprints passed overlap and roof checks, bringing the source data to 2,594 footprints. OS outlines can represent groups of buildings. The roof estimates use the 20th and 93rd percentiles of interior surface height above ground with limits to reject outliers. 1,013 original footprints have estimates, including the Town Hall which retains custom vertical geometry. The turret was moved to the northwestern end based on the observed high point. The 869 additional tree locations are inferred canopy peaks. Roof clutter and unmapped structures may produce false positives. Only 12 trees are explicitly mapped. Collision covers building footprints and the ground. Tree crowns, trunks and roof details are visual only.

## Street comparison and reconstruction

The northwest Town Hall view in `build/hall.png` was compared with [Spud’s Daily Photo, April 2015](https://spudsdailyphoto.blogspot.com/2015/04/t-is-for-thame.html) and pages 2, 16 and 18 of the [2024 council condition survey](https://www.thametowncouncil.gov.uk/wp-content/uploads/2024/06/9b.-Town-Hall-Building-Condition-Survey.pdf). The arched stone surrounds, dormers, central entrance, telephone box, clock faces, spire and chimney silhouettes are modelled from those views. The building is simplified, especially the rear, and the camera placement is approximate. No reference photograph is distributed.

The large OS terrace polygon overlaps existing footprints. Eleven additional blocks fill gaps on the southwest side of High Street using the roof survey cross sections. Their divisions, heights and depths are estimates. Shop names use mapped points and way names with approximate assignments. Shop colours, display windows and awnings are illustrative and occupancy may have changed. The bus stop, bench and bin positions use mapped points. Road signs, vehicles and shelter dimensions are illustrative. The data extract includes 19 parking areas near the centre and six mapped bays, four with parked cars. Selected props block movement. Shots still test the terrain and walls only.

The daylight sky is generated by `build/geo/bin/python sky.py` after installing the survey environment. The checked-in panorama is ready to use. The renderer shades central pavements using a blurred footprint mask. Reflections in glass are approximated from the viewing direction.

## Work ahead

Validate the perimeter, check roof shapes and canopy positions, and match façades against dated photographs. Improve shadows, road junctions, shopfronts and street furniture. Replace system sounds and the placeholder weapon model. Test input, gameplay and frame pacing on Mac hardware before treating this as a release.
