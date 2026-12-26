MOD := ghost-in-the-machine
MODS ?= $(HOME)/Library/Application Support/factorio/mods

.PHONY: test link package

test:
	bash tests/run.sh

# Refuse to replace a downloaded copy or an unrelated checkout.
link:
	@mkdir -p "$(MODS)"
	@test "$$(readlink "$(MODS)/$(MOD)")" = "$(CURDIR)/$(MOD)" || \
	  { test ! -e "$(MODS)/$(MOD)" && ln -s "$(CURDIR)/$(MOD)" "$(MODS)/$(MOD)"; }

package:
	@version=$$(python3 -c 'import json; print(json.load(open("$(MOD)/info.json"))["version"])'); \
	  mkdir -p dist && git archive --format=zip --prefix="$(MOD)_$$version/" \
	  --output="dist/$(MOD)_$$version.zip" HEAD:$(MOD)
