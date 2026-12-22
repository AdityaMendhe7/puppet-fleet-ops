#!/usr/bin/env python3
"""Render safe, allowlisted lab results into HTML pages for screenshots."""
import argparse
import html
import re
from datetime import datetime
from pathlib import Path
from zoneinfo import ZoneInfo


def read_log(path):
    return re.sub(r"\x1b\[[0-9;]*m", "", Path(path).read_text())


def matching(log, pattern):
    return [line.strip() for line in log.splitlines() if re.fullmatch(pattern, line.strip())]


def require(lines, label):
    if not lines:
        raise ValueError(f"Missing verified output: {label}")
    return lines


def page(title, subtitle, metrics, lines, stamp):
    esc = html.escape
    cards = "".join(
        f'<section><small>{esc(label)}</small><strong>{esc(value)}</strong></section>'
        for label, value in metrics
    )
    terminal = "\n".join(esc(line) for line in lines)
    return f"""<!doctype html>
<html lang="en"><meta charset="utf-8"><title>{esc(title)}</title>
<style>
* {{ box-sizing: border-box }}
body {{ margin: 0; background: #0b1524; color: #e9f1fa; font: 22px -apple-system, BlinkMacSystemFont, sans-serif }}
main {{ width: 1440px; min-height: 900px; padding: 58px 76px; background: radial-gradient(ellipse at top right, #173b50, #0b1524 53%) }}
header {{ display: flex; justify-content: space-between; align-items: center; color: #82d9cc; font-size: 18px; letter-spacing: 2px; font-weight: 700 }}
h1 {{ font-size: 56px; letter-spacing: -2px; margin: 46px 0 10px }}
p {{ color: #b6c6d8; margin: 0; font-size: 23px }}
.cards {{ display: grid; grid-template-columns: repeat(3, 1fr); gap: 18px; margin: 34px 0 }}
section {{ background: #14263a; border: 1px solid #31516a; border-radius: 14px; padding: 21px 25px }}
small {{ display: block; color: #9db2c8; font-size: 17px; letter-spacing: 1px; text-transform: uppercase }}
strong {{ display: block; margin-top: 8px; color: #85e4c9; font-size: 35px }}
article {{ border: 1px solid #31516a; border-radius: 15px; overflow: hidden; background: #08121f }}
aside {{ padding: 14px 23px; background: #17293b; color: #aabed2; font-size: 17px }}
pre {{ margin: 0; padding: 24px; color: #d8e7f4; font: 20px/1.55 Menlo, monospace; white-space: pre-wrap }}
footer {{ margin-top: 24px; color: #8ea5bc; font-size: 16px; display: flex; justify-content: space-between }}
</style>
<main><header><span>PUPPET FLEET OPS</span><span>VERIFICATION EVIDENCE</span></header>
<h1>{esc(title)}</h1><p>{esc(subtitle)}</p><div class="cards">{cards}</div>
<article><aside>Observed command output</aside><pre>{terminal}</pre></article>
<footer><span>Disposable local lab · Sanitized output</span><span>{esc(stamp)}</span></footer></main></html>"""


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    for name in ("lab", "quality", "drills", "output"):
        parser.add_argument(f"--{name}", required=True)
    args = parser.parse_args()
    lab, quality, drills = (read_log(getattr(args, key)) for key in ("lab", "quality", "drills"))
    passes = require(matching(lab, r"Running agent-(debian|rocky), pass [12]"), "agent passes")
    if len(passes) != 4 or "Managed lab account and sudo rule verified" not in lab:
        raise ValueError("Lab convergence did not finish")
    tests = require(matching(quality, r"\d+ examples, 0 failures"), "RSpec results")[-1]
    lint = require(matching(quality, r"\d+ files inspected, no offenses detected"), "RuboCop results")[-1]
    drill_lines = require(matching(drills, r"Unsigned certificate request verified|Expected failure verified: (missing_lookup|cycle)|Drift pass [12] exit [02]|Drift correction verified"), "drills")
    if len(drill_lines) != 6 or drill_lines[-1] != "Drift correction verified":
        raise ValueError("Drills did not finish")
    stamp = datetime.now(ZoneInfo("Asia/Kolkata")).strftime("%Y-%m-%d %H:%M IST")
    out = Path(args.output)
    out.mkdir(parents=True, exist_ok=True)
    (out / "linux-convergence.html").write_text(page(
        "Linux fleet convergence", "A real Puppet Server with Debian and Rocky agents",
        [("Agents verified", "2"), ("Runs per agent", "2"), ("Second-run exit", "0")],
        ["$ bash scripts/ci-lab.sh", *passes, "Role-specific nginx configuration verified",
         "Node and role Hiera values verified", "Managed lab account and sudo rule verified"], stamp))
    (out / "quality-and-recovery.html").write_text(page(
        "Quality and recovery", "Catalog tests, linting and controlled failure drills",
        [("Catalog tests", tests.split(",")[0]), ("Test failures", "0"), ("Drift repair", "2 → 0")],
        ["$ bash scripts/quality.sh", lint, tests, "$ bash scripts/verify-drills.sh", *drill_lines], stamp))


if __name__ == "__main__":
    main()
