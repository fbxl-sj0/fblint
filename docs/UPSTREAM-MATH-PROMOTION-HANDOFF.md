<!-- Project: fb-linter semantic rule implementation
File: UPSTREAM-MATH-PROMOTION-HANDOFF.md
Purpose: Hand qualified CRT math promotion advice to the dedicated integrator.
Responsibilities: Exact contracts, precision boundaries, focused receipts and adoption hooks.
This file intentionally does NOT install tools or grant inventory credit.
-->

# C math promotion, 2026-10-15

Ready private implementation of clang-tidy
`performance-type-promotion-in-math-fn`, proposed explicit-only informational
rule `FBL-NUM-052`. Shared compiler/readers/main/catalogue/version/inventory,
combined qualification and installation remain with the dedicated integrator.

The [original implementation](https://github.com/llvm/llvm-project/blob/main/clang-tools-extra/clang-tidy/performance/TypePromotionInMathFnCheck.cpp)
was read and retained unchanged in the private directory. The
[upstream description](https://clang.llvm.org/extra/clang-tidy/checks/performance/type-promotion-in-math-fn.html)
identifies avoidable float-to-double math calls. The FreeBASIC implementation
diagnoses the actual promotion and leaves precision decisions with the author.

## Semantic predicate

A candidate must be a selected, body-free external C call with a recognized
link alias and the complete native prototype. The consumer checks ordinary
C linkage/calling convention, no hidden receiver or ByRef result, exact
arity, scalar/result widths and heterogeneous integer/output formals. Each
floating formal must receive an original scalar Single expression and an
actual selected Double operand. Every floating input must qualify: a mixed
Single/Double call remains quiet because its Double inputs can require that
precision. Source argument order follows selected formal identities.

Native intrinsics, user bodies, indirect calls, wrong signatures, integer
inputs, explicit Double casts and already-Double values are excluded.
Grouping, Single literals, Single casts, typedefs, macros and discarded
results preserve their actual compiler types. Omitted defaults are already
converted in their declaration and are excluded before querying source
argument receipts. Missing selected kind, linkage, type, original input or
selected conversion refuses atomically; no partial findings are published.

The table covers54 useful C function families: unary and binary math, fma,
frexp/remquo output integers, integer exponents, and int/C-long/long-long
results. C-long widths follow `crt/long.bi`, including Win64's32-bit C long.
Unlike the upstream matcher's two-Double entry, `ldexp` is checked with its
real `double, int` prototype. `modf` is excluded because its Double output
pointer forces that storage. `nexttoward` is excluded because C long double
cannot be proved by a FreeBASIC Double declaration. The rule does not copy
the C++ std-overload/include rewrite.

Advice names the corresponding C99 Single entrypoint conditionally and asks
the author to check its availability in the selected CRT and the required
evaluation/result precision, rounding and error behavior. It does not claim
that narrowing preserves semantics, that an alternative is linked or that a
particular target will execute faster. There is no automatic rewrite.

Exact source bindings and compiler macro-call references supply physical call
or invocation sites, including includes and #LINE remapping. Source bytes and
honored suppressions are checked through the common publication helpers.
The policy is explicit-only, bounded and informational. Units with no matching
native call avoid the detailed call projection.

## Inputs and producer

Directory: `C:\fblint\build\math-promotion-work`.

- `fb_linter_math_promotion.bi`: contracts, original/selected input predicate,
  site validation and atomic advisory publication.
- `math_promotion.bas`:19 independently marked sites and deliberate precision,
  default, identity, integer and output-storage controls.
- `math_promotion.fbcsem` / `.fbcdia`: one retained real current full model.
- `build_math_candidate.py`: exact include/dispatch/explanation/retention/
  catalogue hooks; generated routing snapshots must not replace shared files.
- Three focused `qualify_math_*.py` controllers accept `--image`, `--compiler`
  and a fresh `--receipt` for combined and installed acceptance.
- `TypePromotionInMathFnCheck.cpp`: unchanged licensed upstream reference.

Primary producer is existing `bin/fbc-audit-types-combined.exe`, SHA-256
`85C5BED244A7FF8B72F15D2E8A816F620DD425AE8771EE0D8B6060517DE1DD29`.
Its capability118 supplies exact source-call macro references. Existing
signature, original argument and selected native operand facts provide the
rest. No compiler source change or compiler rebuild was needed. Installed B73
cannot qualify the complete call policy without118; its full no-math unit
remains accepted. Bindings-only models cannot qualify the rule.

Private candidate `fb_linter_math_promotion_candidate.exe`, SHA-256
`94420AAB99FFBB63FEEB83306C5DAABB29BD9336F3B918AAF23FE4E0FEE2B209`,
was built O0/-exx/-mt with zero diagnostics and zero shared/private input drift.
Only one fixed private image slot is retained. Controllers reuse the frozen
helper pool under `build/posix-return-work`, rather than duplicating it.

## Exact acceptance

All24 focused controls pass on unchanged pinned inputs:

- `MATH-PROMOTION-NATIVE01.json`:11 controls. Exact19-site baseline, all54
  supported upstream families on Linux and Win64, exact jobs1/4 parity,
  binary transport, Win32/Win64/Linux C-long shapes, remapped and included
  physical sites, automatic live generation without `--require-semantic`,
  and an empty unit. Every finding is informational.
- `MATH-PROMOTION-CONTRACTS01.json`: ten controls. Healthy raw-wire rewriting
  preserves the model and19 findings. Six independent corruptions refuse:
  missing result type, original argument, selected Double consistency,
  selected call kind, linkage and exact macro reference. Bindings-only and
  legacy capability boundaries refuse; a legacy no-math full unit is quiet.
- `MATH-PROMOTION-POLICY01.json`: three live controls. Unhonored suppression
  retains19 sites, honored normal/nested-macro lines yield the exact17-site
  set, and selecting another rule produces no policy findings. Neither a
  bundle nor `--require-semantic` is supplied.
- `MATH-PROMOTION-SOURCE-LINT01.json`: two authored files, static source review,
  zero findings.

The54-family test derives names from the retained original checker and uses
the real FreeBASIC math header. It found four absent double declarations:
acosh, asinh, atanh and expm1. The qualification subject supplies those four
ordinary C prototypes; shared headers were not changed. This is a header
coverage observation, not proof of alternative entrypoint linkage or a new
compiler semantic fact requirement.

The first staging attempt stopped at an explanation anchor: NUM-051 uses an
early description rather than a CASE entry. The final structured hook uses
the existing NUM-050 CASE. Default-argument receipt inspection then established
the correct quiet boundary before final native acceptance. No subject was
executed and no unrelated broad test was repeated.

## Integration gates

Adopt the authored consumer, fixture and focused controllers. Apply the
structured hooks from `math-candidate-build.json` to the current main,
contract retention and generated catalogue. Include the module after the
assertion/helper surface and dispatch through
`FblintRunContextRule(RunMathPromotionChecks, FilePath)`.

Qualify the actual combined candidate and installed tool/compiler pair with
these controllers. Preserve118 and the original/selected call-input validators.
Only then update the upstream row and its durable generator override. This
worker claims zero installed closures and no whole-source or capacity proof.

`MATH-PROMOTION-READY01.json` records complete current pins. Accepted private
inputs are frozen for adoption; there is no shared-source hold.

<!-- end of UPSTREAM-MATH-PROMOTION-HANDOFF.md -->
