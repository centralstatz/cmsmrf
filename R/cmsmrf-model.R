#' HPT JSON relational data model
#'
#' @description
#' The `cmsmrf` database represents published CMS Hospital Price
#' Transparency (HPT) JSON v3 disclosures through source-aware relations.
#' The model preserves separate service, code, charge, payer-term, and modifier
#' grains, with compact file-scoped positional keys. It does not infer unique
#' real-world services, payers, or prices from repeated labels or codes.
#'
#' @details
#' The authoritative, complete relational contract is the package vignette
#' *HPT JSON Relational Data Model*. It defines 12 source-derived relations and
#' four package-generated relations for database context, attempted files,
#' materialized row counts, and processing findings. `source_file.file_id`
#' identifies attempted inputs in one-based order; source records retain
#' file-scoped positional keys. The vignette gives grains, columns, logical
#' types, keys, JSON mappings, pricing meanings, and limitations against the
#' pinned CMS schema and dictionary returned by [mrf_specification()]. The
#' [mrf_parse()] creates the complete database structure from one or more local
#' JSON v3 sources and populates core file, location, NPI, service, drug, code,
#' charge, and payer fields. Other source fields and relations remain for later increments;
#' empty output is not proof of source absence at this development stage.
#'
#' Open the full contract from an installed package with
#' `vignette("data-model", package = "cmsmrf")`, or read it on the
#' [package website](https://centralstatz.github.io/cmsmrf/articles/data-model.html).
#'
#' @seealso [mrf_specification()], [mrf_parse()]
#' @name cmsmrf-model
NULL
