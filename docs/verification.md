# Verification record

Observed locally on 2026-12-22 using Docker Desktop and a disposable Puppet Server with Debian and Rocky agents. GitHub-hosted workflow execution and branch protection have not been verified.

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
