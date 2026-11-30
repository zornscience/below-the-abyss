# LG-3: Mara's air pocket and the garden records, evidence

Decided by Claude under the designer's delegation (`docs/design/lumen-gardens-brief.md`, LG-3). **No human
playtest exists. The gardens are still hidden unless launched with `-- --lumen-gardens`. Every record is
AI-drafted from the Story Bible (pages 3 and 7) and awaits the designer's edit.**

## What was built

| Area | Change |
| --- | --- |
| Records | `LumenGardensData`: Mara's air pocket (**required**: reaching her), a cultivated reef terrace and a seed-pod drift (optional). No research points, experience or mission (tested). |
| Site | `LumenGardensSite`: the real scan gate (each scan is an atomic checkpoint), each record's text through Wick (who is never held by the radio silence), log entries, and the dome: a drawn half-dome against the eastern wall with a lit interior and a ring, so its shape reads without its light. |
| Catalogs | The three records join the shared catalogs; the survey bounds grow to `Rect2(0,0,70200,28000)`. |
| Guidance | The gardens now have a goal: "follow the gardens east to the lit dome against the far wall and scan it". The descent text, arrival line and pause brief say so; the dock button reads "(in development)". |
| Tests rewritten on purpose | `test_drowned_caves_site.gd`: the exact shared-catalog count now includes the gardens' records. |

Mara herself, her account and Sethi are LG-4.

## Commands and results

| Check | Result |
| --- | --- |
| `test_lumen_gardens_site.gd` | 5/5 |
| `test_drowned_caves_site.gd`, `test_lumen_gardens.gd`, `test_lumen_gardens_light.gd` | 12/12, 10/10, 8/8 |
| Mutation: the gardens scan targets never enabled | 3 tests fail |
| Release smoke, negatives, full GUT | see the PR |

## Known limitations

- The dome is a drawn placeholder. Its "human-shaped shadow" is in the text only.
- Scanning the air pocket finds Mara but she does not speak yet (LG-4).
