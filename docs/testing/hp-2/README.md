# HP-2: Hollow Plain darkness, evidence

Decided by Claude under the designer's delegation (`docs/design/hollow-plain-brief.md`). **No human playtest
exists, and darkness is the hardest thing in the zone to judge without a person.** All evidence is automated.

## What was built

| Area | Change |
| --- | --- |
| Darkness | `TwilightVisibility` (BTA-057's sonar veil, ping echoes, headlight cone, terrain outlines and the close-terrain cue) now covers the Hollow Plain too. It follows the active region: it rebuilds its outlines from the plain's rocks, switches to the plain's profile, and clears old echoes when the region changes. Twilight behaves as before (its own test passes unchanged). |
| Plain profile | `resources/balance/hollow_plain_visibility.tres`: ambient 0.08 (Twilight 0.16), headlight 400 units (Twilight 480), echoes last 5 s (Twilight 6). Reduced darkness raises ambient to 0.3, close to Twilight's reduced 0.36. |
| Accessibility | The existing Reduced darkness setting and High contrast apply in the plain (tested). Reduced flashing calms the echoes as in Twilight. |
| Rates | `resources/balance/hollow_plain_resources.tres`: battery as Twilight, oxygen 0.06 per second (between Twilight 0.03 and the vents 0.1). |
| Text | Tracker, arrival notice: near-total darkness, ping to see the terrain. |

## Commands and results

| Check | Result |
| --- | --- |
| `test_hollow_plain_darkness.gd` | 6/6 pass |
| `test_twilight_visibility.gd` (unchanged) | 1/1 pass |
| Mutation: the darkness no longer follows the region | 2 tests fail |
| Real Linux export, positive smoke | PASS, `RELEASE_PLAIN_DARK_WIRING_PASS` (a real ping recorded as an echo) |
| `--break-plain-dark-wiring` | fails as required: `RELEASE_PLAIN_DARK_WIRING_FAIL covers=false` |
| All 34 `--break-*-wiring` negatives | 34/34 fail as required |
| Full GUT suite | see the PR |

## Known limitations

- No screenshot: software GL in this container is not a fair picture of a darkness shader. A person on a real
  display must judge it, with Reduced darkness on and off.
- The class keeps its name `TwilightVisibility` although it now covers two regions. Renaming it would touch
  every caller and was left for a refactor with approval.
