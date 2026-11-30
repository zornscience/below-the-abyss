# LG-2: the gardens answer the tier, evidence

Decided by Claude under the designer's delegation (`docs/design/lumen-gardens-brief.md`, decision C and LG-2).
**No human playtest exists. The gardens are still hidden unless launched with `-- --lumen-gardens`. All Wick lines
are AI-drafted and await the designer's edit.**

## What was built

| Area | Change |
| --- | --- |
| Tier read (decision C) | `ChapterJourney.gardens_tier` is read from the saved Resonance on each arrival (descent or Continue) and held for the visit. `refresh()` does not re-read it (tested). |
| Light | The sonar darkness now covers the gardens with one of three profiles by tier: dark (Hostile, ambient 0.06), dim (Neutral, 0.3), lit (Listener, 0.75). Reduced darkness raises each; the dark gardens' reduced ambient is no lower than the plain's (tested). |
| Vael lights | `LumenGardensLights`: 18 drawn lights. Listener: drift toward the vessel, stopping 160 units off. Neutral: back away to 520 units. Hostile: move away and fade out over 4 s. Reduced motion holds them still; Hostile lights are then simply gone. Presentation only: no collision, no save data. |
| Not light alone | On arrival Wick names the tier's behaviour: the lights coming closer, keeping their distance, or leaving. |
| Rates | `lumen_gardens_resources.tres`: warm water, oxygen 0.05/s (the plain is 0.06). |

Every tier is reached in the tests through real choices: Sabotage + Answer = +40 (Listener), Sabotage + Drive off
= +10 (Neutral), Defend + Drive off = -40 (Hostile).

## Commands and results

| Check | Result |
| --- | --- |
| `test_lumen_gardens_light.gd` | 8/8 |
| `test_lumen_gardens.gd` (LG-1) | 10/10 |
| Mutation: the tier never read on arrival | 3 tests fail |
| Release smoke, negatives, full GUT | see the PR |

## Known limitations

- The lit gardens are a brighter graybox with moving dots, not "the most beautiful zone in the game". Real art is
  outside this build's scope.
- Neutral lights back away from wherever the vessel is; a player chasing them can push them into the terraces.
  They are drawn, not physical.
