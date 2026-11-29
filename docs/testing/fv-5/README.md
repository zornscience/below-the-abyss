# FV-5: the drill choice, evidence

Decided by Claude under the designer's delegation (`docs/design/furnace-vents-brief.md`, decision D).
**No human playtest exists. All page and response text is AI-drafted and awaits the designer's edit.**
All evidence is automated, from a Linux container with no GPU.

## What was built

| Area | Change |
| --- | --- |
| The choice | Story encounter `zone4-orison-drill` with two choices in the shared catalog. **Sabotage the drill:** Resonance +25, flags `zone4-drill-sabotaged` and `zone4-okafor-covers`. **Defend the drill with a sonic pulse:** Resonance -25, flags `zone4-drill-defended` and `zone4-wardens-hostile`, behind a confirmation page (as taking the crystal is). Both use the existing `exceptional_weight` for the Bible's ±25. |
| Where and when | `FurnaceVentsDrill` at Orison's drill head, past the far plain. Offered only after the data core is scanned, so the player has read Crane's messages. Before that, the pilot line reads "Scan the wrecked drone's data core first". |
| Save rules | The save refuses the decision outside the vents, away from the drill head, before the data core, in rock, at zero hull or inside a hazard such as a curtain pulse. The schema rejects a checkpoint holding a drill decision without the data core (tested with a tampered save). |
| The Warden attack | Staged: three light-marked shapes circle the drill head until the choice is made. Drawn, not AI, and not a fight (HANDOFF still forbids new combat). Steady with Reduced Motion or Reduced Flashing. After sabotage the head is drawn cracked; after defence the Wardens are gone. |
| Consequences | Recorded as decision and flags only. The debrief allowance in decision D (withheld after sabotage, one extra point after defence) is paid in FV-6. The hostile flag's first effect is Zone 5. |
| Review | After deciding, Interact at the drill head shows the response again. Continue keeps the decision. |

## Commands and results

| Check | Result |
| --- | --- |
| `test_furnace_vents_drill.gd` | 7/7 pass |
| Mutation: the save-side drill-head and data-core gate removed | 2 tests fail |
| Real Linux export, positive smoke | PASS, including `RELEASE_VENTS_DRILL_WIRING_PASS` (Sabotage through the real page) |
| `--break-vents-drill-wiring` | fails as required: `RELEASE_VENTS_DRILL_WIRING_FAIL page enabled=false` |
| All 31 `--break-*-wiring` negatives | 31/31 fail as required |
| Full GUT suite | see the PR |

## Known limitations

- "Defend with a sonic pulse" fires no pulse: the defence is a page choice. The Bible's Sonic Pulse tool
  does not exist yet and is combat, which waits for the combat test box.
- The Wardens are drawn shapes on a fixed circle.
- The choice text is a draft, and the consequences are bounded on purpose (no existing rank is removed).
