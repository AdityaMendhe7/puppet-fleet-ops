# Puppet Fleet Ops

A standalone Puppet control repository for a small Linux and macOS fleet. The current phase adds custom Puppet language features to the role and profile architecture, including a service-manager fact, typed configuration resources and EPP templates. The macOS role is a scaffold until Phase 4.

## Architecture

```mermaid
flowchart LR
  Git[Production and development branches] -->|r10k| Env[Puppet environments]
  Env --> Server[Puppet Server and CA]
  Debian[Debian agent] -->|Signed web_server role| Server
  Rocky[Rocky agent] -->|Signed linux_base role| Server
  Server -->|Catalogs over TLS| Debian
  Server -->|Catalogs over TLS| Rocky
```

The Compose lab bind-mounts the checkout's control-repo files into the production environment. It uses a fresh lab CA under the Compose project name `puppet-fleet-ops-phase2`. The checkout is mounted read-only as a single directory so Git changes do not leave stale individual bind mounts. The encryption keys live outside the checkout and are mounted separately.

## Repository layout

| Path | Purpose |
| --- | --- |
| `manifests/site.pp` | Selects and includes exactly one allowed role |
| `site-modules/role/` | Linux base, web server and macOS role scaffold |
| `site-modules/profile/` | Typed Linux profiles and module-level Hiera defaults |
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

Capture the language check output and the second agent runs for portfolio evidence. The cached Debian catalog was also checked for `backup: false` on the generated nginx file. The launchd template and Darwin fact branch were tested with synthetic inputs only. No macOS agent or launchd service was run.

### Lab safety and limits

The two lab nodes set `manage_packages` and `manage_services` to false because the containers do not run systemd. Configuration files are still managed. Package installation, service startup, effective SSH settings, nginx configuration validation and live firewall enforcement were not tested. No catalog has been applied to macOS.

The firewall profile replaces the host nftables ruleset with a default-deny input policy. Review all required ports, existing rules and out-of-band access before enabling it on a host. SSH hardening disables root login and password authentication by default. Verify working key-based access and the distribution's drop-in includes before applying. Validate service and package names against the target OS and repository configuration.

```bash
docker compose down
```

This preserves the lab CA and agent certificates.

## Environments and r10k

Work on `development`, review changes and merge into `production`. On a separately managed Puppet Server, configure the source URL and writable cache/environment directories in a protected r10k configuration.

```bash
cp r10k.yaml.example /etc/puppetlabs/r10k/r10k.yaml
# Edit the remote URL before deployment.
r10k -c /etc/puppetlabs/r10k/r10k.yaml deploy environment -p
```

The lab mounts the checkout directly. Phase 1 verified r10k deployment from a local Git remote in a disposable container. The current lab does not install Forge modules and the Phase 2 profiles use built-in Puppet resources.
