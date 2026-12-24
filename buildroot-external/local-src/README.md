# local-src/

`make setup` in the main repository downloads two packages into this folder, `dbus-1.12.20` and
`fakeroot-1.31`, and checks them. You don't need to do anything here by hand. The addresses and checksums
are in the main repository's `tools/fetch_sources.sh`.

`../package-overrides.mk` tells Buildroot to use them instead of its own older versions, and explains why.
Buildroot doesn't apply patches to packages supplied this way. They aren't in git.
