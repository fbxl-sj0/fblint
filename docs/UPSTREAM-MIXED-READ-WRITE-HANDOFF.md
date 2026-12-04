# Mixed read/write expression handoff

## Scope

This packet implements the proposed explicit-only warning `FBL-DATA-012` from
Clippy `mixed_read_write_in_expression`. It finds a local scalar read and an
exact write to the same storage in sibling parts of one ordinary expression.
The diagnostic does not call the program undefined and does not offer an
automatic rewrite.

The original Clippy checker and UI tests are pinned at revision
`4379e17445ed1613be8f8d6fc8da17cb141a3f2c` under
`build/mixed-read-write-work/upstream-clippy-4379e17445ed`:

- checker: `FAD3BBF6186E3D8A0C048FD143621FCCF20F6558AA93B24D4F7DDCB33BF1F547`;
- test: `D6C35689AC72998471B824D9B7FD37E85E274D141813B71FA55E0BEFB1174B51`;
- expected diagnostics: `FF3EE736E342E7959153449E7D922C0C7FD0BE010169EFF575BB3044D7179B31`.

## Result

The private consumer reports the read occurrence when all of these facts agree:

- the storage is an exact compiler-owned source local numeric scalar;
- one ordinary binary operand or direct-call argument subtree contains its
  source binding with access role `read`;
- a sibling subtree contains a selected direct call to a source procedure;
- the actual argument is the same simple local storage with access role
  `byref`;
- the canonical selected formal is ByRef, is not a descriptor, and its body
  variable has a consistent `direct-source-write=1` receipt;
- source expression, binding, statement, call, argument, formal, and canonical
  symbol identities all agree.

Nested grouping, arithmetic and direct calls are traversed. Ordinary call
arguments are treated as siblings by selected formal identity, not serialized
argument-chain position. Multiple independent read occurrences receive
independent findings at their exact columns.

The consumer stays quiet for `AndAlso` and `OrElse` sibling sequencing,
unrelated storage, ByVal and read-only ByRef calls, two writes with no read,
arrays, fields, explicit pointer targets, managed strings, aggregates,
parameters, shared/static/ref storage, overloaded procedures, methods, virtual
or abstract dispatch, properties, operators, indirect calls, opaque bodies,
default arguments, ambiguous call observations, and generated macro storage
without exact physical binding provenance.

All phase copies of `direct-source-write` are validated before analysis. A
non-boolean value, a missing promised receipt, or conflicting phase values
refuses the rule atomically instead of converting damaged effect data into a
quiet result.

## Qualification

`MIXED-READ-WRITE-NATIVE07.json` passes 11 focused native cases:

- retained Win64 text model with eight exact findings;
- jobs 1 and 4 ordered parity;
- Win64 binary, Win32 text and Linux text model parity;
- live compiler generation;
- renamed symbol identities;
- generated macro boundary with zero speculative findings;
- physical reporting through `#Line` remapping;
- unchanged source and no planned fix under `--fix`;
- a valid empty unit with zero findings and zero operational errors.

`MIXED-READ-WRITE-CONTRACTS06.json` passes 15 contract cases. The healthy raw
wire round trip retains all eight findings. Unavailable operand, access, node,
argument, formal-mode, write, linkage and binding capabilities refuse
atomically. Invalid access roles, formal modes and direct-write values,
dangling argument or source-binding links, and a truncated artifact also
produce no partial finding.

Both `mixed_read_write_runtime_O0.exe` and
`mixed_read_write_runtime_O3.exe` exit zero and print
`MIXED_READ_WRITE_RUNTIME_PASS`. The witness proves that explicit read-then-write
and write-then-read sequences produce 21 and 22, accepts either result from the
mixed expression, and verifies short-circuit behavior. The installed linter
reports zero findings for all five authored FreeBASIC files in strict
nonsemantic source lint.

The readiness receipt is `MIXED-READ-WRITE-READY01.json`, SHA-256
`11158B0995312EA2150AE7CA719CD7625D5B988B490083ED276E681C9C7D12C1`.
Important retained hashes are:

- candidate: `3FF2D8F63227BE1B4ABF32EF859E3F9D2E09BFF8C1A1AA564E8359BFA5C31F98`;
- module: `A4A4AC8F052EB061A3F71041341166C101F06EB47AD8BF3DDCA1C0025E5CA648`;
- native receipt: `95D25E8F1344F7A1C8ABB787C491C487B84F6581E1D4CCC9CDD317CA2CA6FC51`;
- contract receipt: `17B2872529163386660949207DEAA6D820735B388EF03BFE917994506796D3C2`.

## Integration

The dedicated integration task owns adoption and combined acceptance:

1. Copy `fb_linter_mixed_read_write_rules.bi` into `src` unchanged.
2. Include it once from `src/fb_linter.bas` and dispatch
   `RunSemanticMixedReadWriteChecks` once with the semantic context rules.
3. Add explicit-only warning `FBL-DATA-012` in category `data-flow` to the rule
   catalogue and the CLI explanation table.
4. Add `FBL-DATA-012` to the semantic context and semantic-contract enablement
   predicates so the selected rule retains its compiler contracts.
5. Regenerate any owned catalogue or inventory artifacts, build the combined
   tool, rerun both focused controllers against it, and perform the integration
   task's combined acceptance before promotion.

The `MIXED_READ_WRITE_PRIVATE_RULE_ALIAS` branch exists only for the frozen
private shell. Without that define, the module exposes `FBL-DATA-012` and
`RunSemanticMixedReadWriteChecks` directly.

B73 supplies every required fact. No compiler, semantic schema, shared reader,
RTL or runtime extension is needed. The shared main, catalogue, semantic
reader, semantic contracts, installed linter and compiler retain their
reservation hashes. This packet claims no installed promotion, inventory
closure or broad-test credit.

<!-- end of UPSTREAM-MIXED-READ-WRITE-HANDOFF.md -->
