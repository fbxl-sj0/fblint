<!--
    Project: fb-linter loop policies
    File: MANUAL-LOOP-CONVENTION.md
    Purpose: Explain the optional non-counted-loop convention and its evidence.
    Responsibilities: Language scope, native facts, activation and safe exceptions.
    This file intentionally does NOT recommend automatic loop transformations.
-->

# Non-counted-loop convention

`FBL-LOOP-021` implements the useful FreeBASIC behavior of Pylint `W0149`
(`while-used`). It is an explicit project convention, not a correctness or
termination diagnosis. Enable it with `--select FBL-LOOP-021`, or select that
ID in project configuration. Normal strict, portable and style profiles do
not enable this ban implicitly.

The policy covers every compiler-accepted `While ... Wend` or `End While`,
and every `Do ... Loop` form. FreeBASIC spells the same manual iteration
with `While`, `Until`, pre-tests, post-tests or an unconditional `Do` body
that exits internally. Those spellings do not make a loop counted. Each
opening produces one physical-site finding; a macro generating several
loops at one invocation produces one finding there. `For` is not selected,
including a `For` containing a nested manual loop. Constant-false loops are
still written manual loops and are not hidden by backend optimization.

Event loops, polling, input processing and other intentional manual loops
may need a narrow suppression:

```freebasic
Do ' fblint: disable-line FBL-LOOP-021 -- Event pump exits on application shutdown.
    ProcessEvents()
Loop Until ApplicationClosing()
```

No automatic fix is offered, and `--fix` leaves source bytes unchanged.
Converting a loop to `For` can change evaluation counts, initial iteration,
`Continue` destinations, scope and exit behavior. A finding is never proof
that any particular `For` transformation preserves those semantics.

## Compiler evidence

Accepted `BLK`/`BEND` pairs select native `while` and `do` blocks. Original
loop-condition kind and expression receipts must cover the accepted grammar,
including unconditional openings/closers with zero condition identity.
Compiler statement keyword identities check complete block coverage; comments,
strings, inactive preprocessor branches, exit/continue operands and backend
generated loops are not interpreted as source loop openings.

The completed model, source files and decoded physical locations are checked
before any findings are published. A macro opening follows the compiler's
original macro-use identity to its outer physical invocation. Logical `#Line`
coordinates never substitute for physical source identity. The entire source
view is verified even when no manual loops exist, so a stale quiet model
cannot hide newly added loops. Missing pairs, conditions, macro provenance,
physical coordinates or source freshness refuse the transaction.

Collection is synchronous within one accepted model epoch. It retains no
handles across a reset. Findings are bounded at 100,000; collection, source
decoding and publication use the shared operation budget. The standard source
file/byte bounds and common site deduplication apply. The module owns no loop
value-flow or compiler mutation state.

## Upstream review

The official [Pylint W0149 documentation](https://pylint.pycqa.org/en/latest/user_guide/messages/warning/while-used.html)
describes an optional extension. Its implementation at revision
`86808dc60f5a2e4aeb44bc215af99be0de0d9a3e` reports each visited `While`
node unconditionally:
[while_used.py](https://github.com/pylint-dev/pylint/blob/86808dc60f5a2e4aeb44bc215af99be0de0d9a3e/pylint/extensions/while_used.py).
It does not prove an induction variable or a valid `For` replacement. The
earlier inventory rationale demanded that unrelated analysis and is corrected
only after native qualification. FreeBASIC adds equivalent DO forms so the
policy cannot be bypassed by selecting another manual-loop spelling.

## Qualification

`UPSTREAM-AUDIT-MANUAL-LOOP-166-FACTS.json` and the companion `-LINUX-FACTS`
receipt record eight independent native models: all four dialects for Win64
and actual Linux target frontend generation. Each has 15 manual loops, one counted loop,
seven WHILE openings, six unconditional DO openings, one DO WHILE and one
DO UNTIL. Full/off backend emissions are equal. Focused product and neighboring
policy results are recorded separately; source measurement is not a release
or installed-image claim.

<!-- end of MANUAL-LOOP-CONVENTION.md -->
