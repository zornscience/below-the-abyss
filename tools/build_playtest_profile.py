#!/usr/bin/env python3
"""Build a caves-ready or gardens-ready playtest profile. Caves-ready (default): Sunlit and Twilight
done, debrief claimed, last checkpoint at the Halcyon dock with "Descend to the Drowned Caves" offered.
Gardens-ready (--target gardens, LG-6): also the Drowned Caves, Furnace Vents and Hollow Plain with the
requested choices, last checkpoint at the dock with "Descend to the Lumen Gardens" offered. The choices
set the Resonance tier the gardens read. Use --tier listener|neutral|hostile for a preset that lands in
that tier (tests/python checks each preset against the choice deltas in resources/story); PROFILE.json
records the tier the build actually produced.
Trench-ready (--target trench, HT-6): also the Lumen Gardens, with Mara's air pocket recorded and a hull installed,
last checkpoint at the dock with "Descend to the Halvard Trench" offered. Use --stand allied|aside|hunted for Zone 3 to
6 choices that give that stand in the trench (brief decision C); --hull picks the hull (default: the graft, or the
forced Tethys hull at Hostile, where the graft is not offered). PROFILE.json records the tier and the stand.

The profile is played, not written by hand. Step 1 runs the CI whole-chapter route
(tests/fixtures/drive_twilight_expedition.gd) with real controller input. Step 2 continues
from its Twilight checkpoint on the game's default save paths and returns to Halcyon at the
tether (tests/fixtures/finish_playtest_profile.gd). The result is the save the real game wrote.
For --target gardens and trench, step 3 (tests/fixtures/advance_playtest_profile.gd) continues through Zones 3 to 5
through the game's own code paths (transfers, the real scanner, story choices through the real save
gate), NOT with simulated controller input: no input driver exists for those zones. PROFILE.json says so.

Output layout matches docs/playtesting/recovery_playtest.md, so OUT replaces the hand-played
recovery-template folder:

    OUT/data/godot/app_userdata/Below the Abyss/saves/expedition.json   (+ .bak)
    OUT/config/  OUT/cache/                                             (empty)
    OUT/PROFILE.json                                                    (what was built, from what)

The participant's settings are not included: the game starts with its defaults.
This runs a debug (editor) binary. Launching the template once in the playtest export
(the facilitator's check in the script) is still required.
"""

import argparse
import itertools
import json
import os
import re
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile

from validate_godot import ANSI, ERROR, GODOT, LOGS, ROOT

USER_DIR = Path("godot/app_userdata/Below the Abyss")
SAVE = USER_DIR / "saves/expedition.json"
DRIVER_PROFILE = "playtest-profile"
BLOOM = {"collect": "zone1-light-bloom-collect", "observe": "zone1-light-bloom-observe"}
SENTINEL = {"release": "zone2-sentinel-release", "capture": "zone2-sentinel-capture"}
CRYSTAL = {"leave": "zone3-crystal-leave", "take": "zone3-crystal-take", "none": None}
DRILL = {"sabotage": "zone4-drill-sabotage", "defend": "zone4-drill-defend"}
WARDEN = {"answer": "zone5-warden-answer", "drive-off": "zone5-warden-drive-off"}
HULL = {"graft": "zone6-hull-graft", "tethys": "zone6-hull-tethys", "forced": "zone6-hull-tethys-forced"}
TARGETS = ("caves", "gardens", "trench")
STANDS = ("allied", "aside", "hunted")
# Preferred choices for --tier with the default bloom (collect, -15) and sentinel (release, +15). They are used when
# they land in the requested tier for the requested bloom and sentinel; otherwise choose_deep() searches every Zone 3
# to 5 combination for the one deepest inside the tier (Codex on #92: a non-default bloom moved the presets by 30).
TIER_PRESETS = {
    "listener": {"crystal": "leave", "drill": "sabotage", "warden": "answer"},      # +55
    "neutral": {"crystal": "leave", "drill": "sabotage", "warden": "drive-off"},    # +25
    "hostile": {"crystal": "take", "drill": "defend", "warden": "drive-off"},       # -55
}
SCHEMA_VERSION = 10
SCHEMA_FIELDS = 12


def default_out(bloom: str, sentinel: str, deep: dict | None = None) -> Path:
    name = f"{bloom}-{sentinel}"
    if deep:
        name += f"-{deep['crystal']}-{deep['drill']}-{deep['warden']}"
        if deep.get("hull"):
            name += f"-{deep['hull']}"
    return ROOT / "build/playtest-profiles" / name


def tier(resonance: int) -> str:
    """The Story Bible's tiers, as StoryState.tier_for()."""
    return "listener" if resonance >= 40 else ("hostile" if resonance <= -40 else "neutral")


def choice_deltas() -> dict[str, int]:
    """Every story choice's Resonance delta, read from the game's own resources/story/*.tres."""
    deltas: dict[str, int] = {}
    for path in sorted((ROOT / "resources/story").glob("*.tres")):
        text = path.read_text(encoding="utf-8")
        found = re.search(r'stable_id = &"([^"]+)"', text)
        if found:
            delta = re.search(r"resonance_delta = (-?\d+)", text)
            deltas[found.group(1)] = int(delta.group(1)) if delta else 0
    return deltas


def predict(bloom: str, sentinel: str, deep: dict | None, deltas: dict[str, int] | None = None) -> int:
    """The Resonance the game will hold after these choices, in order, clamped as StoryState clamps it."""
    deltas = deltas if deltas is not None else choice_deltas()
    total = 0
    for decision in (BLOOM[bloom], SENTINEL[sentinel], *deep_decisions(deep)):
        total = max(-100, min(100, total + deltas[decision]))
    return total


def margin(resonance: int, wanted: str) -> int:
    """How far inside the wanted tier a Resonance lies (negative when outside it)."""
    if wanted == "listener":
        return resonance - 40
    if wanted == "hostile":
        return -40 - resonance
    return min(resonance + 39, 39 - resonance)


def choose_deep(bloom: str, sentinel: str, wanted: str, fixed: dict | None = None,
                deltas: dict[str, int] | None = None) -> dict:
    """Zone 3 to 5 choices that land in the wanted tier after this bloom and sentinel. Explicit choices in `fixed` are
    kept. The preferred preset is used when it lands; otherwise the combination deepest inside the tier. Raises
    ValueError when no combination can reach the tier."""
    deltas = deltas if deltas is not None else choice_deltas()
    fixed = {key: value for key, value in (fixed or {}).items() if value}
    preset = dict(TIER_PRESETS[wanted], **fixed)
    if tier(predict(bloom, sentinel, preset, deltas)) == wanted:
        return preset
    best: tuple[int, dict] | None = None
    for crystal, drill, warden in itertools.product(sorted(CRYSTAL), sorted(DRILL), sorted(WARDEN)):
        deep = {"crystal": crystal, "drill": drill, "warden": warden}
        if any(deep[key] != value for key, value in fixed.items()):
            continue
        room = margin(predict(bloom, sentinel, deep, deltas), wanted)
        if room >= 0 and (best is None or room > best[0]):
            best = (room, deep)
    if best is None:
        raise ValueError(f"no Zone 3 to 5 choices reach the {wanted} tier after bloom={bloom}, sentinel={sentinel}"
                         + (f" with {fixed}" if fixed else ""))
    return best[1]


def deep_decisions(deep: dict | None) -> list[str]:
    if not deep:
        return []
    found = [d for d in (CRYSTAL[deep["crystal"]], DRILL[deep["drill"]], WARDEN[deep["warden"]]) if d]
    if deep.get("hull"):
        found.append(HULL[deep["hull"]])
    return found


def hull_allowed(hull: str, gardens_tier: str) -> bool:
    """LumenGardensHull.allowed(): the graft and the Tethys hull below Hostile, the forced install only at Hostile."""
    return (gardens_tier == "hostile") == (hull == "forced")


def default_hull(gardens_tier: str) -> str:
    return "forced" if gardens_tier == "hostile" else "graft"


def stand(warden: str, trench_tier: str) -> str:
    """HalvardTrenchStand.allegiance() (brief decision C), from the Warden choice and the tier read on arrival."""
    if warden == "answer" and trench_tier == "listener":
        return "allied"
    if warden == "drive-off" or trench_tier == "hostile":
        return "hunted"
    return "aside"


def trench_stand(bloom: str, sentinel: str, deep: dict, deltas: dict[str, int] | None = None) -> str:
    return stand(deep["warden"], tier(predict(bloom, sentinel, deep, deltas)))


def choose_trench(bloom: str, sentinel: str, wanted: str, fixed: dict | None = None,
                  deltas: dict[str, int] | None = None) -> dict:
    """Zone 3 to 6 choices that give the wanted stand in the trench. Explicit choices in `fixed` are kept; the hull must
    be one the gardens offer at the tier held there. Prefers the graft, then the combination deepest inside the trench
    tier. Raises ValueError when no combination gives the stand."""
    deltas = deltas if deltas is not None else choice_deltas()
    fixed = {key: value for key, value in (fixed or {}).items() if value}
    best: tuple[tuple[int, int], dict] | None = None
    for crystal, drill, warden, hull in itertools.product(sorted(CRYSTAL), sorted(DRILL), sorted(WARDEN), sorted(HULL)):
        deep = {"crystal": crystal, "drill": drill, "warden": warden, "hull": hull}
        if any(deep[key] != value for key, value in fixed.items()):
            continue
        gardens = {key: deep[key] for key in ("crystal", "drill", "warden")}
        if not hull_allowed(hull, tier(predict(bloom, sentinel, gardens, deltas))):
            continue
        resonance = predict(bloom, sentinel, deep, deltas)
        if stand(warden, tier(resonance)) != wanted:
            continue
        score = (1 if hull == "graft" else 0, margin(resonance, tier(resonance)))
        if best is None or score > best[0]:
            best = (score, deep)
    if best is None:
        raise ValueError(f"no Zone 3 to 6 choices give the {wanted} stand after bloom={bloom}, sentinel={sentinel}"
                         + (f" with {fixed}" if fixed else ""))
    return best[1]


def xdg(base: Path) -> dict:
    env = {k: v for k, v in os.environ.items() if k != "BTA_EVIDENCE_DIR"}
    env.update(XDG_DATA_HOME=str(base / "data"), XDG_CONFIG_HOME=str(base / "config"),
               XDG_CACHE_HOME=str(base / "cache"))
    return env


def validate_profile(save: dict, bloom: str, sentinel: str, deep: dict | None = None, want_tier: str | None = None,
                     want_stand: str | None = None) -> None:
    """Raise ValueError unless the save is a dock checkpoint holding the requested choices (and tier, if asked)."""
    if save.get("schema_version") != SCHEMA_VERSION or len(save) != SCHEMA_FIELDS:
        raise ValueError(f"expected schema {SCHEMA_VERSION} with {SCHEMA_FIELDS} fields, got "
                         f"{save.get('schema_version')} with {len(save)}")
    if save.get("journey", {}).get("phase") != "refit":
        raise ValueError(f"last checkpoint is not at the Halcyon dock: {save.get('journey')}")
    decisions = save.get("story", {}).get("decisions", [])
    for wanted in (BLOOM[bloom], SENTINEL[sentinel], *deep_decisions(deep)):
        if wanted not in decisions:
            raise ValueError(f"missing story decision {wanted}: {decisions}")
    awards = save.get("prototype", {}).get("campaign", {}).get("awards", [])
    if "twilight-expedition" not in awards:
        raise ValueError(f"Twilight debrief allowance not claimed: {awards}")
    if deep:
        research = save.get("progress", {}).get("research", [])
        for record in ("caves-mara-log-one", "vents-drone-data-core", "plain-mara-final-log"):
            if record not in research:
                raise ValueError(f"gardens-ready profile is missing {record}: {research}")
        if deep.get("hull") and "gardens-mara-air-pocket" not in research:
            raise ValueError(f"trench-ready profile is missing gardens-mara-air-pocket: {research}")
        crystals = {d for d in CRYSTAL.values() if d} & set(decisions)
        if deep["crystal"] == "none" and crystals:
            raise ValueError(f"no crystal decision was requested, found {sorted(crystals)}")
    if want_tier:
        resonance = int(save.get("story", {}).get("resonance", 0))
        if tier(resonance) != want_tier:
            raise ValueError(f"the {want_tier} tier was requested but the save holds {resonance} ({tier(resonance)})")
    if want_stand:
        resonance = int(save.get("story", {}).get("resonance", 0))
        warden = "drive-off" if WARDEN["drive-off"] in decisions else "answer"
        if stand(warden, tier(resonance)) != want_stand:
            raise ValueError(f"the {want_stand} stand was requested but the save gives {stand(warden, tier(resonance))}")


def manifest(save: dict, bloom: str, sentinel: str, commit: str, deep: dict | None = None) -> dict:
    ranks = save["prototype"]["campaign"]["ranks"]
    details = {
        "built_by": "tools/build_playtest_profile.py (scripted controller input, not human play)",
        "source_commit": commit,
        "bloom": bloom,
        "sentinel": sentinel,
        "ranks": ranks,
        "research": sorted(save.get("progress", {}).get("research", [])),
        "region_id": save.get("region_id"),
        "journey": save.get("journey"),
    }
    if deep:
        resonance = int(save.get("story", {}).get("resonance", 0))
        details.update(target="trench" if deep.get("hull") else "gardens", crystal=deep["crystal"], drill=deep["drill"],
                       warden=deep["warden"], resonance=resonance, tier=tier(resonance),
                       zones_3_to_5="advanced through the game's own code paths (transfers, real scanner, "
                                    "story choices through the save gate), not simulated controller input")
        if deep.get("hull"):
            details.update(hull=deep["hull"], stand=stand(deep["warden"], tier(resonance)),
                           zone_6="advanced the same way: Mara's air pocket recorded and the hull installed through the "
                                  "save gate; Mara's pages and the Neutral light answer are not played")
    return details


def run(name: str, arguments: list, env: dict, token: str, timeout: int) -> str:
    """Same rules as validate_godot.run_check (exit code and logged Godot errors), with an
    isolated user directory."""
    command = [GODOT, "--headless", "--path", str(ROOT), *arguments]
    log = LOGS / f"{name}.log"
    print(f"Running {name}: {command}", flush=True)
    with log.open("w", encoding="utf-8") as output:
        try:
            result = subprocess.run(command, cwd=ROOT, env=env, stdout=output,
                                    stderr=subprocess.STDOUT, timeout=timeout, check=False)
        except subprocess.TimeoutExpired as error:
            raise RuntimeError(f"{name} timed out after {timeout} s; see {log}") from error
    text = ANSI.sub("", log.read_text(encoding="utf-8", errors="replace"))
    if result.returncode != 0:
        raise RuntimeError(f"{name} exited {result.returncode}; see {log}")
    if ERROR.search(text):
        raise RuntimeError(f"{name} logged a Godot error; see {log}")
    if token not in text:
        raise RuntimeError(f"{name} did not print {token}; see {log}")
    return text


def commit() -> str:
    head = subprocess.run(["git", "rev-parse", "HEAD"], cwd=ROOT, capture_output=True, text=True)
    dirty = subprocess.run(["git", "status", "--porcelain"], cwd=ROOT, capture_output=True, text=True)
    return head.stdout.strip() + ("-dirty" if dirty.stdout.strip() else "")


def build(bloom: str, sentinel: str, out: Path, deep: dict | None = None, wanted: str | None = None,
          wanted_stand: str | None = None) -> dict:
    if out.exists() and any(out.iterdir()):
        raise RuntimeError(f"{out} is not empty. Choose another --out or remove it first.")
    LOGS.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="bta-profile-") as scratch:
        work = Path(scratch)
        run("profile-chapters", ["--fixed-fps", "60", "--script",
                                 "res://tests/fixtures/drive_twilight_expedition.gd",
                                 "--quit-after", "180000", "--", f"--profile={DRIVER_PROFILE}",
                                 "--input=controller", f"--outcome={bloom}",
                                 f"--sentinel={sentinel}"],
            xdg(work), "TWILIGHT_EXPEDITION_INPUT_PASS", timeout=600)
        played = work / "data" / USER_DIR / f"{DRIVER_PROFILE}.json.expedition.json"
        (out / "data" / SAVE).parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(played, out / "data" / SAVE)
    run("profile-dock", ["--fixed-fps", "60", "--script",
                         "res://tests/fixtures/finish_playtest_profile.gd", "--quit-after", "36000"],
        xdg(out), "PLAYTEST_PROFILE_DOCK_PASS", timeout=300)
    if deep:
        run("profile-advance", ["--fixed-fps", "60", "--script",
                                "res://tests/fixtures/advance_playtest_profile.gd", "--quit-after", "36000",
                                "--", f"--crystal={deep['crystal']}", f"--drill={deep['drill']}",
                                f"--warden={deep['warden']}"] + ([f"--hull={deep['hull']}"] if deep.get("hull") else []),
            xdg(out), "PLAYTEST_PROFILE_TRENCH_PASS" if deep.get("hull") else "PLAYTEST_PROFILE_GARDENS_PASS", timeout=300)
    # Keep only what a release build reads for the campaign. Settings stay at first-run defaults.
    user = out / "data" / USER_DIR
    (user / "settings.json").unlink(missing_ok=True)
    shutil.rmtree(user / "logs", ignore_errors=True)
    for folder in ("config", "cache"):
        shutil.rmtree(out / folder, ignore_errors=True)
        (out / folder).mkdir()
    save = json.loads((out / "data" / SAVE).read_text(encoding="utf-8"))
    validate_profile(save, bloom, sentinel, deep, wanted, wanted_stand)
    # A fresh launch on a throwaway copy, as a facilitator would check it. The template is untouched.
    with tempfile.TemporaryDirectory(prefix="bta-profile-check-") as scratch:
        copy = Path(scratch) / "copy"
        shutil.copytree(out, copy)
        fixture = "advance_playtest_profile.gd" if deep else "finish_playtest_profile.gd"
        token = "PLAYTEST_PROFILE_GARDENS_CHECK_PASS" if deep else "PLAYTEST_PROFILE_CHECK_PASS"
        if deep and deep.get("hull"):
            token = "PLAYTEST_PROFILE_TRENCH_CHECK_PASS"
        run("profile-check", ["--fixed-fps", "60", "--script",
                              f"res://tests/fixtures/{fixture}", "--quit-after",
                              "36000", "--", "--check"] + (["--hull=" + deep["hull"]] if deep and deep.get("hull") else []),
            xdg(copy), token, timeout=300)
    details = manifest(save, bloom, sentinel, commit(), deep)
    (out / "PROFILE.json").write_text(json.dumps(details, indent=2) + "\n", encoding="utf-8")
    return details


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    parser.add_argument("--bloom", choices=sorted(BLOOM), default="collect")
    parser.add_argument("--sentinel", choices=sorted(SENTINEL), default="release",
                        help="the lost outcome is not supported by the scripted route")
    parser.add_argument("--target", choices=TARGETS, default="caves",
                        help="caves (default); gardens: also play Zones 3 to 5; trench: also Zone 6")
    parser.add_argument("--tier", choices=sorted(TIER_PRESETS),
                        help="--target gardens: preset Zone 3 to 5 choices that land in this tier")
    parser.add_argument("--stand", choices=STANDS,
                        help="--target trench: Zone 3 to 6 choices that give this stand in the trench")
    parser.add_argument("--crystal", choices=sorted(CRYSTAL), help="--target gardens or trench; overrides --tier")
    parser.add_argument("--drill", choices=sorted(DRILL), help="--target gardens or trench; overrides --tier")
    parser.add_argument("--warden", choices=sorted(WARDEN), help="--target gardens or trench; overrides --tier")
    parser.add_argument("--hull", choices=sorted(HULL), help="--target trench; default: the graft, or forced at Hostile")
    parser.add_argument("--out", type=Path, help="default: build/playtest-profiles/<bloom>-<sentinel>[-<crystal>-<drill>-<warden>]")
    args = parser.parse_args()
    deep = None
    fixed = {key: getattr(args, key) for key in ("crystal", "drill", "warden")}
    if args.target != "trench" and (args.stand or args.hull):
        parser.error("--stand and --hull need --target trench")
    if args.target == "trench" and args.tier:
        parser.error("--target trench takes --stand, not --tier")
    if args.target == "trench":
        try:
            if args.stand:
                deep = choose_trench(args.bloom, args.sentinel, args.stand, dict(fixed, hull=args.hull))
            else:
                deep = dict(TIER_PRESETS["listener"], **{key: value for key, value in fixed.items() if value})
                gardens = tier(predict(args.bloom, args.sentinel, deep))
                deep["hull"] = args.hull or default_hull(gardens)
                if not hull_allowed(deep["hull"], gardens):
                    raise ValueError(f"the gardens do not offer the {deep['hull']} hull at the {gardens} tier")
        except ValueError as error:
            print(f"FAIL: {error}", file=sys.stderr)
            raise SystemExit(1)
        expected = predict(args.bloom, args.sentinel, deep)
        print(f"Zone 3 to 6 choices: {deep} (expected Resonance {expected}, {tier(expected)}, "
              f"stand {stand(deep['warden'], tier(expected))})", flush=True)
    elif args.target == "gardens":
        try:
            if args.tier:
                deep = choose_deep(args.bloom, args.sentinel, args.tier, fixed)
            else:
                deep = dict(TIER_PRESETS["listener"], **{key: value for key, value in fixed.items() if value})
        except ValueError as error:
            print(f"FAIL: {error}", file=sys.stderr)
            raise SystemExit(1)
        expected = predict(args.bloom, args.sentinel, deep)
        print(f"Zone 3 to 5 choices: {deep} (expected Resonance {expected}, {tier(expected)})", flush=True)
    out = (args.out or default_out(args.bloom, args.sentinel, deep)).resolve()
    created = not out.exists()
    try:
        details = build(args.bloom, args.sentinel, out, deep, args.tier, args.stand)
    except (OSError, RuntimeError, ValueError, KeyError) as error:
        if created:
            shutil.rmtree(out, ignore_errors=True)
        print(f"FAIL: {error}", file=sys.stderr)
        raise SystemExit(1)
    print(json.dumps(details, indent=2))
    print(f"PASS: {args.target}-ready profile at {out}" + (f" (tier {details['tier']})" if deep else "")
          + (f" (stand {details['stand']})" if deep and deep.get("hull") else ""))


if __name__ == "__main__":
    main()
