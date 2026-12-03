# cmsmrf

Healthcare price transparency

From machine-readable files to usable healthcare data.

Inspect, extract, and explore CMS Hospital Price Transparency JSON
disclosures using R and DuckDB.

[Get started](https://cmsmrf.centralstatz.com/articles/cmsmrf.md)
[Explore real-world
data](https://cmsmrf.centralstatz.com/articles/aspirus.md)

![cmsmrf hex logo: a medical cross with a dollar motif](logo.svg)

A practical path through published data

## Inspect → Extract → Explore

Hospital machine-readable files can be large and deeply nested. `cmsmrf`
preserves their disclosed records and relationships in a database you
can query with familiar tools.

01

### Inspect

Understand a source file, its declared version, and its contents before
extraction.

02

### Extract

Transform supported hospital JSON into a persistent relational DuckDB
database.

03

### Explore

Query source records, processing outcomes, and pricing context in R or
SQL.

Published HPT JSON→**cmsmrf**→Relational DuckDB→Your analysis

Find your next step

## Documentation for every stage

[Start here](https://cmsmrf.centralstatz.com/articles/cmsmrf.md)

### Getting Started

Run the complete workflow with small, fictional files included in the
package.

Read the guide → [Understand the
output](https://cmsmrf.centralstatz.com/articles/data-model.md)

### Data Model

Look up relation grains, columns, keys, source mappings, and
interpretation limits.

Explore the model → [See real
data](https://cmsmrf.centralstatz.com/articles/aspirus.md)

### Aspirus Tutorial

Follow an applied exploration of three published hospital disclosures.

Read the article → [Use the
interface](https://cmsmrf.centralstatz.com/reference/index.md)

### Function Reference

Find the four public functions for reference, examples, inspection, and
extraction.

Browse functions →

Version 0.0.1 available

## Install from GitHub

Install the [stable v0.0.1 GitHub
release](https://github.com/centralstatz/cmsmrf/releases/tag/v0.0.1):

``` r
# install.packages("remotes")
remotes::install_github("centralstatz/cmsmrf", ref = "v0.0.1")
```

For the current development version, use
`remotes::install_github(“centralstatz/cmsmrf”)`.

Then try
[`cmsmrf::mrf_example()`](https://cmsmrf.centralstatz.com/reference/mrf_example.md)
to find the bundled teaching files, or open the [Getting Started
guide](https://cmsmrf.centralstatz.com/articles/cmsmrf.md).

### Supported today

CMS Hospital Price Transparency **JSON schema V3.0.0**, informed by the
pinned CMS data dictionary v3.0. Extracted records and processing
information are stored in a persistent DuckDB database.

The package supports data access and interpretation. It does not certify
CMS compliance, normalize prices across services, or estimate a patient
bill.

[Read the documented scope and model
→](https://cmsmrf.centralstatz.com/articles/data-model.md)
