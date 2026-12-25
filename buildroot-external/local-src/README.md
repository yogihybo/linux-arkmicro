# local-src/

`make setup` in the main repository downloads `fakeroot-1.31` into this folder and checks it. You don't need to do anything here by hand. The addresses and checksums
are in the main repository's `tools/fetch_sources.sh`.

`../package-overrides.mk` tells Buildroot to use it instead of its own older version, and explains why.
Buildroot doesn't apply patches to packages supplied this way. It isn't in git.
