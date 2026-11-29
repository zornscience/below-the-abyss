# FV-4: Orison, the data core and the crystal payoff, evidence

Decided by Claude under the designer's delegation (`docs/design/furnace-vents-brief.md`, decision F).
**No human playtest exists. Every line of record and radio text in this issue is AI-drafted and awaits the
designer's edit.** All evidence is automated, from a Linux container with no GPU.

## What was built

| Area | Change |
| --- | --- |
| Records | `FurnaceVentsData`: five scan records. **Required:** the wrecked drone's data core with Crane's private messages. **Optional:** Orison's drill log, Mara's field log 06, a tube-worm field in the cool bypass, a sealed black-smoker chimney. |
| Canon | Bible p. 6 only: Orison drilling into something warm, rhythmic and alive (not named), animals fleeing (the strandings and quiet quakes), Crane knowing about "a biological power source" for months. The Deep Heart is not named. |
| Site | `FurnaceVentsSite`: the real scan gate (each scan is an atomic checkpoint), the record text as a radio message, expedition-log entries, placeholder shapes with a ring on every record (not colour-only). Scannable only in the vents (tested). |
| Catalogs | The records join the shared research and discovery catalogs, as the caves records did, and the survey bounds grow to y 12,200 so every record is inside them. No research points or experience (tested). |
| Crystal payoff | `FurnaceVentsGuide`: a crystal left in the caves lights the cool bypass with Listener lights (optional, never required). A taken crystal gives no lights and one Keeper line on arrival. No decision gives neither. Derived from the saved decision, no save field. Lights swell slowly, and are steady with Reduced Motion or Reduced Flashing. |
| Guidance | The tracker and pause brief now name the data core. After it is scanned, the tracker shows a ✓ and lists the rest as optional. |
| Placement | Every record and its scan position is open water outside the heat-curtain plumes (tested). The data core sits on the lower drone's patrol, on purpose. |

## Commands and results

| Check | Result |
| --- | --- |
| `test_furnace_vents_site.gd` | 7/7 pass |
| Mutation: the site never enabled in the vents | 2 tests fail |
| Real Linux export, positive smoke | PASS, including `RELEASE_VENTS_SITE_WIRING_PASS` (a real scan of the data core) |
| `--break-vents-site-wiring` | fails as required: `RELEASE_VENTS_SITE_WIRING_FAIL target vents-drone-data-core` |
| All 30 `--break-*-wiring` negatives | 30/30 fail as required |
| Full GUT suite | see the PR |

## Known limitations

- All text is a draft. In particular, Crane's messages commit the story to her guilt, which the Bible states
  but the designer has not worded.
- The placeholder shapes are not art.
- The Keeper line is the only consequence of taking the crystal here. Nothing hostile, as in the caves.
