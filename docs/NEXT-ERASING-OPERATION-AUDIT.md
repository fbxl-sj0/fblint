# Erasing-operation consumer completed

File: NEXT-ERASING-OPERATION-AUDIT.md

Completed in batch .112 through UPSTREAM-AUDIT-112-QUALIFICATION.json.
Clippy erasing_op is mapped; 808 entries remain open. Native selected scalar
zero values and complete constant snapshots establish value erasure, not
removable evaluation. See UPSTREAM-AUDIT-112-INTEGER-ERASING.md and the next
consumer preparation in NEXT-MODULO-ONE-AUDIT.md.

The remainder of this file is historical pre-implementation preparation.

Current verified count: 809 open. Clippy `erasing_op` remains partial under
FBL-NUM-031. Do not count it closed because the .111 shared infrastructure
or neighboring identity rule has passed.

Start with the narrow `CompNumErasingOperationHit` publisher in
`src/fb_linter_comprehensive_rules.bi`. Discover its actual helper names
with rg before editing. Keep generic numeric helpers used by other rules.

The .107 native original/selected expressions and .111 constant/value
contexts are ready for reuse. Native operand types and canonical values can
prove integral multiplication or And by zero. A zero result is separate
from permission to discard an operand's evaluation. Calls, storage accesses,
reference-return expressions, conversions and possible arithmetic faults
need explicit policy rather than a final C value or a fixture-name pattern.
Floating multiplication by zero is not generally zero because of NaN and
infinity; nominal operators and pointer arithmetic are not built-in integral
proof. Preserve exact result types and any selected reference-argument copy.

Use a small production policy driver first. Reuse the bounded epoch caches,
fresh decoded operator locations, staged reporting and damaged-model controls
from FBL-NUM-028. Qualify negative and positive cases independently, then build
the linter in its single candidate slot. FBC is out of scope here. Leave the
shared C: compiler/linter installations and previously denied cleanup paths
alone. Record any closure through `tools/update_audit_progress.ps1`.

<!-- end of NEXT-ERASING-OPERATION-AUDIT.md -->
