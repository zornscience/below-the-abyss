# LG-4: Mara and Sethi, evidence

Decided by Claude under the designer's delegation (`docs/design/lumen-gardens-brief.md`, decision F and LG-4).
**No human playtest exists. This is the story's central reveal and every line is AI-drafted from the Story Bible
(pages 3, 4 and 7). It needs the designer's hand more than any earlier text. The gardens are still hidden unless
launched with `-- --lumen-gardens`.**

## What was built

| Area | Change |
| --- | --- |
| Mara's account (decision F) | After the air pocket is recorded, interact beside the dome: three short pages in the Bible's order: the Deep Heart (it heats and feeds the gardens and Ith, and projects the Hush) and that it is dying; Tethys's drilling cut into its roots and sped its collapse; the Choir is a distress song the Listeners amplified, breaking the Vow, hoping someone would answer. Each page is under 600 characters (tested). |
| Tone by tier | Only Mara's opening line changes: trusting (Listener), guarded (Neutral), wary (Hostile). The facts are the same at every tier (tested). |
| Sethi (first contact) | A drawn Vael elder (long translucent body, fine limbs, light marks). Once per visit, when the vessel comes within range: approaches the vessel and stops 260 units off (Listener), holds position and signals (Neutral), or leaves and fades over 6 s (Hostile). Reduced motion holds Sethi still; a Hostile Sethi is then simply gone. |
| Not light alone | Wick names what Sethi does: "welcome", "wait", or leaving without a signal. |
| Saving | Nothing. Derived from the recorded air pocket and the tier held for the visit; the account writes no checkpoint (tested). A new arrival is a new first contact. |
| Controls | The interact action, with the prompt "Speak with Mara" (or "Scan the dome first"); pages advance with Continue and end with Return to piloting. |

## Commands and results

See the PR.

## Known limitations

- Mara has no portrait or voice; she speaks through story pages.
- Sethi does not yet teach the light language; LG-5's Neutral light answer is where that starts.
- Bible page 4 calls Mara "your bridge or your obstacle". This build only varies her tone; the hull choice (LG-5) is where she matters.
