# Garden walls and fences

About 5.7 km of tall garden wall and fence, 1.1 km of low front wall and 0.4 km of hedge, in `TownWalls.swift`. The file also turns the way east from Priest End to the church back into a footpath.

## What is seen

These come from notes made on 25 December 2025 while looking at Google Street View, whose pictures have different dates. Nothing was copied from it.

- **Brick walls about 2 m high:** Elms Road (north side), Astley Road, Glenham Road, Cheshire Road (north side), Tythrop Way (west side) and, lower, Kingsey Road (north side).
- **Board fences:** Chowns Close, Pickenfield, Skippon Way, Orchard Close, Sedgemoor Drive and Sycamore Drive, where the panels are stained red.
- **Hedges:** Kingsey Road (south side, tall and unbroken), Simmons Way, Orchard Close, Spring Path and Chestnut Avenue.
- **Which streets have low front walls,** such as Nelson Street, King's Road, Ludsden Grove, Cedar Crescent (stone), Horton Avenue and Croft Road.
- **Priest End east path:** a footpath through grass. The map tags it as a road.

The material on some other streets also follows those notes, for example fences on King's Close and Maple Road.

## What is inferred

- **The exact line of every wall.** Walls stand 0.3 m behind the mapped pavement. On Tythrop Way they follow the garden boundary in [Esri World Imagery](https://www.arcgis.com/home/item.html?id=10df2279f9684e4a9f6a7f08febac2a9) (Esri, Vantor, Earthstar Geographics), looked at only.
- **Everything away from the streets named above.** A rule places a wall or fence where the side or back of a house's garden meets a road, and leaves it out where the aerial image shows tarmac or paving behind the line. Many corner plots in Thame look like this, but no one has checked each of them. Wood or brick there is a guess.
- **Heights,** brick colours (taken from the house behind), fence colours, piers and copings.
- **Openings.** Long runs have one about 2.4 m wide every 45 m or so, and thirty more keep small gardens reachable. They are for riding through and are not real.

## Left out

Southern Road, Wellington Street, Rooks Lane, Hazelton Close, Lincoln Place, the old High Street area, the industrial roads and the estate south of Jane Morbey Road. Ground within 9 m of buildings being redrawn separately is also left out.

## Changes to TownHedges.swift

Six hedge rows on Tythrop Way are gone, because a wall stands there. Three beside Kingsey Road are now 3 m high. It also reads the hedges listed in `TownWalls.swift`.

## Clearances

Runs stop at roads, pavements, paths, drives, garage doors, front paths, car parks and buildings. After the export, a check of solid walls against the roads found none inside a carriageway. A flood fill of the walking grid found no area over 12 square metres newly cut off for a gap 1.2 m wide.
