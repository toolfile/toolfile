# Tests every SDK, and publishes the release that VERSION names from a clean main checkout.
#
# A publish target takes its registry key from the macOS keychain when one is stored there:
#   security add-generic-password -a "$USER" -s <service> -w "<key>"
# with the service pypi.org, crates.io, npmjs.com or nuget.org. Without one, it falls back to the tool's own
# login. npm needs a granular access token allowed to publish without 2FA to run unattended.
# RubyGems, Hex and Hackage read RUBYGEMS_API_TOKEN, HEX_AUTH_KEY and HACKAGE_AUTH_TOKEN from dotsecenv.
# Go and Packagist read the v$(VERSION) tag from GitHub and need no publish step.

VERSION := $(shell cat VERSION)
DIST := $(CURDIR)/dist
KEY = security find-generic-password -a "$$USER" -w -s
SECRET = dotsecenv --no-pinentry secret get

.PHONY: test release tag publish-pypi publish-crates publish-npm publish-gem publish-nuget publish-hex publish-hackage publish-jsr

test:
	cd sdk/js && npm test
	cd sdk/python && python3 -m unittest
	cd sdk/rust && cargo test
	go test ./...
	cd sdk/ruby && ruby -Ilib test/toolfile_test.rb
	cd sdk/dotnet && dotnet test tests
	composer install --quiet && php sdk/php/test.php
	cd sdk/elixir && mix deps.get && mix test
	cd sdk/haskell && cabal test

release: tag publish-pypi publish-crates publish-npm publish-gem publish-nuget publish-hex publish-hackage publish-jsr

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
	@token=$$($(SECRET) RUBYGEMS_API_TOKEN) || exit 1; \
	GEM_HOST_API_KEY="$$token" gem push "$(DIST)/toolfile-$(VERSION).gem"

publish-nuget:
	cd sdk/dotnet && dotnet pack src -c Release -o "$(DIST)/nuget"
	@token=$$($(KEY) nuget.org) || { echo "store the nuget.org key in the keychain" >&2; exit 1; }; \
	dotnet nuget push "$(DIST)/nuget/Toolfile.$(VERSION).nupkg" --api-key "$$token" --source https://api.nuget.org/v3/index.json

# mix.exs, toolfile.cabal and sdk/jsr/deno.json declare version 0.0.0; these targets publish a copy that declares $(VERSION).
publish-hex:
	mkdir -p "$(DIST)"
	rsync -a --delete --exclude _build --exclude deps sdk/elixir/ "$(DIST)/elixir/"
	sed -i '' 's/version: "0.0.0"/version: "$(VERSION)"/' "$(DIST)/elixir/mix.exs"
	@token=$$($(SECRET) HEX_AUTH_KEY) || exit 1; \
	cd "$(DIST)/elixir" && mix deps.get && HEX_API_KEY="$$token" mix hex.publish package --yes

publish-hackage:
	mkdir -p "$(DIST)"
	rsync -a --delete --exclude dist-newstyle sdk/haskell/ "$(DIST)/haskell/"
	sed -i '' 's/^version:\( *\)0.0.0$$/version:\1$(VERSION)/' "$(DIST)/haskell/toolfile.cabal"
	cd "$(DIST)/haskell" && cabal sdist -o .
	@token=$$($(SECRET) HACKAGE_AUTH_TOKEN) || exit 1; \
	cd "$(DIST)/haskell" && cabal upload --publish --token="$$token" toolfile-$(VERSION).tar.gz

# deno publish asks for approval in the browser.
publish-jsr:
	mkdir -p "$(DIST)"
	rsync -a --delete sdk/jsr/ "$(DIST)/jsr/"
	sed -i '' 's/"version": "0.0.0"/"version": "$(VERSION)"/' "$(DIST)/jsr/deno.json"
	cd "$(DIST)/jsr" && deno publish
