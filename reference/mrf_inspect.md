# Inspect one HPT JSON source

Read a small overview of one local Hospital Price Transparency JSON file
without creating a database or extracting relational records. Inspection
describes the source; it is not a CMS compliance assessment or a dry run
of
[`mrf_parse()`](https://centralstatz.github.io/cmsmrf/reference/mrf_parse.md).

## Usage

``` r
mrf_inspect(path)
```

## Arguments

- path:

  Path to one local JSON file.

## Value

A named list of small source facts. `file_size_bytes` and count values
are numeric; availability and support flags are logical. No custom class
or persistent database is created.

## Details

The result reports file identity and bytes, hospital name, declared
version, update date, counts of root location names, addresses, NPIs,
and service occurrences, and whether selected optional root fields are
present. Counts describe source arrays, not materialized database rows.
Availability flags indicate field presence after projection, not
successful extraction or validation. `supported_version` compares the
declared version with the package's current HPT JSON schema version from
[`mrf_specification()`](https://centralstatz.github.io/cmsmrf/reference/mrf_specification.md).
An unsupported version can be inspected, but
[`mrf_parse()`](https://centralstatz.github.io/cmsmrf/reference/mrf_parse.md)
will not treat it as supported v3 data. Unreadable JSON produces an
error.
