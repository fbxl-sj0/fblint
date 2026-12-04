<!--
Project: fb-linter upstream coverage
File: INTEGRATION-260-VALUE-USES.md
Purpose: Record four native value-use counterparts and their acceptance evidence.
Responsibilities: Product ownership, compiler boundary, qualification and limitations.
This file intentionally does NOT claim full-suite coverage or Clang speed parity.
-->

# Native value-use policies, 2026.10.260

The optimized .260 core and its paired semantic compiler are installed.
Guarded promotion, automatic compiler/product discovery and installed inventory
acceptance passed. Four formerly deferred entries now have mapped native
counterparts. The original ledger has 92 complete and 494 open; the full goal
remains active.

| Upstream counterpart | FreeBASIC rule | Product | Native predicate |
| --- | --- | --- | --- |
| Clippy `collection_is_never_read` | FBL-ARR-016 | lint | Local arrays mutated without a query or escape |
| Clippy `unused_io_amount` | FBL-IO-026 | analyzer | Actual transfer amount discarded or never observed |
| Clippy `only_used_in_recursion` | FBL-API-044 | lint | Parameter values only feed direct self-call arguments |
| Clippy `self_only_used_in_recursion` | FBL-API-045 | lint | Implicit THIS only feeds direct self-call arguments |

All four require explicit selection. ARR-016 is informational; the other three
are warnings. The recursion IDs avoid the existing API-035 null-ByRef rule.
No automatic removal, parameter rewrite, retry loop or STATIC conversion is
offered. Native semantics, rather than the spelling of source names, own matching.

## Ownership and bounded work

The two recursion policies share one provider and one bounded dependency graph.
Compiler-resolved self-call slots and original expression uses connect formal
parameters, THIS and dependent locals. Conditions, returns, external calls,
escapes, receiver field observations and lifetime effects retain meaningful uses.
Observable ByVal copy and destruction behavior is an explicit negative fixture.
Advice still requires review of argument effects, checked arithmetic, callbacks,
dispatch and interface contracts. Direct self-recursion is the supported scope;
this does not promise a whole-program proof about mutual recursion or wrappers.

Collection policy owns local fixed and dynamic arrays. It joins original accesses,
index destinations, bound queries, storage and exact direct mutation identities.
Queries, multiple uses, exposed storage, unknown effects and macro ambiguity retain
the array. Allocation and cleanup can be observable, so no deletion is proposed.
Field and nonlocal collections are outside this local-array counterpart.

Transfer-count policy belongs to the analyzer because it follows count definitions
through control flow. Native GET observations and selected external C function
identities establish the relevant operation. The C contracts check target ABI,
linkage, return type and formal types for read/write, vector/socket transfers and
fread/fwrite. Unknown wrappers and incompatible signatures are excluded. Error
status and actual amount remain distinct: checking one does not establish that
the other was checked. This covers common native patterns rather than arbitrary
interprocedural I/O protocols.

All providers use explicit memory, edge and work limits. Missing prerequisites,
inconsistent identities and exhausted budgets refuse the analysis atomically.
They do not publish a plausible partial finding set.

## Focused compiler observation

The new `semantic-array-mutations` module captures direct array-variable ERASE,
REDIM and REDIM PRESERVE before runtime lowering consumes the target expression.
It exports the target symbol, source statement, origin and counted module closure.
It excludes ordinary DIM allocation and field/indirect targets. Capture resets
between roots, including roots with zero mutations. It neither changes the AST
nor adds policy to the compiler. No runtime library change is needed.

The consumer continues using the qualified stable type ABI. The independent
compiler test uses native ABI explicitly; accepting that extended ABI in the
production reader is not part of this batch.

## Qualification

Evidence is under `build/backlog-20261021/stage15-value-uses`:

- `release-packets`: fourteen prepared packets replayed on the exact optimized
  pair, totaling 158 controls. The adapter changes only receipt destinations,
  the colliding recursion IDs and two CLI explanation phrases. Finding oracles,
  severity, physical columns, source-byte and runtime assertions remain intact.
  Historical retained models were restored byte for byte and are separately
  audited by `historical-retention-restoration.json`.
- Packet cases cover Win32, Win64, Linux, binary transport, jobs 1/4 parity,
  includes, physical #Line coordinates, macro origins, quiet source-only mode,
  fix byte invariance, suppression and malformed/missing prerequisite refusals.
  Target exports do not imply those targets were executed.
- `value_use_policies` maintains nine independently marked fixtures and 68
  expected findings, including product ownership and quiet default controls.
- Runtime controls exercise short reads, finite recursive/static equivalents
  and observable copy/destructor effects. `value-lifetime-effects.json` records
  the latter execution and the corresponding zero-finding negative case.
- `source-lint.json` records strict review of 28 changed source/fixture paths,
  with zero findings. `compiler-focused-tests.json` records the focused array
  mutation test on GCC, Clang and LLVM: transport equivalence, unchanged emitted
  code, exact direct targets, zero closures and multiple-root reset.
- `promotion-controls.json` exercises five installation/restoration scenarios.
  `transport-diagnostic-compatibility.json` proves an existing test's stale
  console-prefix assumption behaves identically in .259 and .260. That harness
  now asserts structured operational errors while retaining exit code, finding
  and source-byte checks.

The core has 589 compiled source inputs, 773 rule IDs (684 lint and 89 analyzer),
and 325 providers (273 lint, 48 analyzer and four shared). The new maintained suite
raises registrations to 229. These figures count implementation and ownership;
they are not performance measurements or a claim that all suites ran.

The peer semantics are documented by the official [Clippy lint index](https://clippy.rust-lang.org/stable/index.html)
and [recursion implementation](https://raw.githubusercontent.com/rust-lang/rust-clippy/master/clippy_lints/src/only_used_in_recursion.rs).
The native FreeBASIC predicates above determine this batch's actual scope.

## Installed acceptance

Six maintained suites pass on the exact optimized pair: product CLI,
value-use policies, parameter modes (51 cases), unused arguments (57 cases),
receiver policy and analysis architecture. Public executable names select their
own engines, discover the installed compiler through the unchanged pointer,
and reproduce all 68 expected findings across nine fixtures. Cross-product
catalogues contain exactly 773 / 684 / 89 rule IDs.

The release seals 21 validations and 4280 input pins.
The actual inventory reducer preserves all 101 persisted dispositions through
fresh, stale and current scenarios. Inventory totals are 476 mapped, 256 partial,
238 deferred and 2132 not applicable. Four entries close in this batch; no entry
is newly judged inapplicable. The three existing copy entries remain partial.

`installation.json` retains one .259 core rollback image and one .259 semantic
compiler rollback image. Their exact old hashes are pinned; post-install failure
restores the old producer before the old consumers. Current identities:

- Core: `758AAFB5C42DEC9C2B80BB0F5BC83467B05EFB354AB3E4A43B348897C7885D52`.
- Semantic compiler: `2C3751F75967CD5856583AD011AE80FAA2EBE3E9EA839A91B5FBC0889D5D97CC`.

`final-audit.json` reconciles installed identities, sealed evidence, source sets,
accepted mappings and documentation. This qualification is scoped to the checks
listed above; it is not an execution of all 229 registered suites.

<!-- end of INTEGRATION-260-VALUE-USES.md -->
