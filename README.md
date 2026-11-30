
<!-- README.md is generated from README.Rmd. Please edit that file -->

# cmsmrf <img src="man/figures/logo.png" align="right" height="106" alt="cmsmrf R package hex logo" />

`cmsmrf` is an R package in early development at [CentralStatz
Statistical & Data Sciences LLC](https://centralstatz.com/). It is
intended for analysts, researchers, data scientists, and developers who
need to understand and use healthcare price transparency
machine-readable files (MRFs) published under Centers for Medicare &
Medicaid Services (CMS) requirements.

<!-- badges: start -->

[![CRAN
Status](https://www.r-pkg.org/badges/version/cmsmrf)](https://cran.r-project.org/package=cmsmrf)
![CRAN_Download_Counter](http://cranlogs.r-pkg.org/badges/grand-total/cmsmrf)
[![R CMD
check](https://github.com/centralstatz/cmsmrf/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/centralstatz/cmsmrf/actions/workflows/R-CMD-check.yaml)
[![pkgdown](https://github.com/centralstatz/cmsmrf/actions/workflows/pkgdown.yaml/badge.svg)](https://github.com/centralstatz/cmsmrf/actions/workflows/pkgdown.yaml)
[![License: Apache
2.0](https://img.shields.io/badge/License-Apache%202.0-blue.svg)](LICENSE.md)
[![Codecov test
coverage](https://codecov.io/gh/centralstatz/readmit/graph/badge.svg)](https://app.codecov.io/gh/centralstatz/readmit)
<!-- badges: end -->

## Installation

Install the development version from GitHub with:

``` r
# install.packages("remotes")
remotes::install_github("centralstatz/cmsmrf")
```

## Current status

The package is at development version `0.0.0.9000` and has not been
released on CRAN. The currently implemented public function,
`mrf_specification()`, returns the package’s static reference to the CMS
Hospital Price Transparency (HPT) JSON v3 schema and data dictionary:

``` r
cmsmrf::mrf_specification()
```

This reference identifies the specification used for package
development. It does not assess whether an individual hospital file
conforms to that specification.

## Data model

The planned database has 16 relations: 12 preserve source-disclosed
hospital information, and four record database creation context,
attempted files, per-file counts, and consequential processing findings.
`source_file` identifies every attempted input; an `mrf_file` row
represents its materialized JSON root. The diagram shows their
relationships.

<figure>
<img src="vignettes/data-model.svg"
alt="High-level HPT JSON relational model" />
<figcaption aria-hidden="true">High-level HPT JSON relational
model</figcaption>
</figure>

The [HPT JSON Relational Data
Model](https://centralstatz.github.io/cmsmrf/articles/data-model.html)
vignette is the authoritative contract for grains, fields, keys, CMS
source mappings, processing information, and interpretation limits. From
an installed package, open it with
`vignette("data-model", package = "cmsmrf")`. The model is documentation
at this stage; MRF parsing and database creation are not yet available.

## Fictional example files

Two independently authored HPT JSON v3 files are bundled for reading and
future extraction examples. `hospital-basic.json` shows a small hospital
disclosure; `hospital-detailed.json` adds repeated services, pricing
forms, drugs, modifiers, and optional context. All hospital, payer,
plan, and price information is fictional. Locate and open the raw files
with standard R package file access:

``` r
system.file("examples", package = "cmsmrf")
system.file("examples", "hospital-basic.json", package = "cmsmrf")
system.file("examples", "hospital-detailed.json", package = "cmsmrf")
```

Package functions for inspecting or parsing these files are still
planned.

## Planned initial release

The intended **v0.0.1** release focuses on HPT files in the JSON v3
format. Planned capabilities include inspecting supported source files,
explaining a source-aware relational model, and extracting one or more
files into a persistent DuckDB database. Small fictional example MRFs
and a documented workflow are also planned. These inspection and
extraction capabilities are not yet available. CSV layouts, Transparency
in Coverage files, and other CMS specification families are outside the
initial release scope.

Development takes place in the [cmsmrf
repository](https://github.com/centralstatz/cmsmrf). The [package
website](https://centralstatz.github.io/cmsmrf/) provides the current
package reference, and issues can be reported in the [issue
tracker](https://github.com/centralstatz/cmsmrf/issues).
