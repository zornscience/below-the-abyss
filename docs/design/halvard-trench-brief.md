# The Halvard Trench and Ith (Zone 7): chapter brief

**Status: decisions made by Claude on 2026-11-30 under the designer's delegation ("Decide for me and build the
rest of the game", then "Continue with Zone 7"). The designer can overturn any of them. HT-1 to HT-6 are built; three
decisions changed while building (G in HT-4, the allied line and the hunted drones in HT-5, each marked below). No
human has played Zones 3 to 7.** This goes past the recommended checkpoint (play Zones 3 to 6 first) at the
designer's request, and Zone 7 is where every earlier choice pays out, so any imbalance in those zones compounds
here. Each numbered issue becomes one PR, merged in order. All numbers live in Resources.

## 1. Canon taken from the Bible (pages 7, 8, 9 and 10)

> Hadal depths and crushing pressure. The vertical living city of Ith is carved into the trench walls. Tethys
> follows you down, either along your route or through the beacon in its hull. Crane arrives in a Tethys deep sub
> to seize the Heart, and the Vael factions collide.
>
> **Key choice:** Earlier decisions decide who stands with you. Peaceful: the Wardens join the Listeners to hold
> back the drones while you descend. Aggressive: the Wardens fight you while Tethys clears your way.

Also canon:
- Depth 8,000 to 11,000 m. Zone 8, the Cradle, lies beneath the trench floor.
- "Combat is never required." The Wardens "hunt aggressive pilots" (page 4), and the Warden is "the final
  confrontation on the aggressive one".
- The Vael grow their buildings from living stone; nothing in Ith is built. Memories are stored in living crystal
  archives.
- The Long Light ending exposes "Crane's betrayal ... with the recordings you gathered".

## 2. What the code offers (checked)

| Fact | Where | Consequence |
| --- | --- | --- |
| Tethys drones: an avoid-only hazard, hum on passive sonar, investigate noise, contact damage, cannot be destroyed. | `FurnaceDrones`, FV-3 | Reused for the trench drones and, retuned, for hunting Wardens. |
| HANDOFF forbids new combat until the combat test box has been played. | `docs/HANDOFF.md` | "The Wardens fight you" is an avoid-only hazard, not a fight (decision F). |
| A creature's navigation grid is capped at 1,024 cells. | `creature_profile.gd` | A trench 3 km deep cannot be one grid. Drones and Wardens patrol bounded sections (HT-4, HT-5). |
| Warden, hull and tier history: `zone5-warden-answered`/`zone5-wardens-hunt`; `zone6-vael-graft`/`zone6-tethys-beacon(-forced)`; `StoryState.tier()`. | Zones 5 and 6 | Allegiance and the Tethys route are derived from saved state; no new save field. |
| Radio silence with a voice allow-list; `renew()` for per-visit lines. | HP-3, LG fixes | Silence continues. Crane, in the water, can be heard on the local channel. |
| Tier-driven light profiles, records, story pages, debriefs, profile builder targets. | Zone 6 | Same patterns. |

## 3. Scope

About 25 to 35 minutes, unmeasured. Content contract (`GDD.md` §6):

| Requirement | Plan |
| --- | --- |
| Primary goal | Descend the trench past Ith to the floor and record the Cradle's entrance. |
| Optional discovery | Ith's grown terraces, a Keeper crystal archive, and Crane's deep sub (evidence for later). |
| Landmark | Ith: a vertical city of lit, grown stone on both trench walls. |
| Memorable event | Who stands with you, seen as you pass Ith: Wardens rise from the city and stand between you and the drones; or Wardens drop from the walls toward you while drones cut across them. |
| Gate | The Cradle's entrance on the trench floor. Zone 8 is not playable. |
| Safe return | An anchor at the trench lip. |

Out of scope:
- Zone 8 and the endings.
- New combat (decision F).
- Mara in the trench.
- Stat effects of the hull beyond reaching the trench.
- A Resonance HUD glyph.
- Voice acting, and new art or audio.

## 4. Issues

1. **HT-1 Region foundation.**
   - Phase `trench`, region `halvard_trench`.
   - An 11,000 m pressure fit. The validator cap rises from 8,000 m to 11,000 m.
   - A vertical graybox shaft at about 8,200 to 10,800 m.
   - Entry from Halcyon once the Zone 6 hull decision is made (decision B).
   - Anchor return and recovery.
   - Hidden behind `-- --halvard-trench` until HT-6.
   - Radio silence continues.
   - A ReleaseSmoke check plus a negative.
2. **HT-2 Hadal pressure and dark.**
   - The trench's darkness profile.
   - Its own rates.
   - A pressure cue: creaking hull text and the existing close-terrain cue, never colour-only.
   - The tier read on arrival, as in the gardens.
3. **HT-3 Ith and the records.**
   - The drawn city on the walls, lit by tier as in the gardens.
   - The required Cradle-entrance record on the floor.
   - Optional terraces and Keeper archive.
4. **HT-4 Tethys follows, and Crane.**
   - Drones in bounded sections. With the beacon they are waiting at the anchor; without it they arrive behind
     you, from above, partway down (decision D).
   - Crane's deep sub passes down the trench, a drawn and scripted event. She speaks on the local channel. Her sub
     is an optional evidence record.
5. **HT-5 Who stands with you.** Allegiance is derived on arrival (decision C):
   - **Allied:** Wardens and Listeners hold a line that the drones cannot cross. (**Changed in HT-5:** the line is
     where Ith begins, under the upper drone section, not below Ith; the drones' bounded sections sit above and below
     it, so the lower drone simply never comes.)
   - **Aside:** the Vael keep out of it.
   - **Hunted:** Wardens become avoid-only hazards around Ith. (**Changed in HT-5:** the Tethys drones hold station as
     an escort and do not hunt Lantern-2; "Tethys clears your way" is shown by the drones standing down, not by
     simulated drone-against-Warden fights, which decision F rules out.)

   Wick names which it is, so the cue is not light alone.
6. **HT-6 Debrief and chapter close.**
   - A derived debrief at Halcyon.
   - A Zone 8 teaser ("not playable").
   - The descent on by default, with a facilitator flag to hide it.
   - `tools/build_playtest_profile.py --target trench`.

Every issue must also meet these requirements:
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
| A | Depth. | Own pressure fit at 11,000 m; the validator cap rises from 8,000 m to 11,000 m. A vertical shaft: the zone is descended, not crossed. | The Bible's 8,000 to 11,000 m; the trench is "vertical". |
| B | Entry. | After the Zone 6 hull decision, whichever hull. | Bible: the graft or the Tethys hull "lets Lantern-2 survive the trench". |
| C | Who stands with you. **The Bible names only the two ends.** | **Allied:** the Warden was answered (`zone5-warden-answered`) and the tier is Listener. **Hunted:** the Warden was driven off (`zone5-wardens-hunt`) or the tier is Hostile. **Aside:** everything else. Read on arrival and held for the visit. | Keeps the Bible's peaceful and aggressive cases, and needs both the Zone 5 Warden choice and the overall tier to agree before the Wardens commit either way. Aside is the honest middle. |
| D | How Tethys follows. | With the beacon (`zone6-tethys-beacon` or `-forced`), the drones are already at the anchor when you arrive. Without it, they appear behind you from above partway down. | The Bible's "along your route or through the beacon". The beacon is still never named to the player; Wick can only wonder how they found you so fast. |
| E | Resonance in Zone 7. | **No new zone choice and no Resonance change.** The zone's "choice" is the sum of earlier ones. | Bible: "Earlier decisions decide who stands with you." A Zone 7 choice would be invented content; flagged for the designer. |
| F | Fighting. | None. Hunting Wardens are avoid-only hazards, like the FV-3 drones: contact damages the hull, and they cannot be destroyed. Allies are presented by position: a line the drones do not cross. No simulated battles. | HANDOFF forbids new combat; the Bible says combat is never required. |
| G | Crane. | Her deep sub passes down the trench, drawn and scripted. Her voice reaches Lantern-2 on the local channel and is allowed through the radio silence. Scanning the sub is an optional evidence record (**changed in HT-4**: the record itself, `trench-crane-sub`, is the evidence; there is no `zone7-crane-recorded` flag, because the catalog lets a flag belong only to a story choice). It can be scanned only once her sub has parked on the floor. | Sets up "the recordings you gathered" for the Long Light ending without deciding Zone 8 now. |
| H | Radio. | Halcyon is still held until the dock. Wick, Mara and now Crane speak. | Bible page 10. |
| I | Text. | Every new line is a draft from the Bible, marked as such, and awaits the designer's edit. | As in Zones 3 to 6. |

## 6. Risk

- **Five chapters, none played.** Zone 7 is where earlier choices pay out. If the Warden puzzle, the tier
  thresholds or the hull choice are wrong, they are wrong here too, and harder to see.
- **Tiers are already path-locked.** Some Zone 1 and 2 choices cannot reach every tier by Zone 6 (found while
  building the gardens profiles). Decision C adds the Zone 5 Warden choice on top. Some players can never see the
  Allied or the Hunted trench.
- **Decision C and decision E are invented.** They are the most likely to change, and are isolated in one place
  each.
- **A tall level and the 1,024-cell navigation cap.** Drones and Wardens get bounded sections; if that reads badly,
  the cap or the level shape has to change.
- **Suite budget.** Two shards each have more than 400 s of headroom on CI. Six more issues fit. If a shard nears
  900 s, raise `SHARDS`, not the cap.
