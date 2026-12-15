# Build the Bareos images from source.
#
#   make                 build every image (Bareos is compiled first)
#   make debs            only compile Bareos into .deb packages
#   make bareos-dir      build one image (any compose service with a build section)
#   make build UBUNTU_VERSION=24.04   override the variant from .env
#   make NO_CACHE=1      rebuild without the Docker build cache

COMPOSE ?= docker compose
IMAGES  := bareos-dir bareos-sd bareos-fd bareos-webui bareos-api smtpd
BUILD   := $(COMPOSE) build $(if $(NO_CACHE),--no-cache)

.PHONY: build debs $(IMAGES) lint help

build: .env
	$(BUILD)

debs: .env
	$(BUILD) bareos-debs

$(IMAGES): .env
	$(BUILD) $@

lint:
	pre-commit run --all-files

help:
	@sed -n 's/^#   //p' $(MAKEFILE_LIST)

# compose refuses to load without the required variables
.env:
	cp .env.dist .env
	@echo "Created .env from .env.dist: replace every 'changeme' before 'docker compose up'"
