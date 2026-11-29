# The Hollow Plain (Zone 5): chapter brief

**Status: decisions made by Claude on 2026-11-29 under the designer's delegation ("Decide for me and build
the rest of the game", then "Continue" after Zone 4). The designer can overturn any of them. HP-1 to HP-5 are built
(evidence in `docs/testing/hp-1/` to `hp-5/`); no human has played them.** This goes past the checkpoint the Zone 4 brief recommended (play Zones 3 and 4 before Zone 5) at the
designer's request. Each numbered issue becomes one PR, merged in order. All numbers live in Resources.

## 1. Canon taken from the Bible (pages 7 and 10)

> An endless abyssal plain in near-total darkness, with marine snow drifting through your lights. Abandoned
> Vael outposts flicker in and out of sonar. Radio contact with Halcyon fails here, and Wick becomes your only
> voice. You find Lantern-1 intact, hatch open, empty. Mara's final log in the sub reveals she left
> voluntarily, following a guide. The outposts are empty because the Vael are pulling back to Ith as the Heart
> weakens.
>
> **Key choice:** The Warden itself blocks the only path deeper and issues a light challenge. Answer it with
> the glyphs you have learned, and it lets you pass, wary but curious. Drive it off with a pulse, and it
> retreats wounded while its faction hunts you through Zone 7.

Page 10: "Radio: Okafor and Crane in Zones 1 to 4, then silence from Zone 5 on. Wick fills the gap."

## 2. What the code offers (checked)

| Fact | Where | Consequence |
| --- | --- | --- |
| Sonar-revealed darkness exists for Twilight: a veil, ping echoes, a headlight cone, a close-terrain cue, and a Reduced darkness accessibility setting. | `scripts/visuals/twilight_visibility.gd` | Darkness reuses it. It is hard-wired to the Twilight layout, so it needs a small generalisation. |
| Pressure fits, journey phases, anchors, scan sites, choice pages and debriefs exist for Zones 3 and 4. | FV-1 to FV-6 | The zone follows the same pattern, with no new save field. |
| The caves glyph wall record names three marks: silence, deep water, withdrawal. | `DrownedCavesData.GLYPH_WALL` | The light challenge can be answered with those three marks. |
| Warden flags exist: `zone2-wardens-wary`, `zone2-wardens-hostile`, `zone4-wardens-hostile`. | story choices | Zone 5 is where they first change play. |

## 3. Scope

About 20 to 30 minutes, unmeasured. Content contract (`GDD.md` §6):

| Requirement | Plan |
| --- | --- |
| Primary goal | Reach Lantern-1 and scan Mara's final log, then answer or drive off the Warden. |
| Optional discovery | Two abandoned Vael outposts, visible only in sonar echoes. |
| Landmark | Lantern-1 itself, lit by its own emergency beacon. |
| Memorable event | The radio cutting out at the anchor: Okafor's last line breaks up, then only Wick. |
| Gate | The Warden blocks the far end. The choice opens it. Beyond it is a not-playable marker for Zone 6. |
| Safe return | An anchor. Halcyon voices return only at the dock. |

Out of scope: combat, a real pulse, Warden AI pursuit, Zone 6, Mara or Sethi as characters, the upgrade
tracks, a Resonance HUD glyph, new art or audio.

## 4. Issues

1. **HP-1 Region foundation.** Phase `plain`, region `hollow_plain`, a 6,000 m pressure fit (the fit
   validator's cap rises to 6,000 m), graybox plain at about 4,100 to 4,800 m, entry from Halcyon once the vents
   data core is recorded and the drill is decided, anchor return, recovery. Hidden behind `-- --hollow-plain`
   until HP-5. ReleaseSmoke check plus a negative.
2. **HP-2 Darkness.** The Twilight visibility system generalised to the plain, darker by profile, with the
   existing Reduced darkness setting honoured. The zone's own rates.
3. **HP-3 Radio silence, Lantern-1 and the outposts.** In the plain, Halcyon voices are held back and only Wick
   speaks (a source filter, not deleted messages). Lantern-1's wreck with Mara's final log (required) and two
   outpost records (optional), each findable by sonar.
4. **HP-4 The Warden's challenge.** A drawn Warden at the far end. **Answer:** pick the three marks in order
   on a glyph page. **Drive it off:** a page choice behind a confirmation. Earlier Warden flags change the
   challenge (decision D). Saved with Resonance and flags, as the drill choice was.
5. **HP-5 Debrief and chapter close.** A derived debrief (radio restored at Halcyon), a Zone 6 teaser
   ("not playable"), the descent on by default with a facilitator flag to hide it.

Every issue: keyboard and gamepad parity, cues that are not colour-only or audio-only, accessibility modes,
1280x800 and 800x600, no new permanent HUD line, no side effects in `assert()`, a ReleaseSmoke check with a
negative case, both packages smoked in CI.

## 5. Decisions (made under delegation, 2026-11-29)

| # | Question | Decision | Why |
| --- | --- | --- | --- |
| A | Depth. | Own pressure fit at 6,000 m. The validator cap rises from 4,000 m to 6,000 m. | Same pattern as Zones 3 and 4. No new hull ranks. |
| B | Entry. | After the vents data core **and** a drill decision. | The Bible's zones each end with a choice. A player should not reach Zone 5 with Zone 4's choice open. |
| C | Radio silence. | Halcyon (Okafor, Crane) messages raised in the plain are held and delivered at the dock. Wick speaks normally. | Nothing is lost, and the zone's identity holds. |
| D | Earlier Warden flags. | Released sentinel and sabotaged drill: the glyph page shows the three marks as a hint. Any hostile or wary flag (`zone2-wardens-wary`, `zone2-wardens-hostile`, `zone4-wardens-hostile`): no hint, and a wrong answer makes the Warden wait 10 s before it will be answered again. Never damage. | Earlier choices change how this one plays, bounded and non-violent. |
| E | Answer. | +15 Resonance, flags `zone5-warden-answered`, `zone5-warden-curious`. | Bible: "wary but curious". Zone choices are ±15. |
| F | Drive it off. | -15, flags `zone5-warden-wounded`, `zone5-wardens-hunt`. No pulse fires (as at the drill). | The hunt belongs to Zone 7. |
| G | Text. | Every new line is a draft from the Bible, marked as such. | As in Zones 3 and 4. |

## 6. Risk

- **Three chapters, none played.** Every problem in pacing, controls or readability in Zones 3 and 4 is
  copied into Zone 5. This is the most expensive time to discover them.
- **Darkness is the zone's hazard, and it is the hardest thing to judge without a person.** Too dark is
  unplayable; too light is pointless. The Reduced darkness setting must keep it playable.
- **The glyph page is the first puzzle in the game.** Nobody has tested whether players remember three marks
  from an optional record two zones earlier. The hint path exists for that reason.
