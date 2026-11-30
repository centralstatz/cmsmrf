# Internal HPT JSON fixtures

These small, fictional files isolate source conditions for later processing tests. They are testing inputs, not user-facing examples or expected parser outputs. The complete, conforming examples live in `inst/examples/`.

| File | Intended condition | JSON / pinned CMS schema |
|---|---|---|
| `missing-service-codes.json` | One service omits the required `code_information` array. | Valid JSON; schema-invalid. |
| `malformed-json.json` | An array value is left unfinished. | Invalid JSON. |
| `unsupported-declared-version.json` | Root `version` is `2.0.0` while the remaining structure uses v3. | Valid JSON and schema-valid; the schema requires a nonempty string but does not enumerate supported versions. |
| `ambiguous-modifier-code.json` | One charge references `TC`; two root modifier definitions share that code. | Valid JSON and schema-valid; the model's conditional modifier link cannot resolve uniquely. |
| `unequal-location-addresses.json` | Two location names accompany one address. | Valid JSON and schema-valid; positional pairing leaves one location without an address. |

The fixtures do not prescribe future parsing status, transaction behavior, or diagnostic messages. Access them in tests with `testthat::test_path("fixtures", "<filename>")`.
