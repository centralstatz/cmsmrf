# cmsmrf: CMS Healthcare Price Transparency Machine-Readable Files

`cmsmrf` is under development. Its intended purpose is to make CMS
healthcare price transparency specifications and machine-readable files
accessible within R. The first release will focus on Hospital Price
Transparency files. The complete logical relational contract is
documented in
[cmsmrf-model](https://centralstatz.github.io/cmsmrf/reference/cmsmrf-model.md).
[`mrf_inspect()`](https://centralstatz.github.io/cmsmrf/reference/mrf_inspect.md)
reports a small source overview, and
[`mrf_parse()`](https://centralstatz.github.io/cmsmrf/reference/mrf_parse.md)
extracts the approved HPT JSON v3 source model from one or more ordered
local files into a persistent DuckDB database with file-byte
fingerprints and consequential processing findings. The initial public
workflow and release remain in development. Start with
[`vignette("cmsmrf", package = "cmsmrf")`](https://centralstatz.github.io/cmsmrf/articles/cmsmrf.md)
for a guided, executable introduction. See
[cmsmrf-model](https://centralstatz.github.io/cmsmrf/reference/cmsmrf-model.md)
for the full relational contract.

## See also

Useful links:

- <https://centralstatz.github.io/cmsmrf/>

- <https://github.com/centralstatz/cmsmrf>

- Report bugs at <https://github.com/centralstatz/cmsmrf/issues>

## Author

**Maintainer**: Alex Zajichek <alex@centralstatz.com>

Authors:

- Alex Zajichek <alex@centralstatz.com>

Other contributors:

- CentralStatz Statistical & Data Sciences LLC \[copyright holder\]
