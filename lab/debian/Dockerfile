FROM debian:bookworm-slim

ENV DEBIAN_FRONTEND=noninteractive
RUN set -eux; \
    echo '#!/bin/sh' > /usr/sbin/policy-rc.d; \
    echo 'exit 101' >> /usr/sbin/policy-rc.d; \
    chmod +x /usr/sbin/policy-rc.d; \
    apt-get update; \
    apt-get install -y --no-install-recommends ca-certificates curl; \
    curl -fsSLo /tmp/puppet-release.deb https://apt.puppet.com/puppet8-release-bookworm.deb; \
    dpkg -i /tmp/puppet-release.deb; \
    apt-get update; \
    apt-get install -y --no-install-recommends puppet-agent; \
    rm -rf /var/lib/apt/lists/* /tmp/puppet-release.deb
ENV PATH="/opt/puppetlabs/bin:${PATH}"
CMD ["sleep", "infinity"]
