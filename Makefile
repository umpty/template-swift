COVERAGE ?= 90
SBOM ?= dist
SHELL := bash

.PHONY: check toolchain swiftly setup fmt lint test audit lock build sbom licenses notices

SYSTEM := $(shell uname -s)
MACHINE := $(shell uname -m | sed 's/arm64/aarch64/')
LOCKED := --only-use-versions-from-resolved-file
FETCH := curl --fail --silent --show-error --location --retry 3 --output

SWIFT_VERSION := $(shell cat .swift-version)
STATIC_SHA256 := 3360d7f1266fa76c74dd5ab91faab000486d536b3fcebea7166e36580c398e2c
STATIC_NAME := swift-$(SWIFT_VERSION)-RELEASE_static-linux-0.1.0.artifactbundle
STATIC := .build/tools/sdks/$(STATIC_NAME)

SWIFTLY_VERSION := 1.2.0
SWIFTLY_SHA256_aarch64 := 590d855e03807791f1b84aab77471bf7e31f9e3b22151972526077da296ecf96
SWIFTLY_SHA256_x86_64 := 0b26b568811404374c7d7f07276b6aad4145db5d1893a45f307de6a94ca8d9c3
SWIFTLY := $(or $(SWIFTLY_BIN_DIR),$(HOME)/.local/share/swiftly/bin)

OSV_VERSION := 2.8.0
OSV_PLATFORM := $(shell uname -s | tr A-Z a-z)_$(if $(filter aarch64,$(MACHINE)),arm64,amd64)
OSV_SHA256_darwin_amd64 := 50661472be93586c427e9bcb285663570e1498f1fa6524e3de539cf6fe23b784
OSV_SHA256_darwin_arm64 := 43dae2cfd45e3ccddeef50218a098a89b35e6f72aad500b94095cea58fad3ee8
OSV_SHA256_linux_amd64 := 8ef2f8645e489d8801cfa658c6e7baca2a51e8972170a09e80bedd4ccb768494
OSV_SHA256_linux_arm64 := ec0fa80a543d7d932b9dbc2e8dab5ccf683a10ca236dde51070509bb04a43f63
OSV := .build/tools/osv-scanner-$(OSV_VERSION)

PROGRAMS := swift package describe --type json | jq --raw-output '.products[] | select(.type | has("executable")) | .name'

ifeq ($(SYSTEM),Darwin)
TARGET := --arch arm64 --arch x86_64
else
TARGET := --swift-sdks-path $(dir $(STATIC)) --swift-sdk $(MACHINE)-swift-linux-musl
endif

check: lint test audit

ifeq ($(SYSTEM),Darwin)
toolchain:
	for xcode in "$$(xcode-select --print-path)" /Applications/Xcode*.app/Contents/Developer; do \
		if DEVELOPER_DIR="$$xcode" swift --version 2> /dev/null | grep -qF 'Swift version $(SWIFT_VERSION) '; then \
			echo "DEVELOPER_DIR=$$xcode" >> "$${GITHUB_ENV:-/dev/stdout}"; \
			exit 0; \
		fi; \
	done; \
	echo "no Xcode with Swift $(SWIFT_VERSION) in /Applications" >&2; \
	exit 1
else
toolchain:
	swift --version 2> /dev/null | grep -qF 'Swift version $(SWIFT_VERSION) ' || $(MAKE) swiftly

swiftly:
	mkdir -p .build/tools
	$(FETCH) .build/tools/swiftly.tar.gz https://download.swift.org/swiftly/linux/swiftly-$(SWIFTLY_VERSION)-$(MACHINE).tar.gz
	echo "$(SWIFTLY_SHA256_$(MACHINE))  .build/tools/swiftly.tar.gz" | shasum -a 256 --check
	tar -xzf .build/tools/swiftly.tar.gz -C .build/tools swiftly
	.build/tools/swiftly init --assume-yes --skip-install --quiet-shell-followup
	TMPDIR="$(CURDIR)/.build/tools" $(SWIFTLY)/swiftly install --assume-yes --post-install-file .build/tools/packages
	test ! -f .build/tools/packages || cat .build/tools/packages
	echo "$(SWIFTLY)" >> "$${GITHUB_PATH:-/dev/stdout}"
endif

setup: $(OSV)

$(OSV):
	mkdir -p $(@D)
	$(FETCH) $@.download https://github.com/google/osv-scanner/releases/download/v$(OSV_VERSION)/osv-scanner_$(OSV_PLATFORM)
	echo "$(OSV_SHA256_$(OSV_PLATFORM))  $@.download" | shasum -a 256 --check
	chmod +x $@.download
	mv $@.download $@

fmt:
	swift format format --in-place --recursive --parallel .

lint:
	swift format lint --strict --recursive --parallel .
	mkdir -p .build
	swift package $(LOCKED) show-dependencies --format json > .build/graph.json
	swift package dump-package | jq --raw-output --from-file tools/dependencies.jq --slurpfile graph .build/graph.json --slurpfile lock $(or $(wildcard Package.resolved),/dev/null)
	swift build --build-tests --enable-code-coverage $(LOCKED)

test:
	swift test --enable-code-coverage $(LOCKED)
	swift package describe --type json > .build/package.json
	jq --raw-output --from-file tools/coverage.jq --slurpfile package .build/package.json --argjson floor $(COVERAGE) "$$(swift test --show-codecov-path)"

audit: $(OSV)
	test ! -f Package.resolved || $(OSV) scan source --lockfile Package.resolved
	$(MAKE) licenses
	.github/notices.sh .build/audit/NOTICES < .build/audit/shipped.tsv

licenses:
	rm -rf .build/audit
	$(MAKE) sbom SBOM=.build/audit
	swift package $(LOCKED) show-dependencies --format json > .build/graph.json
	set -o pipefail; jq --raw-output --from-file tools/shipped.jq --slurpfile sbom .build/audit/*.cdx.json .build/graph.json | .github/licenses.sh .build/audit/shipped.tsv
	test -n "$$($(PROGRAMS))" || : > .build/audit/shipped.tsv
	tools/embedded.sh .build/audit/shipped.tsv

lock:
	swift package resolve
	rm -f Package.resolved
	swift package resolve

$(STATIC):
	mkdir -p $(@D)
	$(FETCH) .build/tools/$(STATIC_NAME).tar.gz https://download.swift.org/swift-$(SWIFT_VERSION)-release/static-sdk/swift-$(SWIFT_VERSION)-RELEASE/$(STATIC_NAME).tar.gz
	echo "$(STATIC_SHA256)  .build/tools/$(STATIC_NAME).tar.gz" | shasum -a 256 --check
	swift sdk install --swift-sdks-path $(@D) .build/tools/$(STATIC_NAME).tar.gz
	rm .build/tools/$(STATIC_NAME).tar.gz

build: $(if $(filter Linux,$(SYSTEM)),$(STATIC))
	rm -rf dist/bin
	swift build --configuration release $(LOCKED) $(TARGET) -Xlinker -S
	set -e; \
	names=$$($(PROGRAMS)); \
	test -n "$$names" || exit 0; \
	bin=$$(swift build --configuration release $(TARGET) --show-bin-path); \
	mkdir -p dist/bin; \
	for name in $$names; do cp "$$bin/$$name" dist/bin/; done; \
	find "$$bin" -maxdepth 1 \( -name '*.bundle' -o -name '*.resources' \) -exec cp -R {} dist/bin/ \;

sbom:
	rm -rf .build/sbom
	mkdir -p $(SBOM)
	swift package $(LOCKED) generate-sbom --sbom-spec cyclonedx --sbom-output-dir .build/sbom
	swift package describe --type json > .build/package.json
	jq --from-file tools/sbom.jq .build/sbom/*.json > "$(SBOM)/$$(jq --raw-output .name .build/package.json).cdx.json"

notices: licenses $(if $(filter Linux,$(SYSTEM)),$(STATIC))
	rm -rf .build/maps
	mkdir -p .build/maps
ifeq ($(SYSTEM),Darwin)
	test -z "$$($(PROGRAMS))" || echo /libclang_rt.osx.a > .build/maps/system
else
	set -e; for name in $$($(PROGRAMS)); do \
		swift build --configuration release $(LOCKED) $(TARGET) --product $$name -Xlinker -S -Xlinker -Map=$(CURDIR)/.build/maps/$$name; \
		test -s .build/maps/$$name; \
	done
endif
	find .build/maps -type f -exec .github/runtime.sh {} + > .build/audit/runtime.tsv
	cat .build/audit/shipped.tsv .build/audit/runtime.tsv | .github/notices.sh NOTICES

-include project.mk
