# Verification record

Observed locally on 2026-12-22 using Docker Desktop and a disposable Puppet Server with Debian and Rocky agents. Branch protection settings have not been verified.

## GitHub Actions

The hosted quality and convergence jobs passed on both environment branches in the [first successful run](https://github.com/AdityaMendhe7/puppet-fleet-ops/actions/runs/50991912888) and [second successful run](https://github.com/AdityaMendhe7/puppet-fleet-ops/actions/runs/50991900820). An earlier run exposed a file permission issue in the generated encrypted lab data. The workflow now sets its read permissions before starting the disposable server.

## Screenshot provenance

The README images are browser screenshots of sanitized reports generated from the 2026-12-22 local `ci-lab.sh`, `quality.sh` and `verify-drills.sh` output. The renderer extracts only allowlisted result lines. Raw logs and certificate material are excluded from Git.

```bash
python3 scripts/render-evidence.py --lab /path/to/lab.log \
  --quality /path/to/quality.log --drills /path/to/drills.log \
  --output /tmp/puppet-evidence
```

Open the resulting HTML pages in a browser to capture updated images. Run the commands successfully before using their logs.

## Quality gate

Command

```bash
docker run --rm -v "$PWD:/repo" puppet-fleet-ops-quality:local
```

Observed output excerpts

```text
12 files inspected, no offenses detected
2 runs, 4 assertions, 0 failures, 0 errors, 0 skips
2 runs, 4 assertions, 0 failures, 0 errors, 0 skips
37 examples, 0 failures
```

The gate also ran Puppet and EPP validation, puppet-lint, shell syntax checks and Puppetfile syntax validation. It exited 0.

## Lab convergence and drills

Commands

```bash
bash scripts/ci-lab.sh
bash scripts/verify-drills.sh
bash scripts/verify-language.sh
bash scripts/verify-macos.sh
```

The first command was run on a fresh lab. Both Linux agents passed their second-run exit-code checks. All four commands exited 0.

Observed drill output excerpts

```text
Unsigned certificate request verified
Expected failure verified: missing_lookup
Expected failure verified: cycle
Drift pass 1 exit 2
Drift pass 2 exit 0
Drift correction verified
```

The server reported `store` for reports. Its report directory contained a report file. The agent's latest report and summary files existed, and `puppet facts show` succeeded. The temporary certificate request was absent after cleanup.

The macOS check compiled a synthetic Darwin catalog, validated the rendered plist and rejected missing Xcode tools. No catalog was applied to a physical Mac. Linux package and service management are disabled in the container lab. Native package installation, service enforcement, launchd startup and native idempotence remain unverified.

## Evidence to capture

- Save the quality gate summary and the two zero-change agent runs.
- Capture the four drill results and the generated plist validation.
- After publishing, capture the GitHub Actions quality and convergence jobs.
- Redact host identifiers, certificate material, credentials and sensitive report contents before sharing.
