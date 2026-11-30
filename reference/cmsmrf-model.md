# HPT JSON relational data model

The planned `cmsmrf` database represents published CMS Hospital Price
Transparency (HPT) JSON v3 disclosures through source-aware relations.
The model preserves separate service, code, charge, payer-term, and
modifier grains, with compact file-scoped positional keys. It does not
infer unique real-world services, payers, or prices from repeated labels
or codes.

## Details

The authoritative, complete relational contract is the package vignette
*HPT JSON Relational Data Model*. It defines the source-derived relation
grains, columns, logical types, keys, JSON mappings, pricing meanings,
and limitations against the pinned CMS schema and dictionary returned by
[`mrf_specification()`](https://centralstatz.github.io/cmsmrf/reference/mrf_specification.md).
The paired location names and addresses are matched by source position;
absent counterparts remain missing. The optional `service_drug` relation
remains separate, and `last_updated_on` remains source text.
Package-generated processing metadata and diagnostics will be documented
when that part of the model is established. Extraction and database
creation are not yet implemented.

Open the full contract from an installed package with
[`vignette("data-model", package = "cmsmrf")`](https://centralstatz.github.io/cmsmrf/articles/data-model.md),
or read it on the [package
website](https://centralstatz.github.io/cmsmrf/articles/data-model.html).

## See also

[`mrf_specification()`](https://centralstatz.github.io/cmsmrf/reference/mrf_specification.md)
