# FV-3: Tethys drones, evidence

Decided by Claude under the designer's delegation (`docs/design/furnace-vents-brief.md`, decision C).
**No human playtest exists.** All evidence is automated, from a Linux container with no GPU.

## What was built

| Area | Change |
| --- | --- |
| Behaviour | `TethysDrone` reuses the Rift Stalker's rules (`RiftStalkerState`): quiet patrol, investigate a sound, warn on sight, then pursue for a bounded time and return. |
| Hazard only | No damage receiver, no reward, and `FurnaceDrones` never connects torpedo blasts to them, so a blast neither stuns nor scares them (tested). HANDOFF forbids new combat until the combat test box has been played. |
| Sound | An active ping or a torpedo blast within 1,600 units draws a drone. Each drone's motor is emitted on the bus every 2.5 s and heard on passive sonar as `mechanical`, not `marine_life` (tested). Quiet travel past a patrol starts nothing (tested). |
| Contact | 6 hull per contact, 3 s cooldown, cause `tethys-drone/contact`. Pursuit speed 150 is below the vessel's 240, so a drone can be outrun. |
| Placement | Two drones, `resources/creatures/tethys_drone_upper.tres` and `_lower.tres`, patrolling the eastern plain east of the curtain and above the floor shelf. They never enter the curtain or the cool bypass (tested over a long patrol). |
| Cues | Caption `! TETHYS DRONE / WARNING` and `PURSUE`, a boxy machine silhouette with a warning ring (shape, not colour), the HUD threat notice `! DRONE / PURSUE`, and one Wick line the first time a drone warns. |
| Reset | Continue and every region change reset them to their patrol start. They store nothing. |

## Commands and results

| Check | Result |
| --- | --- |
| `test_furnace_drones.gd` | 8/8 pass |
| Mutation: drones not enabled in the vents | 3 tests fail |
| Real Linux export, positive smoke | PASS, including `RELEASE_VENTS_DRONES_WIRING_PASS` |
| `--break-vents-drones-wiring` | fails as required: `RELEASE_VENTS_DRONES_WIRING_FAIL live enabled=false` |
| All 29 `--break-*-wiring` negatives | 29/29 fail as required |
| Full GUT suite | see the PR |

The first export smoke failed in the new stage: it stepped the drone with the simulation off, so the drone
was suspended, never built its navigation, and the contact's line-of-sight check failed. The integration
test kept the simulation on. The smoke now keeps it on for that step. No game code changed for this.

## Known limitations

- Speeds, ranges and damage are guesses. Nobody has been chased by one.
- A drone and the Rift Stalker share one state machine, so they feel alike. A machine-specific behaviour
  (searchlight sweep, scan pattern) is not built.
- The drones are drawn shapes, not art.
