# BOOT-01 build step

Tag `trixie-rc1` (main 8815f98, 9f251cc tag object) built clean in CI, `PROFILE=release`, run 48373283802 (workflow_dispatch on the tag). `scripts/compare-manifest.py` against the `out-r10` build installed for the BOOT-01 run: `kern01-trixie-rc1-vs-r10.txt` = `RESULT kern01_same_kernel PASS` (same base, config sha256, kernel tree, 125 patches in order). So the BOOT-01 run booted the kernel of the tagged commit.
