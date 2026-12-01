# Extract HPT JSON sources into a DuckDB database

Create the documented 16-table database and populate the approved
source-derived model from one or more local Hospital Price Transparency
JSON v3 files in the supplied order. This is a working development-stage
extraction path, not a CMS compliance assessment. SHA-256 provenance and
final diagnostic policy remain in development.

## Usage

``` r
mrf_parse(path, output, quiet = FALSE)
```

## Arguments

- path:

  Nonempty ordered character vector of local JSON file paths. Each entry
  is an attempted file, including inaccessible or repeated paths.

- output:

  Path for a new, persistent DuckDB database. An existing file is never
  overwritten; its parent directory must exist.

- quiet:

  Set to `TRUE` to suppress start and outcome messages.

## Value

Invisibly, the normalized output database path when the operation
completes, including when individual attempted files failed.

## Details

The database has all 16 relations and columns in the [data
model](https://centralstatz.github.io/cmsmrf/reference/cmsmrf-model.md).
Extraction populates the approved source fields and relations, including
contract provisions, modifier definitions and references, notes, billing
class, and historical allowed-amount statistics. A temporary file-wide
development diagnostic records that SHA-256 provenance and final
diagnostic reconciliation remain pending. One `database_metadata` row
describes the operation. Each input receives its one-based position as
`file_id`, even after an earlier failed attempt; repeated paths are
separate attempts. `source_file` records each attempted filename,
available byte size, and terminal status. SHA-256 collection is not yet
implemented. Every successful file has 12 `file_summary` rows with
actual materialized counts, including zeros. Failed files have no
summaries.

Numeric fields use ordinary `DOUBLE` conversion. A present value that
cannot be converted to a finite number is stored as `NULL`, with a
source-positioned diagnostic; other usable information is retained.
Missing optional values do not generate conversion diagnostics. Unequal
location-name and address arrays are paired through the longer array,
with a `NULL` counterpart and a file-wide observation. Each file is
processed in its own transaction. On a genuine file-specific failure,
that file has a `failed` source row and diagnostic but no partial source
rows or summaries; processing continues with later inputs when the
database remains usable. Earlier completed files remain available. A
completed operation returns its database path even if some or all
attempted files failed. Inspect `source_file` and `diagnostic` for
individual outcomes. Database-level failures that prevent safe
continuation still raise an error.

Reopen a completed result with
`DBI::dbConnect(duckdb::duckdb(), dbdir = output, read_only = TRUE)` and
disconnect it with
[`DBI::dbDisconnect()`](https://dbi.r-dbi.org/reference/dbDisconnect.html).
The database does not depend on the original R return value or source
file after extraction.
