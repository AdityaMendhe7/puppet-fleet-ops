# Puppet Fleet Ops

A standalone Puppet control repository and local certificate-based lab. Phase 1 establishes the control repository and a real Puppet Server with Debian and Rocky Linux agents. Role and profile classification, macOS management, and the remaining features are planned for later phases.

## Architecture

```mermaid
flowchart LR
  Git[Control repo branches] -->|r10k deploy| Env[Puppet environments]
  Env --> Server[Puppet Server and CA]
  Debian[Debian agent] -->|CSR and catalog request over TLS| Server
  Rocky[Rocky Linux agent] -->|CSR and catalog request over TLS| Server
  Server -->|Signed certificate and catalog| Debian
  Server -->|Signed certificate and catalog| Rocky
```

The local lab bind-mounts this checkout as the production environment. The r10k path is for a separately managed Puppet Server. Both agents keep their SSL state in separate Docker volumes. Certificate requests require manual approval.

## Repository layout

| Path | Purpose |
| --- | --- |
| `environment.conf` | Environment manifest and module paths |
| `hiera.yaml`, `data/` | Hiera 5 hierarchy and YAML data |
| `manifests/site.pp` | Entry point for the Phase 1 catalog |
| `site-modules/fleet_bootstrap/` | Minimal managed file used to verify catalog delivery |
| `Puppetfile` | Pinned Forge dependencies for r10k |
| `r10k.yaml.example` | Example control-repository source configuration |
| `compose.yaml`, `lab/` | Puppet Server and two Linux agent images |
| `scripts/verify-lab.sh` | Two agent runs and an idempotence check |

Hiera checks node data, a signed `pp_role` certificate extension, OS family, then common data. The role data file is an example for future classification. The lab certificates do not carry a role extension. The Debian node has a node-specific override and Rocky uses its OS-family value.

## Local lab

Requirements are Docker Engine with Compose v2, network access to Docker Hub and Puppet's package repositories, and enough memory for Puppet Server. The images use the Puppet 8 package stream. Base image tags and package patch versions can change. Pin image digests and package versions for a reproducible production build.

```bash
docker compose config --quiet
docker compose build
docker compose up -d
docker compose ps
docker compose logs --tail=60 puppet
```

Wait for Puppet Server to finish starting. The server is exposed on loopback port 8140. Agents connect to the Compose hostname `puppet`.

### Request and sign certificates

Run each agent once to submit its certificate signing request. An unsigned request is expected to return a nonzero exit code.

```bash
docker compose exec -T agent-debian puppet agent --test --waitforcert 0 --server puppet --certname agent-debian
docker compose exec -T agent-rocky puppet agent --test --waitforcert 0 --server puppet --certname agent-rocky
docker compose exec -T puppet puppetserver ca list
```

Verify the two certnames before signing. Autosigning is disabled.

```bash
docker compose exec -T puppet puppetserver ca sign --certname agent-debian
docker compose exec -T puppet puppetserver ca sign --certname agent-rocky
docker compose exec -T puppet puppetserver ca list --all
```

### Verification

```bash
docker compose exec -T puppet puppet parser validate \
  /etc/puppetlabs/code/environments/production/manifests/site.pp \
  /etc/puppetlabs/code/environments/production/site-modules/fleet_bootstrap/manifests/init.pp
ruby -c Puppetfile
bash scripts/verify-lab.sh
```

The parser should exit successfully and Ruby should print `Syntax OK`. The first agent pass can return 0 or 2, and the second must return 0 with no changes. The script prints the managed file on each agent. Expect `Managed by puppet-fleet-ops on agent-debian` and `Managed by puppet-fleet-ops on RedHat family`.

Capture the signed certificate list and the second successful run for portfolio evidence. Do not publish private keys or the contents of the SSL volumes.

The following optional lookup check uses the agent's facts to explain the OS-family value.

```bash
docker compose exec -T agent-rocky facter --json | \
  docker compose exec -T puppet sh -c 'cat > /tmp/agent-rocky-facts.json'
docker compose exec -T puppet puppet lookup fleet_bootstrap::message \
  --environment production --node agent-rocky --facts /tmp/agent-rocky-facts.json --explain
```

Expect the RedHat hierarchy entry to return the Rocky message. A standalone lookup does not reproduce the agent's signed trusted context. The real catalog run above verifies the Debian node override.

### Observed Phase 1 verification

On 2026-12-21, the lab ran on Docker Desktop on an ARM64 Mac. Puppet Server 8.7.0 and Puppet agents 8.10.0 were observed. Both requests were manually signed, both agents received catalogs, and the second runs returned exit code 0. Debian received its node override and Rocky received the RedHat-family value. Puppet parser validation, `ruby -c Puppetfile`, Compose configuration validation, and shell syntax checks passed.

The lab agents ran in Linux containers. No Puppet catalog was applied to macOS. A disposable container with r10k 5.0.3 successfully deployed the production and development branches with `-p` from a local Git remote. The lab server itself uses the bind-mounted checkout.

### Stop and reset

```bash
docker compose down
```

This preserves the lab CA and agent certificates. To discard the lab's certificates and start over, use `docker compose down --volumes`. The next startup requires new requests and signing.

## Environments and r10k

Use branches named `production` and `development`. Work on development, review changes, then merge into production. r10k maps branch names to environment directories and installs the pinned Puppetfile modules.

On a separately managed Puppet Server, install r10k and configure a Git remote accessible to its service account. Copy `r10k.yaml.example` to a protected configuration path, replace the remote URL, and ensure the service account can write the cache and environment directories.

```bash
cp r10k.yaml.example /etc/puppetlabs/r10k/r10k.yaml
# Edit the remote URL before deploying.
r10k -c /etc/puppetlabs/r10k/r10k.yaml deploy environment -p
```

Expect `production` and `development` directories under the configured `basedir`, each with a `modules/` directory. Set the server's `environmentpath` to that same directory. The Compose lab mounts the current checkout directly and does not run r10k or install the Forge modules. Phase 1 does not use those modules in its catalog.

## Limits

This phase manages one harmless file on Linux. macOS application, role classification, Hiera encryption, and the full test and CI suites belong to later phases. No secrets or CA keys belong in Git.
