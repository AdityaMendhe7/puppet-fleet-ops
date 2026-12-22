#!/usr/bin/env bash
set -euo pipefail

mkdir -p /etc/puppetlabs/puppet/eyaml
cp /lab/eyaml/*.pem /etc/puppetlabs/puppet/eyaml/
chown -R puppet:puppet /etc/puppetlabs/puppet/eyaml
chmod 600 /etc/puppetlabs/puppet/eyaml/private_key.pkcs7.pem

# Docker's named volumes start with root ownership.
mkdir -p /etc/puppetlabs/puppetserver/ca /etc/puppetlabs/puppet/ssl
chown -R puppet:puppet /etc/puppetlabs/puppetserver/ca /etc/puppetlabs/puppet/ssl
sed -i 's|^JAVA_ARGS=.*|JAVA_ARGS="-Xms256m -Xmx768m -Djruby.logger.class=com.puppetlabs.jruby_utils.jruby.Slf4jLogger"|' /etc/default/puppetserver
exec puppetserver foreground
