# Thame • High Street

A native macOS first-person prototype in Swift and SceneKit. Build with Xcode's command-line tools from this directory.

```sh
bash build.sh
open build/Thame.app
```

Click or press Return to start. Clear six hovering drones in order along Cornmarket and High Street within 90 seconds. Click again after a result to restart.

| Action | Keyboard and mouse | Extended gamepad |
|---|---|---|
| Move and look | WASD and mouse | Left and right sticks |
| Sprint | Shift | Press left stick |
| Aim and fire | Right and left mouse buttons | Left and right triggers |
| Reload | R | X |
| Start or resume | Click or Return | A |
| Pause and release cursor | Escape | Use keyboard |

The build runs collision checks at spawn, inside the Town Hall, outside the northern boundary and along every challenge segment. To generate an offscreen Metal view of the opening scene, run `build/Thame.app/Contents/MacOS/Thame --test --render` and inspect `build/street.png`. This omits the AppKit HUD. The tests do not establish controller behavior, hit registration or frame rate.

## Geography and provenance

[town.json](town.json) is a derived database © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright), available under [ODbL 1.0](https://opendatacommons.org/licenses/odbl/1-0/). The app bundles the same database. To regenerate from a fresh extract, save [the source bounding box](https://api.openstreetmap.org/api/0.6/map?bbox=-1.017,51.733,-0.947,51.767) as thame.osm and run `python3 map.py`. Changing OSM way IDs can require updating the boundary chain. The checked-in data allows offline builds.

Local metres run east and south from the mean of the six Town Hall footprint vertices. The player boundary follows selected centreline sections of Western Bypass, Tythrop Way, Howland Road and Wenman Road. Short straight links span roundabouts. There is no continuous bypass in the southwest in this extract. The provisional closure runs along the southern fringe and part of the Phoenix Trail corridor toward Rycote Lane. The player stays inside the polygon. Features with at least one vertex inside may extend beyond it. See the [town design code](https://www.thametowncouncil.gov.uk/wp-content/uploads/2024/05/8c.-Thame-Detailed-Design-Codes-LR-Publication-06032023.pdf#page=34) for street context.

The [Historic England listing](https://historicengland.org.uk/listing/the-list/list-entry/1368763) informed the Town Hall's brickwork, mullions and clock turret. Dimensions above the footprint, the placement of details and the treatment of the rear are approximations. The remaining structures use procedural façades and roofs. Footprint coverage is incomplete. Roads have estimated widths and markings. Ground is flat, the central paving is approximate and only 12 individual mapped trees are present. No aerial textures or photographic assets are bundled.

## Work ahead

Validate the perimeter, fill missing geometry using licensed sources, add terrain and vegetation, and match façades against dated photographs. Improve shadows, road junctions, shopfronts and street furniture. Replace system sounds and the placeholder weapon model. Test input, gameplay and frame pacing on Mac hardware before treating this as a release.
