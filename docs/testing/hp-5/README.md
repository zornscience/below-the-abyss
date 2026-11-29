# HP-5: Hollow Plain debrief and chapter close, evidence

Decided by Claude under the designer's delegation (`docs/design/hollow-plain-brief.md`). **No human playtest
exists. All debrief text is AI-drafted and awaits the designer's edit.**

## What was built

| Area | Change |
| --- | --- |
| Plain debrief | At the dock, after Mara's final log: "Hollow Plain expedition debrief". Derived from saved state, never saved, showing it writes nothing (tested). Okafor is back on the radio; it reports Mara's choice, the Warden outcome (let us pass, wounded, or still waiting), the outposts found, and the Zone 6 teaser: "The Lumen Gardens are the next investigation; that region is not playable in this build." No award. |
| Radio | The Halcyon messages held in the plain are delivered on return (HP-3); the release smoke checks it here too. |
| Descent on by default | `ChapterJourney.plain_entry_enabled` is on; `-- --no-hollow-plain` hides it (`docs/playtesting/facilitator_guide.md`). The dock button no longer says "foundation build". |
| Vents debrief | Its last line now points at the plain instead of calling it not playable. |

## HP-4 review fix carried here

Codex on #83 (P2): a distrusted wrong answer sets a deadline on the sonar clock, and Continue restarts that clock
at zero, so after Continue the Warden could refuse to be answered for minutes. The Warden now clears its wait and
picked marks on `checkpoint_restored`, as `HollowPlainSite` already does for its reveals. New test
`test_continue_clears_the_wait_with_the_sonar_clock`; `ReleaseSmoke._verify_plain_warden` sets a wait and runs the
real Continue in the export (`RELEASE_PLAIN_WARDEN_WAIT_WIRING_PASS`); `--break-plain-warden-wait-wiring`
disconnects the handler and must fail.

## Tests rewritten on purpose

| Test | Was | Now |
| --- | --- | --- |
| `test_hollow_plain.gd`, dock offer | hidden by default, offered with the flag | offered by default, hidden with the flag |
| `test_furnace_vents_debrief.gd`, teaser | "The Hollow Plain ... not playable" | "onto the Hollow Plain" |
| `ReleaseSmoke._verify_plain` | fails if offered without the flag | fails if not offered by default, or if the flag does not hide it |
| `ReleaseSmoke._verify_vents_debrief` | old teaser | new line |

## Commands and results

See the PR for the counts on this commit.

## Known limitations

- Zones 3, 4 and 5 are now all built and none has been played by a person.
- The teaser names a zone that does not exist.
- The Warden's hunt and hostility flags have no effect until Zone 7.
