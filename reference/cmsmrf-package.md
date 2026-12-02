# cmsmrf: CMS Healthcare Price Transparency Machine-Readable Files

`cmsmrf` is under development. Its intended purpose is to make CMS
healthcare price transparency specifications and machine-readable files
accessible within R. The first release will focus on Hospital Price
Transparency files. The complete logical relational contract is
documented in
[cmsmrf-model](https://cmsmrf.centralstatz.com/reference/cmsmrf-model.md).
[`mrf_inspect()`](https://cmsmrf.centralstatz.com/reference/mrf_inspect.md)
reports a small source overview, and
[`mrf_parse()`](https://cmsmrf.centralstatz.com/reference/mrf_parse.md)
extracts the approved HPT JSON v3 source model from one or more ordered
local files into a persistent DuckDB database with file-byte
fingerprints and consequential processing findings. The initial public
release remains in development. The official website is
<https://cmsmrf.centralstatz.com/>. Start with
[`vignette("cmsmrf", package = "cmsmrf")`](https://cmsmrf.centralstatz.com/articles/cmsmrf.md)
for a guided, executable introduction. See
[cmsmrf-model](https://cmsmrf.centralstatz.com/reference/cmsmrf-model.md)
for the full relational contract.

## See also

Useful links:

- <https://cmsmrf.centralstatz.com/>

- <https://github.com/centralstatz/cmsmrf>

- Report bugs at <https://github.com/centralstatz/cmsmrf/issues>

## Author

**Maintainer**: Alex Zajichek <alex@centralstatz.com>

Authors:

- Alex Zajichek <alex@centralstatz.com>

Other contributors:

- CentralStatz Statistical & Data Sciences LLC \[copyright holder\]
