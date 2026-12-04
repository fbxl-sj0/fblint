<!--
    Project: fb-linter upstream rule audit
    File: UPSTREAM-AUDIT-119-STRING-EMPTINESS.md
    Purpose: Document native string cardinality and the LEN emptiness policy.
    Responsibilities: Evidence contracts, deliberate exclusions and qualification.
    This file intentionally does NOT claim a universal custom-container protocol.
-->

# Native string length and emptiness

Ruleset `2026.10.119` replaces the line-based `FBL-STR-017` scanner with a
native policy and reusable string-length domains. The rule remains opt-in.
Qualification and the exact remaining count belong to
[the progress ledger](audit-progress.json), not this implementation note.

## Upstream proposition

[Clippy's len_zero implementation](https://raw.githubusercontent.com/rust-lang/rust-clippy/0f3b7915f18d9b142055bfe36c49a3ec9ad731a3/clippy_lints/src/len_zero.rs)
checks length comparisons that ask only whether a value is empty, provided
that its type has the corresponding emptiness API. FreeBASIC's built-in
String, ZString and WString content lengths have a direct empty-string
counterpart. They do not share Rust's universal method syntax.

The policy covers equality/inequality against zero and ordering at zero or
one, in either operand order. Compiler-folded integer thresholds are accepted.
Instead of recognizing those spellings, it proves that the comparison has
one truth value for zero length and the opposite truth value for every
possible nonzero length after all selected conversions. Thus FreeBASIC's
signed `Len(s) <= 0` is also recognized. Always-true/false range tests and
comparisons that distinguish particular nonzero lengths are not this rule.

## Reusable infrastructure

`fb_linter_semantic_string_lengths.bi` returns separate zero/nonzero domains
from original compiler `LEN` input receipts. Type aliases, fields, indexed
elements, string-valued calls/properties, concatenations and dereferenced
string pointers need no textual expression parser. Target-selected integral
domains and checked conversion images retain groups and casts safely.

The compiler exports a query and may subsequently export another observation
of its result. A checked `expression-size-query` index and
`SemanticExpressionSizeQuerySource()` expose the explicit `size-query-source`
edge. Exact native type, class, symbol and constant payloads must agree.
An ordinary parsed-expression predecessor is provenance, not an identity
proof: folding can reuse a node while changing its value. This bridge is
available to other native query clients.

All traversal is epoch-bound, iterative and work-limited. The wrapper depth
is bounded at 128. Output domains are meaningful only after a successful
query. A negative, exhausted or stale query budget cannot become permission
to continue. Reporting requires fresh source hashes and decoded physical or
macro origins. Findings are staged before publication, with checked site and
reporting budgets; a late refusal publishes none for that root.

## Controls and repair boundaries

- Fixed strings, raw pointers, type arguments, unindexed arrays and `SizeOf`
  have storage-size semantics, not this content-length proposition.
- Arbitrary UDT `LEN` operators can return negative values or use unrelated
  conventions. Neither a string-like inheritance relation nor a method name
  proves an emptiness contract. Those are deliberate controls.
- Narrowing can send a nonzero length to zero. For example, the observed
  Windows runtime has `CByte(Len(String(256, "x"))) = 0`; that is not an
  emptiness test. Later widening does not recover lost information.
- Literal Z/W lengths can be compiler-folded lexical lengths, including
  embedded NUL characters. They receive constant-result advice, not an
  unconditional null-terminated string repair. Macro advice describes a
  contained test, not the truth of the entire invocation.
- Comparisons use selected numeric operands and exact integer constants.
  Floating thresholds, unrelated arithmetic and Boolean/nominal contracts
  are not inferred. No compiler evidence means no finding.
- No automatic fix is supplied. Manual changes must preserve evaluation,
  temporary ownership, conversions and the matching string representation.

The old `CompStrDynamicLenVariableAtRange()` and
`CompStrLenZeroComparisonHit()` grammar approximations and report block are
removed. Rule IDs and the 589-rule catalog are unchanged.

The broader regression run also exposed a shared integer-domain defect:
`Y` field 4 contains byte size, while field 5 contains ABI alignment. DOS
LongInt has size eight and alignment four. Confusing them rejected valid
DOS numeric comparisons. The reader now checks size, retains the alignment
distinction, and passes a separate four-site DOS boundary/upcast client
control. No compiler change was needed. The aggregate verification worker
also pins optional compiler discovery to its selected producer, alongside
the existing explicit compiler arguments.

Legacy assertions now retain both empty `PRINT` sites on a compound line,
all 42 primitive integer boundary sites with two quiet Boolean controls,
and the current module-size message with unchanged threshold checks.

## Verification scope

The fixed image passes 41 independently marked product cases, including
seven malformed/stale model refusals, actual QB widths, renamed bindings,
four dialects, six source encodings, macros, includes, remapped lines,
suppressions, 256 sites, opt-in profiles and no-rewrite controls. FB-only
properties remain in the FB fixture; compiler error 146 confirmed their
exclusion from the compatibility dialect fixtures.

A separate wire oracle passes 772 binary-expression observations over 16
actual dialect/target models, with 176 API/epoch/budget checks. Targets are
Win64, Win32, Linux x86-64 and DOS front ends. Windows runtime testing observes
72 assertions, including single evaluation, string representations, embedded
NULs and narrowing counterexamples. This is not native Linux execution.

All 19 changed/created static FreeBASIC inputs received installed, read-only
source advice: zero errors and 55 reviewed warnings. New production kernels
have no source-advice warnings. The build has zero FreeBASIC warnings and
18 GCC advisories, including the prior 16 identities. Two new publisher
`maybe-uninitialized` advisories concern explicitly initialized variables
under `-exx` computed-goto error flow; the review is retained.

The selected adjacent regression gate, source/evidence pins, final inventory
and qualification result are recorded separately. The product suite is part
of the 113-suite aggregate. No full aggregate rerun, FBC rebuild/change,
shared installation, commit or complete upstream audit is claimed.

<!-- end of UPSTREAM-AUDIT-119-STRING-EMPTINESS.md -->
