#' cmsmrf: CMS Healthcare Price Transparency Machine-Readable Files
#'
#' `cmsmrf` is under development. Its intended purpose is to make CMS
#' healthcare price transparency specifications and machine-readable files
#' accessible within R. The first release will focus on Hospital Price
#' Transparency files. The complete logical relational contract is documented in
#' [cmsmrf-model]. [mrf_inspect()] reports a small source overview, and
#' [mrf_parse()] extracts the approved HPT JSON v3 source model from one or more
#' ordered local files into a persistent DuckDB database with file-byte
#' fingerprints and consequential processing findings. The initial public
#' release remains in development. The official website is
#' <https://cmsmrf.centralstatz.com/>. Start with `vignette("cmsmrf", package = "cmsmrf")` for a guided, executable
#' introduction. See [cmsmrf-model] for the full relational contract.
#'
#' @keywords internal
"_PACKAGE"
