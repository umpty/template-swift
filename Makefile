.PHONY: check setup fmt lint test audit lock

sources := Package.swift Sources Tests
build := --only-use-versions-from-resolved-file --enable-code-coverage
coverage_floor := 90

osv_version := 2.8.1
osv_platform := $(shell uname -sm | tr 'A-Z ' 'a-z_' | sed 's/x86_64/amd64/; s/aarch64/arm64/')
osv_sha256_darwin_amd64 := a4c9f489224ef5e0696fb7bb4d85bacdf24b668107af0c072f91298d68662c45
osv_sha256_darwin_arm64 := 93c32a5854767fe0d99a5065ee082d9d9f62a20499b3dae2d0d7d21e62d84fe5
osv_sha256_linux_amd64 := 57f5f728d1d2e5fe74c38e9e900d3ce707316b206360cfc3a798eb997d183b1f
osv_sha256_linux_arm64 := 883a9bd165b837e92a745ec87d7a307d663420009f553d1a78415a399a7d63fc
osv := .build/tools/osv-scanner-$(osv_version)

check: lint test audit

setup: $(osv)

$(osv):
	mkdir -p $(@D)
	curl --fail --silent --show-error --location --output $@.download https://github.com/google/osv-scanner/releases/download/v$(osv_version)/osv-scanner_$(osv_platform)
	echo "$(osv_sha256_$(osv_platform))  $@.download" | shasum -a 256 --check
	chmod +x $@.download
	mv $@.download $@

fmt:
	swift format format --in-place --recursive --parallel $(sources)

lint:
	swift format lint --strict --recursive --parallel $(sources)
	swift build --build-tests $(build)

test:
	swift test $(build)
	jq --raw-output --arg sources "$(CURDIR)/Sources/" --argjson floor $(coverage_floor) \
		'[.data[].files[] | select(.filename | startswith($$sources)) | .summary.lines] | 100 * (map(.covered) | add) / (map(.count) | add) | floor | if . < $$floor then "line coverage \(.) percent is below \($$floor)\n" | halt_error(1) else "line coverage \(.) percent" end' \
		"$$(swift test --show-codecov-path)"

audit: $(osv)
	test ! -f Package.resolved || $(osv) scan source --lockfile Package.resolved

lock:
	swift package resolve
	rm -f Package.resolved
	swift package resolve
