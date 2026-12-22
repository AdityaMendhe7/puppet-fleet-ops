FROM rockylinux:9

RUN set -eux; \
    dnf install -y ca-certificates curl-minimal; \
    curl -fsSLo /tmp/puppet-release.rpm https://yum.puppet.com/puppet8-release-el-9.noarch.rpm; \
    dnf install -y /tmp/puppet-release.rpm; \
    dnf install -y puppet-agent; \
    dnf clean all; \
    rm -f /tmp/puppet-release.rpm
ENV PATH="/opt/puppetlabs/bin:${PATH}"
CMD ["sleep", "infinity"]
