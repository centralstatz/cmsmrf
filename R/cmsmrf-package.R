#' cmsmrf: CMS Healthcare Price Transparency Machine-Readable Files
#'
#' `cmsmrf` is under development. Its intended purpose is to make CMS
#' healthcare price transparency specifications and machine-readable files
#' accessible within R. The first release will focus on Hospital Price
#' Transparency files. The complete logical relational contract is documented in
#' [cmsmrf-model]. [mrf_inspect()] reports a small source overview, and
#' [mrf_parse()] extracts the approved HPT JSON v3 source model from one or more
#' ordered local files into a persistent DuckDB database with file-byte
#' fingerprints and consequential processing findings. Integrated verification
#' and the public workflow remain in development.
#'
#' @keywords internal
"_PACKAGE"
