# Puppet Fleet Ops

A Puppet control repository for managing a mixed Linux and macOS fleet. It demonstrates how to classify nodes, enforce configuration, test catalogs and verify convergence with a real Puppet Server and two Linux agents.

The local lab runs Debian and Rocky Linux in Docker. The macOS build-agent role is validated with Darwin facts and a rendered launchd plist. Native macOS deployment remains unverified.

## Project highlights

- **Puppet architecture** — Roles and profiles, typed parameters, Hiera precedence, module defaults and CA-signed role extensions.
- **Configuration management** — SSH hardening, users, sudo, time synchronization, nftables, log rotation, monitoring and nginx.
- **Puppet language** — Custom facts, a validation function, defined types, type aliases, EPP templates and resource relationships.
- **macOS support** — Homebrew providers, managed host and SSH entries, guarded Xcode preferences and an opt-in launchd job.
- **Quality and operations** — Catalog tests, CI workflows, idempotence checks and four troubleshooting drills.

## Quick start

For a first local quality run, install Docker and run from the repository root.

~~~bash
bash scripts/setup-test-modules.sh
docker build -f lab/quality/Dockerfile -t puppet-fleet-ops-quality:local .
docker run --rm -v "$PWD:/repo" puppet-fleet-ops-quality:local
~~~

The quality gate runs Puppet and EPP validation, linting, fact tests and rspec-puppet. The expected result is 37 examples and 0 failures. For a live server and agents, follow the [local lab setup](#local-lab) and [certificate signing](#sign-the-lab-certificates).

## Project evidence

The [verification record](docs/verification.md) captures observed test and convergence output. The [operations guide](docs/operations.md) explains the certificate, compilation, dependency-cycle and drift drills. The [concept map](#puppet-concepts-in-this-repository) connects Puppet features to their implementation.

### Lab screenshots

These screenshots show sanitized verification reports rendered from the real local lab and quality-gate output on 2026-12-22. They summarize the command results and omit certificate material and private data.

**Linux convergence** — Debian and Rocky each completed two agent runs, with zero changes on the second run.

![Linux convergence verification report](docs/images/linux-convergence.png)

**Quality and recovery** — The catalog tests passed and the drift drill returned changes followed by a clean run.

![Quality and recovery verification report](docs/images/quality-and-recovery.png)

## Architecture

```mermaid
flowchart LR
  Git[Control repository] -->|r10k in deployment| Env[Puppet environments]
  Env --> Server[Puppet Server and CA]
  Hiera[Hiera data and module defaults] --> Server
  Debian[Debian agent] -->|TLS request and signed role| Server
  Rocky[Rocky agent] -->|TLS request and signed role| Server
  Server -->|Web catalog| Debian
  Server -->|Linux base catalog| Rocky
  Debian -->|Run reports| Reports[Report storage]
  Rocky -->|Run reports| Reports
  Reports --- Server
```

The Compose lab bind-mounts the checkout's control-repo files into the production environment. It uses a fresh lab CA under the Compose project name `puppet-fleet-ops-phase2`. The checkout is mounted read-only as a single directory so Git changes do not leave stale individual bind mounts. The encryption keys live outside the checkout and are mounted separately.

## Repository layout

| Path | Purpose |
| --- | --- |
| `manifests/site.pp` | Selects and includes exactly one allowed role |
| `site-modules/role/` | Linux base, web server and macOS build-agent roles |
| `site-modules/profile/` | Typed Linux and macOS profiles and module-level Hiera defaults |
| `site-modules/fleet/` | Custom fact, function, defined types, type aliases and EPP templates |
| `tests/` | Language assertions, fact unit tests and safe failure fixtures |
| `hiera.yaml`, `data/` | Encrypted, node, role, OS and common data |
| `examples/secrets.eyaml.example` | Encrypted example whose matching key is excluded from Git |
| `Puppetfile`, `r10k.yaml.example` | Pinned Forge dependencies and r10k source example |
| `compose.yaml`, `lab/` | Puppet Server and Debian/Rocky agents |
| `scripts/` | Lab key setup, convergence checks and lookup explanations |

## Classification and data

The CA-signed `pp_role` extension takes precedence. If it is absent, `fleet::role` is read from administrator-controlled Hiera inventory. Unknown roles fail compilation. The lab requests `web_server` for Debian and `linux_base` for Rocky. Inspect and authorize the requested extension before signing. A CSR is not itself proof that a node should receive a role.

After the encrypted data level, lookup searches node data by trusted certname, role data by signed `pp_role`, OS-family data, and common data. If no environment value exists, Puppet can use the profile module's own data. First-found lookup is used for these parameters.

For example, the Debian node sets log rotation to 5 weeks, overriding the web role's 10 and common's 7. Rocky uses the Linux role's 14 weeks. The web role adds nginx and permits TCP port 80 in its firewall data.

Linux profiles cover base files and packages, SSH drop-ins, accounts, sudo rules, chrony, nftables, log rotation, node exporter and nginx. Package and service names vary by distribution. The Rocky node exporter package may require an additional configured repository and a matching service name.

## Local lab

Requirements are Docker with Compose v2, OpenSSL, Python 3, Ruby for syntax checks, and network access to the image and Puppet package repositories for the first build. Allocate sufficient Docker memory for Puppet Server.

Generate a disposable encryption key pair and training data before starting:

```bash
bash scripts/setup-lab-keys.sh
docker compose config --quiet
docker compose build
docker compose up -d
docker compose logs --tail=60 puppet
```

The setup script refuses to overwrite existing keys. It creates a sibling `.puppet-fleet-ops-lab-secrets/` directory and ignored `data/secrets.eyaml`. The server copies the keys into its protected configuration directory at startup. The committed encrypted example is illustrative and requires its matching key, which is excluded from Git. Newly generated keys cannot decrypt it. The local training value is not a real credential.

For real deployments, provision keys through a secret manager with restricted access and backups. Never commit private keys. `Sensitive` redacts routine output and does not by itself encrypt values in catalogs or protect every log.

### Sign the lab certificates

Wait until the server is ready. These first requests return nonzero while unsigned.

```bash
docker compose exec -T agent-debian puppet agent --test --waitforcert 0 --server puppet --certname agent-debian
docker compose exec -T agent-rocky puppet agent --test --waitforcert 0 --server puppet --certname agent-rocky
docker compose exec -T puppet puppetserver ca list
```

Compare the requested fingerprints and inspect the requested role extensions before signing:

```bash
docker compose exec -T puppet openssl req -in /etc/puppetlabs/puppetserver/ca/requests/agent-debian.pem -noout -text
docker compose exec -T puppet openssl req -in /etc/puppetlabs/puppetserver/ca/requests/agent-rocky.pem -noout -text
docker compose exec -T puppet puppetserver ca sign --certname agent-debian
docker compose exec -T puppet puppetserver ca sign --certname agent-rocky
docker compose exec -T puppet puppetserver ca list --all
```

Existing certificates cannot acquire new extensions by editing the CSR file. Phase 2 uses separate lab volumes from Phase 1. For a clean Phase 2 CA, `docker compose down --volumes` deletes the lab's certificates and requires new requests.

### Verification

```bash
docker compose exec -T puppet bash -c 'find /etc/puppetlabs/code/environments/production/{manifests,site-modules} -name "*.pp" -print0 | xargs -0 puppet parser validate'
ruby -c Puppetfile
bash scripts/verify-lab.sh
bash scripts/explain-lab.sh
docker compose exec -T puppet puppet lookup profile::base::example_token --environment production --render-as s
```

Parser validation should exit 0 and Ruby should print `Syntax OK`. The verification script runs each agent twice, requires exit code 0 on the second run, and checks the managed files, role-specific nginx configuration, log rotation values and Debian's demo account and sudo rule. The lookup should print `Sensitive [value redacted]`.

The explanation script supplies Debian facts and local identity fields to `puppet lookup --explain`. It shows the node override, OS service name and module default. CLI lookups do not recreate a remote agent's signed role extension. The actual server-issued catalogs verify role data separately.

### Observed Phase 2 verification

On 2026-12-21, Puppet Server and both Linux agents compiled and applied catalogs in Docker Desktop. Both second runs returned 0. The lab verified the node override, role-specific nginx and log rotation settings, the demo account and sudo rule. Parser validation, YAML parsing, shell syntax checks, Puppetfile Ruby syntax and the lookup explanation passed. The training value decrypted as `Sensitive`. A disposable web catalog also compiled with package and service management enabled, without applying it.

Capture the signed certificate list, lookup explanation and second-run output as portfolio evidence. Avoid capturing private keys or decrypted secrets.

## Phase 3 language features

| Concept | Demonstration |
| --- | --- |
| Custom fact | `fleet_service_manager` reports systemd, launchd, unavailable or unknown. The Linux profile guards service management with it. |
| Custom function | `fleet::server_name` normalizes and validates DNS names before nginx rendering. The nginx default name `_` is allowed. |
| Defined type | `fleet::app_config` manages a root-owned file and optionally notifies its service. |
| Type aliases | `Fleet::File_mode` checks file modes. `Fleet::Launchd_job` defines the launchd template input. |
| EPP | nginx and SSH use templates in active Linux catalogs. The launchd plist template is rendered in tests and reserved for Phase 4 integration. |
| Relationships | Profiles use `require`, `before`, `notify`, `subscribe`, `->` and `~>`. Role containment and named `fleet::anchor` boundaries order the Linux profiles. |
| Collection | A file collector disables filebucket backups for files tagged `fleet_managed_config`. |
| Language constructs | The time-sync profile checks OS family and the base profile checks the service manager. Account resources use `each`, time server lines use `map`, and classification uses `lookup()`. |

Facts are reported by the agent and can be changed by someone controlling it. The service-manager fact is diagnostic and helps guard service resources. It grants no role. The CA-signed `pp_role` extension is used for classification after an administrator approves the CSR. The Hiera inventory fallback is controlled by repository administrators. Protect the CA and review role assignments.

Exported resources are deferred because the lab has no PuppetDB. The collector here acts on resources in the current catalog.

### Phase 3 verification

With the lab started and certificates signed as described above, run

```bash
docker compose exec -T puppet bash -c 'find /etc/puppetlabs/code/environments/production/{manifests,site-modules} -name "*.pp" -print0 | xargs -0 puppet parser validate'
docker compose exec -T puppet bash -c 'for f in /etc/puppetlabs/code/environments/production/site-modules/fleet/templates/*.epp; do puppet epp validate "$f" || exit 1; done'
ruby -c site-modules/fleet/lib/facter/fleet_service_manager.rb
ruby tests/fact_test.rb
bash scripts/verify-language.sh
bash scripts/verify-lab.sh
```

Expect `Syntax OK`, two passing Ruby tests, `Fleet language assertions passed`, expected failures for invalid names, modes and the cycle, and successful fixed ordering and notification checks. The lab script requires zero changes on each agent's second run. It also checks the managed service-manager value is `unavailable` in these containers.

The cycle fixture declares two files that each require the other. The fixed fixture removes the reverse edge so the first file precedes the second. Both are run with `--noop` by the verification script. Never apply the failure fixtures to a production node.

Capture the language check output and the second agent runs for portfolio evidence. The cached Debian catalog was also checked for `backup: false` on the generated nginx file. The launchd template was tested with synthetic inputs. Phase 4 adds the build-agent profile.

## Phase 4 macOS build agents

`profile::macos_base` manages Homebrew formulae and casks from Hiera, selected host entries and an SSH client drop-in. `profile::mac_build_agent` can manage an Xcode preference for the build user and a system launchd heartbeat. The daemon runs as the configured non-root account and writes a timestamp under `/Library/Application Support/PuppetFleetOps/state/`.

The role's sample package list includes Git, jq and Visual Studio Code. Remove the GUI cask for headless machines. The pinned [Homebrew Puppet provider](https://forge.puppet.com/modules/thekevjames/homebrew) supplies the `brew` and `brewcask` providers. Deploy the Puppetfile dependencies through r10k before managing packages.

### Prerequisites and opt-in

- Provision Homebrew with a non-root owner at its standard Apple Silicon or Intel prefix. The catalog does not install Homebrew.
- Provision the build account and its home directory through your device management process. The catalog does not create accounts.
- Run the Puppet agent with the privileges needed for system files and LaunchDaemons.
- Review the package list and cask installer requirements. GUI casks may require interaction or MDM deployment.
- Check that `/etc/ssh/ssh_config` includes `/etc/ssh/ssh_config.d/*`.

Preferences and the heartbeat are disabled in the shared defaults. After provisioning, adapt `examples/mac-build-node.yaml` into `data/nodes/<certname>.yaml`. Replace the sample account and home with real values. For a signed role, request `pp_role: mac_build_agent` in the agent's CSR attributes before its first request and review the extension at the CA. Role-specific Hiera data requires that signed extension.

The optional `fleet_xcode_cli_tools` fact checks the selected developer directory using `xcode-select -p`. When required, a missing selection fails catalog compilation. It does not install or accept Xcode licenses.

### macOS verification

With the local lab running, run

```bash
bash scripts/verify-macos.sh
ruby tests/xcode_fact_test.rb
```

The script downloads the pinned provider into a disposable container directory and verifies its SHA-256. It compiles catalogs using synthetic Darwin facts and signed-role context. It checks package providers, host entries, preference guards, launchd resources and file permissions. It also checks the missing-tools guard and default opt-outs. The rendered plist is parsed and, when available, checked with `plutil`.

Expect `Synthetic Darwin catalog compiled`, `Launchd plist structure verified`, `Missing Xcode tools rejected` and `Default opt-out catalog verified`. On macOS, `plutil` should report `OK`.

On 2026-12-22, synthetic catalogs compiled in the Linux lab, the generated plist passed macOS `plutil -lint`, and the Xcode fact unit tests passed. Puppet parser and EPP validation and the Linux regression checks passed. The host's read-only `xcode-select -p` returned `/Library/Developer/CommandLineTools`.

**No Puppet catalog was applied to a physical Mac.** Homebrew installs, launchd startup, user preferences, host-file changes and native idempotence remain unverified. Phase 5 adds rspec-puppet coverage using simulated Darwin facts.

For a separately provisioned test Mac, first review a noop run:

```bash
sudo puppet agent --test --noop --detailed-exitcodes
```

Exit 0 means no changes and 2 means proposed changes. Review failures and proposed changes before any real run. Once explicitly approved for that test Mac, verify the heartbeat with

```bash
sudo launchctl print system/com.example.puppet-fleet.build-heartbeat
sudo cat '/Library/Application Support/PuppetFleetOps/state/heartbeat'
```

These native deployment commands have not been run by this project. Capture a redacted noop report and launchd status as evidence after native testing.

### Platform responsibilities

Linux profiles use systemd services and distribution packages. macOS uses launchd plists and Homebrew providers for the resources shown here. The launchd job uses a dedicated non-root user even though the system plist is root-owned. User preferences can depend on the user's login and management context, so verify them on the target Mac.

MDM or Jamf can provision devices, enforce enrollment and manage Apple configuration profiles. Puppet can manage the files, packages and services in its catalog. Coordinate ownership of settings to avoid competing management systems.

### Lab safety and limits

The two lab nodes set `manage_packages` and `manage_services` to false because the containers do not run systemd. Configuration files are still managed. Package installation, service startup, effective SSH settings, nginx configuration validation and live firewall enforcement were not tested. No catalog has been applied to macOS.

The firewall profile replaces the host nftables ruleset with a default-deny input policy. Review all required ports, existing rules and out-of-band access before enabling it on a host. SSH hardening disables root login and password authentication by default. Verify working key-based access and the distribution's drop-in includes before applying. Validate service and package names against the target OS and repository configuration.

```bash
docker compose down
```

This preserves the lab CA and agent certificates.

## Phase 5 quality gates

The quality gate validates Puppet and EPP syntax, checks Puppet and Ruby style, checks shell syntax, runs custom fact unit tests and compiles catalogs with rspec-puppet. The catalog tests cover Linux and Darwin roles, SSH hardening, sudo permissions, the configuration defined type, launchd resources, classification and the custom function.

The Linux fixtures come from rspec-puppet-facts for Debian and Rocky. Darwin coverage includes a FacterDB snapshot and a synthetic Apple Silicon fixture. These tests compile catalogs on Linux. Native macOS application remains unverified.

### Run locally

Use Ruby 3.2 and Bundler 2.4.19.

```bash
gem install bundler -v 2.4.19
bundle _2.4.19_ install
bash scripts/setup-test-modules.sh
bash scripts/quality.sh
```

Alternatively, with Docker installed

```bash
bash scripts/setup-test-modules.sh
docker build -f lab/quality/Dockerfile -t puppet-fleet-ops-quality:local .
docker run --rm -v "$PWD:/repo" puppet-fleet-ops-quality:local
```

The setup script downloads the pinned Homebrew provider and verifies its SHA-256. The quality image uses the checked-in lockfile. The internal site modules have no standalone metadata.json, so metadata-json-lint does not apply.

### Verification and evidence

On 2026-12-22 the quality gate passed with 37 rspec-puppet examples, four fact unit tests and eight assertions. Puppet lint and RuboCop reported no offenses. The existing lab checks exercise agent convergence and a second run with no changes.

With the local lab running, repeat the integration checks

```bash
bash scripts/verify-lab.sh
bash scripts/verify-language.sh
bash scripts/verify-macos.sh
```

The second run for each Linux agent must exit with code 0. The language checks should report the expected invalid-input and cycle failures. The macOS verification compiles synthetic catalogs and validates the generated plist. It does not install packages or start a LaunchDaemon on a Mac. The lab's Linux nodes disable package and service management, as described above.

Save the quality output and the second agent-run summaries as portfolio evidence. Redact hostnames and environment details before sharing logs publicly.

On 2026-12-22, the Docker quality image built successfully, the quality command passed, and all three lab verification scripts passed. Native macOS application and Linux package and service enforcement still require target-host testing.

## Phase 6 CI and code management

GitHub Actions runs the **Puppet quality** workflow on pushes and pull requests targeting `development` and `production`. The quality job builds the Ruby quality image and runs the Phase 5 gate. The convergence job starts a disposable Puppet Server and two agents, signs the checked-in lab role requests, and requires a zero-change second run on each agent. Both jobs use read-only repository permissions and a pinned checkout action. The lab generates temporary encryption keys on the runner and removes its own Compose volumes afterward.

The CI lab uses synthetic training data. Its automated signing is suitable only for the disposable lab. Real certificate requests require independent identity and role verification. The [verification record](docs/verification.md) links to the successful hosted runs.

### Local pre-commit hook

```bash
bash scripts/install-hooks.sh
git config --local --get core.hooksPath
```

The hook checks staged whitespace and Ruby and shell syntax. It reads staged file contents. Run the full quality gate from Phase 5 for Puppet validation and catalog tests. The installer preserves an existing custom hooks path by stopping for review.

### Review and promotion

1. Create a feature branch from `development` and open a pull request into `development`.
2. Review the code and require the quality and convergence jobs to pass.
3. Open a promotion pull request from `development` into `production`. Review the full change and merge after the checks pass.
4. Configure branch protection or repository rulesets in GitHub to require reviews and the two checks. These settings must be enabled in the repository settings.
5. On the authorized Puppet deployment host, configure r10k with the repository URL and protected cache and environment directories. Deploy the environments and verify the deployed revision.

```bash
r10k -c /etc/puppetlabs/r10k/r10k.yaml deploy environment -p
```

The workflow tests changes. Deployment is performed separately by the authorized operator or your configured Code Manager. Protect deployment credentials and review the environment mapping before promoting.

### Preview and apply

On the intended agent, preview a catalog and inspect the report before applying.

```bash
sudo puppet agent --test --noop --detailed-exitcodes
# After reviewing the preview and authorizing the changes:
sudo puppet agent --test --detailed-exitcodes
```

With detailed exit codes, 0 means no changes, 2 means changes, 4 means failures, and 6 means changes and failures. Exit 1 indicates a run error. A scheduled agent run uses the configured interval and environment. `--test` performs an immediate run with one-time testing defaults. A noop run can still contact the server and generate a report.

### Verification

```bash
bash scripts/install-hooks.sh
git config --local --get core.hooksPath
bash -n scripts/ci-lab.sh
bash -n .githooks/pre-commit
docker compose config --quiet
```

Expect `.githooks` from Git and exit code 0 from the syntax and Compose checks. On a fresh disposable lab with keys generated as described above, `bash scripts/ci-lab.sh` signs the lab requests and runs the convergence checks. It requires the lab to be running and will reject already signed agents. Capture the GitHub Actions job results and zero-change agent runs as evidence after pushing.

On 2026-12-22, the fresh local Compose lab signed both requests and passed the convergence checks. The hosted quality and convergence jobs also passed. Repository protection settings remain unverified.

## Environments and r10k

Work on `development`, review changes and merge into `production`. On a separately managed Puppet Server, configure the source URL and writable cache/environment directories in a protected r10k configuration.

```bash
cp r10k.yaml.example /etc/puppetlabs/r10k/r10k.yaml
# Edit the remote URL before deployment.
r10k -c /etc/puppetlabs/r10k/r10k.yaml deploy environment -p
```

The lab mounts the checkout directly. Phase 1 verified r10k deployment from a local Git remote in a disposable container. The normal lab does not install Forge modules. The Darwin compilation test loads the pinned Homebrew provider separately.

## Phase 7 operations and project reference

The [operations guide](docs/operations.md) covers unsigned certificates, missing Hiera data, dependency cycles, configuration drift and report inspection. The [verification record](docs/verification.md) contains observed local results and remaining limitations.

### Puppet concepts in this repository

| Concept | Location |
| --- | --- |
| Control repository and environments | `environment.conf`, `Puppetfile`, `r10k.yaml.example` |
| Classification and trusted extensions | `manifests/site.pp`, `lab/*/csr_attributes.yaml` |
| Roles and profiles | `site-modules/role/`, `site-modules/profile/` |
| Hiera hierarchy and module defaults | `hiera.yaml`, `data/`, `site-modules/profile/data/` |
| Encrypted data | `scripts/setup-lab-keys.sh`, `examples/secrets.eyaml.example` |
| Custom facts and function | `site-modules/fleet/lib/facter/`, `site-modules/fleet/functions/` |
| Defined types and type aliases | `site-modules/fleet/manifests/`, `site-modules/fleet/types/` |
| EPP templates | `site-modules/fleet/templates/` |
| Ordering, refresh and collectors | `site-modules/profile/manifests/`, `manifests/site.pp`, `tests/config_relationships.pp` |
| macOS Homebrew and launchd | `site-modules/profile/manifests/macos_base.pp`, `mac_build_agent.pp` |
| Unit and catalog tests | `tests/`, `spec/`, `scripts/quality.sh` |
| Convergence and failure drills | `scripts/verify-lab.sh`, `scripts/verify-drills.sh` |
| CI and promotion | `.github/workflows/quality.yml`, `.githooks/pre-commit` |

### Final verification

With the lab running and its certificates signed, run

```bash
bash scripts/verify-lab.sh
bash scripts/verify-drills.sh
bash scripts/verify-language.sh
bash scripts/verify-macos.sh
```

The drill script should report an unsigned request, missing lookup and cycle failures, and drift repair with exit codes 2 and 0. It changes a marker only inside the disposable Debian container. See the verification record for observed results.

### Production considerations

Use protected branches and reviewed promotions. Deploy with r10k or Puppet Enterprise Code Manager and verify the environment revision. For a larger fleet, evaluate Puppet Enterprise or OpenVox support, PuppetDB for inventory and reports, multiple compile servers behind a load balancer, and managed certificate and secret lifecycles. Integrate macOS enrollment and configuration profiles with MDM. Test native macOS and full Linux package/service enforcement on dedicated hosts before production rollout. Add report retention, alerting and recovery procedures.
