# HP-1: Hollow Plain region foundation, evidence

Decided by Claude under the designer's delegation (`docs/design/hollow-plain-brief.md`, decisions A and B).
**No human playtest exists.** This is a foundation: an anchor, a long flat plain with three low mounds, a sealed
eastern wall, and the plumbing around it. All evidence is automated, from a Linux container with no GPU.

## What was built

| Area | Change |
| --- | --- |
| Journey phase | Phase `plain`, region `hollow_plain`. Valid only when commissioned with Mara's cave log and the vents data core in the saved research (journey validator) **and** a drill decision in the story (schema rule, decision B). |
| Save compatibility | Schema 10, twelve fields. A `plain` checkpoint cannot be read by an older build. |
| Pressure fit | `resources/story/hollow_plain_pressure_fit.tres`, 6,000 m. `ExpeditionPressureFit.is_valid()` now allows up to 6,000 m (was 4,000). |
| Region | `HollowPlainLayout`: graybox at about 4,100 to 4,800 m, the darkest water tint so far. Geometry only. |
| Entry | `offer_plain()` / `descend_plain()` through `transfer_chapter("plain", true)`: only from Halcyon, only after the data core and the drill decision, fully supplied. Hidden unless launched with `-- --hollow-plain` (HP-5 turns it on). |
| Return and recovery | The plain anchor and Halcyon recovery through the existing refit transfer. |
| Rates | Twilight's for now. HP-2 gives the plain its own. |

## Commands and results

| Check | Result |
| --- | --- |
| `test_hollow_plain.gd` | 8/8 pass |
| Mutation: the drill decision dropped from the unlock | the gate test fails, and the schema rule also refuses the transfer (error 30) |
| Real Linux export, positive smoke | PASS, `RELEASE_PLAIN_WIRING_PASS` |
| `--break-plain-wiring` | fails as required: `RELEASE_PLAIN_WIRING_FAIL region ... solid=false open=false` |
| All 33 `--break-*-wiring` negatives | 33/33 fail as required |
| Full GUT suite | see the PR |

## Known limitations

Foundation only. Nothing to do in the plain yet. No darkness yet (HP-2).
