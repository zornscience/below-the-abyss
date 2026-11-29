# FV-1: Furnace Vents region foundation, evidence

> FV-2 (`docs/testing/fv-2/README.md`) replaced the three columns with a heat curtain and a cool bypass,
> and gave the vents their own rates. Read this file for the journey phase, save validation and entry.

Decided by Claude under the designer's delegation on 2026-11-29 (`docs/design/furnace-vents-brief.md`,
decision A). **No human playtest exists.** This is a foundation: an anchor chamber, an open vent plain with
three chimney columns, a sealed eastern wall, and the plumbing around it. It is not a chapter. All evidence
below is automated, from a Linux container with no GPU.

## What was built

| Area | Change |
| --- | --- |
| Journey phase | `ExpeditionJourneyState` accepts phase `vents` and region `furnace_vents`. A `vents` checkpoint is valid only when the journey is commissioned **and Mara's required cave log (`DrownedCavesData.REQUIRED`) is in the saved research**, and its `region_id` must match. |
| Save compatibility | Schema version stays 10 with twelve top-level fields. Older checkpoints load unchanged. A checkpoint written in `vents` cannot be read by an older build, because the older validator rejects an unknown phase. |
| Pressure fit | `resources/story/furnace_vents_pressure_fit.tres`, baseline 4,000 m, so every hull rank rates the Bible's 2,000 to 4,000 m range safe. `ExpeditionPressureFit.is_valid()` now allows baselines up to 4,000 m (it allowed 2,000). No test asserted the old cap. Twilight and the caves are untouched. |
| Region | `FurnaceVentsLayout`: graybox bounds, three chimney columns and a sealed east wall at about 2,100 to 2,700 m on the shared depth map. The anchor is at about 2,200 m. Warmer water tint. Geometry only: no heat, drones, records or objectives. |
| Entry | `ChapterJourney.offer_vents()` and `descend_vents()` through `SaveCoordinator.transfer_chapter("vents", true)`. Only from Halcyon, only after the required cave log, always fully supplied. The dock button appears only when `ChapterJourney.vents_entry_enabled` is set (launch with `-- --furnace-vents`). Tests and the release smoke set it directly. |
| Return and recovery | The vent anchor returns to Halcyon through the existing refit transfer. Hull destruction or life-support expiry in the vents recovers at Halcyon with a free restock. |
| Honest labelling | Pause menu, tracker, arrival notice and dock button all say "foundation build" and "no objectives yet". |
| Rates | The vents use the Twilight battery and oxygen rates for now. FV-2 gives them their own Resource. |

Not changed: story, dialogue, the caves debrief text (it still says the vents are not playable), research
points, hull ranks, combat, audio, `GDD.md`.

## Why the entry is hidden

A tester who finishes the caves would otherwise be offered an empty plain. The flag keeps the foundation out
of ordinary play until FV-6 turns it on, as DC-1 and DC-6 did for the caves.

## Commands and results

Linux container, Godot 4.6.3 (checksummed), GUT 9.6.1. One Godot job at a time.

| Check | Result |
| --- | --- |
| `tests/integration/test_furnace_vents.gd` | 10/10 pass |
| `tools/lint_release_safety.py` | PASS |
| `build_playtest.py --platform linux --allow-dirty` + `smoke_playtest.py` | PASS, including `RELEASE_VENTS_WIRING_PASS` |
| `--break-vents-wiring` | fails as required: `RELEASE_VENTS_WIRING_FAIL region ... solid=false open=false` |
| All 27 `--break-*-wiring` negatives on the same export | 27/27 fail as required |
| Full GUT suite | see the PR |

The new integration test covers: the gate on Mara's cave log, refusal from the field and without a restock,
the flag-only dock button, the written checkpoint (region, schema, twelve fields, spawn), the pressure
rating, the authored depth band, Continue, geometry that is solid only in the vents, the validator, a
tampered checkpoint, the anchor return and repeat descent, and recovery with a full restock.

## Manual check (not yet run by a person)

1. Build a caves-ready template (`tools/build_playtest_profile.py`), then play the caves until Mara's
   recorder is scanned and return through the cave anchor.
2. Relaunch with `-- --furnace-vents`. The dock offers **Descend to the Furnace Vents (foundation build)**.
3. Descend. The depth reads about 2,200 m, nothing damages the hull from pressure, the plain runs east
   to a wall.
4. Return at the anchor, quit, relaunch and Continue. You are at the dock.

## Known limitations

- Foundation only. There is nothing to do in the plain yet.
- The Windows export was not built locally. CI builds and smokes it.
