# HT-2: hadal pressure and dark, evidence

Decided by Claude under the designer's delegation (`docs/design/halvard-trench-brief.md`, HT-2). **No human
playtest exists. The trench is still hidden unless launched with `-- --halvard-trench`. Wick's lines are drafts.**

## What was built

| Area | Change |
| --- | --- |
| Darkness | The sonar darkness covers the trench with `halvard_trench_visibility.tres`: the darkest profile yet (ambient 0.05), the walls outlined, pings recorded as echoes. Reduced darkness keeps it as playable as the plain (tested). |
| Rates | `halvard_trench_resources.tres`: the cold loads the plant, so the battery drains faster (thrust 0.011/s, idle 0.004/s); oxygen as on the plain. |
| Pressure cue | `HalvardTrenchPressure`: the first time in each visit Lantern-2 passes 9,000 m and 10,000 m, Wick says what the hull is doing. Words, beside the existing close-terrain cue, never colour or sound alone. Spoken again on a new visit (renewed). Presentation only: hull damage stays with the existing depth rating. |
| Tier | `ChapterJourney.trench_tier` is read on arrival and held for the visit, as in the gardens. HT-3 and HT-5 use it. |
| Arrival | Wick's arrival line now says to ping to see the walls, and is renewed per visit. |

## Commands and results

See the PR.

## Known limitations

- The darkness is the shared sonar veil; nothing yet glows in the trench. Ith's light is HT-3's.
