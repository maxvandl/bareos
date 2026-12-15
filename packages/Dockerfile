# Bareos .deb packages built from the upstream release tag.
# The community repository (download.bareos.org/current) only ships the next
# major's pre-releases, so the images install these packages instead.
# Output: a scratch image that is a flat apt repository (*.deb + Packages),
# consumed by the other Dockerfiles as the named build context "bareos-debs".

ARG UBUNTU_VERSION=26.04
FROM ubuntu:24.04@sha256:168a88cc61bdd95c8f871e3903d4e0a525e340c2b28a70dadd6d1503ecc7c391 AS base-24.04
FROM ubuntu:26.04@sha256:a8417def3fc37c2d8cf513fe69ef871d415a45a27847779fae461c5047710edd AS base-26.04
# hadolint ignore=DL3006
FROM base-${UBUNTU_VERSION} AS build

ARG BAREOS_VERSION=25.1.3
# Commit of tag Release/${BAREOS_VERSION}; the build fails if the tag moves
ARG BAREOS_COMMIT=a333d9b47e4eab318186a62e83c382d66b9c95cf

ENV DEBIAN_FRONTEND=noninteractive
SHELL ["/bin/bash", "-o", "pipefail", "-c"]

# hadolint ignore=DL3008
RUN apt-get update -qq \
 && apt-get install -qq -y --no-install-recommends \
    build-essential ca-certificates devscripts dpkg-dev equivs fakeroot git \
 && git clone -q --depth 1 --branch "Release/${BAREOS_VERSION}" \
    https://github.com/bareos/bareos.git /src \
 && test "$(git -C /src rev-parse HEAD)" = "${BAREOS_COMMIT}"

WORKDIR /src

# Upstream generates debian/changelog in its own build service
# hadolint ignore=DL3008
RUN printf 'bareos (%s) unstable; urgency=medium\n\n  * Build of upstream tag Release/%s.\n\n -- Docker build <root@localhost>  %s\n' \
    "${BAREOS_VERSION}" "${BAREOS_VERSION}" "$(git log -1 --format=%aD)" > debian/changelog \
 && apt-get update -qq \
 && apt-get build-dep -qq -y --no-install-recommends ./ \
 # debian/control gates these behind build profiles or lacks them (see debian/control.src);
 # debhelper builds offline, so CMake cannot fetch them either
 && apt-get install -qq -y --no-install-recommends \
    libcli11-dev libexpected-dev libfmt-dev libgrpc++-dev libmsgsl-dev libpam0g-dev \
    libprotobuf-dev libtirpc-dev libutfcpp-dev libxxhash-dev protobuf-compiler \
    protobuf-compiler-grpc \
 && rm -rf /var/lib/apt/lists/*

# System tests need a PostgreSQL server and are not run here.
# The Vue web UI (bareos-webui-new) is not used by this stack and its npm build
# fails "npm audit": install an empty bundle and drop that package below.
RUN cores="$(nproc)" \
 && export DEB_BUILD_OPTIONS="nocheck parallel=${cores}" \
 && sed -i 's/^  -Drpath=no \\$/  -Drpath=no -DENABLE_SYSTEMTESTS=no \\/' debian/rules \
 && grep -q ENABLE_SYSTEMTESTS=no debian/rules \
 && debian/rules build \
 && mkdir -p cmake-build/webui-vue/dist \
 && touch cmake-build/webui-vue/dist/index.html \
 && fakeroot debian/rules binary \
 && mkdir /debs \
 && mv ../*.deb /debs/

# Flat apt repository; debug symbols are not shipped
WORKDIR /debs
RUN rm -f ./*-dbg_*.deb ./bareos-webui-new_*.deb \
 && dpkg-scanpackages --multiversion . > Packages

FROM scratch
COPY --from=build /debs/ /
