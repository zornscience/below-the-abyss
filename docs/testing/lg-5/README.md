# LG-5: the hull choice, evidence

Decided by Claude under the designer's delegation (`docs/design/lumen-gardens-brief.md`, decisions C, D and E).
**No human playtest exists. Decision D (the Neutral rule) is invented, not from the Bible. All page text is
AI-drafted. The gardens are still hidden unless launched with `-- --lumen-gardens`.**

## What was built

| Area | Change |
| --- | --- |
| The choice | Story encounter `zone6-hull`, offered beside the dome once the air pocket is recorded: the last page of Mara's account becomes "Talk about the trench" while the choice is open. Saved atomically with Resonance and flags. |
| Listener | The graft is offered directly. The Tethys hull is there too, behind a confirmation. |
| Neutral (decision D) | Sethi signals one mark (Return). Answer it on the glyph page (Wick names it; a wrong mark just repeats, no wait) and the graft is offered. The Tethys hull is there from the start. The answer is session-only: a new arrival asks again (tested). |
| Hostile | The Vael have fled: only the Tethys hull, installed with no Resonance change. |
| Values (decision E) | Graft +15 (`zone6-vael-graft`, `zone6-sethi-trust`); Tethys −15 (`zone6-tethys-hull`, `zone6-tethys-beacon`); forced 0 (`zone6-tethys-hull-forced`, `zone6-tethys-beacon-forced`). **Deviation:** the catalog lets a flag belong to one choice only, so the forced install has its own flags; `LumenGardensHull.tethys_hull()` and `beacon()` read both. Recorded in the brief. |
| The beacon | Recorded as a flag, never mentioned to the player in this zone (tested): the Bible says the hull "hides" it. |
| Save gate | Only in the gardens, beside the dome, after the air pocket, a hull the current tier allows, clear water, hull above zero, no hazard. A Hostile vessel's direct graft request is refused (tested). |
| Schema | A hull decision needs the air pocket record and must be one the tier allowed when it was made: the Resonance of the decisions before it, in order (tested with a tampered save). |
| Tests rewritten on purpose | `test_lumen_gardens_vael.gd`: the account's last page now leads into the hull choice while it is open, instead of returning to piloting. |
| Way down | After the decision, a drawn ring and downward arrow beside the dome. Zone 7 is not playable. |

## Commands and results

| Check | Result |
| --- | --- |
| `test_lumen_gardens_hull.gd` | 10/10 |
| `test_lumen_gardens_vael.gd`, `test_story_state.gd`, `test_hollow_plain_warden.gd` | 7/7, 14/14, 9/9 |
| Mutation: the tier rule removed from the save gate and the schema | the two tier tests fail |
| Release smoke, negatives, full suite | see the PR |

## Known limitations

- The hull changes no stats here. Zone 7 reads the flags.
- At Listener there is no reason in this build to choose the Tethys hull; it is a temptation with no visible pay-off yet.
