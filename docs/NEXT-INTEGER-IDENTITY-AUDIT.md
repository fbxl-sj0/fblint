# Integer-identity consumer completed

File: NEXT-INTEGER-IDENTITY-AUDIT.md

Current verified count: 809 open. Clippy `identity_op` is mapped through the
qualified .111 native FBL-NUM-028 consumer. One new entry closed, with no
reopening or inapplicability reclassification. See
[the qualification](UPSTREAM-AUDIT-111-QUALIFICATION.json).

The preparation notes below are historical. The dedicated source-range
publisher and its two helpers have been removed; generic adjacent-rule
helpers remain. Next, use the shared constant and value contexts for the
remaining erasing, modulo-one and cast propositions. Do not rebuild FBC.

The production reader already exposes original and selected binary operands,
exact result types, native constant values, physical operators and macro
invocation anchors. The shared .110 storage guards are qualified, including
nested no-conversion casts. Do not build or change FBC for this consumer.

Start with `CompNumIdentityOperationHit` in
`src/fb_linter_comprehensive_rules.bi`, currently dispatched near line 31529.
It depends on a source-range parser and bare variable/decimal literal forms.
Do not delete its generic type/range helpers: adjacent numeric rules use them.
Replace only this rule's publisher when the native client is ready.

The useful native integral cases include both sides of addition, multiplication,
Or and Xor; right-hand subtraction, shifts and integer division; all-ones
And masks; and constant remainders whose native result equals the retained
operand. Preserve the intentional `1 Shl 0` bit-pattern spelling. FreeBASIC
uses `\` for integer division; `/` and `^` have different semantics.

Use compiler constant values, not another BASIC expression evaluator. A folded
value by itself does not establish that discarding the original expression
is harmless. Prove constant purity from original operation ownership, reject
unknown effects, and retain the other operand's evaluation exactly once.
Avoid signed-minimum Abs and shifts by the full type width when checking masks
or remainder cases. Exact native result/replacement types remain mandatory.

Call `SemanticValueReplacementPreservesContext` for the retained operand.
Direct and cast-hidden ByRef inputs must keep required copies for variables,
fields, indexing, dereferences and ByRef returns. Real value conversions and
already-computed values are separate positive controls. Explicit parameter
modes, stale epochs, damaged receipts, scratch bounds and work budgets require
their own negative tests. Check zero and negative budget entry before spending
work, including the signed minimum, when broadening the shared query API.

Qualify native Windows/Win32/Linux frontends, dialects, wide source encodings,
named/folded/radix constants, calls, promotions, overloads, macros, includes,
suppressions and unchanged fix bytes. Keep the default-profile policy stable.
Use small policy drivers first and the single candidate slot only after the
production change is ready. Source lint and relevant fixed-image regressions
are required. An infrastructure-only batch may change no audit dispositions.

The authoritative count is [the derived ledger](audit-progress.json). Update
it through `tools/update_audit_progress.ps1` after qualification, recording
new closures separately from reopenings and repairs.

<!-- end of NEXT-INTEGER-IDENTITY-AUDIT.md -->
