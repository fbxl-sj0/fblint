# clang-analyzer-cplusplus.SelfAssignment handoff

## Scope

This packet implements the FreeBASIC analogue of clang-tidy's
`clang-analyzer-cplusplus.SelfAssignment` as proposed rule
`FBL-ASSIGN-009`.

The rule is intentionally narrower than an ordinary self-assignment style
check. It analyzes source-defined copy `Operator Let` bodies under the
assumption that the copy source aliases `This`. It reports only a concrete
pointer-field lifetime fault:

- the aliased field is read after its storage was released; or
- the aliased field is released a second time.

It does not report `x = x`, require a defensive guard, infer ownership from
names, or rewrite an operator.

## Frozen consumer

The integration source is:

`build/cxx-self-assignment-work/fb_linter_cxx_self_assignment_rules.bi`

SHA-256:

`A2DC70A2DAA4A5C1C0F55E84FC4B3DB2D292179268731A050589B3AEAFEB94E7`

The focused candidate is:

`build/cxx-self-assignment-work/candidate02/fb_linter_cxx_self_assignment_candidate02.exe`

SHA-256:

`9455938D91E9807AE2FFCCDD0FE424CE86DEC178041382AC28CD60874059FFED`

`CXX-SELF-ASSIGNMENT-PRIVATE02.json` is the machine-readable focused receipt.
The candidate exposes the rule under private alias `FBL-PTR-046`; the shared
module uses `FBL-ASSIGN-009` when that private build define is absent.

## Analysis contract

The implementation requires compiler-proved facts for:

- the actual copy assignment operator, receiver and source parameter;
- exact pointer fields and original binding access roles;
- scalar `Delete`, `Deallocate` and recognized raw-release inputs;
- compiler evaluation order and control-flow edges;
- exact source locations for published bindings.

The dataflow carries separate valid, released and unknown lifetime states. A
bounded path domain keeps equality predicates with each state rather than
merging mutually exclusive paths. The same predicate identities are used for
CFG branches and compiler-lowered IIF arms. The limits are 63 predicates per
operator, 32 alternatives per compiler block and 16,384 blocks per operator.
Exceeding a limit refuses that procedure without publishing a finding.

Scalar `Delete` contains a compiler-generated null test inside one sequence
root. The common reachability pass calls that nested transfer unknown. This
rule accepts only the exact one-branch sequence whose root also owns an
authoritative release receipt. Assembly, jump tables, other nested transfers,
GOSUB, ON ERROR, RESUME, indirect flow and subroutine edges remain ineligible.

## Focused evidence

The focused controller is:

`build/cxx-self-assignment-work/qualify_cxx_self_assignment_paths.py`

SHA-256:

`D95944A3273096F334E6B3C3F7072562FC455FC2C4D08389CC2E1B8A12E1BD64`

It passed all of the following against current producer `4B11C854`:

- five exact findings in the correlation fixture;
- two exact findings in the guarded and ordered path fixture;
- one exact finding in the IIF fixture;
- identical ordered results at one and four workers;
- quiet mutually exclusive repeated CFG conditions;
- quiet correlation between a CFG condition and an IIF condition;
- quiet direct alias exit and non-alias body guards;
- quiet copy-first, replacement-first, unrelated-field and safe-IIF controls;
- atomic refusal of an invalid release kind, missing release binding, invalid
  access role and missing conditional target;
- strict installed `FBL001` source lint for five authored BASIC files, with
  zero errors, warnings and information findings.

No broad suite or combined installed qualification is claimed.

## Compiler producer prerequisite

The current producer emits an `initializer` assignment-input receipt for a
nested `New Integer(value)` even though its enclosing statement route is
`call-or-assignment`. The accepted native reader and fbc's authoritative
`semantic_assignment_inputs.py` contract reserve that receipt kind for
declarations. Consequently, the original upstream-derived fixture is
correctly rejected as `model-invalid` before this rule runs.

The isolated producer repair is:

`build/cxx-self-assignment-work/fbc-assignment-initializer-context.patch`

SHA-256:

`9AA70B998D893B6726C1E89558880CEF6F9EB29DA189277E4063A1AC481D83BC`

It guards initializer recording by the current semantic statement route and
adds a nested `New` regression to `assignment_initializers.py`. `git apply
--check --verbose --unsafe-paths` passes against the clean fbc worktree. The
patch has not been applied. Compiler adoption and rebuild belong to the
dedicated integration task.

## Adoption steps

1. Adopt the existing `FBL-ASSIGN-008` unhandled-self-assignment dependency in
   the same integration batch or before this module. This packet does not take
   ownership of that rule.
2. Copy the frozen consumer module to
   `src/fb_linter_cxx_self_assignment_rules.bi`.
3. Apply `cxx-self-assignment-adoption.patch`. Its SHA-256 is
   `754152F2E821FC29882E8CDF491370F2192D4634BE870CD389EFA19F20FC0078`.
   The patch dry-runs against the pinned shared linter sources. Resolve ordering
   with the concurrent `FBL-ASSIGN-008` catalogue/include delta if it lands
   first.
4. Apply and review the isolated fbc producer patch, build the integration
   semantic compiler, and rerun fbc's assignment-initializer contract test.
5. Regenerate the original `cxx_self_assignment_probe.bas` models with that
   compiler. Confirm its four original exact findings and all quiet guards.
6. Rerun `qualify_cxx_self_assignment_paths.py` on the combined linter.
7. Run the dedicated integration task's selected compiler-root gate, catalogue
   and inventory updates, installed controls and rollback checks.

Shared compiler, reader, main, catalogue, inventory, build scripts and
installed tools were not modified by this packet. The fbc worktree was clean
at freeze time.

<!-- end of UPSTREAM-CXX-SELF-ASSIGNMENT-HANDOFF.md -->
