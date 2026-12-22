# Checking custom texture bindings on Mac

Run from the repository root with Xcode and the project's geodata environment installed. Build the game first with `bash build.sh`.

```sh
swiftc -O Tests/SamplerPlane.swift -o build/SamplerPlane
lldb -b -o run -- build/SamplerPlane
build/geo/bin/python -Bu check_samplers.py
```

The plane samples eight and then twelve different grey textures through one explicit Metal sampler. Each count has a control with the same data in a single texture array. Compare the displayed centre pixel after SceneKit's colour conversion. Check LLDB's exit status for the child process.

On the M4, LLDB printed four “Too many uniform custom samplers given (Max is 8)” errors for the twelve separate properties. Both array controls and the eight separate properties ran quietly. Separate and array results matched at 0.43612 and 0.49503 sRGB respectively for eight and twelve inputs. The count tracks the extra SceneKit properties even when the Metal sampler count stays at one.

## In-game comparison

The Python test creates a fresh directory under `build`, clones the installed bundle on APFS and compiles the audit entry point in place of `Look.swift`. Keep the app and sources at the same revision. The script leaves logs and PNGs in the printed directory. It requires a working local LLDB session.

The two shared street and woodland materials in `World.swift` each declare 30 custom textures. Scans use explicit Metal samplers. The harness changes one named binding at a time on both materials, with separate checks for the foliage diffuse image. A black image removes colour or coverage, a flat normal removes slopes and a low height clears a shadow field. These are diagnostic substitutions, so the changed pixel count measures sensitivity, not physical accuracy. The three dynamic shadow inputs for debris, the drone and cloth are outside this static check.

At 1200 × 675 the test counts pixels where an RGB channel differs by more than two code values. It allows fewer than 100 such pixels between normal and debugger launches, between the app and audit scenes and after restoration. Each tested layer must change more than 100 pixels in at least one view under both launch modes. Elevated viewpoints isolate roof surfaces.

## Scenery comparison

At local revisions `49d0a91` and `41580e1`, the first nine cameras in `sampler-views.txt` produced 4,818 messages per LLDB run and none in normal launch logs. The largest affected counts between launch modes were seven pixels in the earlier build and eighteen in the later build. Town Hall, the leisure centre and asphalt matched exactly in both comparisons.

These observations apply to the tested Mac and shader paths. Keep the explicit Metal samplers. A future change to automatically generated samplers, texture formats or GPU families warrants another comparison.

The eleven-view run on the M4 passed all 28 layer checks. Across the 11 game views and 57 audit images, at most 22 pixels per native and debugger pair exceeded the threshold. In the leisure centre view the brick colour probe affected 146,040 pixels and the brick relief probe affected 49,121.
