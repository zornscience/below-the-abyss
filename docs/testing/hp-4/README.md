# HP-4: the Warden's challenge, evidence

Decided by Claude under the designer's delegation (`docs/design/hollow-plain-brief.md`, decisions D to F).
**No human playtest exists. This is the game's first puzzle, and nobody has tried it. All page text is
AI-drafted and awaits the designer's edit.**

## What was built

| Area | Change |
| --- | --- |
| The choice | Story encounter `zone5-warden-challenge`. **Answer with light:** +15, flags `zone5-warden-answered`, `zone5-warden-curious`. **Drive it off with a pulse:** -15, flags `zone5-warden-wounded`, `zone5-wardens-hunt`, behind a confirmation. No pulse fires. |
| Glyph page | Answering opens a page of five marks: Silence, Deep water, Withdrawal (the caves glyph wall), Light, Return. Three picks in order. The right order answers it; any other resets the page. |
| Earlier flags (decision D) | No wary or hostile Warden flag: Wick gives the three marks as a hint, and a wrong answer can be retried at once. Any of `zone2-wardens-wary`, `zone2-wardens-hostile`, `zone4-wardens-hostile`: no hint, and a wrong answer makes the Warden refuse to be answered for 10 s of simulation time. It never does damage (tested). |
| Where and when | `HollowPlainWarden` at the plain's far end, offered after Mara's final log. Before that, the prompt says to find Lantern-1. |
| Save rules | Refused outside the plain, away from the Warden, before the final log, in rock, at zero hull, or in a hazard. The schema rejects a Warden decision without the final log (tested with a tampered save). |
| Art | A long light-marked body across the path with three marks that pulse in turn (steady with reduced motion or flashing); after the choice, a ring and an arrow where it lay. Drawn, not AI. |

## Commands and results

| Check | Result |
| --- | --- |
| `test_hollow_plain_warden.gd` | 8/8 pass |
| Mutation: the distrusted wait removed | the distrust test fails |
| Real Linux export, positive smoke | PASS, `RELEASE_PLAIN_WARDEN_WIRING_PASS` (answered through the real glyph page) |
| `--break-plain-warden-wiring` | fails as required: `RELEASE_PLAIN_WARDEN_WIRING_FAIL page enabled=false` |
| All 36 `--break-*-wiring` negatives | 36/36 fail as required |
| Full GUT suite | see the PR |

## Known limitations

- The puzzle depends on remembering an optional caves record from two zones ago. The hint covers the trusted
  path; a distrusted player with no memory of it will be guessing among 125 orders, slowed only by the wait.
  That is a design risk to judge in play.
- "Drive it off with a pulse" is a page choice, like the drill's defence.
- The hunt flag has no effect until Zone 7.
