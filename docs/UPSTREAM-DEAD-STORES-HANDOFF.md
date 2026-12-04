# Path-sensitive dead-store handoff

## Scope

This packet completes the existing explicit-only `FBL-DATA-006` implementation
from Clang Static Analyzer `clang-analyzer-deadcode.DeadStores`. It replaces the
current straight-line scan with compiler-owned backward liveness over native
control flow.

The original checker and tests are pinned at LLVM revision
`a8c7d3e5a1b94e48dfcd3bea4d9bf69afe642c99` under
`build/dead-stores-work/upstream-llvm-a8c7d3e5`.

## Result

The private consumer reports a source local scalar store only when its value is
unread on every feasible continuation before another store or procedure exit.
It uses canonical symbols, exact source bindings, compiler evaluation order,
compiler CFG edges, per-procedure reachability, and fixed-point backward
liveness. It handles branches, joins, loops, early exits, final stores,
compound read-write operations, pointer locals, and declaration initializers.

The consumer stays quiet for a value read on any path, loop-carried reads,
self-copy, unreachable stores, escaped address or ByRef storage, managed
`String`, arrays, aggregates, fields, parameters, shared/static storage,
compiler-generated storage, and incomplete or unsupported flow. An effectful
right side does not suppress the warning, but the diagnostic explicitly says
to preserve right-side effects. No automatic fix is offered.

## Qualification

`DEAD-STORES-NATIVE03.json` passes nine focused native cases:

- retained Win64 text model with nine exact findings;
- jobs 1 and 4 ordered parity;
- Win64 binary, Win32 text, and Linux text model parity;
- renamed symbol identities;
- physical locations through `#Line` remapping;
- unchanged source and zero planned fixes under `--fix-dry-run`;
- an empty unit with zero findings and zero operational errors.

`DEAD-STORES-CONTRACTS03.json` passes eight contract cases. The healthy raw
wire round-trip retains all nine findings. Unavailable assignment storage,
initializer, access-role, and node-link capabilities, a removed write-node
link, a removed write access role, and a truncated model all refuse atomically
with no finding.

`dead_stores_runtime.exe` exits zero and prints
`DEAD_STORES_RUNTIME_PASS`. It verifies that an effectful overwritten right
side still executes and that representative branch and pointer values retain
their expected behavior. The installed linter reports zero findings for all
four authored FreeBASIC files in strict nonsemantic source lint.

The readiness receipt is `DEAD-STORES-READY01.json`. Its important hashes are:

- candidate: `DC2B342919FBBE8AE47075EA48FBB4AB893D22E42632F2184DE362D5D301ECF0`;
- module: `065225F755B132A39F52EB8D76C9A04C41A35B4E2573133A2E7E6D9E2D3B18BB`;
- native receipt: `3B7A5085A1468D2538C690FF23A13306A3D3EB608DB28A5FB5475E2FBBFEA4B1`;
- contract receipt: `61623ACC7FD263C0576CD623D50DA3694AB792A0AAA661954549D85A1AE2468A`.

## Integration

The dedicated integration task owns adoption. Replace the implementation in
`src/fb_linter_overwritten_value_rules.bi` with the qualified module while
retaining that shared file name and its existing include guard. Remove the
private `DEAD_STORES_PRIVATE_RULE_ALIAS` branch so the integrated constants are
unconditionally `FBL-DATA-006` and `data-flow`. The public entry point already
matches the existing `RunSemanticOverwrittenValueChecks` call, so no dispatcher
change is required.

The catalogue already contains `FBL-DATA-006`. Update its explanation to cover
dead final stores as well as overwritten stores. Then build the combined tool,
rerun both focused controllers against it, compare relevant installed behavior,
and perform the integration task's combined acceptance before promotion. The
integration owner decides inventory status after that gate.

B73 supplies every required fact. No compiler, semantic reader, RTL, or schema
extension is needed. The shared main, catalogue, semantic reader, semantic
contracts, installed linter, and compiler retain their reservation hashes.
This packet changed no shared build input, installed image, inventory, or
version.

<!-- end of UPSTREAM-DEAD-STORES-HANDOFF.md -->
