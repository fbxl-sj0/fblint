<!-- Project: fb-linter semantic numeric policies
File: UPSTREAM-NAN-COMPARISON-HANDOFF.md
Purpose: Hand over the existing NUM-038 implementation and bounded scalar-reader repair.
Responsibilities: Exact identities, adoption order, qualification and remaining limits.
This file intentionally does NOT install tools or grant official inventory credit.
-->

# NaN comparisons, 2026-11-07

Status: all 34 focused checks passed on the exact final private image.
Dedicated integration's combined acceptance remains pending. The sealed entry
is `build/nan-comparison-work/NAN-COMPARISON-READY01.json`.

This private packet extends existing `FBL-NUM-038`, the native counterpart of
[Ruff PLW0177](https://docs.astral.sh/ruff/rules/nan-comparison/) and
[Pylint W0177](https://pylint.pycqa.org/en/latest/user_guide/messages/warning/nan-comparison.html).
It creates no diagnostic ID. Lint ownership, profile/default policy, neighboring
numeric policies and explicit `--no-semantic` behavior are retained.

The old helper assumes floating slots 15/16. The reused producer's native ABI
has Single/Double at 17/18, so the original direct-constructor probe reports
zero findings. Typed source facts, selected floating operands and compiler
binary64 payloads provide the required semantics without a compiler change.
The original Ruff source and license are retained in the small `upstream`
directory with content hashes. No Python/Ruff executable equivalence is claimed.

The rule recognizes compiler-valued NaN constants, trusted SDK `nan`/`nanf`
calls, grouping, floating-to-floating casts, negation, `Abs`, primitive
addition/subtraction/multiplication/division, and `IIf` when both selected arms
are proven NaN. All six built-in floating comparison operators are reviewed.
The original executable-use graph excludes unevaluated operands. Physical
source verification and a publication plan prevent partial findings.

Each comparison requires its statement's effective precise floating mode.
Fast mode permits algebraic transformations that invalidate propagation.
Missing mode, type, value, selected-operand or conditional facts refuse rather
than prove absence. Integer/Boolean conversions, unknown mutable storage,
arbitrary function bodies, user overloads and uncertain powers stay outside
the proof. A compiler-folded NaN constant remains authoritative. In particular,
`NaN ^ 0` and `1 ^ NaN` are not NaN-preserving operations.

`nanl` is deliberately excluded from the direct-call proof: an SDK declaration
as Double does not establish the external C long-double ABI on every target.
External linker interposition is also outside this compilation-unit proof.
The diagnostic offers no rewrite and preserves evaluation and exceptions.

Automatic export exposed a separate defect in `SemanticScalarRead`: it inferred
primitive numbering from an extended-integer capability even for stable-v1
models. The bounded provider repair reads the accepted module's `Y` table
through `Schema27PrimitiveName`, and pointer size from that module's `Q` row.
It changes no reader grammar, schema or compiler output.

Private root: `C:\fblint\build\nan-comparison-work`.
Parent: translation-buffer READY
`D60CD2B458A2082557C6ECA2F9C9F07A2DECD42B5BAE7B8FDCC69328E104B634`.
Final consumer:
`429A94CE143F5E0FFCCE70BF5E9B734EA9B18CAB3AA91A7D0C768BF73CF36C5D`.
Reused producer:
`5681FD0610303CBED073387C48B686F09E9F312F5ADE9D71F814FEF8A6AE1AAC`.
The final build passed in 136.126 seconds, diagnostics zero and input drift zero;
its source graph contains 807 files and actual include closure contains 865.

Qualification receipts are `NAN-COMPARISON-{VALUES,CONTROLS,SCOPE,WORKFLOW,
NEIGHBORS,NATIVE,REGISTRY,ADOPTION,LINT}01.json`. The focused matrix covers
23 positive and 13 quiet expressions: Win64 native text and stable-v1 binary,
Win32 stable-v1 text and Linux native text. Fast-mode exclusion, damaged facts, local and
foreign lookalikes, macro/inactive source, automatic export, suppression,
workers and non-writing fixes. Numeric neighbors are compared with the exact
parent; the ordinary floating-comparison rule also exercises the scalar repair.
A same-producer BASIC object, SDK-only link and actual native execution check
the IEEE comparisons, propagation and both power corner cases.
All eight observations passed. Installed strict source lint reviewed 27 BASIC
files with zero errors and seven inherited help/password-policy advisories.
The two new rule modules and all focused fixtures have no lint findings.

`nan-comparison-consumer-adoption.patch` changes exactly nine files. Apply it
after the sealed parent chain, adapting only shared wiring when integration has
advanced. The patch is replayed against exact bounded preimages and checked
byte-for-byte; the complete inherited main/catalogue snapshots are not shared
replacement files. Regenerate the five registry surfaces from the composed
engine policy. The effective consumer delta adds two focused modules, replaces
the old numeric helper path, repairs scalar ABI lookup, and updates main/help,
dispatch, engine policy and generated check/input declarations.

One shared input advanced before the final build. Exact parent
`fb_linter_field_initialization_rules.bi` bytes
`3BAA296E87E4627EA8FC4A861912B05494C7351C068CB13871763536F1E53695`
were recovered from an existing C-tree packet and frozen privately. The
explicit recovery map records both paths and hashes. This unchanged retention
is not part of the adoption delta. The peer source was not modified.

The private producer boundary from `UPSTREAM-ASSERTION-REPLAY-HANDOFF.md` still
applies. This packet does not compile or accept the live shared compiler,
compose peer work, install tools, close an entire upstream row, or grant
inventory credit. Dedicated integration owns those decisions. Keep the existing
installed pair and all peer reservations intact.

Only one current consumer and one small native proof image are retained.
The producer, SDK, libraries and sealed ancestors were reused. Twelve obsolete
generated files totaling 21,549,928 bytes were removed after final qualification
superseded them; there is no old executable archive or copied compiler tree.

<!-- end of UPSTREAM-NAN-COMPARISON-HANDOFF.md -->
