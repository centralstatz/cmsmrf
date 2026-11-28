# CMS Hospital Price Transparency Specification Structure and Analytical Representation

- Assessment date: 2026-11-27
- Package development version: 0.0.0.9000
- Target release: 0.0.1
- Scope: Current CMS Hospital Price Transparency (HPT) machine-readable file (MRF) information structure, physical formats, selected v2-to-v3 changes, and implications for downstream analysis
- Evidence retrieved: 2026-11-27

This is a point-in-time assessment for downstream consumers of published hospital MRFs. It does not approve a package architecture, relational schema, supported format list, parser, or compliance rules. **CMS defines** marks a dictionary or guidance statement; **observed** marks direct examination of schemas, templates, examples, or repository history; **interpretation** marks an analytical inference. The [preceding ecosystem assessment](20261127-cms-specification-ecosystem.md) covers CMS publication, governance, and version logistics in more detail.

## Executive summary

**CMS defines** a recurring information core: file and hospital context; descriptions of items or services and their billing/accounting codes; one or more standard-charge contexts, including service setting; gross and cash charges; payer/plan-specific negotiated charges and methodologies; de-identified negotiated dollar bounds; and explanatory information. In v3, payer-specific percentage or algorithm terms also have associated historical allowed-amount statistics. A billing code is an attribute of a disclosed item or service, not a unique identifier for a real-world service or a price. [JSON dictionary][json-dict], [CSV dictionary][csv-dict], [update guide][guide].

**Observed:** The [JSON schema][json-schema] nests charge contexts beneath service entries and payer terms beneath charge contexts. The [tall CSV template][tall-template] represents a payer/plan term in ordinary columns and can repeat item details across rows. The [wide CSV template][wide-template] puts payer/plan identity in repeated column-header groups. The formats share many semantic elements but differ in record boundaries, modifier representation, and how explicitly relationships are carried. The official [JSON example][json-example] and [CSV examples][examples] illustrate those choices; they do not bound what the specifications permit.

**Interpretation:** A relatively simple *common analytical core* appears feasible if extraction retains the source file, row or array position, charge context, payer/plan association, methodology, missingness, and qualifications. The source does **not** provide a universal item identifier or a guaranteed cross-format grouping key. A common representation must therefore allow format-specific context and avoid inventing service equivalence. This is evidence for later design, not an approved table structure.

**Observed historical continuity:** The v2.2.1 and v3 JSON schemas retain the same main nesting of service → code/charge → payer information, and v2 and v3 CSV templates retain tall and wide layouts. The v3 change is nevertheless analytically significant: it replaces `estimated_amount` with allowed-amount percentiles and a count, adds required file metadata, and changes some names and modifier options. Structural resemblance does not make pricing fields semantically interchangeable. [v2 JSON schema][json-v2], [v3 JSON schema][json-schema], [v2 tall template][v2-tall], [v2 wide template][v2-wide], [update guide][guide].

## Objective, reference materials, and method

The question is what must be understood to turn a published HPT MRF into interpretable, source-faithful structured data. I examined CMS's current v3.0 [JSON][json-dict] and [CSV][csv-dict] dictionaries, the V3.0.0 [JSON schema][json-schema], [tall][tall-template] and [wide][wide-template] CSV templates, the [official examples][examples], the [v2.2-to-v3.0 update guide][guide], and representative archived [v2.2.1 JSON][json-v2] and [V2.0.0 CSV][v2-tall] artifacts. CMS's [HPT resources page][cms-resources] and [FAQ][cms-faq] reconfirm the three CMS template layouts. The repository was inspected at `master` commit `6855f04377ec6e87f88798cd618a27a826eebd2a` (2026-11-24); its public page still showed 140 commits on 2026-11-27. The dictionaries call themselves v3.0, while the schema and CSV template filenames say V3.0.0. The prior assessment establishes the January 2026 effective date and April 2026 enforcement start for the revised requirements; those are distinct from this artifact revision. [CMS repository][repo], [prior assessment](20261127-cms-specification-ecosystem.md).

I read the dictionaries and change guide, parsed both JSON schemas and the small official examples, compared schema property trees and CSV template headers, and inspected selected example rows. Temporary source material and exploratory analysis remained outside this package repository. I did not inspect large real hospital MRFs, benchmark extraction, test CMS's validator, or make a complete field-by-field conformance inventory. A template header shows how to encode data; an example value does not establish a universal rule or typical hospital practice.

## Conceptual information and relationships

The following is a **conceptual reading of the specifications**, not a proposed package schema. Cardinalities describe what the examined artifacts explicitly permit or require, not how often a relationship occurs in real hospital files.

| Concept | Meaning and relationship | Why an analyst must retain it |
| --- | --- | --- |
| File/hospital context | One MRF gives hospital name, update date, declared template/schema version, location names and addresses, licensure, attestation and attester, and type 2 organizational NPIs. Multiple locations/addresses/NPIs may be listed. | Establishes who disclosed the data, when, and the scope it claims. The listed NPIs do not by themselves assign each charge to a particular location. [JSON dictionary][json-dict], [CSV dictionary][csv-dict]. |
| Item or service disclosure | A general description has one or more billing/accounting code–type pairs in JSON; the CSV has numbered code–type column pairs. A JSON service entry has one or more standard-charge objects. | Code systems, descriptions, drug units, and billing context affect what is being priced. Codes may repeat; no source-wide service identifier or uniqueness rule was found. [JSON schema][json-schema], [CSV dictionary][csv-dict]. |
| Charge context | A JSON standard-charge object has a `setting` and may hold gross, cash, de-identified bounds, notes, modifier references, and payer information. CSV rows place setting and charge fields together, but flatten the nesting differently. | Inpatient, outpatient, and both are distinct contexts. Gross and cash figures must not be confused with negotiated payer terms. [JSON dictionary][json-dict], [CSV dictionary][csv-dict]. |
| Payer/plan term | Within a JSON charge object, each payer-information entry names a payer and plan, a methodology, and at least one negotiated dollar, percentage, or algorithm representation. Tall CSV has payer and plan values in each applicable row; wide CSV repeats fields by payer/plan header. | The payer/plan and methodology belong with the reported charge representation and its notes/statistics. Names are labels, not standardized entity IDs. [JSON dictionary][json-dict], [CSV dictionary][csv-dict]. |
| Modifiers and qualifications | JSON has optional root-level modifier descriptions and payer-specific explanations, with optional `modifier_code` references from charge objects. CSV has a `modifiers` field and can include modifier-only rows in examples and dictionary instructions. File- and payer-level notes and optional contract provisions add context. | Modifier and contract terms may change interpretation without constituting another simple dollar price. Cross-format modifier relationships are not identical. [JSON dictionary][json-dict], [CSV dictionary][csv-dict], [JSON example][json-example]. |

**Observed schema cardinality:** The v3 JSON schema requires a nonempty `standard_charge_information` array. Each service object requires a description, nonempty `code_information` array, and nonempty `standard_charges` array. Each charge object requires a setting; its `payers_information` array is optional but nonempty when present. A payer object requires payer name, plan name, and methodology, plus at least one negotiated-charge representation through a conditional. Optional root `modifier_information` is an array with payer-specific modifier descriptions. The schema does not declare `uniqueItems`, a service ID, a charge ID, or a uniqueness key for payer/plan objects. Thus it permits repeated descriptions, codes, charge contexts, and payer names; neither physical equality nor conceptual identity follows automatically. [V3 JSON schema][json-schema].

**Relationship limits:** JSON nesting establishes containment, not that two independently listed service objects are the same service. CSV column position establishes code–type pairing; wide header names associate a payer and plan with each field group. Tall rows associate the payer term shown on that row with the other row values. The CSV dictionary does not define a unique group key that would prove repeated tall rows belong to one JSON-like charge object. Multiple locations may be listed for an MRF, but no service-level location identifier maps every row/object to one location. An analyst should not create such links by matching codes, descriptions, payer names, or array position alone. [JSON schema][json-schema], [CSV dictionary][csv-dict], [CSV examples][examples].

At the *source-entry* level, a JSON service can have many codes and many charge contexts, and each charge can have many payer entries. Across the file, the same code can occur in several service entries and a payer/plan can occur in many charge entries: those are potentially many-to-many analytical associations, not a license to merge entries into unique code, service, or payer entities. No mandatory stable identifiers for those inferred entities were found in the examined templates or schema. [JSON schema][json-schema], [JSON example][json-example], [CSV examples][examples].

## JSON: explicit nesting with open-ended edges

The v3 JSON root holds file metadata and the `standard_charge_information` array. Each service object contains `description`, optional `drug_information`, `code_information[]`, and `standard_charges[]`. Each charge object contains `setting`, optional gross/cash/minimum/maximum and notes, optional `modifier_code[]`, and optional `payers_information[]`. Each payer entry holds payer/plan names, methodology, one or more negotiated-charge representations, and possibly allowed-amount statistics and notes. A separate root `modifier_information[]` describes modifier codes and how they affect payer/plan charges. These are direct schema/dictionary structures, shown schematically below. [JSON dictionary][json-dict], [JSON schema][json-schema].

```text
MRF (hospital, locations, version, update date, attestations, NPIs)
 ├─ standard_charge_information[] (description, optional drug units)
 │   ├─ code_information[] (code, type)
 │   └─ standard_charges[] (setting, gross/cash/bounds/notes)
 │       ├─ payers_information[] (payer, plan, methodology, price form, statistics)
 │       └─ modifier_code[] (optional references by code)
 └─ modifier_information[] (optional code, description, payer/plan explanations)
```

**Observed example, not a cardinality rule:** The official v3 JSON example has 22 service entries and three modifier descriptions. Its first service (brain MRI) has two code pairs (RC `611` and CPT `70551`) and one charge object, with more than one payer entry. Every service in that small example has one charge object, although the schema explicitly permits multiple. Four example entries share the HCPCS code `H0017`; this alone cannot establish that they represent one interchangeable service. [V3 JSON example][json-example], [V3 JSON schema][json-schema].

**Dictionary versus schema:** The dictionary supplies definitions and conditional instructions that a property tree alone cannot convey: positive numeric conventions, when dollar conversion is expected, the meaning and period of allowed-amount statistics, explanations for zero remittance counts, NDC drug-unit context, and permissible hospital-created attributes. The JSON schema defines structural predicates but does not enumerate the expected `version` value or encode every human-readable interpretation. It leaves `additionalProperties` unspecified, so optional dictionary concepts such as `general_contract_provisions`, `financial_aid_policy`, and `billing_class` can appear without named schema properties; the official JSON example includes `general_contract_provisions`. Their absence from the schema property list must not be mistaken for a ban or for schema-validated meaning. [JSON dictionary][json-dict], [JSON schema][json-schema], [JSON example][json-example].

## CSV: metadata rows and two ways to flatten payer terms

Both CSV templates have **row 1** general-data headers, **row 2** their values, and **row 3** item/charge headers; disclosure rows follow. File-level locations, addresses, and NPIs can be pipe-separated values within cells. The CSV dictionary asks that multiple location names and addresses be listed in corresponding order, but does not provide a per-charge location key. Numbered `code|[i]` and `code|[i]|type` headers carry multiple code–type pairs. `[state]`, `[i]`, `[payer_name]`, and `[plan_name]` in template headers are placeholders, not literal values for completed files. The dictionary allows optional hospital-created columns and notes that header spaces and value case may vary. [CSV dictionary][csv-dict], [tall template][tall-template], [wide template][wide-template].

| Feature | Tall CSV | Wide CSV |
| --- | --- | --- |
| Payer/plan identity | Ordinary `payer_name` and `plan_name` row values. | Embedded in each repeated payer/plan header group. |
| Negotiated charge and statistics | Row columns such as `standard_charge|negotiated_dollar`, `median_amount`, `count`, and methodology belong to that row's payer/plan. | Repeated payer/plan header group supplies dollar/percentage/algorithm, percentile/count, methodology, and payer notes. The dictionary requires all nine headers for a payer/plan group once it appears. |
| Repetition | The same description, codes, setting, and non-payer charges may recur across rows for different payer terms; the example does this. | One row can include multiple payer/plan groups; the example does this. |
| Qualification | `additional_generic_notes` may carry both general and payer-specific context. | General and `additional_payer_notes|payer|plan` fields are distinct. |
| Modifiers | `modifiers` is a row value; the dictionary permits a modifier disclosure without an item/service under conditions. | Same row field, potentially alongside several payer/plan groups. |

These statements follow the [CSV dictionary][csv-dict], [templates][tall-template], and official [tall][tall-example] and [wide][wide-example] examples. The examples demonstrate two payer rows for the same brain MRI in tall CSV and two payer header groups on one brain-MRI row in wide CSV. They also include modifier-only rows without ordinary service codes. Neither repeated rows nor wide column groups are an independent unique service key. A wide file can be very wide as plans and code pairs increase, while a tall file can repeat contextual values extensively; these are format consequences, not measured prevalence or a performance benchmark.

## Cross-format commonality and limits

| Analytical concept | JSON | Tall CSV | Wide CSV | Assessment of commonality |
| --- | --- | --- | --- | --- |
| Hospital/file context | Root properties and arrays | First two rows; some pipe-delimited cells | Same | Shared meanings, different physical types and location/address association mechanics. |
| Service description, codes, drug data | Service object, code array, optional drug object | Disclosure row and numbered code columns | Same | Shared concepts; rows and nested objects lack a universal cross-format service identity. |
| Setting and gross/cash/bounds | Charge object | Row fields, possibly repeated by payer | Row fields with several payer groups | Semantically related fields, but different charge context boundaries. |
| Payer/plan negotiated term | Nested payer entry | Row payer/plan columns | Payer/plan in column headers | A common payer-term view appears possible only after retaining source context and separating header-derived labels from cell values. |
| Percentage/algorithm and allowed statistics | Fields within payer entry | Fields on payer row | Payer/plan header group fields | Shared v3 concepts; they are not always an immediately comparable dollar amount. |
| Modifiers | Root modifier definitions, optional charge references | Row modifier values and possible modifier-only rows | Same | Related intent, different structure; lossless equivalence is unproven. |
| Contract provisions and notes | Optional structured provisions and notes | General free-text column/cell | General and payer notes | Some context cannot be mapped to identical field granularity without preserving its original scope. |

**Interpretation:** Common extraction of hospital context, item descriptions, code pairs, charge settings, price forms, and payer/plan terms looks feasible. It is *not* established that the three physical layouts are losslessly interchangeable or that a single row represents the same thing across them. A relational decomposition may separate repeated children for usability, but must retain source location (file, row or array position), raw labels/values where meaningful, and explicit associations. A de-identified min/max is a bound over negotiated dollar amounts, not a payer-level rate; preserving its scope matters. CSV tall grouping and modifier linkage are especially vulnerable to invented relationships. [JSON dictionary][json-dict], [CSV dictionary][csv-dict], [templates][wide-template].

**Exploratory illustration, not an approved model:** An analyst might inspect file context, source service entries/rows, their code pairs, charge contexts, and payer terms as separate views linked by *source position*. That would make repeated values easier to analyze while keeping the original disclosed boundary. The exact tables, keys, cardinalities, and handling of CSV row grouping remain architectural decisions. No claim is made that each CSV row can be reconstructed as a unique JSON object.

## Selective structural comparison: v2.2-era to v3

The archived v2.2.1 JSON schema and current v3 schema have the same nine named definition families for service, code, charge, payer, drug, and modifier information (with `affirmation` becoming `attestation`). The service object still contains a code array and charge array; the payer term remains nested under a charge. The archived V2.0.0 CSV templates and V3.0.0 templates retain the same three-row metadata/header arrangement and tall-versus-wide payer strategy. These are **observed structural continuities**, not proof that old files can be processed by future code unchanged. [Archived JSON schema][json-v2], [current JSON schema][json-schema], archived [tall][v2-tall] and [wide][v2-wide] templates, current [tall][tall-template] and [wide][wide-template] templates.

| v3 change documented by CMS | Analytical significance |
| --- | --- |
| `hospital_location` renamed `location_name`; file gains attester name, type 2 NPI, and expanded attestation | The location concept persists, but file context and available identifiers change. The NPI list still does not identify which service charge belongs to which location. |
| `estimated_amount` removed; payer-specific median, 10th and 90th percentile allowed amounts plus remittance `count` added | A former estimate is not interchangeable with historical allowed-amount distribution summaries. Counts can be `0`, `1 through 10`, or an integer of at least 11; they are not always numeric counts suitable for arithmetic. |
| At least one negotiated-charge form required when a payer term is present; new conditions for percentage/algorithm statistics and zero counts | A payer/plan label without a charge representation should not be silently treated as a dollar price. Missing statistics can affect interpretation, but the package's later response need not mirror a CMS compliance validator. |
| Additional JSON `modifier_code` reference and modifier `setting`; drug `unit` becomes numeric | Modifier linkage and type handling differ across versions even though the main service/charge nesting continues. |

CMS's [v2-to-v3 guide][guide] directly documents these changes. The prior [ecosystem assessment](20261127-cms-specification-ecosystem.md) explains that CSV V2.0.0 and JSON V2.2.1 were different contemporaneous version labels; comparing those artifacts is a **selective structural comparison**, not a claim that they formed one synchronized release. The current reference is a reasonable candidate for *initial investigation* because it is CMS's currently applicable v3 material, but neither a final package reference snapshot nor historical support is approved here.

## Pricing interpretation and fidelity risks

CMS distinguishes **gross charge** (chargemaster amount before discounts), **discounted cash price** (for a cash-paying individual), **payer-specific negotiated charge**, and de-identified **minimum/maximum negotiated dollar charges**. These have different scopes. The payer charge may be reported as a dollar amount, a percentage, an algorithm, or a combination where documented; the `methodology` describes the contracting arrangement (case rate, fee schedule, percent of total billed charges, per diem, or other). A percentage or algorithm that cannot be reduced from available terms is not a directly comparable dollar amount. The dictionary directs hospitals to calculate and report a dollar amount when it can be derived and to provide supporting information otherwise. [JSON dictionary][json-dict], [CSV dictionary][csv-dict].

The dictionaries condition de-identified minimum and maximum reporting on a payer-specific negotiated **dollar** amount. Those bounds summarize negotiated dollar charges for an item or service; they do not identify which payer supplied the extreme or supply a substitute dollar value for an unquantified percentage/algorithm. [JSON dictionary][json-dict], [CSV dictionary][csv-dict].

The v3 median, 10th percentile, and 90th percentile are **historical total allowed amounts** from a 12–15 month period before posting, for payer/service arrangements reported as percentage or algorithm, rather than negotiated prices or predicted patient bills. The `count` describes contributing remittances; `1 through 10` is a categorical range, and `0` leads to an explanatory note rather than percentile values. An analyst must retain statistic type, payer/plan, applicable service/setting, count category, and notes; treating these as additional negotiated dollar prices would change their meaning. [JSON dictionary][json-dict], [CSV dictionary][csv-dict], [update guide][guide].

Setting (`inpatient`, `outpatient`, `both`), optional billing class, code system, drug units, modifier code, methodology, and notes qualify what a reported amount refers to. A case rate or per diem is not automatically comparable to a fee-schedule unit amount. Optional general contract provisions can affect claim-level payment beyond an item-level amount. The [official examples][examples] contain repeated billing codes in distinct disclosures and modifier-only rows; they show why matching code alone is unsafe, although they do not establish how common such cases are in real MRFs. Missing amounts must remain missing; an empty CSV cell is not zero or a negative finding about a contract. [JSON dictionary][json-dict], [CSV dictionary][csv-dict].

## Extraction and downstream file assessment considerations

**Implications for future extraction design:** The JSON service array and nested payer arrays can be large and variable; the three layouts may produce many repeated codes/charges or numerous dynamic payer columns. Incremental processing and preservation of source position may matter for memory use and traceability, but no implementation strategy or storage technology is selected here. Flattening must avoid copying a gross charge into separate payer-specific amounts as though the gross figure were independently negotiated; joining codes to charges must avoid a false Cartesian product when a service has multiple of each. Sparse fields, free text, hospital-defined attributes, and ambiguous groupings may need raw-context retention. These are conceptual risk scenarios grounded in the [schema][json-schema] and [CSV layouts][csv-dict], not measured properties of hospital files.

For downstream consumption, proportionate file assessment might communicate:

1. **Processing blockers:** unreadable syntax, missing expected header structure, or an unrecognizable payer-column pattern that prevents trustworthy extraction of a chosen format.
2. **Interpretation risks despite processability:** missing payer/plan or methodology context for a reported negotiated value, unusual data types, ambiguous tall-row grouping, incomplete modifier linkage, percentage/algorithm without understandable derivation, or loss of source fields during extraction.
3. **Other specification deviations:** issues with no material effect on the package's intended analytical extraction could be reported or deferred without treating every deviation as fatal.

These are **exploratory distinctions**, not an approved diagnostic taxonomy. The [CMS HPT validator][validator] is useful context for template/form checks, but [CMS cautions][webinar] that its outcome does not certify full regulatory compliance; recreating it would exceed this package's analytical purpose. The package should ultimately distinguish what it could read, what it extracted, what may be hard to interpret, and what information it could not preserve. No validation framework is designed here.

## Artifact use and redistribution: proportionate review

The HPT specification repository is public and CMS links it as the source for required dictionaries, templates, and schema; reading and citing its artifacts for this assessment was possible. The inspected repository had **no declared license file or GitHub license metadata**. CMS's [open-source policy][cms-oss] describes a default license for CMS *open-source projects*, but that policy does not itself establish a license for every artifact in this particular repository. [CMS repository][repo], [CMS HPT resources][cms-resources], [repository metadata][repo-api].

Under [17 U.S.C. § 105][copyright-law], U.S. government works generally lack U.S. copyright protection. [USAGov cautions][usagov] that a federal site can also contain third-party material, marks, or other restricted content. This assessment cannot establish the authorship and rights status of every HPT artifact or embedded code terminology. **Interpretation:** linking to and describing the CMS materials is distinct from bundling copies in a distributed R package. Before a decision to redistribute substantial source artifacts, check the specific files, attributions, and any third-party content; seek clarification if necessary. No artifact was bundled and no legal conclusion about unrestricted redistribution is made.

## Implications and open decisions for `cmsmrf`

**Evidence-informed recommendation:** Use the currently applicable v3 materials as the leading candidate for the initial *development reference*, with a simple citation to version and repository commit. The precise reference snapshot, final v0.0.1 format scope, and package interfaces remain for architecture review. A source-faithful common analytical core seems feasible because the specifications share major information concepts. Preserve format-specific edges and source positions instead of forcing JSON/tall/wide equivalence or promising support for every historical revision. [v3 JSON dictionary][json-dict], [v3 CSV dictionary][csv-dict], [v2-to-v3 guide][guide].

**Foundational questions for architecture discussion:** What is the smallest useful analytical unit of output, given no universal source ID? Which physical formats are in the initial release, and what information from each can be represented without inventing relationships? How will source positions, repeated codes, payer/plan labels, modifiers, notes, and non-dollar charge forms remain visible? What behavior is proportionate when a file is processable but analytically ambiguous? These require deliberate decisions; this assessment does not answer them by decree.

**Questions that can be deferred to focused implementation work:** Precise header normalization tolerance, detailed conditional checks, behavior on real large or irregular MRFs, parser performance and memory tradeoffs, and the treatment of every hospital-defined extension need fixtures and testing. Actual hospital implementations were not inspected here, so prevalence, scale, and real-world completeness cannot be inferred from official examples. Any plan to bundle CMS artifacts should separately resolve the rights question before distribution. No comprehensive additional assessment is assumed necessary before discussing architecture.

## Sources and reproducibility

All materials were retrieved or reconfirmed on 2026-11-27. Commit-pinned links identify the inspected repository state. The [preceding ecosystem assessment](20261127-cms-specification-ecosystem.md) documents the broader HPT specification lifecycle and historical publication record. No CMS source files or research tools were added to the package repository.

[cms-resources]: https://www.cms.gov/priorities/key-initiatives/hospital-price-transparency/resources
[cms-faq]: https://www.cms.gov/files/document/hospital-price-transparency-frequently-asked-questions.pdf
[repo]: https://github.com/CMSgov/hospital-price-transparency
[repo-api]: https://api.github.com/repos/CMSgov/hospital-price-transparency
[json-dict]: https://raw.githubusercontent.com/CMSgov/hospital-price-transparency/6855f04377ec6e87f88798cd618a27a826eebd2a/Machine-readable%20file/documentation/JSON/README.md
[csv-dict]: https://raw.githubusercontent.com/CMSgov/hospital-price-transparency/6855f04377ec6e87f88798cd618a27a826eebd2a/Machine-readable%20file/documentation/CSV/README.md
[json-schema]: https://raw.githubusercontent.com/CMSgov/hospital-price-transparency/6855f04377ec6e87f88798cd618a27a826eebd2a/Machine-readable%20file/documentation/JSON/schemas/V3.0.0_Hospital_price_transparency_schema.json
[tall-template]: https://raw.githubusercontent.com/CMSgov/hospital-price-transparency/6855f04377ec6e87f88798cd618a27a826eebd2a/Machine-readable%20file/documentation/CSV/templates/V3.0.0_Tall_CSV_Format_Template.csv
[wide-template]: https://raw.githubusercontent.com/CMSgov/hospital-price-transparency/6855f04377ec6e87f88798cd618a27a826eebd2a/Machine-readable%20file/documentation/CSV/templates/V3.0.0_Wide_CSV_Format_Template.csv
[json-example]: https://raw.githubusercontent.com/CMSgov/hospital-price-transparency/6855f04377ec6e87f88798cd618a27a826eebd2a/Machine-readable%20file/examples/JSON/v3_json_format_example.json
[examples]: https://github.com/CMSgov/hospital-price-transparency/tree/6855f04377ec6e87f88798cd618a27a826eebd2a/Machine-readable%20file/examples/CSV
[tall-example]: https://raw.githubusercontent.com/CMSgov/hospital-price-transparency/6855f04377ec6e87f88798cd618a27a826eebd2a/Machine-readable%20file/examples/CSV/Tall%20Format%20Examples/V3.0.0_Tall_CSV_Format_Example.csv
[wide-example]: https://raw.githubusercontent.com/CMSgov/hospital-price-transparency/6855f04377ec6e87f88798cd618a27a826eebd2a/Machine-readable%20file/examples/CSV/Wide%20Format%20Examples/V3.0.0_Wide_CSV_Format_Example.csv
[guide]: https://raw.githubusercontent.com/CMSgov/hospital-price-transparency/6855f04377ec6e87f88798cd618a27a826eebd2a/Machine-readable%20file/documentation/UPDATE_GUIDE.md
[json-v2]: https://raw.githubusercontent.com/CMSgov/hospital-price-transparency/6855f04377ec6e87f88798cd618a27a826eebd2a/Machine-readable%20file/archive/documentation/JSON/schemas/V2.2.1_Hospital_price_transparency_schema.json
[v2-tall]: https://raw.githubusercontent.com/CMSgov/hospital-price-transparency/6855f04377ec6e87f88798cd618a27a826eebd2a/Machine-readable%20file/archive/documentation/CSV/templates/V2.0.0_Tall_CSV_Format_Template.csv
[v2-wide]: https://raw.githubusercontent.com/CMSgov/hospital-price-transparency/6855f04377ec6e87f88798cd618a27a826eebd2a/Machine-readable%20file/archive/documentation/CSV/templates/V2.0.0_Wide_CSV_Format_Template.csv
[validator]: https://cmsgov.github.io/hpt-tool/
[webinar]: https://www.cms.gov/files/document/webinar-hospital-price-transparency-cy2026-opps-asc-final-rule-slides.pdf
[cms-oss]: https://github.com/CMSgov/cms-open-source-policy/blob/main/Policy.md
[copyright-law]: https://www.copyright.gov/title17/92chap1.html
[usagov]: https://www.usa.gov/government-copyright
