# Selected C floating math: private integration handoff

Qualified 2026-10-29 by medium worker 01a11122-c112-7b00-9ebe-3a57f9e92562.
Private root: C:\fblint\build\floating-call-work.
This extends the existing FBL-NUM-058/059 implementation. Shared adoption,
combined acceptance, original-row credit and installation remain integration-owned.

## Implementation

The expression policies now recognize selected C exp/log/sqrt/pow/fma and their
Single entrypoints. Actual selected procedure aliases and complete native
signatures identify the APIs. BASIC names and namespace spelling do not. Exact
return/parameter widths, ByVal modes, non-variadic signatures, calling conventions,
linkage, original arguments, selected argument conversions and source bodies
must agree before classification. A local body under the same alias blocks the
standard-library assumption, including declarations with different symbol IDs.

The adapter adds cancellation advice at C exp/log calls, specialized power and
log-ratio advice, powers as squares inside fused operations, and hypotenuse
advice for both sqrt(x*x+y*y) and sqrt(fma(x,x,y*y)). Both Single and Double
domains are checked. Mixed intermediate precision and unknown repeated effects
remain quiet. Once-used effectful exp/log arguments remain eligible.

The compiler stores folded Single constants in a binary64 accumulator, then
emits a C float literal for a selected Single parameter. The adapter applies
that IEEE round-to-nearest, ties-to-even conversion using integer bits. It
preserves signed zero, carries, subnormals and overflow independently of the
linter's floating environment. For example, a selected Single one-third now
matches the Single cbrt pattern instead of being compared as a binary64 value.
Existing typed call/value facts were sufficient; no compiler or schema change
was needed.

The new component is src/fb_linter_floating_call_inputs.bi. The two existing
floating modules use a local context holding original-value keys and a checked
native-call projection. The context belongs to one synchronous accepted model;
the shared semantic API rejects stale epochs. Findings still publish only after
complete fact, source, location and publication-plan checks. Both IDs remain
explicit informational lint policies with no automatic edits or speed guarantee.

## Exact integration inputs

Prerequisite: C:\fblint\build\suboptimal-flops-work\FLOATING-ACCURACY-READY01.json,
SHA256 E48E95346DDCD5FB301790720DB07980BB83A55ACE18807D6E28C53C97478357.
Its sealed source graph and handoff remain unchanged. The extension uses a
three-file editable overlay plus the new helper, rather than copying that graph.
The copied fb_linter.bas is byte-identical to the prerequisite and is not part
of the patch.

Consumer: C:\fblint\build\floating-call-work\fb_linter.exe,
SHA256 87C045FB23AB6A2F03880EB4BF4DDC5692FF7B8B66A43C2E50411BC382CBC80E.
Producer: C:\fblint\build\return-copy-completion-work\fbc-return-copy.exe,
SHA256 B723810328D93B7B7D24919CA9B2EF7B146585ADD33209C0E5892E63386CA137.

floating-call-adoption.patch has SHA256
F865C60198DD3111A222B47D0AE384868A38C3DF0AFF046390CDD0363C06F3E1.
Apply it above the prerequisite's postimages during integration. Its three
files are the two existing floating modules and the new C-call helper. Four
adoption checks verify captured-preimage application, exact postimages and the
combined registry using the generator's read-only overlay API. Dispatch,
catalogues, policy metadata, IDs and generated requirements remain unchanged.
The patch has not been applied to shared sources.

## Qualification

FLOATING-CALL-READY01.json seals current receipts, inputs and handoff:

- BUILD01: warning-free private overlay build with stable inputs and a fully
  pinned prerequisite source graph.
- NATIVE01: 21 actual target-model analyses. Nine new cases cover three fixtures
  on win64, win32 and linux; all 30 new physical sites match on each target.
  Twelve retained cases preserve the prerequisite's 36 sites per target on the
  new consumer, without re-exporting their models. These are semantic-target
  checks, not execution on three operating systems.
- CONTROLS01: 21 checks cover missing capabilities, formals, linkage, original
  arguments, selected constants and default origins; contradictory selected
  types; atomic stale-source refusal; independent selectors; no automatic fix;
  live/binary models; two encodings; two actual roots with jobs 1 and 4; and
  coexistence with FBL-NUM-052 math-promotion advice.
- PRECISION01: the production conversion fragment passes 21 native edge vectors
  against an independent Python binary32 oracle, including ties, subnormal
  boundaries, signs, carries, underflow and overflow.
- RUNTIME01: eight native Windows SDK counterexamples prove the actual Single
  expm1/log1p/hypot/fma/cbrt/exp2/log2/log10 bindings and accuracy differences,
  with contraction disabled. The prerequisite retains separate Double evidence.
- LINT01: installed strict source lint accepts all 11 persistent BASIC inputs
  and fixtures with zero diagnostics.
- ADOPTION01: four focused patch and combined-registry checks, applied=false.

There are 72 focused controls including numerical vectors, runtime cases and
the source-lint gate, plus four adoption checks. No unrelated broad tests or
installed-tool changes were performed. Backend scratch is removed only within
this private worker directory after all qualification handles are terminal.

## Remaining scope

The specific C-call gap recorded in the prerequisite handoff is implemented.
Statement-level If/Else assignments and returns equivalent to a manual absolute
value remain a separate control-flow extension; the existing expression policy
covers IIf. They remain this worker's next reservation under FBL-NUM-058.

Custom wrappers, incompatible C prototypes, indirect calls, foreign long-double
or complex types and unknown cross-unit interposition are not inferred. Native
execution establishes the Windows SDK bindings only. Other targets receive
advice to review an available same-precision counterpart, not a claim of universal
CRT support. FreeBASIC has no standard arbitrary-base log, integer-power method
or degree/radian conversion methods matching the remaining Rust method APIs.

CompleteTargets is empty and inventory credit remains zero. Integration must
compose current shared changes and qualify its combined product before marking
original upstream rows complete. Preserve both sealed packets and peer work.

End of UPSTREAM-FLOATING-CALL-HANDOFF.md.
