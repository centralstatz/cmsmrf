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

[`mrf_parse()`](https://centralstatz.github.io/cmsmrf/reference/mrf_parse.md)
now extracts a documented core subset of one local HPT JSON v3 file into
a persistent DuckDB database. For example:

``` r

path <- system.file("examples", "hospital-basic.json", package = "cmsmrf")
database <- tempfile(fileext = ".duckdb")
cmsmrf::mrf_parse(path, database, quiet = TRUE)
con <- DBI::dbConnect(duckdb::duckdb(), dbdir = database, read_only = TRUE)
DBI::dbGetQuery(con, "SELECT hospital_name FROM mrf_file")
DBI::dbDisconnect(con)
```

This development-stage extraction fills core file, service, code,
charge, and payer fields. Numeric values use ordinary double-precision
conversion; an unconvertible value becomes `NULL` with a field-level
diagnostic while other usable information remains available. Other model
fields and relations are present but not yet extracted; empty tables and
`NULL` values do not prove source absence. A database diagnostic records
this coverage limit.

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
The implemented extraction currently populates only the core subset
described above.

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

Both files can be extracted individually with
[`mrf_parse()`](https://centralstatz.github.io/cmsmrf/reference/mrf_parse.md).
File inspection and complete extraction remain planned.

## Planned initial release

The intended **v0.0.1** release focuses on HPT files in the JSON v3
format. The source-aware relational model, fictional examples, and an
initial one-file extraction path are available. File inspection,
complete extraction, multi-file processing, and the final public
workflow remain planned. CSV layouts, Transparency in Coverage files,
and other CMS specification families are outside the initial release
scope.

Development takes place in the [cmsmrf
repository](https://github.com/centralstatz/cmsmrf). The [package
website](https://centralstatz.github.io/cmsmrf/) provides the current
package reference, and issues can be reported in the [issue
tracker](https://github.com/centralstatz/cmsmrf/issues).
