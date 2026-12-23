COVERAGE ?= 90

.PHONY: check setup fmt lint test audit lock build

SOURCES := Package.swift Sources Tests
LOCKED := --only-use-versions-from-resolved-file
STATIC := $(if $(filter Linux,$(shell uname -s)),--static-swift-stdlib)

OSV_VERSION := 2.8.1
OSV_PLATFORM := $(shell uname -sm | tr 'A-Z ' 'a-z_' | sed 's/x86_64/amd64/; s/aarch64/arm64/')
OSV_SHA256_darwin_amd64 := a4c9f489224ef5e0696fb7bb4d85bacdf24b668107af0c072f91298d68662c45
OSV_SHA256_darwin_arm64 := 93c32a5854767fe0d99a5065ee082d9d9f62a20499b3dae2d0d7d21e62d84fe5
OSV_SHA256_linux_amd64 := 57f5f728d1d2e5fe74c38e9e900d3ce707316b206360cfc3a798eb997d183b1f
OSV_SHA256_linux_arm64 := 883a9bd165b837e92a745ec87d7a307d663420009f553d1a78415a399a7d63fc
OSV := .build/tools/osv-scanner-$(OSV_VERSION)

check: lint test audit

setup: $(OSV)

$(OSV):
	mkdir -p $(@D)
	curl --fail --silent --show-error --location --output $@.download https://github.com/google/osv-scanner/releases/download/v$(OSV_VERSION)/osv-scanner_$(OSV_PLATFORM)
	echo "$(OSV_SHA256_$(OSV_PLATFORM))  $@.download" | shasum -a 256 --check
	chmod +x $@.download
	mv $@.download $@

fmt:
	swift format format --in-place --recursive --parallel $(SOURCES)

lint:
	swift format lint --strict --recursive --parallel $(SOURCES)
	swift build --build-tests --enable-code-coverage $(LOCKED)

test:
	swift package describe --type json | jq --raw-output \
		'(.targets | map({key: .name, value: (.target_dependencies // [])}) | from_entries) as $$needs | def reach: ., ($$needs[.][] | reach); [.targets[] | select(.type == "test") | .name | reach] as $$tested | [.targets[] | select(.type == "library" or .type == "executable") | .name] - $$tested | if . == [] then empty else "no test target depends on \(join(", "))\n" | halt_error(1) end'
	swift test --enable-code-coverage $(LOCKED)
	jq --raw-output --arg sources "$(CURDIR)/Sources/" --argjson floor $(COVERAGE) \
		'[.data[].files[] | select(.filename | startswith($$sources)) | .summary.lines] | 100 * (map(.covered) | add) / (map(.count) | add) | floor | if . < $$floor then "line coverage \(.) percent is below \($$floor)\n" | halt_error(1) else "line coverage \(.) percent" end' \
		"$$(swift test --show-codecov-path)"

audit: $(OSV)
	test ! -f Package.resolved || $(OSV) scan source --lockfile Package.resolved

lock:
	swift package resolve
	rm -f Package.resolved
	swift package resolve

build:
	swift build --configuration release $(LOCKED) $(STATIC)

-include project.mk
