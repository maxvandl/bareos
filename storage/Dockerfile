# Bareos storage daemon Dockerfile

ARG UBUNTU_VERSION=26.04
# Base images pinned by digest; UBUNTU_VERSION selects the variant:
# 26.04 = latest release (default), 24.04 = previous LTS
FROM ubuntu:24.04@sha256:541f4bc68ba6724c7bbf055e3f8e9fd1be134f690a5521a22e7904249ed82f09 AS base-24.04
FROM ubuntu:26.04@sha256:a8417def3fc37c2d8cf513fe69ef871d415a45a27847779fae461c5047710edd AS base-26.04
# hadolint ignore=DL3006
FROM base-${UBUNTU_VERSION}
ARG UBUNTU_VERSION

LABEL maintainer="MAYANGINDEX LLC" \
      org.opencontainers.image.description="Bareos Storage Daemon" \
      org.opencontainers.image.source="https://github.com/maxvandl/bareos" \
      org.opencontainers.image.licenses="MIT"

ENV TZ="UTC"
ENV DEBIAN_FRONTEND=noninteractive

SHELL ["/bin/bash", "-o", "pipefail", "-c"]

# Bareos packages come from the "bareos-debs" build context (see packages/Dockerfile)
# hadolint ignore=DL3008
RUN --mount=type=bind,from=bareos-debs,target=/debs \
    apt-get update -qq \
 && apt-get -qq -y install --no-install-recommends tzdata ca-certificates \
 && echo "deb [trusted=yes] file:/debs ./" > /etc/apt/sources.list.d/bareos.list \
 && apt-get update -qq \
 && apt-get install -qq -y --no-install-recommends \
    bareos-storage bareos-tools bareos-storage-tape mtx scsitools \
    sg3-utils mt-st bareos-storage-droplet \
 && apt-get clean \
 && rm -rf /var/lib/apt/lists/* /etc/apt/sources.list.d/bareos.list \
 && dpkg-query -W -f='${Version}\n' bareos-storage > /etc/bareos-version

RUN tar czf /bareos-sd.tgz /etc/bareos/bareos-sd.d

COPY --chmod=0755 docker-entrypoint.sh /docker-entrypoint.sh

EXPOSE 9103

VOLUME /etc/bareos
VOLUME /var/lib/bareos/storage

ENTRYPOINT ["/docker-entrypoint.sh"]
CMD ["/usr/sbin/bareos-sd", "-u", "bareos", "-f"]
