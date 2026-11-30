# The Lumen Gardens (Zone 6): chapter brief

**Status: decisions made by Claude on 2026-11-30 under the designer's delegation ("Decide for me and build
the rest of the game", then "Continue with the next part" after Zone 5). The designer can overturn any of them.
LG-1 to LG-6 are built (evidence in `docs/testing/lg-1/` to `lg-6/`); no human has played Zones 3 to 6.** This again
goes past the recommended checkpoint (play Zones 3 to 5 first) at the designer's request. Each numbered issue became
one PR, merged in order. All numbers live in Resources.

## 1. Canon taken from the Bible (pages 3, 4, 7 and 9)

> Vael farmland: cultivated reefs, drifting seed pods, warm currents, and living light everywhere. The most
> beautiful zone in the game, and a reward for persistence. Sethi makes first contact. Mara is here, living in a
> Vael-grown air pocket and working as an interpreter. She explains everything: the Heart is dying, Tethys sped
> it up, and the Choir is a distress song the Listeners amplified, hoping someone would answer.
>
> **Key choice:** Your Resonance decides how this zone opens. High: the gardens stay lit, Mara trusts you, and
> Sethi offers a Vael hull graft that lets Lantern-2 survive the trench. Low: the gardens go dark, the Vael flee,
> Mara is wary, and you must install Tethys's pressure hull instead, which hides a tracking beacon.

Also canon:
- Depth 6,000 to 8,000 m; hazards "pressure, Vael reaction".
- The Deep Heart "heats and feeds the Vael city of Ith and the Lumen Gardens".
- Sethi is the elder of the Listeners, "the first Vael to approach you". Sethi "teaches you the light language".
- Mara is "found alive among the Vael in Zone 6, where she becomes your bridge or your obstacle".
- Tiers: Listener at +40 or higher, Neutral from −39 to +39, Hostile at −40 or lower.
- "On load, each zone scene reads StoryState to swap lighting."

## 2. What the code offers (checked)

| Fact | Where | Consequence |
| --- | --- | --- |
| `StoryState.Tier` and `tier_for()` already implement the Bible's three tiers. | `scripts/story/story_state.gd` | The zone reads the tier; no new save field. |
| Only zone choices move Resonance (±15, the drill ±25). There are no small actions. | `resources/story/*.tres` | At Zone 6 a player can only be at ±5, ±25, ±35, ±55 or ±85. **Six of the ten values are Neutral**, so Neutral is the common case, and the Bible does not say what it does. See decision D. |
| `TwilightVisibility` takes a visibility profile per region (Twilight, plain). | HP-2 | Lit, dim and dark gardens are three profiles chosen by tier. |
| Radio silence holds Halcyon voices; Wick and Mara speak (`PLAIN_VOICES`). | HP-3 | Silence continues. Mara now speaks in person. Sethi speaks in light, translated by Wick. |
| The Warden's glyph page (pick marks in order). | HP-4 | Reused, with one mark, for the Neutral light answer. |
| Pressure fits, journey phases, anchors, scan sites, choice pages, debriefs. | Zones 3 to 5 | Same pattern, no new save field. |

## 3. Scope

About 20 to 30 minutes, unmeasured. Content contract (`GDD.md` §6):

| Requirement | Plan |
| --- | --- |
| Primary goal | Reach Mara's air pocket and hear her account, then take a hull for the trench. |
| Optional discovery | Two garden records (a cultivated reef terrace and a seed-pod drift), scannable at every tier. In the dark gardens they are found by sonar. |
| Landmark | Mara's air pocket: a Vael-grown dome, lit from inside. |
| Memorable event | On arrival the gardens answer your history. Listener: the reefs light up around Lantern-2. Neutral: they stay dim, and the Vael keep their distance. Hostile: the lights go out ahead of you as the Vael flee. |
| Gate | The hull choice opens the way down. Beyond it is a not-playable marker for Zone 7. |
| Safe return | An anchor. Halcyon voices return only at the dock. |

Out of scope:
- Zone 7.
- Any stat change from the hull: it is flags only, and Zone 7 reads them.
- The Signal Lamp, bio-cells and the other upgrade tracks.
- A Resonance HUD glyph.
- Voice acting, a dialogue plugin, and new art or audio.

## 4. Issues

1. **LG-1 Region foundation.**
   - Phase `gardens`, region `lumen_gardens`, with a graybox at about 6,200 to 7,000 m.
   - An 8,000 m pressure fit. The validator cap rises from 6,000 m to 8,000 m.
   - Entry from Halcyon once Mara's final log is archived and the Warden is decided.
   - Anchor return and recovery.
   - Hidden behind `-- --lumen-gardens` until LG-6.
   - A ReleaseSmoke check plus a negative.
2. **LG-2 The gardens answer the tier.**
   - The tier is read on arrival from the saved Resonance and selects one of three visibility profiles: lit, dim or dark.
   - Drawn Vael lights drift toward the vessel (Listener), hold off (Neutral) or scatter (Hostile).
   - The cue is never colour-only: Wick says what is happening, and the lights move.
   - Reduced darkness is honoured.
   - The zone has its own rates for warm water.
3. **LG-3 Mara's air pocket and the garden records.**
   - The dome landmark, and a required record: reaching Mara.
   - Two optional records.
   - Scan sites follow the Zones 3 to 5 pattern.
4. **LG-4 Mara and Sethi.**
   - Mara's account: a short page sequence (the Heart, Tethys, the Choir). Her tone follows the tier: trusting, guarded or wary.
   - Sethi's first contact follows the tier: approaches (Listener), signals from a distance (Neutral), is seen leaving (Hostile).
   - Derived from saved state, never saved.
5. **LG-5 The hull choice.**
   - One story encounter, `zone6-hull`, whose options depend on the tier (decision D).
   - Saved atomically with Resonance and flags.
   - A schema rule checks that the chosen option was open at the tier the player had before choosing.
6. **LG-6 Debrief and chapter close.**
   - A derived debrief at Halcyon. Radio is restored there; Okafor hears that Mara is alive.
   - A Zone 7 teaser ("not playable").
   - The descent on by default, with a facilitator flag to hide it.
   - `tools/build_playtest_profile.py` extended with the Zone 3 to 5 choices and a gardens-ready target, so
     facilitators can make Listener, Neutral and Hostile profiles.

Every issue:
- keyboard and gamepad parity;
- cues that are not colour-only or audio-only;
- accessibility modes;
- 1280x800 and 800x600;
- no new permanent HUD line;
- no side effects in `assert()`;
- a ReleaseSmoke check with a negative case;
- both packages smoked in CI.

## 5. Decisions (made under delegation, 2026-11-30)

| # | Question | Decision | Why |
| --- | --- | --- | --- |
| A | Depth. | Own pressure fit at 8,000 m. The validator cap rises from 6,000 m to 8,000 m. | Same pattern as Zones 3 to 5. No new hull ranks. |
| B | Entry. | After Mara's final log **and** a Warden decision. | A player should not reach Zone 6 with Zone 5's choice open. |
| C | When the tier is read. | On each arrival, from the saved Resonance. The zone's state does not change during the visit, even if the hull choice crosses a tier. The debrief reports the new tier. | Lights flipping mid-conversation would read as a bug. "On load, each zone scene reads StoryState." |
| D | Who can take which hull. **Neutral is not in the Bible.** | **Listener:** Sethi offers the graft directly. **Neutral:** Sethi signals one mark, and offers the graft only after the player answers it on the glyph page; Wick always gives the hint, and there is no wait. **Hostile:** the graft is not offered, because the Vael have fled. The Tethys hull is available at every tier. | Keeps the Bible's high and low cases exactly. Gives the common Neutral case a small, readable step that uses the light language. It never locks a player out of the trench. |
| E | Values. | Graft: +15, flags `zone6-vael-graft`, `zone6-sethi-trust`. Tethys hull when the graft was offered: −15, flags `zone6-tethys-hull`, `zone6-tethys-beacon`. Tethys hull at Hostile (forced): 0, flags `zone6-tethys-hull-forced`, `zone6-tethys-beacon-forced` (**changed in LG-5**: the catalog lets a flag belong to one choice only, so the forced install cannot share the two flags; `LumenGardensHull.tethys_hull()` and `beacon()` read both). | Zone choices are ±15. A forced install is not a choice and should not push the player further down. |
| F | Mara's account. | Three short pages in the Bible's order: the Heart is dying; Tethys sped it up; the Choir is a distress song the Listeners amplified. Wording varies by tier; the facts do not. | "She explains everything" must not become a wall of text. Every player gets the same truth. |
| G | Radio. | Silence continues: Halcyon messages are still held until the dock. Mara speaks in person. Sethi speaks in light, translated by Wick. | Bible page 10: silence from Zone 5 on. |
| H | Text. | Every new line is a draft from the Bible, marked as such, and waits for the designer's edit. | As in Zones 3 to 5. |

## 6. Risk

- **Four chapters, none played.** Any pacing, control or readability problem in Zones 3 to 5 is now copied
  into a fourth. This is the most expensive point yet to discover it.
- **This is the story's turning point, and it is AI-drafted.** Mara's account is the largest block of text in the
  game and carries the central reveal. It needs the designer's hand more than any earlier zone.
- **Three branches to judge.** Each tier sees a different zone. Facilitators need Listener, Neutral and Hostile
  profiles to test them. The profile builder from PR #71 (`tools/build_playtest_profile.py`) only takes the Zone 1
  and Zone 2 choices and stops at the caves, so it cannot make them yet. LG-6 extends it.
- **Decision D invents the Neutral rule.** It is the most likely decision for the designer to change. It is
  isolated in data and one page so that it is cheap to change.
- **Suite budget.** The local GUT run is already 762 to 889 s against `tools/run_tests.py`'s 900 s cap. Six more
  issues will push it over. Raising the cap or splitting the suite is the designer's decision, and this brief does
  not make it.
