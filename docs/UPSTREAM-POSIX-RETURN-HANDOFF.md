<!-- Project: fb-linter semantic rule implementation
File: UPSTREAM-POSIX-RETURN-HANDOFF.md
Purpose: Hand the native POSIX status comparison policy to integration.
Responsibilities: Exact behavior, frozen inputs, focused receipts and adoption hooks.
This file intentionally does NOT install tools or grant inventory credit.
-->

# POSIX return comparisons, 2026-10-15

Ready private implementation of clang-tidy `bugprone-posix-return`, proposed
explicit-only warning `FBL-API-031`. Shared source, compiler, catalogue,
inventory, version, combined qualification and installation belong to the
dedicated integration task.

The original [matcher](https://clang.llvm.org/extra/doxygen/PosixReturnCheck_8cpp_source.html)
and [documentation](https://clang.llvm.org/extra/clang-tidy/checks/bugprone/posix-return.html)
were read directly. Its direct-call comparison boundary is retained:

- Status call `< 0`, or the reversed spelling: always false.
- Status call `>= 0`, or the reversed spelling: always true.
- Status call `=` or `<>` a written negative integer literal: false or true.
- Status call `<` or `<=` a negative integer literal, or the reversed spelling:
  always false.

Original parser operands establish order even after native operand swapping
or promotion. Literal queries follow exact same-value parser snapshots and
grouping. Named constants, folded calculations, floating literals, explicit
call-result casts and stored results are excluded. Negative zero is excluded
because equality with zero is a meaningful status test.

## Native contracts

The consumer selects surviving direct calls by compiler identity and requires
a body-free external C application, no hidden receiver, a supported native
POSIX target, a signed four-byte C-int result and a matching ABI signature.
Original call identity must agree with the selected native application. A
same-alias local implementation, indirect call, wrong signature or unsupported
target establishes no finding. Missing linkage or selected-kind evidence is
an atomic analysis failure, rather than a quiet fallback.

An explicit table covers the portable errno-returning pthread and posix API
families represented in the module, plus Linux's fadvise64/fallocate64 forms.
Pointer, callback, C-int, size, offset, pthread_t and key shapes are checked
from target-aware native facts. Unknown vendor extensions remain unknown;
there is no prefix-based return-domain inference.

This deliberately corrects the upstream prefix matcher's unsafe generality.
[pthread_barrier_wait](https://man7.org/linux/man-pages/man3/pthread_barrier_wait.3p.html)
has a successful serial-thread result that may be negative, and
[pthread_equal](https://man7.org/linux/man-pages/man3/pthread_equal.3.html)
promises only zero or nonzero. Both remain quiet, as do posix_openpt and
non-status getters. The general pthread error convention is documented by
the upstream [pthreads manual](https://man7.org/linux/man-pages/man7/pthreads.7.html).
The explicit table is the reviewable supported API boundary; new vendor APIs
need their own checked contracts.

The advisory asks the author to review zero for success and positive error
codes for failure. It performs no rewrite. Fresh physical operator locations,
included-file ownership, remapped lines, macro invocation sites and honored
line suppressions use the shared source/publication machinery. Pending
findings are bounded and published only after the complete root succeeds.

Existing B73 facts provide the required information. No compiler source
change or compiler rebuild was needed.

## Exact private acceptance

Directory: `C:\fblint\build\posix-return-work`.

- `fb_linter_posix_return.bi`: the consumer and explicit ABI contract table.
- `posix_return.bas`:15 positive sites and independent identity/value controls.
- `build_posix_candidate.py`: structured include, dispatch, explanation,
  catalogue and contract-retention changes.
- `qualify_posix_return.py`, `qualify_posix_contracts.py`: reusable focused
  controllers accepting `--image`, `--compiler` and a fresh `--receipt`.
- `posix_native_support.py`, `model-helpers`, `model-helpers-manifest.json`:
  one fixed1,166,546-byte snapshot of85 model-validation helpers. This prevents
  unrelated shared helper edits from changing qualification mid-run. No
  compiler source tree or binary was copied.

Private image `fb_linter_posix_return_candidate.exe`, SHA-256
`1156335424CA5A925C9319115C33890BFE9952A3263A0986FCBD3EE863DEB2A1`,
was built O0/-exx/-mt with no diagnostics and zero shared/private input drift.
Only one fixed private image slot is retained. Installed tools are unchanged
by this worker.

Final receipts:

- `POSIX-RETURN-NATIVE04.json`: ten passing controls. Exact15 baseline sites,
  jobs1/4, binary transport, non-POSIX quiet behavior, physical remapping,
  included-file ownership, seven real-header sites including callbacks,
  automatic live generation without `--require-semantic`, honored suppression
  and an empty unit. The baseline includes a same-C-alias local body,
  indirect calls and explicit no-op/narrowing casts that must stay quiet.
- `POSIX-RETURN-CONTRACTS03.json`: seven passing controls. Healthy raw-wire
  rewriting preserves the model and15 sites. Six independent corruptions
  refuse atomically: missing original comparison, operator location, selected
  linkage, selected call kind, comparison literal value and contradictory
  formal count. No partial findings escape.
- `POSIX-RETURN-SOURCE-LINT02.json`: two-file static source review, zero findings.

Earlier native01 exposed the literal-snapshot lookup. Real headers exposed
callback pointer depth, and contracts01 exposed missing-linkage silence.
Those consumer defects are fixed. Native03 passed all ten behavior controls
but correctly refused its final drift gate when two shared macro validators
changed. Use only the final frozen-helper receipts above for acceptance.
Subjects were not executed. No unrelated broad tests were run.

## Adoption

Adopt the authored consumer and fixture, then apply the structured hooks in
`posix-candidate-build.json` to the current main/retention/catalogue. The
consumer include follows the assertion/helpers surface; dispatch is
`FblintRunContextRule(RunPosixReturnChecks, FilePath)`. Do not copy the private
main, semantic, contract or catalogue routing snapshots over shared sources.

Run both focused controllers with `--image` pointing at the actual combined
candidate, and again against the installed tool/compiler pair as required by
integration. Their fixed helper set and input hashes remain part of each
receipt. Combined acceptance, installation and inventory/generator overrides
remain integration gates. The upstream row remains deferred; this handoff
claims zero installed closures and no whole-source or capacity qualification.

`POSIX-RETURN-READY01.json` records complete current pins. Accepted private
inputs are frozen for adoption. No shared-source hold is needed.

<!-- end of UPSTREAM-POSIX-RETURN-HANDOFF.md -->
