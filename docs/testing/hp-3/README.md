# HP-3: radio silence, Lantern-1 and the outposts, evidence

Decided by Claude under the designer's delegation (`docs/design/hollow-plain-brief.md`, decision C).
**No human playtest exists. Every record and radio line is AI-drafted and awaits the designer's edit.**

## What was built

| Area | Change |
| --- | --- |
| Radio silence | `RadioNotifications.hold`: while the vessel is in the plain, any message whose source is not Wick or Mara is held, not shown. Leaving the plain (the anchor, recovery) delivers everything held, in order, with its speaker. Nothing is dropped (tested). On arrival Wick reports Okafor's last broken transmission. |
| Records | `HollowPlainData`: Mara's final log aboard Lantern-1 (**required**), Lantern-1's hull, two abandoned Vael outposts (optional). Bible p. 7 only: Lantern-1 intact and empty, Mara left by choice following a guide, the Vael withdrawing as the Heart weakens. |
| Site | `HollowPlainSite`: the real scan gate (atomic checkpoint per scan), record text, log entries, placeholder Lantern-1 with a blinking beacon (steady with reduced motion or flashing, ringed either way). |
| Outposts | Drawn only for 6 s after a ping reaches them: they flicker in and out of sonar (tested). They can be scanned at any time when in range. |
| Catalogs | The records join the shared catalogs; survey bounds grow to y 19,400. No points or experience. |
| Tests rewritten on purpose | `test_drowned_caves_site.gd`: the exact shared-catalog count now names the plain's four records too. |

## Commands and results

| Check | Result |
| --- | --- |
| `test_hollow_plain_site.gd` | 7/7 pass |
| Mutation: the radio hold never set | the radio test fails |
| Real Linux export, positive smoke | PASS, `RELEASE_PLAIN_SITE_WIRING_PASS` (a held Halcyon message, a delivered Wick message, a real scan of Mara's final log) |
| `--break-plain-site-wiring` | fails as required: `RELEASE_PLAIN_SITE_WIRING_FAIL silent=true live=false` |
| All 35 `--break-*-wiring` negatives | 35/35 fail as required |
| Full GUT suite | see the PR |

## Known limitations

- "Mara" is allowed through the silence because her logs are records found in the water, not transmissions.
- A held urgent message loses its urgency's timing: it arrives at the dock.
- The outposts' flicker is presentation; it does not gate the scan.
