# Bareos Web-ui Dockerfile (apache2 + php-fpm in one container)
ARG UBUNTU_VERSION=26.04
# Base images pinned by digest; UBUNTU_VERSION selects the variant:
# 26.04 = latest release (default), 24.04 = previous LTS
FROM ubuntu:24.04@sha256:b70dd3c4c01054b2d52f59986b17a9b070612a0a8eee1bc8a8dde885bd120e18 AS base-24.04
FROM ubuntu:26.04@sha256:a8417def3fc37c2d8cf513fe69ef871d415a45a27847779fae461c5047710edd AS base-26.04
# hadolint ignore=DL3006
FROM base-${UBUNTU_VERSION}
ARG UBUNTU_VERSION

LABEL maintainer="MAYANGINDEX LLC" \
      org.opencontainers.image.description="Bareos Web UI (Apache + PHP-FPM)" \
      org.opencontainers.image.source="https://github.com/maxvandl/bareos" \
      org.opencontainers.image.licenses="MIT"

ENV TZ="UTC"
ENV DEBIAN_FRONTEND=noninteractive

SHELL ["/bin/bash", "-o", "pipefail", "-c"]

# Bareos packages come from the "bareos-debs" build context (see packages/Dockerfile)
# hadolint ignore=DL3008
RUN --mount=type=bind,from=bareos-debs,target=/debs \
    apt-get update -qq \
 && apt-get -qq -y install --no-install-recommends curl tzdata ca-certificates \
 && echo "deb [trusted=yes] file:/debs ./" > /etc/apt/sources.list.d/bareos.list \
 && apt-get update -qq \
 && apt-get install -qq -y --no-install-recommends \
    apache2 php-fpm php-intl php-curl bareos-webui \
 && apt-get clean \
 && rm -rf /var/lib/apt/lists/* /etc/apt/sources.list.d/bareos.list \
 && dpkg-query -W -f='${Version}\n' bareos-webui > /etc/bareos-version

# Wire apache to php-fpm, enable webui alias and redirect / to it
RUN a2enmod -q proxy_fcgi setenvif rewrite \
 && a2enconf -q "$(basename /etc/apache2/conf-available/php*-fpm.conf .conf)" bareos-webui \
 && echo 'RedirectMatch ^/$ /bareos-webui/' > /etc/apache2/conf-available/webui-redirect.conf \
 && a2enconf -q webui-redirect \
 && fpm=(/usr/sbin/php-fpm*) \
 && ln -s "${fpm[0]}" /usr/local/sbin/php-fpm \
 && echo 'ServerName localhost' > /etc/apache2/conf-available/servername.conf \
 && a2enconf -q servername \
 && sed -i 's/^ServerTokens .*/ServerTokens Prod/; s/^ServerSignature .*/ServerSignature Off/' \
    /etc/apache2/conf-available/security.conf

RUN tar czf /bareos-webui.tgz /etc/bareos-webui

COPY --chmod=0755 docker-entrypoint.sh /docker-entrypoint.sh

EXPOSE 80

VOLUME /etc/bareos-webui

ENTRYPOINT ["/docker-entrypoint.sh"]
CMD ["apache2ctl", "-D", "FOREGROUND"]
