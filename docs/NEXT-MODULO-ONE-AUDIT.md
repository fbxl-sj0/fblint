# Next modulo-one consumer

File: NEXT-MODULO-ONE-AUDIT.md

The .113 native primitive unit-remainder implementation is complete in the
working sources. Its fixed-image qualification and progress ledger, not this
preparation note, determine whether the upstream entry has been closed.
See UPSTREAM-AUDIT-113-MODULO-ONE.md for the scope, retired publishers, native
conversions, compound updates, signed endpoints and shared provider repairs.
The next adoption candidate is unnecessary numeric casts.

The text below records the original preparation at 808 open entries. The
actual prior implementation also had a schema-20 publisher in
fb_linter_arithmetic_rules.bi; the .113 batch retires that NUM-033 branch
without removing the unrelated division, restriction or For-step policies.

Clippy modulo_one remains partial under FBL-NUM-033. The current ledger is
authoritative: 808 entries remain open after the accepted .112 erasing rule.
Its shared infrastructure alone does not qualify or close modulo_one.

The old range helpers were CompNumModuloOneAtRange and CompNumModuloOneHit in
src/fb_linter_comprehensive_rules.bi. Its old publisher used the latter. Keep
generic numeric helpers that still serve other rules.

Use native original and selected operands, the shared scalar-value queries
and complete numeric CONST snapshots. Prove selected divisor one or signed
negative one. Do not confuse an unsigned full-width maximum with signed
negative one, or infer a divisor from its source spelling before conversion.
Native NT widths and signedness must determine signed-minimum overflow risk.
Do not call Abs on the signed minimum or parse UInt64 through host LongInt.

Like erasing operations, the useful warning is a value proposition rather
than permission to discard evaluation. Preserve numerator and divisor effects,
storage accesses, conversions, reference temporaries and exceptional behavior.
No automatic edit is needed. Original purity is a separate obligation only
if a future rule claims an expression can be replaced.

Start with a small production driver, native endpoint and conversion controls,
and malformed-model tests. Reuse atomic decoded-origin staging, physical and
macro anchor verification, suppressions and one candidate executable slot.
Keep FBC and the shared C: installations out of this work. Do not retry old
denied cleanup paths. Count a whole-rule closure only through the verified
inventory and tools/update_audit_progress.ps1.

<!-- end of NEXT-MODULO-ONE-AUDIT.md -->
