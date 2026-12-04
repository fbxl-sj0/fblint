# String self-update readability handoff

2026-10-15. Easy-worker packet is privately qualified and frozen for the
combined-tool integration owner. It is not installed and closes no inventory
row yet. Current inventory remains 590 open: 314 deferred and 276 partial.

## Policy and upstream reference

Target: Clippy `string_add_assign`. Proposed explicit-only informational rule:
`FBL-STR-028`, independent of the existing STR-008 loop-performance policy.

The upstream matcher checks an assignment whose immediate binary-add left
operand repeats the String destination. It excludes declarations and external
macro contexts. This is readability advice, not evidence of inefficient
allocation. Its structural comparison permits calls; it does not establish
that two evaluations return the same object.

References reviewed:

- https://github.com/rust-lang/rust-clippy/blob/master/clippy_lints/src/strings.rs
- https://github.com/rust-lang/rust-clippy/blob/master/clippy_utils/src/hir_utils.rs
- https://rust-lang.github.io/rust-clippy/stable/index.html#string_add_assign

## Native implementation

The consumer requires a complete current schema-27 model and accepted original
assignment storage trees. It handles built-in dynamic `String` copy and legacy
LET assignments, with either `+` or `&`, inside or outside loops. It does not
flatten `x = (x + a) + b` into the upstream immediate-left-operand pattern.

Existing typed assignment keys retain canonical symbols, field receivers,
offsets, index expressions and target types. The source forest is inspected
before runtime append optimizations, so `+=` remains quiet.

A Unicode source BOM can make literals wide and replace the binary AST with a
runtime call. Original EX operands and selected ARG receipts bridge this
lowering without reconstructing source text. The exact runtime roles are:

| Result path | Destination descriptor | First source descriptor |
| --- | --- | --- |
| Wide concatenation assigned to String | `fb_WstrAssignToA`, formal 0 | `fb_WstrConcatAW`, formal 0 |
| String concatenation containing calls | `fb_StrAssign`, formal 0 | `fb_StrConcat`, formal 1 |

Only compiler-owned runtime identities qualify. Address keys retain canonical
symbols, selected types, receiver/index/offset structure, actual selected call
targets, argument modes, default flags and copyback shape. They can compare
written call expressions structurally, without claiming equal results or
discardable evaluations. Pointer-to-pointer descriptor ABI casts do not change
the address key. Unknown scaffolding or compiler temporary ownership is not
guessed.

The rule offers no automatic fix and explicitly asks for operand-effect review.
Different fields, receivers, indexes, call arguments, reversed concatenations,
initializers, existing compound appends and overloaded UDT operations stay
quiet. Fixed, zero-terminated, wide and UString destinations are different
types, not this dynamic String policy. Compiler SDK sources follow the shared
reporting exclusion unless explicitly selected as the input.

Findings are staged until all required facts and physical sources validate.
Missing consumed evidence refuses the context atomically. Scratch belongs to
the pass; invoke it through the existing context-rule dispatcher with its
accepted model held stable. There is no new shared cache or asynchronous work.

## Frozen files

All paths below are relative to `C:\fblint\build\string-self-update-work`.
`STRING-SELF-UPDATE-READY01.json` records their complete SHA-256 hashes.

| File | SHA-256 prefix |
| --- | --- |
| `fb_linter_string_self_update.bi` | `9BCA513102FB77C2` |
| `test_string_self_update.bas` | `2F4CF26186FD269E` |
| `test_string_self_update_edges.bas` | `03243468CCA4DCB6` |
| `qualify-string-self-update.py` | `1EDC8B90528D2C3E` |
| `qualify-string-self-update-edges.py` | `3FDDA2E445435C53` |

Private image: `C:\fblint\fb_linter_string_self_update_candidate.exe`

    641D98659B19013A7FC084D12E152D6432EE77E9236203DDAEA4BD632204D983

Unchanged producer: `fbc\bin\fbc-semantic.exe`

    B73CDB58991A9F42F3A8AC3DB0A7A4E9E74A42913DCBFADA5AB9CE8F89C6D2E8

All required facts already exist in B73. There was no fbc edit or compiler
rebuild. The installed .242/B73 pair was preserved.

## Qualification

- `STRING-SELF-UPDATE-QA04.json`: all 26 controls pass, 14 independently
  validated native models, ten exact baseline sites.
- `STRING-SELF-UPDATE-EDGES06.json`: all 15 controls pass, five independently
  validated native models, 25 exact storage/call/macro sites.
- `STRING-SELF-UPDATE-QA04-BUILD.json`: warning-enabled O0/-exx/-mt build,
  zero output/warnings, one emitted C and zero frontend/later input drift.
- `STRING-SELF-UPDATE-READY01.json`: all 54 qualified inputs rechecked;
  source-only strict installed lint of all three BASIC inputs has zero errors,
  warnings or information findings. Current compiled shared sources and both
  public images also have zero drift.

The 41 CLI controls cover Linux, Win64 and Win32 frontend targets; text/binary
transport; jobs 1/4; six source encodings; deprecated/fblite/QB forms; original
and renamed variables; continued and inline assignments; included and physically
remapped sites; nested macros; explicit/default policy; live generation without
`--require-semantic`; honored/unhonored suppressions; and eleven atomic evidence
refusals. Call controls include zero-argument and parameterized calls in indexes
and ByRef-returning lvalues, with different-argument quiet controls. The
single-argument ByRef lvalue uses `=>` to avoid FreeBASIC's comparison-argument
ambiguity.

Earlier QA/EDGES receipts retain development failures, not final acceptance.
Those exposed wide lowering, an invalid ByRef fixture spelling, malformed
suppression annotations, a mistaken destination-location role, and removal of
an optional T detail instead of required S callee identity. The final receipts
above supersede them. No subject program was executed, no native Linux linter
execution or whole-source/capacity gate is claimed, and no unrelated broad
test was repeated. Temporary backend files and models were cleaned by their
own controllers; the private image uses one fixed slot, not archived copies.

## Integration hooks and owner gates

The private builder contains exact staging hooks and leaves canonical sources
untouched. Adoption requires:

1. Copy the consumer into `src/` and preserve both fixtures/controllers.
2. Include it immediately after `fb_linter_self_assignment_rules.bi`; its typed
   key and physical-origin helpers are private same-unit dependencies.
3. Dispatch `RunStringSelfUpdateChecks` through `FblintRunContextRule`, alongside
   the existing `RunStringAppendChecks` dispatch.
4. Add STR-028 to the catalogue and its explanation. Retain the explicit-only
   gate and informational severity.
5. Add explicit STR-028 selection to both `SemanticContractRulesEnabled()` and
   `SemanticConstantRulesEnabled()`, as staged by the builder. Live selection
   without required-semantic mode is an acceptance case, not an assumption.
6. Run both controllers against the combined image and intended producer using
   their `--image`, `--compiler` and fresh `--receipt` arguments, without
   `--build`. Perform normal combined/installed gates before promotion credit.
7. After installed acceptance, adopt the Clippy `string_add_assign` row and its
   inventory-generator counterpart for STR-028's independent readability
   policy. STR-008's existing performance behavior remains unchanged. Do not
   close clang-tidy's broader string-concatenation performance target from this
   packet.

No shared main, reader, catalogue, version, inventory, generator or installed
image was changed by this worker. Keep these five accepted inputs stable
through owner qualification. The parked MmapWriteExec prerequisite remains
separate and incomplete.

<!-- end of UPSTREAM-STRING-SELF-UPDATE-HANDOFF.md -->
