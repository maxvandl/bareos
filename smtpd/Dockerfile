# Postfix SMTP relay for Bareos job reports
ARG UBUNTU_VERSION=26.04
# Base images pinned by digest; UBUNTU_VERSION selects the variant:
# 26.04 = latest release (default), 24.04 = previous LTS
FROM ubuntu:24.04@sha256:b70dd3c4c01054b2d52f59986b17a9b070612a0a8eee1bc8a8dde885bd120e18 AS base-24.04
FROM ubuntu:26.04@sha256:a8417def3fc37c2d8cf513fe69ef871d415a45a27847779fae461c5047710edd AS base-26.04
# hadolint ignore=DL3006
FROM base-${UBUNTU_VERSION}
ARG UBUNTU_VERSION

LABEL maintainer="MAYANGINDEX LLC" \
      org.opencontainers.image.description="Postfix relay for Bareos job reports" \
      org.opencontainers.image.source="https://github.com/maxvandl/bareos" \
      org.opencontainers.image.licenses="MIT"

ENV TZ="UTC"
ENV DEBIAN_FRONTEND=noninteractive

SHELL ["/bin/bash", "-o", "pipefail", "-c"]

# hadolint ignore=DL3008
RUN echo 'postfix postfix/main_mailer_type select No configuration' | debconf-set-selections \
 && apt-get update -qq \
 && apt-get -qq -y install --no-install-recommends postfix libsasl2-modules ca-certificates tzdata \
 && apt-get clean \
 && rm -rf /var/lib/apt/lists/*

COPY --chmod=0755 docker-entrypoint.sh /docker-entrypoint.sh

EXPOSE 8025

ENTRYPOINT ["/docker-entrypoint.sh"]
CMD ["postfix", "start-fg"]
