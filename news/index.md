# Changelog

## cmsmrf (development version)

## cmsmrf 0.0.1

- Initial release supports CMS Hospital Price Transparency JSON schema
  V3.0.0, informed by the pinned CMS data dictionary v3.0.
- [`mrf_specification()`](https://cmsmrf.centralstatz.com/reference/mrf_specification.md)
  identifies the reference,
  [`mrf_example()`](https://cmsmrf.centralstatz.com/reference/mrf_example.md)
  locates two bundled fictional files, and
  [`mrf_inspect()`](https://cmsmrf.centralstatz.com/reference/mrf_inspect.md)
  summarizes a source file.
- [`mrf_parse()`](https://cmsmrf.centralstatz.com/reference/mrf_parse.md)
  extracts one or more JSON files into a persistent DuckDB database with
  16 documented relations, per-file processing outcomes, file-byte
  SHA-256 fingerprints, and consequential processing findings.
- Getting Started and data-model guides document the relational
  workflow; the package website includes a worked Aspirus tutorial.
