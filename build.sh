#!/bin/bash
set -eu
cd "$(dirname "$0")"
app=build/Thame.app/Contents
mkdir -p "$app/MacOS" "$app/Resources"
cp Walk.lzfse "$app/Resources/"
cp Materials/*.jpg crescent.json homes.json approaches.json garages.json gardens.json banks.json yard.json chinnor.json parkroad.json trail.json streets.json paving.json Daylight.png Afternoon.jpg survey.json woodland.json verges.json park_hedges.json scrub.json fringe.json wenman.json roofs.json town.json stops.json lamps.json drive_cars.json outer.json wetlands.json allotments.json frontages.json outbuildings.json split_drives.json block_doors.json works.json dormers.json hedges.json garden_walls.json door_paths.json trunks.json furniture.json roadside.json churchyard_wall.json annexes.json wings.json kerb_cars.json "$app/Resources/"
for area in areas/*.json; do cp "$area" "$app/Resources/area-$(basename "$area")"; done
swiftc -j 6 -O World.swift BellLaneFronts.swift Buttermarket.swift CareAndOffices.swift ChinnorBridge.swift ChurchRoad.swift Cornmarket.swift EastLandmarks.swift EastRoads.swift EastStreetFronts.swift ElmsPark.swift EstateWalls.swift TownWalls.swift GreyhoundLane.swift HighStreetNorth.swift HighStreetSouth.swift HighStreetWest.swift IndustrialUnits.swift Kit.swift MoorendLane.swift NorthStreet.swift NorthStreetBend.swift NorthStreetTerrace.swift OldVicarage.swift ParkStreetFronts.swift Priestend.swift RooksLane.swift SouthEstate.swift SouthEstateData.swift SouthernRoad.swift SouthernSide.swift StAndrewsWellington.swift Streets.swift Terraces.swift TownDrives.swift TownFurniture.swift TownHedges.swift TownTones.swift TudorRange.swift WellingtonStreet.swift WenmanRoad.swift YouensDrive.swift StreetList.swift Crescent.swift StaticMesh.swift TileOrder.swift SteadyPicture.swift LiveMirror.swift Ground.swift Turf.swift Garages.swift Homes.swift Arnold.swift Cromwell.swift Weldon.swift HouseWindows.swift Contact.swift Clearance.swift Roof.swift Atlas.swift Walk.swift Lighting.swift ContactLight.swift CombatLight.swift Finish.swift Life.swift FrameBudget.swift TextureBinding.swift CostStudy.swift PulseMark.swift Sunlight.swift DroneShadow.swift DroneMirror.swift WindFlags.swift Glazing.swift ReflectionAtlas.swift Paving.swift Roads.swift Terrain.swift Wetlands.swift Water.swift Trail.swift Chinnor.swift Foliage.swift Elms.swift ParkStreet.swift College.swift Lodges.swift Seymour.swift GasAlley.swift CrossKeys.swift ParkCourt.swift Westgate.swift Corbetts.swift Wellington.swift GrainStore.swift Michaelis.swift Moats.swift Burgage.swift Mercian.swift Sharman.swift LeaTerrace.swift Oxford.swift Summersbee.swift Windmill.swift Sports.swift Leisure.swift Recreation.swift Solar.swift Overhead.swift Grounds.swift School.swift LowerSchool.swift UpperSchool.swift JohnHampden.swift BarleyHill.swift StJosephs.swift Allotments.swift Frontages.swift Outbuildings.swift Annexes.swift Wings.swift Outlines.swift Concrete.swift StockRoad.swift MapleRoad.swift NelsonStreet.swift AbingdonClose.swift OldRows.swift SplitBlocks.swift BlockDoors.swift Works.swift LeaDormers.swift Areas.swift LeaParkArea.swift HampdenArea.swift TowerseyArea.swift WestArea.swift TreesArea.swift SouthwestArea.swift NorthArea.swift LashlakeArea.swift OldtownArea.swift CentreArea.swift YouensArea.swift CromwellArea.swift GrenvilleArea.swift WentworthArea.swift KingseyArea.swift ChinnorArea.swift PickenfieldArea.swift StAndrewsCourt.swift SouthernWorks.swift Pearce.swift Playground.swift PlaySpots.swift GardenWalls.swift DoorPaths.swift Furniture.swift RearWalls.swift Steps.swift Street.swift StreetLights.swift BusStops.swift Brook.swift CycleParking.swift Kiosk.swift MarketSeats.swift Parking.swift Vehicles.swift DriveCars.swift KerbCars.swift Offices.swift BusinessPark.swift Shops.swift HighStreet.swift Postboxes.swift HighStreetEast.swift Bazaar.swift Cooperative.swift Greyhound.swift SwanLane.swift Swan.swift SwanCourt.swift SwanRow.swift UpperRow.swift UpperNorth.swift Museum.swift Thatch.swift Bank.swift Mend.swift BlackHorse.swift Birdcage.swift Bakery.swift Nightingale.swift Deli.swift Bookshop.swift SixBells.swift ChurchCorner.swift Barns.swift Passages.swift BellLane.swift Church.swift TownHall.swift Simulation.swift Incoming.swift Surfaces.swift Courses.swift Controller.swift Aim.swift Rumble.swift Hands.swift Equipment.swift Breakup.swift Acoustics.swift Sound.swift Ambience.swift SightGuide.swift HUD.swift Opening.swift LiveProfile.swift Game.swift Replay.swift Look.swift main.swift -o "$app/MacOS/Thame"
cat > "$app/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>Thame</string>
<key>CFBundleIdentifier</key><string>uk.thame.game</string>
<key>CFBundleName</key><string>Thame</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>NSHighResolutionCapable</key><true/>
</dict></plist>
PLIST
# Stage each atlas after baking, before any subsequent bake can read it.
pack_atlas() {
    local name="$1" levels="$2" dest="$app/Resources/$1.ktx"
    if ! xcrun -f textureconverter >/dev/null 2>&1; then
        if [ -f "$dest" ]; then unlink "$dest"; fi
        return 0
    fi
    if [ ! -f "$dest" ] || [ "$name.jpg" -nt "$dest" ] || [ build.sh -nt "$dest" ]; then
        xcrun textureconverter --compression_format=ASTC4x4 --channel_weighting=Linear \
            --gamma_in=sRGB --gamma_out=sRGB --srgb_format --mipmap_filter=Box \
            --max_mipmaps="$levels" --output="build/$name.ktx" "$name.jpg"
        mv "build/$name.ktx" "$dest"
    fi
}
# Bake against one executable. Each pass reads the resources already
# staged in the app. A fresh scene may have changed several manifests,
# so defer the full game test until all requested passes have finished.
mode=${1:-}
bake() {
    if [ "$mode" = "--bake-all" ] || [ "$mode" = "$1" ]; then
        codesign --force --sign - build/Thame.app
        "$app/MacOS/Thame" "$1"
    fi
}
bake --bake-cars
cp Vehicles.json Vehicles.jpg "$app/Resources/"
pack_atlas Vehicles 4
bake --bake-water
cp Water.json Water.jpg "$app/Resources/"
pack_atlas Water 3
bake --bake-glass
cp Reflections.jpg "$app/Resources/"
pack_atlas Reflections 4
bake --bake-homes
cp Streetscape.json Streetscape.jpg "$app/Resources/"
pack_atlas Streetscape 3
if [ "$mode" = "--bake-all" ] || [ "$mode" = "--bake-walk" ]; then
    bake --bake-walk
    cp Walk.lzfse "$app/Resources/"
fi
codesign --force --sign - build/Thame.app
codesign --verify --strict build/Thame.app
"$app/MacOS/Thame" --test
