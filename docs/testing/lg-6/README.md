# LG-6: Lumen Gardens debrief and chapter close, evidence

Decided by Claude under the designer's delegation (`docs/design/lumen-gardens-brief.md`). **No human playtest
exists. All debrief text is AI-drafted and awaits the designer's edit.**

## What was built

| Area | Change |
| --- | --- |
| Gardens debrief | At the dock, after Mara's air pocket: "Lumen Gardens expedition debrief". Derived from saved state, never saved, writes nothing (tested). The radio is back: Okafor hears Mara is alive. It reports the hull (graft, Tethys, or still undecided), the Vael as the current tier sees them, the optional records found, and the Zone 7 teaser: "The Heart is at the bottom of the Halvard Trench, under Ith. That is the next investigation; that region is not playable in this build." The beacon is never mentioned (tested). |
| Descent on by default | `ChapterJourney.gardens_entry_enabled` is on; `-- --no-lumen-gardens` hides it (`docs/playtesting/facilitator_guide.md`). The dock button no longer says "(in development)". |
| Plain debrief | Its last line now points at the gardens descent instead of calling it not playable. |
| Profile builder | `tools/build_playtest_profile.py --target gardens --tier listener|neutral|hostile` (presets checked against the real choice deltas by a Python test; `--crystal`, `--drill`, `--warden` override them) continues the caves-ready profile through Zones 3 to 5 (new `tests/fixtures/advance_playtest_profile.gd`) and leaves the dock with the gardens offered. **Zones 1 and 2 are played with controller input; Zones 3 to 5 are advanced through the game's own code paths (transfers, the real scanner, choices through the save gate), not simulated input.** `PROFILE.json` records the choices, Resonance, tier and that caveat. A separate-process `--check` confirms Continue lands at the dock with the gardens offered. |

## Tests rewritten on purpose

| Test | Was | Now |
| --- | --- | --- |
| `test_lumen_gardens.gd`, dock offer | hidden by default, offered with `--lumen-gardens` | offered by default, hidden with `--no-lumen-gardens` |
| `test_hollow_plain_debrief.gd`, teaser | "The Lumen Gardens are the next investigation; ... not playable" | "Lantern-2 can descend to the Lumen Gardens from the dock." |
| `ReleaseSmoke._verify_gardens` | fails if offered without the flag | fails if not offered by default, or if the flag does not hide it |
| `ReleaseSmoke._verify_plain_debrief` | old teaser | new line |

## Commands and results

See the PR.

## Known limitations

- Zones 3 to 6 are all built and none has been played by a person.
- The teaser names a zone that does not exist.
- The hull flags, the Warden's hunt and the tier have no effect beyond Zone 6 yet.
