# HT-3: Ith and the trench records, evidence

Decided by Claude under the designer's delegation (`docs/design/halvard-trench-brief.md`, HT-3). **No human playtest
exists. The trench is still hidden unless launched with `-- --halvard-trench`. Every record is AI-drafted from the
Story Bible (pages 3, 7 and 8) and awaits the designer's edit.**

## What was built

| Area | Change |
| --- | --- |
| Records | `HalvardTrenchData`: the way into the Cradle (**required**, the warm seam on the trench floor), Ith's terraces and a Keeper crystal archive (optional). No research points, experience or mission (tested). |
| Site | `HalvardTrenchSite`: the real scan gate (atomic checkpoints), each record through Wick (never held by the radio silence), log entries, and markers for every record so the HT-2 darkness reveals them. |
| Ith | Arches and doorways drawn on all four ledges at every tier (the city reads by shape). Windows lit by the tier held for the visit: 6 (Listener), 2 (Neutral), 0 (Hostile). Steady with Reduced motion or flashing. |
| Catalogs | The records join the shared catalogs; the survey bounds grow to `Rect2(0,0,75400,43600)`. |
| Goal | Guidance, descent text, arrival line and pause brief now give the goal: descend past Ith and scan the warm seam. The dock button reads "(in development)". |
| Tests rewritten on purpose | `test_drowned_caves_site.gd`: the exact shared-catalog count includes the trench's records. |

## Commands and results

See the PR.

## Known limitations

- Ith is a drawn placeholder; no Vael live in it yet (HT-5 adds who stands with you).
- The Cradle is not playable (Zone 8).
