# cmsmrf — Package and GitHub Release Procedure

This is the maintainer's reusable procedure for releasing cmsmrf. It follows
conventional R package tooling and adapts the established readmit procedure
to a GitHub release as the standard publication endpoint. CRAN submission is
an optional distribution pathway. The first planned GitHub release is 0.0.1
from development version 0.0.0.9000.

Run shell blocks from the repository root unless a step says otherwise, and R
blocks with cmsmrf as the active project. Review current tool prompts and
effects before acting. This procedure does not itself authorize a version
change, commit, push, external check, submission, tag, or publication. Follow
the approved stage plan and any release-specific authorization. Preserve
intended package functionality and quality; respond to demonstrated defects
and actual feedback with proportionate work.

## 1. Finish release preparation (Increment 7.1)

- Start with the accepted Stage 6 development candidate. Review the initial
  release checklist in [R Packages (2e), Chapter 22](https://r-pkgs.org/release.html)
  and current [CRAN policy](https://cran.r-project.org/web/packages/policies.html).
  The checklist can be followed without opening a GitHub release issue;
  `usethis::use_release_issue()` is available if a tracked checklist is useful
  for a future release.
- Review `DESCRIPTION` title, description, maintainer email, copyright holder,
  license, dependencies, URLs, and release-status wording. Review exported
  examples and return-value documentation, `README.Rmd`/`README.md`, installed
  vignettes, and the pkgdown homepage. Review the current public status and do not claim a release or CRAN availability before either has occurred.
- For the first release, create initial release notes with conventional tooling and edit them to describe the actual package. If CRAN submission is planned, also create concise submission comments. The existing `cran-comments.md` may be retained for a possible later submission; it remains excluded by `.Rbuildignore`, while `NEWS.md` belongs in the package source.

```r
usethis::use_news_md()
# Optional CRAN pathway:
usethis::use_cran_comments()
```

If pursuing CRAN, use `cran-comments.md` for actual check environments,
results, relevant notes, and first-submission context. Fill final results
from the release-version source check. Review URLs when preparing the release; regenerate the
tracked README from its authoritative source if its content changes or source
and output need reconciliation.

```r
urlchecker::url_check()
devtools::build_readme()
```

The development-version candidate already passed a maintainer-run
`devtools::check(cran = TRUE, manual = TRUE)` with zero errors, warnings, and
notes, and the accepted Stage 5–6 evidence includes cross-platform CI. Run a
local development-tree check only if preparation changes package contents or a
specific finding warrants it. Existing results do not replace step 4's check
of the exact release-version source.

```r
devtools::check(cran = TRUE, manual = TRUE)
```

Review existing platform results. Use `devtools::check_win_devel()` or another
conventional external check if coverage is missing, a material change warrants
it, or a concrete finding needs investigation; it sends package source to an
external service and results arrive separately. Inspect the actual result
before citing it. The initial release has no earlier `cmsmrf` CRAN check page
or CRAN-version reverse-dependency baseline. For later releases, review the
existing CRAN checks and assess reverse dependencies where applicable.

```r
devtools::check_win_devel()
```

## 2. Start release execution (Increment 7.1)

With release-version preparation authorized, review the branch, version,
pending changes, and latest commit. Resolve unrelated work before changing
version. Keep the release on the normal development branch unless an actual
need justifies a different approach.

```sh
git status --short --branch
git log -1 --oneline
```

## 3. Set and review the release version (Increment 7.1)

For the planned first release, use the conventional patch increment:

```r
usethis::use_version("patch")
```

Current `usethis` version tooling maps `0.0.0.9000` to the intended `0.0.1`
patch release, updates `DESCRIPTION`, and adjusts the leading `NEWS.md`
heading if NEWS exists. In a Git project it can offer to commit; `push = TRUE`
can also push. Understand and authorize those effects before running it, keep
the default `push = FALSE` unless a push is authorized, and inspect what
actually happened. For future releases, select `"patch"`, `"minor"`, or
`"major"` for the approved target version.

```r
read.dcf("DESCRIPTION")[1, "Version"]
readLines("NEWS.md", n = 1)
```

```sh
git status --short --branch
git diff --check
git diff -- DESCRIPTION NEWS.md cran-comments.md
git log -1 --oneline
git show --stat HEAD
```

Review release notes and metadata, then commit the reviewed release source
with ordinary Git if the helper did not create the intended commit. A helper
commit may omit other release-preparation changes; review and commit those as
authorized. Identify the final release-source SHA and verify a clean tree
before checking it:

```sh
git rev-parse HEAD
git status --short
```

## 4. Check the exact release-version source (Increment 7.1)

From the repository root, build and check a package bundle from the clean,
committed release-version source in a fresh temporary directory. The normal
`R CMD check --as-cran` run includes the manual; do not add `--no-manual`.
Review the full build and check results, including errors, warnings, notes,
and the manual result.

```sh
repo_dir=$(pwd)
release_version=$(Rscript -e 'cat(read.dcf("DESCRIPTION")[1, "Version"])')
check_dir=$(mktemp -d)
cd "$check_dir"
R CMD build "$repo_dir"
R CMD check --as-cran "cmsmrf_${release_version}.tar.gz"
cd "$repo_dir"
```

Inspect the source archive's `DESCRIPTION`, NEWS, documentation, and file
inventory. The archive should contain the intended package and exclude
`dev/`, `cran-comments.md`, website source/output, and other development-only
material according to `.Rbuildignore`. Confirm the checked version, release
source SHA, and clean Git status. Use additional platform checks only where
relevant to the release candidate or a concrete finding. Resolve actual
check issues; if package inputs change, review and commit them and repeat the
affected release-version build and checks. If retained, update `cran-comments.md`
with the actual results and any explained notes. The accepted DuckDB JSON-extension and
thread-use uncertainties remain documented limitations for any future CRAN
submission unless actual evidence calls for action.

```sh
tar -tzf "$check_dir/cmsmrf_${release_version}.tar.gz"
cat "$check_dir/cmsmrf.Rcheck/00check.log"
git rev-parse HEAD
git status --short
```

Changes confined to files excluded from the source archive, such as
`cran-comments.md` or `dev/` records, do not require repeating package checks
when the package inputs are unchanged. Check that fact through the diff and
`.Rbuildignore`; record the release-source commit and any later excluded-only
commits. If the optional CRAN pathway is later used, `devtools::submit_cran()` makes
a separate source build from the reviewed inputs; the two archives need not be
byte-identical. Do not add a manifest or archive-preservation mechanism.

## 5. Publish the verified source on GitHub (Increment 7.2)

This is the standard release pathway. After the exact release-version source
passes its appropriate checks and publication is authorized, identify the
intended release commit. Confirm the package version, leading NEWS heading,
clean working tree, GitHub remote, and absence of an existing tag or release
for that version. For a GitHub-only release, there must be no CRAN-SUBMISSION
record. Record the checked source SHA.

If build-excluded administrative documents were committed after the check,
review the diff from the checked SHA and confirm that every changed file is
excluded by .Rbuildignore. The final HEAD can then identify the same verified
package inputs. Record both SHAs and the reason they differ. Do not move HEAD
past the intended tag target before calling the helper.

    git status --short --branch
    git rev-parse HEAD
    git tag --list 'v0.0.1'

Without CRAN-SUBMISSION or CRAN-RELEASE, the documented
usethis::use_github_release() behavior is to use the current HEAD SHA,
DESCRIPTION version, and leading NEWS entry. It can push the current branch
before publishing. Verify those inputs and the authorized remote action,
then run from the package project:

    usethis::use_github_release()

Verify that the public GitHub release is published rather than a draft, uses
the intended versioned tag, contains the approved release notes, and targets
the intended SHA. Verify the remote tag target as well as the local tag.
GitHub's automatic source archives are repository snapshots; do not attach
a CRAN-style source bundle without an actual need.

## 6. Reconcile public status and website (Increment 7.2)

After publication, update release-status wording, installation guidance,
badges and links in README.Rmd, then regenerate the tracked README.md from its
source. Update pkgdown/index.md and other affected public materials as needed.
Show the stable tagged release and distinguish ongoing development where
useful. Do not claim CRAN availability unless it actually occurs.

    devtools::build_readme()

Review and commit the public-documentation changes. Push the authorized
commit and verify that the existing pkgdown workflow deploys the intended
website at https://cmsmrf.centralstatz.com/. Keep the release tag on the
verified source commit, separate from later documentation and development
commits. Do not redesign the website as part of routine release status work.

## 7. Return to development (Increment 7.2)

Once the GitHub release has succeeded, with DESCRIPTION still at the released
three-component version, use the conventional helper:

    usethis::use_dev_version()

For a 0.0.1 release, expect 0.0.1.9000. The helper updates DESCRIPTION,
adds a fresh development NEWS heading, and can offer to commit and optionally
push. Review its actual effects and preserve the 0.0.1 notes. Commit and
synchronize the intended development state with authorization. Verify the
release tag still identifies the released source, the public documentation
distinguishes stable and development installs, and the live site reflects the
intended status. Record actual outcomes before marking the stage complete.

| GitHub release | Tag | Next development version |
| --- | --- | --- |
| 0.0.1 | v0.0.1 | 0.0.1.9000 |

## 8. Optional CRAN distribution pathway

CRAN submission is a separate, collaboratively reviewed distribution
decision. If planned for a future release, review current CRAN policy and
existing CRAN check results, if any; assess reverse dependencies when
applicable; and prepare concise cran-comments.md with actual source-check
results. Keep this file excluded from the package archive. The exact
release-version build and checks in step 4 still apply. Any additional CRAN
checks should respond to concrete requirements or findings.

With separate submission authorization and a clean, verified source, use:

    devtools::submit_cran()

Review the helper's maintainer-email and upload prompts. It makes a fresh
source build for upload; this does not replace step 4's checks. After upload,
inspect its automatically generated CRAN-SUBMISSION record for submitted
version, UTC time, and HEAD SHA, and inspect any .Rbuildignore change. Do not
fabricate or commit the temporary record. The maintainer confirms the
submission email. Upload, confirmation, review, acceptance, and publication
are distinct events; wait for actual CRAN results.

If CRAN requests a correction or rejects the submission, review the actual
feedback collaboratively. Normally advance a rejected version with
usethis::use_version("patch") unless CRAN directs otherwise or collaborative
review selects another version. Reconcile NEWS and cran-comments.md, commit
the corrected source, repeat proportionate checks of that exact source, and
obtain authorization before resubmitting with devtools::submit_cran().
The accepted version and source govern any matching GitHub publication and
next development version.

When the CRAN route precedes a GitHub release, reconcile CRAN publication and
the final CRAN-SUBMISSION version/SHA before using
usethis::use_github_release(). With that record present, the helper uses its
submitted state and removes the record after successful publication. If the
record is missing or inconsistent, investigate before proceeding: the helper
can otherwise fall back to the current HEAD. A version already released on
GitHub must not receive a duplicate release; any later CRAN distribution of
that version requires a separate review of its existing tag and source.

No CRAN submission is planned for the cmsmrf 0.0.1 release. Retain its
cran-comments.md as an excluded record of release-preparation checks without
treating it as a submission or acceptance record.

## Completion check

- The published GitHub version has an identified, verified package source.
- Its versioned tag and release target the intended source commit, and its
  NEWS-based notes describe that version.
- Public installation and status wording and the live website reflect the
  actual GitHub release without unsupported CRAN claims.
- The next development version, NEWS heading, commit, and remote
  synchronization are consistent; the release tag remains on the release
  source.
- Actual verification and publication results and limitations are recorded
  in the development record.

## References

- R Packages (2e), release guidance: https://r-pkgs.org/release.html
- usethis version management: https://usethis.r-lib.org/reference/use_version.html
- usethis GitHub release: https://usethis.r-lib.org/reference/use_github_release.html
- devtools CRAN submission, optional: https://devtools.r-lib.org/reference/submit_cran.html
- CRAN Repository Policy, optional pathway: https://cran.r-project.org/web/packages/policies.html
