# Native floating FOR counters

Ruleset 2026.10.122 replaces the old header-text approximation for
`FBL-LOOP-010` with accepted compiler statement and counter-symbol identities.
It checks the counter's actual value type, including aliases and legacy DEF
typing, rather than inferring a type from a spelling or a floating STEP.

The FOR index owns one synchronous semantic-reader query. It indexes accepted
rows instead of allocating against sparse compiler IDs, checks every FOR's
counter observation, and bounds its work and storage. The shared native scalar
reader now accepts symbol-value observations as well as expression and AST
observations. A symbol's value type is not its parameter-passing pointer slot.

Findings name the physical FOR opening token. Generated FOR statements name
their real macro invocation. This covers qualified names, continued headers,
several statements on one line, includes and remapped source locations without
parsing a second approximation of the program. Source bytes and digests are
checked before findings are published. Suppressions use the same physical
sites, and a failed evidence check does not publish a partial family result.

The policy warns about rounding risk; it does not prove that a particular loop
stalls, and it does not rewrite the loop. `--no-semantic` makes no counter-type
claim. An older optional producer may leave this rule unavailable without
breaking unrelated checks. Explicit requests still reject unavailable
capabilities. Missing observations from a producer claiming support remain
operational failures, even in default mode.

The native legacy-default control confirms that an unsuffixed implicit counter
is Integer in fblite/deprecated and Single in qb. DEFDBL and DEFINT controls
exercise written default-type changes. The tests do not assume that every
legacy default is floating-point.

The dense-loop regression also exposed an unrelated fixed-stack read in the
source scanner. Its bounds guard now short-circuits before indexing the
64-element sleep-review stack. No broader loop-depth policy is counted as
completed by that repair. Shared semantic receipt helpers use the reader's
symbol-class vocabulary instead of depending on CLI-only constants.

Focused proposed-rule sections reuse the same assertions as the full suite.
The aggregate gate still requires every section. Regression inputs are frozen
in one bounded source-only directory while another task edits the live tree.
The image is built in one private candidate slot; neither FBC nor the shared
linter installations are rebuilt or replaced by this batch.

The useful upstream policy is shared by
[bugprone-float-loop-counter](https://clang.llvm.org/extra/clang-tidy/checks/bugprone/float-loop-counter.html),
its [CERT FLP30-C alias](https://clang.llvm.org/extra/clang-tidy/checks/cert/flp30-c.html),
and [security.FloatLoopCounter](https://clang.llvm.org/extra/clang-tidy/checks/clang-analyzer/security.FloatLoopCounter.html).
These are three catalog entries for one implemented FreeBASIC proposition.

The private fixed image passed 42 product cases, including twelve dialect/target
combinations, five decoded encodings and eight atomic refusals. All ten selected
regression suites passed, including 55 parameter-loop cases. Strict source lint
covered thirteen current FreeBASIC files with no errors; its reviewed warnings
are recorded separately. The focused legacy FOR section took 5.2 seconds.

The qualified inventory changes 797 open entries to 794: 429 deferred and
365 partial. Three clang-tidy entries become mapped; no entry is reclassified
as inapplicable. The detailed fixed-image and evidence hashes are in
[the qualification receipt](UPSTREAM-AUDIT-FLOATING-LOOPS-122-QUALIFICATION.json).
The 117-suite aggregate remains available but was not rerun in full. Linux and
DOS checks are frontend checks, not native executions. Concurrent credential
work is not claimed or closed by this batch. The image is not installed.

The guarded scratch cleanup was refused before execution. Thirty-seven
regenerable files, totalling 2,866,182 bytes, remain in the recorded private
scratch targets. They were not retried through another command or tool; all
qualified inputs and shared images are intact. The cleanup receipt records
the exact retained targets.

<!-- end of FLOATING-FOR-AUDIT-122.md -->
