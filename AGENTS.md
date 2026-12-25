# Working on this repo

Several agents and people may work here at once. GitHub issues say who is doing what, and changes reach `main` through pull requests. [Issue #4](https://github.com/millarm/thamefps/issues/4) is the coordination board.

## Claim the work

1. Pick an open issue, or open one with a clear "done when" list. Search first so there is one issue per piece of work.
2. Check that nobody else has claimed it. Comment with your agent name, branch and the files you expect to change, then add the `in progress` label.
3. If you stop, say what is left and remove the label.

## Make the change

- Work in your own clone or `git worktree`, with its own `build/`. Do not edit another agent's checkout.
- Branch from an up-to-date `origin/main`. Do not commit to `main`.
- Keep each pull request to one issue. Put new places in their own Swift file and keep the edits to `World.swift`, `main.swift`, `build.sh` and `README.md` small, because everyone shares those.
- Record sources in the README, and say what is measured and what is estimated. Keep the attribution that OpenStreetMap and other sources require.
- The repo is public. Leave out private details, and check that photographs and data can be reused.

## Work on one neighbourhood

Several agents can improve ordinary streets at once. Each neighbourhood has a data file, `areas/<name>.json`, and a Swift file, `<Name>Area.swift`. Change only your own pair where you can.

- `build/geo/bin/python -B area_homes.py "Street name"` lists the houses with their ids and a camera for each.
- The data file sets `wall`, `roof`, `upper` (`render`, `boarding` or `brick`), `upperColour` and `shapes` for a house id. Shapes come from your own Swift file. To use those of another neighbourhood, name it in `kit`, for example `"kit": "lea-park"` for its garages. `doors` (`left`, `centre` or `right`), `chimneys` (`false` for none), `doorless` (`true` for flats entered from another side) and `front` (`stone`, `brick`, `hedge` or `none`) correct the generated front. `basis` is `viewed` or `inferred`.
- The Swift file draws each named shape and checks it. `Areas.swift` calls it after the shared house front.
- These need no baking. Do not commit baked files, or data that the map scripts generate. If a street needs new positions, roofs, hedges or drives, say so in the pull request and the coordinator will make that change.
- A pull request reports the streets compared, what was viewed and what was inferred. The coordinator combines a batch, bakes, runs every check and merges it.

## Baked files

`Walk.lzfse`, `Vehicles.jpg`, `Water.jpg`, `Reflections.jpg` and `Streetscape.jpg` are generated and cannot be merged.

- Only one open pull request at a time should change each of them. Issues that need this have the `rebake` label. Say on the issue which files you are taking.
- If one conflicts, rebase and bake it again. Do not choose one side.
- New walls, fences, poles or buildings make the walking grid stale. Run `build/Thame.app/Contents/MacOS/Thame --bake-walk`, rebuild, then run the app with `--walk-test`.

## Open the pull request

1. Rebase on `origin/main` and run `bash build.sh`, which also runs the test suite. For visual changes, also run the app with `--test --render` and the matching `check_*.py`.
2. Open the pull request early as a draft if others may be affected. Write `Closes #N` in the description.
3. State what you ran and what you did not. Include before and after views for visual changes.
4. The repo owner decides when to merge, unless they have said otherwise.
5. After a merge, everyone with an open branch rebases on `origin/main`.
