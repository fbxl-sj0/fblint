<!--
Project: fb-linter array element alias policy
File: UPSTREAM-ARRAY-ELEMENT-ALIAS-HANDOFF.md
Purpose: Hand off a compiler-backed existing-element-alias rule.
Responsibilities: Semantic proof, qualified behavior and exact adoption inputs.
This file intentionally does NOT install tools or award inventory credit.
-->

# Array element alias reuse, 2026-11-07

Owner: 01a11122-c112-7b00-9ebe-3a57f9e92562. Private root:
`C:\fblint\build\array-element-alias-work`. Parent Const ByRef subobjects
READY `82917C00719AD1CB6ED57C5034A0C4FE4951A9D1D7808A709CDC543ACCE61BF9`.

New opt-in FBL-ARR-023 advises reusing an existing local ByRef alias when it
still denotes the exact indexed array element. This is a useful FreeBASIC
counterpart of Pylint R1736 and Ruff PLR1736, unnecessary-list-index-lookup.
It uses an actual reference binding rather than inventing Python enumerate
syntax. Content writes through either spelling retain that reference; changing
an index or relocating dynamic storage invalidates the proof. No rewrite.

The key joins canonical source-array identity, exact element type and original
integral index trees. Builtin operators preserve ordered typed operands;
compiler constants and closed local/ByVal scalar identities form the leaves.
Native source-expression and ownership links join those accesses to pre-load
roots. Lowered byte offsets never supply source index identities. ADDROF and
static OFFSET initializers must retain their exact indexed source child.

A forward MUST solution starts empty, generates the reference at its actual
initialization root and kills it on index or storage writes. Shared native write
classification includes GAS in-place operators, memory operations and stack POP
destinations. Real branch and loop edges decide dominance and merge behavior. Lexical block identities and
closer declarations decide whether the written alias remains in scope. Names
are used for shadow rejection and advice only, not array/index identity.
Un-emitted parsed private bodies use the complete source-body graph contract.
Opaque flow stays unknown. Findings are staged until the entire proof and
physical-source publication plan succeed.

Descriptor and scalar address/ByRef escapes are conservative. Known compiler
array-runtime descriptors remain synchronous; other callees cannot acquire a
stability assumption. Native descriptor fills in their own declaration root
initialize storage rather than escape it. Bounds queries preserve descriptors;
other array runtimes conservatively invalidate dynamic storage. Independently
counted original ERASE/REDIM observations close source mutations as well.
Native ancestor traversal stops at its actual root, never a same-numbered
procedure identity. All traversals and scratch have finite checked budgets.

All 42 focused checks pass on one frozen consumer:

- 19 direct cases cover Win64/Win32/Linux text, Linux stable-v1 binary,
  and Clang/LLVM/GAS64/GAS pre-load exports. Exact line/column sites exercise
  fixed and local dynamic arrays, multidimensional/nonzero-bound indexing,
  grouping and arithmetic, different arrays/indices, content writes, branch
  joins, loop regeneration, GOTO bypass, scope shadowing and unused private
  bodies. Resize/preserve/erase invalidate old dynamic aliases; new aliases
  work afterward. Fixed-array content clearing preserves storage. Escaped
  indices/descriptors and effectful, floating, pointer and member indices stay
  quiet. Embedded opaque conditional flow also stays quiet.
- 11 missing capability/index/descriptor/origin/phase controls refuse
  atomically with zero findings. Required compiler information is not guessed.
- 11 CLI cases cover automatic export, worker jobs, ignore, no-semantics,
  unchanged fixes, suppression, macro sites, default silence and stale-source
  refusal. Two real roots sharing a header deduplicate one physical finding
  at jobs 1 and 2. The native executable prints ARRAY_ALIAS_NATIVE 12 after
  checking live equivalence before and after writes over four loop iterations.
- One adoption check replays all 11 logical changes byte-exactly. Strict
  installed lint covers 30 BASIC files: 0 errors and
  7 inherited warnings. Their signatures exactly match parent preimages
  and identical fixtures. No new advisory.
  Registry discovery exposes the new lint rule/provider once and excludes the
  rule from the analyzer engine. Counts match 893 IDs/443 providers.

Consumer SHA256 `9C244E448D25838363136ACC27949CA5723AFAAD83DFE7CA4F97AEED813AC690`. Producer
`unused-procedures-work/compiler/fbc-procedure-contexts.exe` SHA256
`C73DA01B95132C88A3E829A4247F768A1270DED2F5A39EF8C13B6794BA269ABF`. Existing compiler facts suffice;
compiler, reader grammar and wire-format changes are zero. The final streamed,
runtime-checked build takes 107.815 seconds, with 830 pinned source graph
inputs, 888 actual includes, zero diagnostics and zero input drift.
Nine existing regex archives are reverified in place without copies.

`array-element-alias-consumer-adoption.patch` has four new provider/helper files
and seven registration/explanation/input edits. One unchanged include ancestor
is retained for exact private include lookup. Use the adoption receipt's exact
before/after hashes when composing against concurrent shared changes.
`REGISTRATION01.json` supplies the reviewed lint/explicit/model policy additions.
Merge that small fragment into the shared engine policy and regenerate the
combined registry, dispatch, input requirements and CHECK-ENGINES.csv. Keep one
provider entry. The private catalog counts also reconcile the inherited parent
provider-count mismatch; no existing provider implementation is changed.

Official Ruff implementation, visitor helper and MIT license are retained under
`upstream`, pinned revision `7b13f01ba1569887a25670820764b24c206da8e5` with
byte hashes in UPSTREAM01.json. The upstream matcher requires named sequence,
index/value bindings and builtin enumerate with zero/default start; its visitor
stops collecting after relevant writes. This FreeBASIC adaptation instead proves
actual ByRef storage and control flow. It does not claim Python syntax or full
cross-language inspection equivalence.

Supported storage is a named fixed source array or private automatic dynamic
array, with a local written ByRef alias of the exact element type. Shared/static
or external dynamic descriptors, ByDesc formals, member arrays, arbitrary pointer
ownership and richer/effectful index trees remain unknown. Const-qualified alias
conversions and new legacy-dialect qualification are not claimed. No change to
default membership, shared build inputs, installed entry points or inventory
credit. Dedicated integration owns shared adoption and combined/current-source
acceptance. Generated C/objects are removed by the sealer; only one current
consumer and the small native checker are retained. The full campaign is open.

<!-- end of UPSTREAM-ARRAY-ELEMENT-ALIAS-HANDOFF.md -->
