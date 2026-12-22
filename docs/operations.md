# Operations and troubleshooting

Run the drills only against the disposable Compose lab. Start it and sign the lab requests using the README instructions. The script creates a uniquely named unsigned request, cleans it up, checks two failed catalogs with noop, and changes one lab marker before verifying repair.

```bash
bash scripts/verify-drills.sh
```

Expect `Unsigned certificate request verified`, two expected failures, drift exit codes 2 then 0, and `Drift correction verified`.

## 1. Unsigned certificate

The drill requests a new certificate with a unique name and leaves it unsigned. Inspect pending requests on the lab server.

```bash
docker compose exec -T puppet puppetserver ca list
docker compose exec -T puppet puppetserver ca list --all
```

An agent that cannot retrieve a signed certificate cannot fetch a catalog. Check connectivity, clock synchronization, certname, CA trust and the request fingerprint. Inspect requested extensions before signing an authorized node. The drill removes its own request when it exits. Never sign an unknown request to clear an error.

## 2. Catalog compilation failure

The drill applies `tests/fixtures/missing_lookup.pp` with noop. Its required Hiera key is absent. Inspect the failure and trace the key through the hierarchy.

```bash
bash scripts/explain-lab.sh
docker compose exec -T puppet puppet lookup profile::logrotate::retention --environment production --node agent-debian --explain
```

Check the environment, data paths, interpolation and expected type. Supply the required value at the appropriate level or correct the lookup. Recompile and run the quality gate before promotion. The CLI lookup does not recreate a remote agent's signed role.

## 3. Dependency cycle

The drill evaluates `tests/fixtures/cycle.pp` in noop mode. Each file requires the other. Compare it with `tests/fixtures/cycle_fixed.pp`.

```bash
bash scripts/verify-language.sh
```

Read the cycle path in the error, remove the reverse relationship and retain the intended ordering. Review refresh notifications as well as ordering edges. The fixed fixture is verified in noop mode.

## 4. Configuration drift

The drill changes only the lab Debian marker file, then runs the agent twice. Puppet restores the managed content on the first run and reports no changes on the second.

```bash
docker compose exec -T agent-debian cat /etc/puppet-fleet-ops.txt
bash scripts/verify-lab.sh
```

Inspect the report for the changed resource and the source of its desired content. Investigate the actor or process that changed the file. Update Hiera or the profile through review if the intended configuration has changed.

## Reports and visibility

On an agent, inspect the latest report and summary paths with:

```bash
puppet config print lastrunreport --section agent
puppet config print lastrunfile --section agent
puppet facts show
```

On the Puppet Server, inspect the report configuration and directory:

```bash
puppet config print reports --section server
puppet config print reportdir --section server
```

The lab uses local report storage. Check server logs with `docker compose logs --tail=100 puppet`. Reports can contain sensitive resource data. Restrict access and redact before sharing. For a larger fleet, forward reports to PuppetDB or an approved reporting service, alert on failed runs and stale last-seen timestamps, and set retention. PuppetDB is not deployed in this lab.
