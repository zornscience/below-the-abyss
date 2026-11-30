# HT-1: Halvard Trench region foundation, evidence

Decided by Claude under the designer's delegation (`docs/design/halvard-trench-brief.md`, decisions A, B and H).
**No human playtest exists. This is a foundation build: the trench has no objectives yet and is hidden unless the
game is launched with `-- --halvard-trench`.**

## What was built

| Area | Change |
| --- | --- |
| Phase and region | Journey phase `trench`, region `halvard_trench`. Schema stays 10 with twelve fields. |
| Entry (decision B) | From Halcyon only, fully supplied, after the Zone 6 hull decision (any hull). The journey state needs the caves log, the vents data core, the final log and Mara's air pocket; the schema rejects a trench checkpoint without a hull decision (tested with tampered saves). |
| Depth (decision A) | An 11,000 m pressure fit; the validator cap rises from 8,000 m to 11,000 m. A vertical shaft reading about 8,250 to 10,650 m: descended, not crossed (tested), sealed at the floor. |
| Geometry | `HalvardTrenchLayout`: an anchor at the lip, two walls, ledges stepping down both sides where Ith will be grown, and the floor. Solid only in the trench. |
| Radio (decision H) | Silence continues: Halcyon voices are held in the trench and delivered at the dock. |
| Rates | The gardens' rates, as a labelled placeholder. HT-2 gives the trench its own. |
| Return | The trench anchor returns to Halcyon; recovery lands there. |
| UI | Dock button "Descend to the Halvard Trench (foundation build)", tracker, pause title, map caption, primary title "Continue The Halvard Trench". |

## Commands and results

See the PR.

## Known limitations

- No objectives, darkness, Ith, drones, Crane or allegiance: HT-2 to HT-5.
- The trench is a lit graybox until HT-2.
