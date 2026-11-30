#!/usr/bin/env python3
"""Run pinned GUT tests, retain results, and reject missing/empty test reports."""

import argparse
import json
import os
from pathlib import Path
import sys
import xml.etree.ElementTree as ET

from validate_godot import LOGS, ROOT, VERSION, run_check


def annotate_failure(name: str, report: Path, message: str) -> None:
    """Expose actionable failures in check annotations as well as retained log ZIPs."""
    if os.environ.get("GITHUB_ACTIONS") != "true":
        return
    details = [message]
    if report.is_file():
        try:
            for case in ET.parse(report).getroot().findall(".//testcase"):
                for failure in case.findall("failure") + case.findall("error"):
                    details.append(f"{case.get('classname')}/{case.get('name')}: {failure.text or failure.get('message', '')}")
        except (OSError, ET.ParseError):
            pass  # The original validation error remains authoritative.
    log = LOGS / f"{name}.log"
    if log.is_file():
        lines = log.read_text(encoding="utf-8", errors="replace").splitlines()
        for index, line in enumerate(lines):
            if line.lstrip().startswith(("ERROR:", "SCRIPT ERROR:", "USER ERROR:")):
                details.append("\n".join(lines[index:index+6]))
    for detail in details[:10]:
        escaped = detail[:6000].replace("%", "%25").replace("\r", "%0D").replace("\n", "%0A")
        print(f"::error title=GUT validation failure::{escaped}", flush=True)


# The suite outgrew one bounded run (about 960 s locally for 1,008 tests; the 900 s cap was raised once
# before, after PR 34). Rather than raise it again, the scripts are split into shards. Each shard is its own
# Godot process with the same 900 s cap, the same logged-error rejection and its own JUnit report; every
# shard must pass. No test is skipped, reordered within a script or changed.
SHARDS = 2


def test_scripts() -> list[str]:
    """Every GUT script .gutconfig.json selects, sorted, as res:// paths."""
    config = json.loads((ROOT / ".gutconfig.json").read_text(encoding="utf-8"))
    prefix, suffix = config.get("prefix", "test_"), config.get("suffix", ".gd")
    scripts: list[str] = []
    for directory in config["dirs"]:
        base = ROOT / directory.removeprefix("res://")
        found = base.rglob(f"{prefix}*{suffix}") if config.get("include_subdirs") else base.glob(f"{prefix}*{suffix}")
        scripts += ["res://" + path.relative_to(ROOT).as_posix() for path in found if path.is_file()]
    return sorted(scripts)


def shards(scripts: list[str], count: int) -> list[list[str]]:
    """Deal the sorted scripts round-robin, so neighbouring (similar, similarly slow) suites spread out."""
    return [scripts[index::count] for index in range(count)]


def run_shard(name: str, arguments: list[str]) -> tuple[ET.Element | None, str | None]:
    """Run one bounded GUT process. Returns its parsed report (or None) and its command error (or None)."""
    report = LOGS / f"{name}.xml"
    for path in (report, LOGS / f"{name}.log"):
        path.unlink(missing_ok=True)
    command_error = None
    try:
        # The expanded region suite retains real-time physics coverage. Each shard is bounded.
        run_check(name, [*arguments, f"-gjunit_xml_file={report}"], timeout=900)
    except RuntimeError as error:
        command_error = str(error)
    # Removed before execution: an existing report cannot make a failed or
    # zero-test run look successful.
    if command_error and not report.is_file():
        raise RuntimeError(f"{command_error}; no JUnit report was produced")
    return ET.parse(report).getroot(), command_error


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--failure-demo", action="store_true",
                        help="Run only the intentional failure fixture; expect exit 1")
    options = parser.parse_args()
    name = "failure-demo" if options.failure_demo else "unit-tests"
    LOGS.mkdir(parents=True, exist_ok=True)
    summary = LOGS / f"{name}-summary.log"
    summary.unlink(missing_ok=True)
    for stale in LOGS.glob(f"{name}*.xml"):
        stale.unlink()
    for stale in LOGS.glob(f"{name}-*.log"):
        if stale != summary:
            stale.unlink()
    (LOGS / f"{name}.log").unlink(missing_ok=True)
    report = LOGS / f"{name}.xml"
    try:
        version = run_check("test-engine-version", ["--version"], timeout=15)
        if VERSION not in version.splitlines():
            raise RuntimeError(f"Tests require {VERSION}")
        if not (ROOT / "addons/gut/gut_cmdln.gd").is_file():
            raise RuntimeError("Run python3 tools/install_gut.py and headless import first")
        base = ["--script", "res://addons/gut/gut_cmdln.gd", "-gexit", "-gdisable_colors"]
        if options.failure_demo:
            plan = [(name, [*base, "-gconfig=", "-gtest=res://tests/fixtures/intentional_failure.gd"])]
        else:
            scripts = test_scripts()
            if not scripts:
                raise RuntimeError("No GUT scripts found from .gutconfig.json")
            # An explicit script list replaces the config's directories, so the config is not loaded twice.
            plan = [(f"{name}-{index + 1}", [*base, "-gconfig=", "-gtest=" + ",".join(group)])
                    for index, group in enumerate(shards(scripts, SHARDS))]
        totals = {"tests": 0, "passed": 0, "failures": 0, "errors": 0, "skipped": 0}
        problems: list[str] = []
        for shard, arguments in plan:
            result, command_error = run_shard(shard, arguments)
            cases = result.findall(".//testcase")
            failures = len(result.findall(".//failure"))
            errors = len(result.findall(".//error"))
            skipped = len(result.findall(".//skipped"))
            passed = len(cases) - failures - errors - skipped
            counts = f"tests={len(cases)}, passed={passed}, failures={failures}, errors={errors}, skipped={skipped}"
            print(f"{shard}: {counts}", flush=True)
            for key, value in (("tests", len(cases)), ("passed", passed), ("failures", failures), ("errors", errors), ("skipped", skipped)):
                totals[key] += value
            if command_error:
                problems.append(f"{shard}: {counts}; {command_error}")
            elif not cases or passed < 1 or failures or errors:
                problems.append(f"{shard}: invalid/unsuccessful test results: {counts}")
        counts = ", ".join(f"{key}={value}" for key, value in totals.items())
        if problems:
            raise RuntimeError(f"{counts}; " + " | ".join(problems))
        message = f"PASS: {counts} in {len(plan)} bounded run(s)\n"
    except (OSError, RuntimeError, ET.ParseError) as error:
        message = f"FAIL: {error}\n"
        summary.write_text(message, encoding="utf-8")
        print(message, file=sys.stderr)
        for shard_report in sorted(LOGS.glob(f"{name}*.xml")) or [report]:
            annotate_failure(shard_report.stem, shard_report, message)
        sys.exit(1)
    summary.write_text(message, encoding="utf-8")
    print(message, flush=True)


if __name__ == "__main__":
    main()
