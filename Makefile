# Tests every SDK, and publishes the release that VERSION names from a clean main checkout.
#
# A publish target takes its registry key from the macOS keychain when one is stored there:
#   security add-generic-password -a "$USER" -s <service> -w "<key>"
# with the service pypi.org, crates.io, npmjs.com, rubygems.org or nuget.org. Without one, it falls back to
# the tool's own login. npm needs a granular access token allowed to publish without 2FA to run unattended.
# Go and Packagist read the v$(VERSION) tag from GitHub and need no publish step.

VERSION := $(shell cat VERSION)
DIST := $(CURDIR)/dist
KEY = security find-generic-password -a "$$USER" -w -s

.PHONY: test release tag publish-pypi publish-crates publish-npm publish-gem publish-nuget

test:
	cd sdk/js && npm test
	cd sdk/python && python3 -m unittest
	cd sdk/rust && cargo test
	go test ./...
	cd sdk/ruby && ruby -Ilib test/toolfile_test.rb
	cd sdk/dotnet && dotnet test tests
	composer install --quiet && php sdk/php/test.php

release: tag publish-pypi publish-crates publish-npm publish-gem publish-nuget

# Signs and pushes v$(VERSION) on HEAD, which must be a clean checkout of main.
tag:
	@test -z "$$(git status --porcelain)" || { echo "the checkout has uncommitted changes" >&2; exit 1; }
	@test "$$(git rev-parse --abbrev-ref HEAD)" = main || { echo "release from main" >&2; exit 1; }
	@if git rev-parse -q --verify "refs/tags/v$(VERSION)" >/dev/null; then \
		test "$$(git rev-parse "v$(VERSION)^{commit}")" = "$$(git rev-parse HEAD)" || { echo "v$(VERSION) names another commit" >&2; exit 1; }; \
	else \
		git tag -s "v$(VERSION)" -m "toolfile $(VERSION)" && git push origin "refs/tags/v$(VERSION)"; \
	fi

publish-pypi:
	cd sdk/python && uv build --clear --out-dir "$(DIST)/python"
	token=$$($(KEY) pypi.org 2>/dev/null); env $${token:+UV_PUBLISH_TOKEN="$$token"} uv publish "$(DIST)"/python/toolfile-$(VERSION)*

publish-crates:
	cd sdk/rust && token=$$($(KEY) crates.io 2>/dev/null); env $${token:+CARGO_REGISTRY_TOKEN="$$token"} cargo publish

# The scoped package goes first, since the unscoped one depends on it.
publish-npm:
	token=$$($(KEY) npmjs.com 2>/dev/null); \
	for dir in sdk/js sdk/js-unscoped; do \
		(cd $$dir && env $${token:+NPM_TOKEN="$$token" NPM_CONFIG_USERCONFIG="$(CURDIR)/.npmrc.publish"} npm publish) || exit 1; \
	done

publish-gem:
	mkdir -p "$(DIST)"
	cd sdk/ruby && gem build toolfile.gemspec --output "$(DIST)/toolfile-$(VERSION).gem"
	token=$$($(KEY) rubygems.org 2>/dev/null); env $${token:+GEM_HOST_API_KEY="$$token"} gem push "$(DIST)/toolfile-$(VERSION).gem"

publish-nuget:
	cd sdk/dotnet && dotnet pack src -c Release -o "$(DIST)/nuget"
	@token=$$($(KEY) nuget.org) || { echo "store the nuget.org key in the keychain" >&2; exit 1; }; \
	dotnet nuget push "$(DIST)/nuget/Toolfile.$(VERSION).nupkg" --api-key "$$token" --source https://api.nuget.org/v3/index.json
