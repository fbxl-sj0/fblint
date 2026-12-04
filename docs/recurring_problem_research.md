<!--
    Project: fb-linter
    File: recurring_problem_research.md
    Purpose: Record the issue research behind the September 2026 rule additions.
    Responsibilities: Preserve evidence, language decisions, rule scope, and tests.
    This file intentionally does NOT contain copied discussion threads or a claim
    that Stack Overflow rankings measure the prevalence of bugs in production.
-->

# Recurring BASIC problems: research and implementation

Reviewed on 2026-09-05 and updated on 2026-09-20 and 2026-09-24. The
implementation follows two passes: the earlier question survey, then a further
independent survey after implementing the supported findings from the first
pass. The September 20 update also incorporates a source-level trust audit.
That audit removed fixture-name checks, repaired finding retention and profile
isolation, and replaced broad warnings with conservative state tracking where
the source provides enough evidence.

The second survey screened 452 question records from the Stack Exchange API:
81 QBasic questions from the second page ordered by votes, 100 each from the
second pages for VB6, VBA, and VB.NET, and all 71 QB64 questions returned by its
first page. Deduplication within this sample left 435 question IDs. Some overlap
the earlier survey. Titles and tags were screened broadly; representative
question bodies, answers, and FreeBASIC documentation were read for the patterns
chosen below. This is an engineering opportunity survey, not a statistical
estimate of defect frequency.

Ranked entry points: [QBasic](https://stackoverflow.com/questions/tagged/qbasic?tab=Votes&page=2),
[VB6](https://stackoverflow.com/questions/tagged/vb6?tab=Votes&page=2),
[VBA](https://stackoverflow.com/questions/tagged/vba?tab=Votes&page=2),
[VB.NET](https://stackoverflow.com/questions/tagged/vb.net?tab=Votes&page=2), and
[QB64](https://stackoverflow.com/questions/tagged/qb64?tab=Votes).

## Implemented findings

| Rule | What it checks | Research evidence |
| --- | --- | --- |
| FBL-IO-015 | Reading through a locally known write-only handle, or writing through a read-only handle. Recognizes statement and function OPEN, explicit ACCESS, QB short OPEN, and GET/PUT function calls with or without `#`. | [QBasic bad file mode](https://stackoverflow.com/questions/39572938/bad-file-mode-error-in-qbasic), [FreeBASIC OPEN contract](https://www.freebasic.net/wiki/KeyPgOpen) |
| FBL-IO-016 | A disk read inside a loop whose entry condition requires EOF to be true. A SEEK or explicitly positioned GET removes that inference. | [Understanding EOF loops](https://stackoverflow.com/questions/37168014/what-is-the-purpose-of-while-eof-n-in-a-qbasic-program) |
| FBL-ERR-011 | The unsupported VB spelling `On Error Resume Next`, with guidance toward FreeBASIC's handler syntax. | [VBA error handling patterns](https://stackoverflow.com/questions/1038006/what-are-some-good-patterns-for-vba-error-handling), [FreeBASIC ON ERROR](https://www.freebasic.net/wiki/KeyPgOnerror) |
| FBL-ARR-012 | A simple INT/FIX random index range exceeding explicit one-dimensional array bounds. Also follows a typed local temporary when assignment cannot narrow the range. | [QBasic random ranges](https://stackoverflow.com/questions/24854897/random-number-from-0-to-100-in-qbasic), [random array selection and bounds](https://stackoverflow.com/questions/62278164/how-do-i-fix-the-error-subscript-out-of-range-in-qbasic) |
| FBL-ARR-013 | A simple FOR counter, optionally plus/minus a literal offset, exceeding explicit array bounds. Uses the actual endpoint reached by STEP; understands LBOUND/UBOUND for known arrays. | [Array indexing in a Fibonacci loop](https://stackoverflow.com/questions/66415505/subscript-out-of-range-in-qbasic-loop-of-fibonacci-series), [captured FOR endpoint behavior](https://stackoverflow.com/questions/52607611/why-does-a-for-loop-behave-differently-when-migrating-vb-net-code-to-c) |
| FBL-IO-017 | Consecutive assignments of FREEFILE to different variables before an intervening executable operation. FREEFILE queries do not reserve handles. | [FreeBASIC's explicit bad example](https://www.freebasic.net/wiki/KeyPgFreefile), [independent VBA report](https://forums.autodesk.com/t5/vba-forum/using-freefile/td-p/1653832) |
| FBL-BOOL-011 | OR/ORELSE joins a simple comparison with a nonzero integer literal, as in `choice = 1 Or 2`. | [BASIC operator confusion](https://stackoverflow.com/questions/21146437/how-is-and-logic-interpreted-in-a-for-next-loops-end-case), [FreeBASIC OR semantics](https://www.freebasic.net/wiki/KeyPgOpOr) |
| FBL-BOOL-012 | Exclusions of distinct literals joined with OR, or equalities to distinct literals joined with AND. Only simple variables and comparable literal spellings are matched. | [Always-true user validation](https://stackoverflow.com/questions/18842621/if-else-statement-issue), [another occurrence](https://stackoverflow.com/questions/50727675/vb-is-not-following-the-relational-operators-correctly), [binary digit validation](https://stackoverflow.com/questions/40895825/if-statement-true-regardless-of-input) |
| FBL-CASE-009 | An unparenthesized CASE expression composed of integer literals joined with OR. Advises commas for alternatives. Named flags and explicitly grouped masks are accepted. | [CASE 2 OR 3 does not select 2](https://stackoverflow.com/questions/555197/what-is-the-vb-net-select-case-statement-logic-with-case-or-ing), [FreeBASIC SELECT CASE](https://www.freebasic.net/wiki/KeyPgSelectCase) |
| FBL-IO-018 | Starting another named `DIR` search while a live search still has a later continuation. Empty-string and attributes-only continuations are accepted, as is deliberate replacement whose results are consumed as the replacement session. | [FreeBASIC DIR search contract](https://www.freebasic.net/wiki/keyPgdir) |
| FBL-PTR-017 | Borrowing a pointer from a dynamic String with `STRPTR`, directly mutating that owner, and later dereferencing the stale borrow. Reacquiring the pointer clears the warning condition; fixed-length strings are excluded. | [FreeBASIC STRPTR](https://www.freebasic.net/wiki/KeyPgOpStrptr), [FreeBASIC String assignment](https://www.freebasic.net/wiki/KeyPgString) |
| FBL-ARR-002 | Changing an explicit array lower bound during `REDIM`. Only shapes whose bounds are integer literals are compared. | [FreeBASIC REDIM](https://www.freebasic.net/wiki/KeyPgRedim) |
| FBL-ARR-003 | Changing a lower-order dimension during `REDIM`. The first dimension may grow or shrink, which preserves the intended resizable-vector use case. | [FreeBASIC REDIM PRESERVE behavior](https://www.freebasic.net/wiki/KeyPgRedim) |
| FBL-BOOL-013 | Relational comparisons chained at one expression level in conditional statements, such as `low < value < high`. A range check must compare both sides explicitly with `AndAlso`; separate parentheses preserve deliberate comparison-result expressions. | [clang-tidy `bugprone-chained-comparison`](https://clang.llvm.org/extra/clang-tidy/checks/bugprone/chained-comparison.html), [Pylint `chained-comparison`](https://pylint.pycqa.org/en/latest/user_guide/messages/refactor/chained-comparison.html), [FreeBASIC operator overloads](https://www.freebasic.net/wiki/KeyPgOperator) |
| FBL-BOOL-014 | Direct `=` and `<>` comparisons between a compiler-confirmed Boolean variable and `TRUE`/`FALSE`. Only exact, physical, single-line ASCII spans from the analyzed file are checked; simple operand grouping is allowed, while calls, compound operands, numeric variables, ordering comparisons, and macro-expanded ranges are excluded. The warning is advisory and has no automatic rewrite. | [Clippy `bool_comparison`](https://rust-lang.github.io/rust-clippy/stable/index.html#bool_comparison), [Ruff `E712`](https://docs.astral.sh/ruff/rules/true-false-comparison/), [Pylint `C0121`](https://pylint.pycqa.org/en/latest/messages/convention/singleton-comparison.html), [clang-tidy `readability-simplify-boolean-expr`](https://clang.llvm.org/extra/clang-tidy/checks/readability/simplify-boolean-expr.html) |
| FBL-BOOL-015 | Opposite Boolean-literal assignments to the same compiler-confirmed Boolean variable or opposite Boolean-literal returns in exact adjacent multiline `If`/`Else` blocks can use the Boolean condition or its negation directly. Numeric/truthy conditions, `ElseIf`, extra statements, mixed branch forms, non-Boolean targets, and uncertain semantic spans are excluded. No automatic rewrite is offered. | [Clippy `needless_bool`](https://rust-lang.github.io/rust-clippy/stable/index.html#needless_bool), [Clippy `needless_bool_assign`](https://rust-lang.github.io/rust-clippy/stable/index.html#needless_bool_assign), [Rubberduck `BooleanAssignedInIfElse`](https://github.com/rubberduck-vba/Rubberduck/blob/fae50adab188126a5e7d2a1cefc3328cc18af482/Rubberduck.CodeAnalysis/Inspections/Concrete/BooleanAssignedInIfElseInspection.cs) |
| FBL-BOOL-017 | Opposite `Return 1`/`Return 0` branches under a compiler-confirmed Boolean condition can use `Abs(CInt(condition))`, or its negated condition when branch values are reversed. The rule is opt-in to match Clippy's pedantic allow default; numeric conditions and non-exact branch blocks are excluded. | [Clippy `bool_to_int_with_if`](https://rust-lang.github.io/rust-clippy/stable/index.html#bool_to_int_with_if), [FreeBASIC Boolean type](https://www.freebasic.net/wiki/KeyPgBoolean), [FreeBASIC `CINT`](https://www.freebasic.net/wiki/KeyPgCint), [FreeBASIC `ABS`](https://www.freebasic.net/wiki/KeyPgAbs) |

The scan emits findings at individual statement locations and uses the existing
line suppression mechanism. Tests check both expected findings and the absence
of unexpected findings from the new rules. Continued statements are attributed
to their first physical line.

## Corrections to the first survey

FreeBASIC's IIF evaluates only the selected expression. The eager-evaluation
warning proposed from VB.NET reports would have been incorrect. Valid guarded
dereferences and division inside IIF are protected by fixtures and an executable
semantic probe. See the [FreeBASIC IIF contract](https://www.freebasic.net/wiki/KeyPgIif).

FreeBASIC accepts ON ERROR GOTO and RESUME NEXT inside a handler, but not VB's
ON ERROR RESUME NEXT statement. The latter is diagnosed as a migration error.
The existing error pass now recognizes ON ERROR GOTO 0 as handler removal, so
later unchecked OPEN statements are no longer treated as protected. It also
recognizes ON LOCAL ERROR GOTO.

FreeBASIC permits GET on an INPUT file and PUT on an OUTPUT file. The new file
rule uses read/write direction and ACCESS restrictions instead of importing a
more restrictive operation table from another BASIC dialect.

Two existing false-positive sources were corrected during validation: EOF was
missing from the parser's builtin list, and FBL104 matched FREEFILE inside
uninitialized identifier names such as PendingFreeFile.

The source trust audit found several diagnostics whose implementation depended
on fixture-oriented identifier spellings rather than FreeBASIC semantics. Those
emitters were removed. The fifteen public-API documentation rules also shared
one unrelated predicate, so they were disabled until each rule has its own
sound source evidence. The universal TIMER-at-midnight warning was removed:
the documented platform behavior does not justify warning on every TIMER use.

Comprehensive findings are now deduplicated by rule, source location, and
message. Suppressing an early occurrence therefore cannot hide later
occurrences of the same rule. Command-line target names, displayed defaults,
and profile state were also synchronized with the actual implementation.

## Deliberate limits

- Existing array-passing, missing-return, numeric overflow, short-circuit guard,
  and resource lifecycle families already cover much of the original survey.
- No blanket missing-EOF warning is added. Fixed-length reads, positioned reads,
  and explicit status handling can be valid without an EOF loop.
- State is local and conservative. Branch joins, helper calls, scope changes,
  reassignment, and selected input operations discard facts they could change.
  Device streams are excluded from disk-mode inference.
- Random-index and loop-index inference uses explicit, literal, one-dimensional
  bounds. Small exact arithmetic is limited to magnitudes of one million. Typed
  random temporaries are followed only when their storage type cannot narrow
  the inferred range. INTEGER uses the QB 16-bit range for that proof because
  this pass does not resolve dialect-dependent widths. Arbitrary arithmetic,
  overloads, aliases, and cross-procedure data flow are not resolved.
- REDIM shape tracking accepts up to eight dimensions with explicit literal
  lower and upper bounds. An omitted lower bound remains unknown because it can
  depend on OPTION BASE and dialect. The first dimension may change; changes to
  lower bounds or lower-order dimensions are diagnosed.
- DIR session and dynamic-String borrow tracking are local, straight-line
  analyses. Unknown calls, branch boundaries, and scope changes discard facts.
  String tracking recognizes direct owner mutation and direct dereferences of
  the borrowed pointer; it does not infer aliases through arbitrary helpers.
- Boolean warnings match simple source patterns. They do not attempt operator
  overload resolution or reason about repeated function calls.
- The scanner understands strings, comments, colon separators, continuations,
  and literal disabled `#if 0` blocks. It does not expand macros or evaluate
  arbitrary preprocessor conditions. Statements exceeding 64 KiB are skipped
  and tracked facts are discarded.
- General procedure argument-count checking remains with the compiler. Reliable
  linter coverage needs optional arguments, overloads, macros, namespaces, and
  dialect rules to be represented in the project index first.
- SQL taint analysis and Excel-specific object rules were not added to the
  default FreeBASIC pass. The underlying APIs and host semantics differ.

## Validation

Compilers: local FreeBASIC 1.20.2-14 and 1.20.4, native Win64, with `-w all`.
The 1.20.4 package requires its include directory to be passed explicitly in
this installation. The new suite also runs against a linter built with `-exx`
to check the analyzer's own array accesses at runtime.

`test_recurring_rules.ps1` checks 49 findings at exact fixture lines, rejects
unexpected new-rule findings, compiles the valid fixtures, runs semantic probes,
and confirms that the compiler rejects the unsupported VB error statement. The
runner resets the captured status after that expected rejection so a successful
suite exits successfully. `test_proposed_rules.ps1` also checks occurrence
retention, identifier-renaming invariance, profile isolation, target names,
reported defaults, and OPTION placement.

Strict self-lint of the seven implementation files completed with zero errors,
zero warnings, and zero informational findings.

The current manual-example survey covered 1,203 files. An initial scan found a
legitimate stale STRPTR borrow and an array-shape warning on a first-dimension
shrink. The latter is valid FreeBASIC usage, so FBL-ARR-003 was narrowed. A
targeted rescan of both examples leaves only the stale STRPTR borrow. The broad
scan was not globally clean: existing FBL004 checks reported three non-ASCII
source errors, and other existing rule families reported warnings.

A separate scan covered all 2,873 source and include files in the FreeBASIC
compiler test corpus. The corpus contains expected-invalid tests and therefore
is not globally lint-clean, but none of the new stateful rules produced a
finding there.

Rebuild and test from the project root (`C:\fblint`):

```powershell
& 'C:\FreeBASIC\fbc.exe' -w all 'src\fb_linter.bas' -x 'fb_linter.exe'
if ($LASTEXITCODE -ne 0) { throw 'Build failed' }
& '.\test_recurring_rules.ps1'
if ($LASTEXITCODE -ne 0) { throw 'Recurring rule tests failed' }
& '.\test_proposed_rules.ps1'
if ($LASTEXITCODE -ne 0) { throw 'Proposed rule tests failed' }
```

Run builds sequentially: this compiler uses a shared intermediate object path
for the same source file, even when different executable names are requested.

<!-- end of recurring_problem_research.md -->
