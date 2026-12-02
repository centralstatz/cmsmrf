
<!-- README.md is generated from README.Rmd. Please edit that file -->

# cmsmrf <img src="man/figures/logo.png" align="right" height="106" alt="cmsmrf R package hex logo" />

`cmsmrf` helps analysts and developers inspect and extract CMS Hospital
Price Transparency machine-readable files. The current development
version supports **HPT JSON schema V3.0.0**, informed by the pinned CMS
data dictionary v3.0, and turns supported files into a persistent
relational DuckDB database. It preserves source-relative records and
processing outcomes so users can explore disclosed information with R
and SQL.

<!-- badges: start -->

[![R CMD
check](https://github.com/centralstatz/cmsmrf/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/centralstatz/cmsmrf/actions/workflows/R-CMD-check.yaml)
[![pkgdown](https://github.com/centralstatz/cmsmrf/actions/workflows/pkgdown.yaml/badge.svg)](https://github.com/centralstatz/cmsmrf/actions/workflows/pkgdown.yaml)
[![Codecov test
coverage](https://codecov.io/gh/centralstatz/cmsmrf/graph/badge.svg)](https://app.codecov.io/gh/centralstatz/cmsmrf)
[![License: Apache
2.0](https://img.shields.io/badge/License-Apache%202.0-blue.svg)](LICENSE.md)
<!-- badges: end -->

## Install and try it

The package is at development version `0.0.0.9000` and has **not** been
released on CRAN. Install it from GitHub:

``` r
# install.packages("remotes")
remotes::install_github("centralstatz/cmsmrf")
```

Inspection and extraction require DuckDB’s JSON extension. DuckDB
manages this extension; if it is not already available, connect to
DuckDB and run `DBI::dbExecute(con, "INSTALL json")` once while online.
See [Getting
Started](https://cmsmrf.centralstatz.com/articles/cmsmrf.html) for the
complete setup and offline-use guidance.

The bundled fictional files provide a small starting point without
downloading hospital data:

``` r
paths <- cmsmrf::mrf_example()
cmsmrf::mrf_inspect(paths[["basic"]])[c("hospital_name", "service_count")]

database <- tempfile(fileext = ".duckdb")
cmsmrf::mrf_parse(paths, database, quiet = TRUE)
con <- DBI::dbConnect(duckdb::duckdb(), dbdir = database, read_only = TRUE)
DBI::dbGetQuery(con, "SELECT file_id, hospital_name FROM mrf_file ORDER BY file_id")
DBI::dbGetQuery(con, "SELECT file_id, status FROM source_file ORDER BY file_id")
DBI::dbDisconnect(con)
unlink(database)
```

`mrf_specification()` identifies the pinned CMS reference;
`mrf_example()` locates bundled sources; `mrf_inspect()` gives a source
overview; and `mrf_parse()` extracts one or more ordered inputs. Each
attempt has a `source_file` outcome. A successful extraction means the
implemented operation completed; it does not certify CMS compliance.
Reported gross, cash, negotiated, percentage, algorithm, and historical
allowed-amount information retain distinct meanings. The package does
not normalize prices, resolve real-world identities, or estimate patient
bills.

## Learn more

- [Getting
  Started](https://cmsmrf.centralstatz.com/articles/cmsmrf.html) walks
  through the complete fictional-source workflow.
- [HPT JSON Relational Data
  Model](https://cmsmrf.centralstatz.com/articles/data-model.html)
  defines all relations, keys, source mappings, and interpretation
  limits.
- [Aspirus
  tutorial](https://cmsmrf.centralstatz.com/articles/aspirus.html)
  explores three real hospital disclosures.
- [Function
  reference](https://cmsmrf.centralstatz.com/reference/index.html)
  documents the public interface.

The [official package website](https://cmsmrf.centralstatz.com/)
provides the curated homepage and documentation. Development takes place
in the [GitHub repository](https://github.com/centralstatz/cmsmrf);
report problems through its [issue
tracker](https://github.com/centralstatz/cmsmrf/issues). `cmsmrf` is
developed by [CentralStatz Statistical & Data Sciences
LLC](https://centralstatz.com/) and licensed under Apache 2.0.
