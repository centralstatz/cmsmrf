# cmsmrf — CRAN and GitHub Release Procedure

This is the maintainer's reusable procedure for releasing `cmsmrf`. It follows
the established [readmit procedure](https://github.com/centralstatz/readmit/blob/main/dev/release-procedure.md),
adapted to the approved [Stage 7 plan](development-plan.md). The first planned
CRAN release is `0.0.1` from development version `0.0.0.9000`; there is no
earlier `cmsmrf` CRAN release. For later releases, choose the version increment
and applicable update checks from the actual package and CRAN state.

Run shell blocks from the repository root unless a step says otherwise, and R
blocks with `cmsmrf` as the active project. Review current tool prompts and
effects before acting. This procedure does not itself authorize a version
change, commit, push, external check, CRAN submission or confirmation, tag, or
GitHub release. Follow the separate authorizations and review points in Stage
7. Functional integrity takes precedence over distribution through CRAN;
respond to demonstrated defects or actual reviewer feedback with proportionate
work, rather than changing the package for a possible objection.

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
  vignettes, and the pkgdown homepage. The current README and homepage describe
  a development package; do not claim CRAN publication before it occurs.
- For the first release, create initial release notes and concise submission
  comments with conventional helpers, then edit them to describe the actual
  package. Check that `cran-comments.md` is excluded by `.Rbuildignore` and
  that `NEWS.md` belongs in the package source.

```r
usethis::use_news_md()
usethis::use_cran_comments()
```

Use `cran-comments.md` for actual check environments, results, relevant notes,
and the fact that this is a first submission. Fill final release-version
results in step 4. Review URLs when preparing the release; regenerate the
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
affected release-version build and checks. Update `cran-comments.md` with the
actual results and any explained notes. The accepted DuckDB JSON-extension and
thread-use concerns remain submission risks unless actual evidence calls for
action.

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
commits. The checked bundle and the archive later built by
`devtools::submit_cran()` are separate builds from the reviewed source; they
need not be byte-identical. Do not add a manifest or archive-preservation
mechanism.

## 5. Submit to CRAN and confirm (Increment 7.2)

After separate submission authorization, verify the final version, intended
source SHA, clean status, and current submission comments. A later `HEAD` may
differ from the checked release-source commit only through reviewed,
build-excluded changes; verify package inputs remain equivalent before upload.
Then use the conventional helper from the package project:

```sh
git rev-parse HEAD
git status --short --branch
```

```r
devtools::submit_cran()
```

Review the helper's maintainer-email and upload prompts. It builds a fresh
source bundle and uploads it; it does not replace step 4's verification. After
a successful upload in a Git repository, inspect the automatically generated
`CRAN-SUBMISSION` record for version, UTC submission time, and submitted `HEAD`
SHA. Verify its SHA against the submitted commit and its package inputs
against the checked source. Inspect any `.Rbuildignore` change that excludes
the temporary record. Do not fabricate or commit `CRAN-SUBMISSION`; a later
commit of the ignore entry is distinct from the submitted source commit.

```sh
cat CRAN-SUBMISSION
git diff -- .Rbuildignore
git status --short
```

The maintainer follows the confirmation link in CRAN's email. Upload,
confirmation, review, acceptance, and publication are separate events. Wait
for CRAN's response; do not assume an external timeline or send a replacement
while a submission remains pending.

## 6. Respond to actual CRAN feedback if needed (Increment 7.2)

If CRAN requests a correction or rejects the submission, review the actual
message collaboratively before changing software or documentation. For a
rejected submission, normally advance to a patch version unless CRAN directs
otherwise or collaborative review selects another appropriate version:

```r
usethis::use_version("patch")
```

For example, a rejected `0.0.1` would normally be resubmitted as `0.0.2`.
Review the helper's NEWS and Git effects. Arrange NEWS so the eventual
published version has accurate notes; do not present rejected versions as
accepted releases. Add a concise **Resubmission** section to
`cran-comments.md` answering the actual feedback and recording new results.
Review and commit the necessary correction and version, repeat proportionate
checks of the exact revised source using step 4, and obtain authorization for
resubmission. Then run `devtools::submit_cran()` again, have the maintainer
confirm the new email, and inspect the new `CRAN-SUBMISSION` version and SHA.
Repeat only if further concrete feedback requires it. The version and source
CRAN ultimately publishes govern the GitHub release and next development
version; a different target from `0.0.1` requires collaborative reconciliation
of the approved Stage 7 target.

## 7. Confirm publication, then publish on GitHub (Increment 7.3)

Confirm actual CRAN publication of the accepted version before GitHub
publication. Compare CRAN's version, final submission details, NEWS, and the
accepted source commit. If `CRAN-SUBMISSION` is missing or inconsistent,
investigate before calling the release helper: without that record,
`usethis::use_github_release()` can use the current `HEAD`, which may identify
a later commit. If the submitted SHA differs from the original checked-source
SHA because of excluded-only documentation changes, verify that the submitted
package inputs match the checked candidate.

With publication and the GitHub action separately authorized, run:

```r
usethis::use_github_release()
```

The helper may push the branch, uses the final submission record for the tag,
version, and NEWS-based release notes, and removes `CRAN-SUBMISSION` after a
successful release. Verify the published GitHub release, `v<accepted version>`
tag, and target commit against the accepted submission. For an accepted
`0.0.1`, the tag is `v0.0.1`; if CRAN published a later version, obtain
approval for the corresponding tag and release notes first. GitHub's automatic
source archives are repository snapshots, not CRAN's built package archive;
no manually attached CRAN tarball is required.

Reconcile public release status only after publication: update CRAN/install
wording and relevant badges in `README.Rmd`, regenerate `README.md` with
`devtools::build_readme()`, and update `pkgdown/index.md` or other affected
public pages as needed. Review any release-specific `DESCRIPTION` wording.
Commit and synchronize authorized changes, then verify the live website and
release links after the existing deployment workflow runs. Do not redesign
the site for this release step.

| CRAN publication | GitHub tag/release | Next development version |
| --- | --- | --- |
| `0.0.1` | `v0.0.1` | `0.0.1.9000` |
| `0.0.2` after correction | `v0.0.2` | `0.0.2.9000` |

## 8. Return to development (Increment 7.3)

After the GitHub release, with `DESCRIPTION` still at the accepted
three-component release version, use:

```r
usethis::use_dev_version()
```

For an accepted `0.0.1`, expect `0.0.1.9000`; for a later accepted version,
derive `<accepted version>.9000`. The helper adds a new development NEWS
heading and can offer to commit and optionally push. Inspect the actual
version, NEWS, Git status and log, and verify the accepted release notes remain
intact. Confirm `CRAN-SUBMISSION` was removed or resolve an exception.
Review, commit, and synchronize the post-release development state with the
authorized Git actions. The release tag stays on the accepted source commit,
separate from later public-status and development commits. Record actual
outcomes before marking Stage 7 complete; do not begin a new functional stage
as part of this transition.

## Completion check

- The final CRAN version is published and its submitted source commit and
  package inputs are identified.
- The GitHub `v<accepted version>` release and tag identify that submitted
  commit after publication; its NEWS notes describe the accepted release.
- Public release wording and the website describe the actual published state.
- The next development version is `<accepted version>.9000`, with consistent
  NEWS, reviewed commit, and intended remote synchronization.
- The temporary `CRAN-SUBMISSION` record is resolved, and actual results and
  any limitations are recorded in the development record.

## References

- [*R Packages (2e)*: Releasing to CRAN](https://r-pkgs.org/release.html)
- [`usethis::use_version()` and `use_dev_version()`](https://usethis.r-lib.org/reference/use_version.html)
- [`usethis::use_release_issue()`](https://usethis.r-lib.org/reference/use_release_issue.html)
- [`usethis::use_github_release()`](https://usethis.r-lib.org/reference/use_github_release.html)
- [`devtools::submit_cran()`](https://devtools.r-lib.org/reference/submit_cran.html)
- [CRAN Repository Policy](https://cran.r-project.org/web/packages/policies.html)
