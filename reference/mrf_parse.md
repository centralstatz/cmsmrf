# Extract one HPT JSON source into a DuckDB database

Create the documented 16-table database and populate the Increment 3.1
source subset from one local Hospital Price Transparency JSON v3 file.
This is a working development-stage extraction path, not the complete
v0.0.1 extraction scope or a CMS compliance assessment.

## Usage

``` r
mrf_parse(path, output, quiet = FALSE)
```

## Arguments

- path:

  Path to one local JSON file declaring version `3.0.0`.

- output:

  Path for a new, persistent DuckDB database. An existing file is never
  overwritten; its parent directory must exist.

- quiet:

  Set to `TRUE` to suppress start and outcome messages.

## Value

Invisibly, the normalized output database path on success.

## Details

The database has all 16 relations and columns in the [data
model](https://centralstatz.github.io/cmsmrf/reference/cmsmrf-model.md).
This increment populates core file, service, service-code, charge, and
payer-charge fields only. A file-wide diagnostic describes the
unimplemented fields and relations. Empty tables and `NULL` columns
therefore do not establish that the source omitted those values. The
`source_file` row records the attempted filename, byte size, and
terminal status; SHA-256 collection is not yet implemented. Successful
files have 12 `file_summary` rows containing actual materialized counts.

Numeric fields use ordinary `DOUBLE` conversion. A present value that
cannot be converted to a finite number is stored as `NULL`, with a
source-positioned diagnostic; other usable information is retained.
Missing optional values do not generate conversion diagnostics. On a
genuine processing failure after database creation, the database is
retained with a `failed` source row and diagnostic, but no apparently
complete source rows or successful-file summaries. The function signals
an error containing the output path.

Reopen a completed result with
`DBI::dbConnect(duckdb::duckdb(), dbdir = output, read_only = TRUE)` and
disconnect it with
[`DBI::dbDisconnect()`](https://dbi.r-dbi.org/reference/dbDisconnect.html).
The database does not depend on the original R return value or source
file after extraction.
