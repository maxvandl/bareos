# Bareos director Dockerfile

ARG UBUNTU_VERSION=26.04
# Base images pinned by digest; UBUNTU_VERSION selects the variant:
# 26.04 = latest release (default), 24.04 = previous LTS
FROM ubuntu:24.04@sha256:168a88cc61bdd95c8f871e3903d4e0a525e340c2b28a70dadd6d1503ecc7c391 AS base-24.04
FROM ubuntu:26.04@sha256:a8417def3fc37c2d8cf513fe69ef871d415a45a27847779fae461c5047710edd AS base-26.04
# hadolint ignore=DL3006
FROM base-${UBUNTU_VERSION}
ARG UBUNTU_VERSION

LABEL maintainer="MAYANGINDEX LLC" \
      org.opencontainers.image.description="Bareos Director with PostgreSQL catalog support" \
      org.opencontainers.image.source="https://github.com/maxvandl/bareos" \
      org.opencontainers.image.licenses="MIT"

ARG PG_CLIENT_VERSION=19
ENV TZ="UTC"
ENV DEBIAN_FRONTEND=noninteractive
ENV BAREOS_DPKG_CONF="bareos-database-common bareos-database-common"

SHELL ["/bin/bash", "-o", "pipefail", "-c"]

# Bareos packages come from the "bareos-debs" build context (see packages/Dockerfile)
# hadolint ignore=DL3008
RUN --mount=type=bind,from=bareos-debs,target=/debs \
    apt-get update -qq \
 && apt-get -qq -y install --no-install-recommends curl tzdata gnupg ca-certificates jq \
 && install -d -m 0755 /etc/apt/keyrings \
 && echo "deb [trusted=yes] file:/debs ./" > /etc/apt/sources.list.d/bareos.list \
  # PostgreSQL client matching the catalog server major (pg_dump for BackupCatalog)
 && curl -fsSL https://www.postgresql.org/media/keys/ACCC4CF8.asc -o /tmp/pgdg.asc \
 && gpg --show-keys --with-colons /tmp/pgdg.asc | grep -q "^fpr:*B97B0AFCAA1A47F044F244A07FCC7D46ACCC4CF8:" || { echo "PGDG key fingerprint mismatch" >&2; exit 1; } \
 && gpg --dearmor -o /etc/apt/keyrings/pgdg.gpg < /tmp/pgdg.asc \
 && echo "deb [signed-by=/etc/apt/keyrings/pgdg.gpg] https://apt.postgresql.org/pub/repos/apt $(. /etc/os-release && echo "${VERSION_CODENAME}")-pgdg main" \
    > /etc/apt/sources.list.d/pgdg.list \
 && echo "${BAREOS_DPKG_CONF}/dbconfig-install boolean false" \
    | debconf-set-selections \
 && echo "${BAREOS_DPKG_CONF}/install-error select ignore" \
    | debconf-set-selections \
 && echo "${BAREOS_DPKG_CONF}/database-type select pgsql" \
    | debconf-set-selections \
 && echo "${BAREOS_DPKG_CONF}/missing-db-package-error select ignore" \
    | debconf-set-selections \
 && echo 'postfix postfix/main_mailer_type select No configuration' \
    | debconf-set-selections \
 && apt-get update -qq \
 && apt-get install -qq -y --no-install-recommends \
    bareos "postgresql-client-${PG_CLIENT_VERSION}" bareos-tools \
 && apt-get clean \
 && rm -rf /var/lib/apt/lists/* /tmp/*.asc /etc/apt/sources.list.d/bareos.list \
    /etc/ssl/private/ssl-cert-snakeoil.key /etc/ssl/certs/ssl-cert-snakeoil.pem \
 && dpkg-query -W -f='${Version}\n' bareos-director > /etc/bareos-version

RUN tar czf /bareos-dir.tgz /etc/bareos

COPY admin.conf /usr/local/share/bareos/admin.conf
COPY --chmod=0755 webhook-notify /usr/local/bin/webhook-notify
COPY --chmod=0755 docker-entrypoint.sh /docker-entrypoint.sh

EXPOSE 9101

VOLUME /etc/bareos

ENTRYPOINT ["/docker-entrypoint.sh"]
CMD ["/usr/sbin/bareos-dir", "-u", "bareos", "-f"]
