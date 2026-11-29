# FV-2: Furnace Vents heat and navigation, evidence

Decided by Claude under the designer's delegation (`docs/design/furnace-vents-brief.md`, decision B).
**No human playtest exists.** All evidence is automated, from a Linux container with no GPU.

## What was built

| Area | Change |
| --- | --- |
| Layout | `FurnaceVentsLayout` replaces FV-1's three columns. A curtain wall hangs from the ceiling with a gap beneath it. A floor shelf separates the plain from a cool bypass underneath. The zone now reads about 2,100 to 2,950 m. |
| Heat curtain | `FurnaceVentsField`: two `ThermalVent`s on the shelf under the gap, sharing `resources/hazards/furnace_heat_curtain.tres` (8 s quiet, 4 s warning, 4 s eruption, 4 s cooling, 10 hull per second while erupting). Their plumes overlap, so every open point in the gap is inside a plume (tested). They reset together, so they pulse in step. |
| Cool route | Down at the west end, east under the shelf, up at the east end. No plume reaches it (tested). It is about 1.7 times the direct route's length (tested between 1.4 and 2.5). |
| Landmark | Orison's drill string: a long lit vertical line with a lamp past the far plain. A shape, not only a colour. It is visible when the camera reaches the east side, not from the anchor. |
| Rates | `resources/balance/furnace_vents_resources.tres`: battery idle 0.004 and thrust 0.012 per second (Twilight is 0.003 and 0.009), oxygen 0.1 per second (Twilight 0.03, caves 0.3). A full tank is about 17 minutes, several round trips by the cool route (tested between 4 and 20). |
| Prompts | Near the curtain the pilot line reads `HEAT CURTAIN · Eruption in 3.2 s` (text, not colour). The recovery card's existing thermal sentence covers a hull failure in the curtain. |
| Choices | `ChapterJourney.unsafe_at` includes the curtain, so the existing "no decision in danger" rule covers it. |

Not changed: story, records, drones, combat, audio, saves.

## Commands and results

| Check | Result |
| --- | --- |
| `test_furnace_vents_navigation.gd` | 10/10 pass |
| `test_furnace_vents.gd` (FV-1) | 10/10 pass on the new layout |
| Mutation: plumes narrowed to 200 units | 3 navigation tests fail (the gap check, the in-step danger check, the damage check) |
| Real Linux export, positive smoke | PASS, including `RELEASE_VENTS_HEAT_WIRING_PASS` |
| `--break-vents-heat-wiring` | fails as required: `RELEASE_VENTS_HEAT_WIRING_FAIL field enabled=false` |
| All 28 `--break-*-wiring` negatives | 28/28 fail as required |
| Full GUT suite | see the PR |

## Known limitations

- Where the two plumes overlap (about 56 units) both vents count the exposure, so damage there is
  doubled while the vessel stays in that strip. Not measured separately.
- The curtain timing and damage are guesses. Nobody has flown it.
- The descent is still hidden behind `-- --furnace-vents` (FV-6 turns it on).
