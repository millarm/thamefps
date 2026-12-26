# The estates south of Jane Morbey Road and Wenman Road

Two estates either side of Thame Park Road. West: Henry Blyth Gardens, Robin Gibb Road, Marcus Avenue, Purser Crescent, John Fulkes Avenue, Staggs Road, Limmings Lane, Elton Field and part of Massey Road. East: Augustine Way, Bartone Place, Esingdon Drive, Fords Croft, Warren Mead, Hode Garth and Blackthorn Grange. The game had plain blocks here, made as distant scenery, and few of the roads. They are now 234 buildings with 426 homes, 82 garages or garage blocks, the roads and their footways, drives, paths, garden fences and walls, hedges, young trees, lamps and parked cars. All of it can be ridden through.

## What is measured

- **Roads, lanes and footpaths** follow OpenStreetMap. Widths are estimates.
- **Buildings.** Outlines come from OpenStreetMap where it has them, moved 0.6 m west and 0.6 m south to match the photograph below, and from the older scenery blocks. About a hundred that both lack, or have in the wrong place, were read off [Esri World Imagery](https://www.arcgis.com/home/item.html?id=10df2279f9684e4a9f6a7f08febac2a9) (Esri, Vantor, Earthstar Geographics). Each became a rectangle, or a few. About 20 were moved back from a road by 0.2 to 3.6 m, because map and photograph do not agree exactly.
- **Large hedges** were read off the same photograph. No imagery is included here.
- **Red, brown or grey roof tiles** follow the shade of each roof in it.

## What was seen

Google Street View was looked at along most of these roads (images from 2018 to 2026). It was looked at only. It gave the kinds of house and their materials:

- Henry Blyth Gardens and Marcus Avenue: buff and red brick, white rendered gables with a red brick diamond, pairs of doors under a shared lean-to or canopy, low clipped hedges, brick garden walls beside the footway.
- John Fulkes Avenue, Staggs Road and Limmings Lane: brown-red brick, dark doors, tiled porches on posts. Three-storey houses with arched windows and dormers where Massey Road passes Limmings Lane.
- Augustine Way and Bartone Place: red brick, brown tiles, black doors under flat canopies, brown-red paving, no chimneys.
- Fords Croft and Hode Garth: orange-red brick, grey tiles, front gables, parking in front of the houses.
- Warren Mead, Esingdon Drive and Blackthorn Grange: red brick with some cream render, hedges, detached garages.

## What is inferred

- Which house has which front. Kinds, wall colours, gables, bays, door colours and porches are shared out by rule to suit each road, and are not a record of a particular house.
- All heights, window positions, side and back walls, and the number of homes in a terrace.
- Which way a front faces, where no road or path settles it.
- Garden boundaries, which are drawn half way between houses. Fences are brick beside a road and timber elsewhere.
- Front paths, parking bays, young trees, lamps and every parked car.
- Robin Gibb Road's flats have an archway to the car park. The game closes it.

## How the positions were made

`south-estate/houses.py` makes one rectangle per building and `south-estate/layout.py` adds the rest and writes `SouthEstateData.swift`. `zone.py` says which files they need. The text files beside them hold what was read by eye: buildings drawn by hand, corrections, fronts, house kinds and hedges.
