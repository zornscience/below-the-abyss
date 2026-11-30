# LG-1: Lumen Gardens region foundation, evidence

Decided by Claude under the designer's delegation (`docs/design/lumen-gardens-brief.md`, decisions A, B and G).
**No human playtest exists. This is a foundation build: the gardens have no objectives yet and are hidden unless
the game is launched with `-- --lumen-gardens`.**

## What was built

| Area | Change |
| --- | --- |
| Phase and region | Journey phase `gardens`, region `lumen_gardens`. Schema stays 10 with twelve fields. |
| Entry (decision B) | From Halcyon only, fully supplied, after Mara's final log **and** a Warden decision (answered or driven off). The journey state needs the caves log, the vents data core and the final log; the schema rejects a gardens checkpoint without a Warden decision (tested with tampered saves). |
| Depth (decision A) | An 8,000 m pressure fit. The validator cap rises from 6,000 m to 8,000 m. The graybox reads about 6,200 to 7,000 m. |
| Geometry | `LumenGardensLayout`: an anchor, a broad basin with low terraces and an overhang, sealed to the east. Solid only in the gardens. |
| Radio (decision G) | Silence continues: Halcyon voices are held in the gardens and delivered at the dock, as in the plain. |
| Rates | The plain's rates, as a labelled placeholder. LG-2 gives the gardens their own. |
| Return | The gardens anchor returns to Halcyon; recovery lands there. |
| UI | Dock button "Descend to the Lumen Gardens (foundation build)", tracker, pause title, map caption, primary title "Continue The Lumen Gardens". |

## Commands and results

| Check | Result |
| --- | --- |
| `test_lumen_gardens.gd` | see the PR |
| Real Linux export, positive smoke | see the PR |
| `--break-gardens-wiring` | see the PR |
| All `--break-*-wiring` negatives | see the PR |
| Full GUT suite | see the PR |

## Known limitations

- No objectives, no tier-driven light, no characters: LG-2 to LG-5.
- The gardens look like a lit graybox: the plain's darkness does not cover them, and the living light is LG-2's.
