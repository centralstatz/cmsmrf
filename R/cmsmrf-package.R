#' cmsmrf: CMS Healthcare Price Transparency Machine-Readable Files
#'
#' `cmsmrf` makes CMS healthcare price transparency specifications and
#' machine-readable files accessible within R. Current support focuses on
#' Hospital Price Transparency JSON v3 files. The complete logical relational
#' contract is documented in
#' [cmsmrf-model]. [mrf_inspect()] reports a small source overview, and
#' [mrf_parse()] extracts the approved HPT JSON v3 source model from one or more
#' ordered local files into a persistent DuckDB database with file-byte
#' fingerprints and consequential processing findings. The official website is
#' <https://cmsmrf.centralstatz.com/>. Start with `vignette("cmsmrf", package = "cmsmrf")` for a guided, executable
#' introduction. See [cmsmrf-model] for the full relational contract.
#'
#' @keywords internal
"_PACKAGE"
