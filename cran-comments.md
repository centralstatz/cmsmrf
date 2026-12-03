## R CMD check results

Local macOS Golden Gate 27.2.1 (Apple Silicon, R 4.6.2):
`R CMD check --as-cran` on the committed `0.0.1` source returned 1 error,
0 warnings, and 1 note. The test error expects the former development version
`0.0.0.9000` in `database_metadata.package_version`, but extraction correctly
records `0.0.1`. The note is "New submission".

This draft is not ready for submission. Replace these results after a reviewed
correction and renewed exact-source verification.

## Submission context

This will be the first CRAN submission of `cmsmrf`.
