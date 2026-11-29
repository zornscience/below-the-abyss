# FV-6: Furnace Vents debrief and chapter close, evidence

Decided by Claude under the designer's delegation (`docs/design/furnace-vents-brief.md`, decision D).
**No human playtest exists. All debrief text is AI-drafted and awaits the designer's edit.** All evidence is
automated, from a Linux container with no GPU.

## What was built

| Area | Change |
| --- | --- |
| Defend point | New campaign award `tethys-drill-defence`, worth one research point. It is written in the same atomic checkpoint as the Defend decision, and the live campaign is restored from that checkpoint. The schema requires the award exactly when the drill was defended (tested both ways). Sabotage pays nothing. |
| Change from the brief | Decision D said "the debrief pays" the point. It is paid with the decision instead, because a separate claim step would need a saved "claimed" state or could be repeated. The debrief reports it. |
| Vents debrief | At the Halcyon dock, after the data core: "Furnace Vents expedition debrief". Derived from saved state, never saved, and showing it writes nothing (tested). It reports Crane's messages, the drill outcome (withheld allowance, credited point, or "still waiting"), the crystal guide variant, the record count, and the Zone 5 teaser: "The Hollow Plain is the next investigation; that region is not playable in this build." |
| Descent on by default | `ChapterJourney.vents_entry_enabled` is now on. A facilitator launches with `-- --no-furnace-vents` to stop a session at the caves (`docs/playtesting/facilitator_guide.md`). The dock button no longer says "foundation build". |
| Caves debrief | Its last line now points at the vents descent instead of calling them not playable. |

## Tests rewritten on purpose

| Test | Was | Now |
| --- | --- | --- |
| `test_furnace_vents.gd`, dock offer | hidden by default, offered with the flag | offered by default, hidden with the flag |
| `test_drowned_caves_debrief.gd`, teaser | "not playable in this build" | "to the Furnace Vents below the caves" |
| `ReleaseSmoke._verify_vents` | fails if offered without the flag | fails if not offered by default, or if the flag does not hide it |
| `ReleaseSmoke._verify_caves_debrief` | looks for the old teaser | looks for the new line |

## Commands and results

| Check | Result |
| --- | --- |
| `test_furnace_vents_debrief.gd` | 6/6 pass |
| Mutation: the Defend award not added | 3 tests fail (the schema rule then also refuses the Defend save) |
| Real Linux export, positive smoke | PASS, every vents stage including `RELEASE_VENTS_DEBRIEF_WIRING_PASS` |
| `--break-vents-debrief-wiring` | fails as required: `RELEASE_VENTS_DEBRIEF_WIRING_FAIL dock button` |
| All 32 `--break-*-wiring` negatives | 32/32 fail as required |
| Full GUT suite | see the PR |

## Manual playtest steps (not yet run by a person)

1. Build a caves-ready template (`tools/build_playtest_profile.py`), Continue, descend to the caves, scan Mara's
   recorder and return.
2. At the dock, choose **Descend to the Furnace Vents**. Cross the curtain or take the bypass, avoid the drones,
   scan the drone wreck's data core, then decide at the drill head.
3. Return at the vent anchor. Open **Furnace Vents expedition debrief**. After Defend, Research technology shows
   one more point.

## Known limitations

- The whole chapter has never been played by a person.
- The debrief and record text are drafts; the Hollow Plain teaser promises a zone that does not exist.
- The Warden-hostile flag has no effect yet. Its first effect belongs to Zone 5.
