<!--
    Project: fb-linter C variadic analysis
    File: VA-LIST-CHECKS.md
    Purpose: Describe the compiler-backed Cva_List inspections.
    Responsibilities: Explain rule scope, compiler facts, and conservative limits.
    This file intentionally does NOT claim coverage of opaque or external flows.
-->

# C variadic argument checks

The analyzer provides two checks for FreeBASIC's C variadic support:

- `FBL-VA-001` follows supported local `Cva_List` operations. It reports
  reads from uninitialized or ended lists, restarts without ending the prior
  list, invalid `Cva_Copy` sources, overwrites of a live destination, self-copy,
  and initialized lists that can reach normal procedure exit without
  `Cva_End`.
- `FBL-VA-002` reports a `Cva_Arg` that every procedure entry path reaches
  before a condition can establish that a variadic argument is available.

Both checks require accepted compiler ownership, operation, and control-flow
facts. Explicit selection fails closed when those facts cannot be provided.
The analysis is limited to direct local list storage and recognized native
operations. Lists stored in fields or arrays, dereferenced aliases, opaque
control flow, external consumers, and hidden call effects remain unknown.
Compiler-validated no-return calls stop local list-flow propagation; their
unreachable following statements do not create lifecycle findings.
No source repair is offered because the correct C ABI and cleanup behavior
depends on the caller's contract.

Run the analyzer with the normal command-line engine selection:

```text
fb_analyzer --select FBL-VA-001,FBL-VA-002 program.bas
```

The VS Code extension receives the same findings through fblint's JSONL
interface and publishes them as standard editor diagnostics with rule IDs.

<!-- end of VA-LIST-CHECKS.md -->
