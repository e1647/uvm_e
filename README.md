# UVM e Library

Unofficial copy of the UVM *e* Library 1.2 (January 2017), originally published
by Cadence Design Systems on the
[Accellera forums](https://forums.accellera.org/files/file/116-uvm-e-library/).

## License

The Accellera forums show these terms before the download (accessed
2026-12-28):

> The material you are about to download is distributed under the Apache
> License, Version 2.0. By downloading this material, you agree to the terms
> of the license.

Many files also have an Apache-2.0 header. Others have no license notice, or a
Cadence notice that doesn't mention Apache ("All rights reserved", sometimes
with a reference to terms in `$IPCM_HOME`). We understand the download terms to
cover the whole package, so we treat those files as Apache-2.0 too. The original
notices are kept unchanged.

SHA-256 of the original `uvm_e.tar.gz`:
`cd3d3809ea021fbd0119c0fee1fb60385441fb9eea6725cb997fda010057eed7`

## What was left out

This is not the complete package. [`.gitignore`](.gitignore) lists every file we
left out and why:

- files that explicitly restrict copying or redistribution
- encrypted files
- `vr_ad/utils/config_tool`, which has no Apache header and may have an author
  from outside Cadence
- `uvm_lp`, `eunit` and the `vr_ad` SystemC examples, along with the
  `power_aware` examples that need `uvm_lp`

For the full package, use the original download.

## What we changed

- `xbus_e` and `xcore` use our own clock generator, `xbus_e/tb/xbus_clkgen.sv`,
  because the original `clkgen.v` may not be redistributed.
- We removed two developer email addresses from
  `vr_ad/examples/ahb/vr_ad_ahb_regs_and_sets.e`.
- We converted the line endings of `ex_mtm_layering/examples/ex_mtm_test.e` from
  Windows to Unix style. Its text is unchanged.

Except for the line endings, changed files say so in their header.

If you hold rights to a file
here and object to its publication, please open an issue.

This project is not affiliated with or endorsed by Cadence or Accellera.
