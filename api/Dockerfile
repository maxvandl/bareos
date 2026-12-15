# Bareos REST API Dockerfile
ARG UBUNTU_VERSION=26.04
# Base images pinned by digest; UBUNTU_VERSION selects the variant:
# 26.04 = latest release (default), 24.04 = previous LTS
FROM ubuntu:24.04@sha256:168a88cc61bdd95c8f871e3903d4e0a525e340c2b28a70dadd6d1503ecc7c391 AS base-24.04
FROM ubuntu:26.04@sha256:a8417def3fc37c2d8cf513fe69ef871d415a45a27847779fae461c5047710edd AS base-26.04
# hadolint ignore=DL3006
FROM base-${UBUNTU_VERSION}
ARG UBUNTU_VERSION

LABEL maintainer="MAYANGINDEX LLC" \
      org.opencontainers.image.description="Bareos REST API (bareos-restapi)" \
      org.opencontainers.image.source="https://github.com/maxvandl/bareos" \
      org.opencontainers.image.licenses="MIT"

ARG BAREOS_RESTAPI_VERSION=25.1.1
ENV TZ="UTC"
ENV DEBIAN_FRONTEND=noninteractive

# hadolint ignore=DL3008
RUN apt-get update -qq \
 && apt-get -qq -y install --no-install-recommends python3 python3-venv ca-certificates tzdata \
 && apt-get clean \
 && rm -rf /var/lib/apt/lists/* /tmp/*.asc \
 && useradd --system --uid 10001 --create-home --home-dir /home/bareos bareos

USER 10001
WORKDIR /home/bareos

ENV VIRTUAL_ENV=/home/bareos/venv
ENV PATH="${VIRTUAL_ENV}/bin:${PATH}"
RUN python3 -m venv "${VIRTUAL_ENV}" \
 && pip install --no-cache-dir "bareos-restapi==${BAREOS_RESTAPI_VERSION}" \
 && pip uninstall -y pip

COPY --chmod=0755 docker-entrypoint.sh /docker-entrypoint.sh

EXPOSE 8000

ENTRYPOINT ["/docker-entrypoint.sh"]
CMD ["uvicorn", "--log-level", "info", "--host", "0.0.0.0", "bareos_restapi:app"]
