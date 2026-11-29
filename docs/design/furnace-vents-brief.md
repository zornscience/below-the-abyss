# The Furnace Vents (Zone 4): chapter brief

**Status: decisions made by Claude on 2026-11-29 under the designer's delegation ("Decide for me and build
the rest of the game"). The designer can overturn any of them. FV-1 to FV-6 are built (evidence in
`docs/testing/fv-1/` to `fv-6/`); no human has played them. One change from decision D: the defence point is
saved with the Defend decision itself, not at the debrief, so it cannot be lost or duplicated; the debrief reports
it.** Each numbered issue
below becomes one PR, merged in order. All numbers are provisional and live in Resources, never constants.
FV-1 to FV-6 are placeholders, like DC-1 to DC-6 were.

## 1. Why this exists

The Drowned Caves debrief already says "The Furnace Vents are the next investigation; that region is not
playable in this build" (`ChapterJourney`, DC-6). The Story Bible (`docs/story/Below_the_Abyss_Story_Bible.pdf`,
pages 6 and 9) defines the zone.

### Canon taken from the Bible

> Black smokers, superheated water, tube-worm fields, and Tethys's drilling platform Orison with its drone
> fleet. Tethys is drilling into something below the vents that is warm, rhythmic, and alive: the roots of
> the Deep Heart. Animals are fleeing, which explains the strandings and quiet quakes. In a drone's data core
> you find Crane's private messages with Tethys. She has known about "a biological power source" for months.
>
> **Key choice (major):** Wardens attack the drill head. Sabotage the drill yourself to stop the damage;
> Tethys cuts your upgrades and Okafor covers for you. Or defend the drill with the sonic pulse; Tethys
> rewards you and the Wardens declare you an enemy.

Page 9: "The Zone 4 drill choice: plus or minus 25." Page 6 (Zone 3): leaving the memory crystal means
"the first guide lights appear in the next zone".

### What the code says

| Fact | Where | Consequence |
| --- | --- | --- |
| Zone 3 has its own pressure-fit baseline so ranks 0 to 4 rate it. | `resources/story/drowned_caves_pressure_fit.tres`, `ChapterJourney.CAVES_PRESSURE_FIT` | Zone 4 at 2,000 to 4,000 m uses the same pattern. No new hull ranks. |
| Thermal vents exist, with hull damage and a HUD cue. | `ThermalVent`, `scripts/world/twilight_tunnels.gd` | "Heat" reuses them. |
| Guide lights exist for the released sentinel. | `scripts/world/drowned_caves_guide.gd` | The crystal payoff reuses them. |
| `ChoiceData.resonance_delta` allows ±25 with `exceptional_weight`. | `scripts/story/choice_data.gd` | The drill choice fits the existing choice model. |
| A sound-driven creature FSM with contact and stun exists. | `scripts/ai/acoustic_creature.gd`, `rift_stalker_profile.gd` | Drones can reuse the sense, investigate and contact pattern. |
| HANDOFF §7: no more combat until the combat test box has been played. | `docs/HANDOFF.md` | Drones are avoided, not fought. See decision C. |
| Save schema 10 has twelve top-level fields. Zone 3 added none. | `expedition_schema.gd`, `docs/testing/dc-1/README.md` | Target: **no schema change**, as DC-1 did. |
| Nobody outside the project has played any chapter. | `docs/HANDOFF.md` §6 | See §6. |

## 2. Scope

One chapter, about 20 to 30 minutes for a first-time player (a target, not a measurement). Content
contract from `GDD.md` §6:

| Requirement | Plan |
| --- | --- |
| Primary goal | Reach Orison's drill head, recover the drone data core (Crane's messages), make the drill choice. |
| Optional discovery | A tube-worm field record and a black-smoker chimney record, in side pockets. |
| Navigational landmark | Orison's lit drill string, visible from the entry and along the approach. |
| Memorable environmental event | A stream of fleeing animals crossing the route (the existing fish school), then a quiet quake shown as falling particulate and a text cue. No camera shake. |
| Gate or alternative route | A heat curtain: a vent field that is safe only between vent pulses. A longer cool route around it stays open. |
| Safe return path | An anchor and ascent line, as in Zones 2 and 3. Recovery at Halcyon as everywhere else. |

Out of scope: combat or a destructible drone, a Warden fight, Warden pursuit, the Sonic Pulse or Signal
Lamp tools, the two upgrade tracks, a Resonance HUD glyph, credits, new art or audio assets, Zone 5.

## 3. Issues (one PR each, merged in order)

1. **FV-1 Region foundation.** Journey phase for the vents, 2,000 to 4,000 m pressure fit, graybox region,
   entry from Halcyon after the caves debrief is claimed, anchor return and recovery. Continue round trip with
   no schema change. ReleaseSmoke check plus a `--break-vents-wiring` negative.
2. **FV-2 Heat and navigation.** Vent fields, the heat curtain gate with its cool route, the landmark, and
   the battery and oxygen rates for the zone in a Resource.
3. **FV-3 Tethys drones.** Patrolling machines. Audible on passive sonar. An active ping draws the nearest
   one to investigate. Contact damages the hull. They cannot be destroyed, and torpedoes and stuns do not
   affect them. ReleaseSmoke check plus a negative.
4. **FV-4 Orison and the data core.** Scan records: the drill log, Crane's messages in the data core, one
   Mara log, the two optional records. The crystal payoff: a left crystal lights a Listener guide path to a
   cool route. A taken crystal gives no guide and one Keeper line. All new text is draft.
5. **FV-5 Drill choice.** The Warden attack on the drill head as a staged event (shapes and light, no AI
   fight), then the choice page. Consequences in decision D.
6. **FV-6 Debrief and chapter close.** A derived Halcyon debrief, a Zone 5 teaser line ("not playable"),
   the descent on by default with a facilitator flag to hide it, docs, playtest steps.

Every issue: keyboard and gamepad parity, cues that are not colour-only or audio-only, Reduced Flashing,
Reduced Motion and High Contrast, 1280x800 and 800x600, no new permanent HUD line, no side effects in
`assert()`, new wiring covered by ReleaseSmoke with a negative case, and both packages smoked in CI.

## 4. Decisions (made under delegation, 2026-11-29)

| # | Question | Decision | Why |
| --- | --- | --- | --- |
| A | Depth. | Own pressure-fit baseline, as Zone 3. Author at the Bible's 2,000 to 4,000 m. | Same as DC decision A. No economy change. |
| B | Heat. | Reuse thermal vents. A heat curtain is a timed vent field. | No new hazard system. |
| C | Drones. The Bible implies a fight. HANDOFF forbids more combat until the test box is played. | Avoid-only hazard (FV-3). | Keeps the rule. If the test box says combat works, drones can become targets later without a rewrite. |
| D | Drill choice consequences. "Tethys cuts your upgrades" could mean removing ranks. | **Sabotage:** Resonance +25, flag `zone4-drill-sabotaged`, the Zone 4 debrief pays no Tethys allowance, Okafor's cover line. **Defend:** Resonance -25, flag `zone4-drill-defended`, the debrief pays one extra research point, Wardens hostile flag `zone4-wardens-hostile`. | Withholding a future award is bounded and cannot strand a player. Removing ranks could make the trench unreachable. |
| E | Warden hostility after Defend. | Recorded as a flag only. Its first effect is the Zone 5 Warden challenge. | Same deferral as DC decision D. It cannot stay deferred past Zone 5. |
| F | New canon text (Crane's messages, drill log, Mara log, Wick and Okafor lines). | Draft from the Bible, mark every new line as draft in its evidence README. | The designer edits later. AI-written narrative needs Steam disclosure (HANDOFF §6). |
| G | Duration. | 20 to 30 minutes, unmeasured. | |

### Earlier open items, decided now

| Item | Decision |
| --- | --- |
| DC-4 first-contact text (Mara's logs, paintings, glyph wall, Vow of Silence) | Kept as written. Still AI-drafted, still listed for designer edits. |
| DC-5 crystal reward (+200 sonar calibration) | Kept. It matches the Bible's "major upgrade" and the sentinel's +100 pattern. |
| Hull-failure card wording ("HULL FAILURE." plus the cause sentence) | Kept. |
| Caves playtest or combat test box first | Caves first. It is the longest finished content, and its result also tests oxygen and recovery. The combat test box still decides whether drones and Wardens become fights. |

## 5. The rest of the game (zones 5 to 8), sized honestly

| Zone | What it needs that does not exist | Blocking decision |
| --- | --- | --- |
| 5 Hollow Plain | Radio loss, Lantern-1 wreck, the Warden light challenge (answer with glyphs or drive it off). | A glyph-answer mechanic and whether "drive it off" is combat. Needs the combat test box result. |
| 6 Lumen Gardens | Mara and Sethi as speaking characters, a zone whose state follows the Resonance tier, the hull graft or the Tethys hull with a beacon. | Dialogue volume (GDD §14 open question). |
| 7 Halvard Trench and Ith | A vertical city, Tethys pursuit, faction battle. | Combat at scale. The largest unknown in the project. |
| 8 The Cradle | The Deep Heart and four endings. | Ending presentation (no cutscene art exists). |
| Across all | The two upgrade tracks (Bible page 9), the Resonance glyph on the HUD, Wick's tone shift, small ±1 to 3 actions. | The tracks replace or extend the current research tree. That is an economy redesign. |

At the Zone 3 pace (six PRs, each about 45 minutes of CI) this is roughly 30 PRs. Every zone would be
graybox geometry, code-generated tones and AI-drafted text. That is a full-length prototype, not a
shippable game.

## 6. Risk

- **No chapter has been played by anyone outside the project.** Each zone built now inherits any pacing or
  control problem and multiplies the rework. The plan builds Zone 4 and then stops at a checkpoint: the
  designer plays Zones 3 and 4 before Zone 5 starts. Zone 5 is where the deferred Warden hostility and the
  combat question can no longer be postponed.
- Heat, drones and oxygen together are a lot of pressure in a game whose failure costs nothing. Expect to
  retune after human play.
