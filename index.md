# cmsmrf

`cmsmrf` is an R package in early development at [CentralStatz
Statistical & Data Sciences LLC](https://centralstatz.com/). It is
intended for analysts, researchers, data scientists, and developers who
need to understand and use healthcare price transparency
machine-readable files (MRFs) published under Centers for Medicare &
Medicaid Services (CMS) requirements.

[![CRAN
Status](https://www.r-pkg.org/badges/version/cmsmrf)](https://cran.r-project.org/package=cmsmrf)
![CRAN_Download_Counter](http://cranlogs.r-pkg.org/badges/grand-total/cmsmrf)[![R
CMD
check](https://github.com/centralstatz/cmsmrf/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/centralstatz/cmsmrf/actions/workflows/R-CMD-check.yaml)
[![pkgdown](https://github.com/centralstatz/cmsmrf/actions/workflows/pkgdown.yaml/badge.svg)](https://github.com/centralstatz/cmsmrf/actions/workflows/pkgdown.yaml)
[![License: Apache
2.0](https://img.shields.io/badge/License-Apache%202.0-blue.svg)](https://centralstatz.github.io/cmsmrf/LICENSE.md)
[![Codecov test
coverage](https://codecov.io/gh/centralstatz/readmit/graph/badge.svg)](https://app.codecov.io/gh/centralstatz/readmit)

## Installation

Install the development version from GitHub with:

``` r

# install.packages("remotes")
remotes::install_github("centralstatz/cmsmrf")
```

## Current status

The package is at development version `0.0.0.9000` and has not been
released on CRAN.
[`mrf_specification()`](https://centralstatz.github.io/cmsmrf/reference/mrf_specification.md)
returns the package’s static reference to the CMS Hospital Price
Transparency (HPT) JSON v3 schema and data dictionary:

``` r

cmsmrf::mrf_specification()
```

This reference identifies the specification used for package
development. It does not assess whether an individual hospital file
conforms to that specification.

For an executable introduction using the bundled fictional files, open
[`vignette("cmsmrf", package = "cmsmrf")`](https://centralstatz.github.io/cmsmrf/articles/cmsmrf.md)
after installation.

[`mrf_inspect()`](https://centralstatz.github.io/cmsmrf/reference/mrf_inspect.md)
reports a small source overview.
[`mrf_parse()`](https://centralstatz.github.io/cmsmrf/reference/mrf_parse.md)
extracts the approved source fields and relations from one or more local
HPT JSON v3 files, in the supplied order, into one persistent DuckDB
database. For example:

``` r

path <- system.file("examples", "hospital-basic.json", package = "cmsmrf")
inspection <- cmsmrf::mrf_inspect(path)
inspection[c("hospital_name", "service_count", "type_2_npi_count")]
paths <- system.file("examples", c("hospital-basic.json", "hospital-detailed.json"), package = "cmsmrf")
database <- tempfile(fileext = ".duckdb")
cmsmrf::mrf_parse(paths, database, quiet = TRUE)
con <- DBI::dbConnect(duckdb::duckdb(), dbdir = database, read_only = TRUE)
DBI::dbGetQuery(con, "SELECT file_id, file_name, sha256, status FROM source_file ORDER BY file_id")
DBI::dbGetQuery(con, "SELECT file_id, hospital_name FROM mrf_file ORDER BY file_id")
DBI::dbGetQuery(con, "SELECT file_id, provision_id, provisions FROM contract_provision")
DBI::dbGetQuery(con, "SELECT file_id, modifier_code, modifier_id FROM charge_modifier")
DBI::dbGetQuery(con, "SELECT file_id, relation_name, row_count FROM file_summary WHERE relation_name = 'service' ORDER BY file_id")
DBI::dbGetQuery(con, "SELECT file_id, diagnostic_id, message FROM diagnostic ORDER BY file_id, diagnostic_id")
DBI::dbDisconnect(con)
```

Inspection describes source contents; the database reports rows actually
extracted. Each input receives a one-based `file_id`, including failed
and repeated inputs. The `sha256` column identifies the supplied file
bytes when a fingerprint is obtainable, even if extraction later fails.
It is not a record key, and identical fingerprints do not collapse
repeated inputs. Files are assumed to remain unchanged during
processing. Each file is processed in its own transaction: a failed
attempt retains its `source_file` row and failure diagnostic, without
partial source rows or summaries; later inputs continue when the
database remains usable. A completed operation returns the database path
even when every input fails. Extraction success means that the supported
operations completed, not that the source conforms to CMS requirements.
All 12 approved source relations and their documented fields have
extraction paths, including optional contract provisions, modifier
definitions and references, notes, and historical allowed-amount
statistics. Numeric values use ordinary double-precision conversion; an
unconvertible value becomes `NULL` with a field-level diagnostic while
other usable information remains available. An unresolved modifier
reference retains its original code and a `NULL` link, with a concise
finding. If fingerprinting fails but extraction succeeds, `sha256`
remains `NULL` and a provenance finding is recorded. A successful file
can have no findings; an empty `diagnostic` relation does not certify
CMS conformance. `file_summary` counts rows actually materialized per
successful file, including zeros.

## Data model

The database has 16 relations: 12 preserve source-disclosed hospital
information, and four record database creation context, attempted files,
per-file counts, and consequential processing findings. `source_file`
identifies every attempted input; an `mrf_file` row represents its
materialized JSON root. The diagram shows their relationships.

![High-level HPT JSON relational model](articles/data-model.svg)

High-level HPT JSON relational model

The [HPT JSON Relational Data
Model](https://centralstatz.github.io/cmsmrf/articles/data-model.html)
vignette is the authoritative contract for grains, fields, keys, CMS
source mappings, processing information, and interpretation limits. From
an installed package, open it with
[`vignette("data-model", package = "cmsmrf")`](https://centralstatz.github.io/cmsmrf/articles/data-model.md).

## Fictional example files

Two independently authored HPT JSON v3 files are bundled for reading and
extraction examples. `hospital-basic.json` shows a small hospital
disclosure; `hospital-detailed.json` adds repeated services, pricing
forms, drugs, modifiers, and optional context. All hospital, payer,
plan, and price information is fictional. Locate and open the raw files
with standard R package file access:

``` r

system.file("examples", package = "cmsmrf")
system.file("examples", "hospital-basic.json", package = "cmsmrf")
system.file("examples", "hospital-detailed.json", package = "cmsmrf")
```

Both files can be inspected with
[`mrf_inspect()`](https://centralstatz.github.io/cmsmrf/reference/mrf_inspect.md)
and extracted individually or together with
[`mrf_parse()`](https://centralstatz.github.io/cmsmrf/reference/mrf_parse.md).
Large sources may need substantial memory and disk space; successful
extraction of two realistic single-root files does not establish support
for arbitrary larger files.

## Planned initial release

The intended **v0.0.1** release focuses on HPT files in the JSON v3
format. The source-aware relational model, fictional examples,
lightweight inspection, and verified one-file or multi-file extraction
across the approved source model, with file-byte fingerprints and
consequential diagnostics, are available. The final public workflow and
release work remain planned. CSV layouts, Transparency in Coverage
files, and other CMS specification families are outside the initial
release scope.

Development takes place in the [cmsmrf
repository](https://github.com/centralstatz/cmsmrf). The [package
website](https://centralstatz.github.io/cmsmrf/) provides the current
package reference, and issues can be reported in the [issue
tracker](https://github.com/centralstatz/cmsmrf/issues).
