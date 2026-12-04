# Suspicious memory comparison handoff

Coordination: `throughput-handoff-20261010`.

## Scope and ownership

This packet implements clang-tidy `bugprone-suspicious-memory-comparison` as
explicit-only `FBL-MEM-005`. It supersedes the removed textual rule which
warned on every visible `MemCmp` spelling without type, identity or layout
proof.

The hard-rule worker owns the frozen private packet under
`build/suspicious-memcmp-work`. The dedicated integration task owns adoption,
shared source, catalogue generation, inventory credit, combined qualification,
rollback and installation. This packet has not changed any shared input or the
installed linter.

No `fbc` change is required. Producer 1.20.5 already supplies selected call and
argument identity, external alias and linkage, constant expression bits,
target scalar sizes, recursive aggregate layout, declared field order, fixed
array bounds, inheritance, virtual table state and source locations.

## Pinned upstream behavior

The official LLVM files are pinned at revision
`4fc7e7a347fe4f168b0b7e9bd9459acdabad6c4e` in `UPSTREAM-LLVM.json`
(`57FECFD8`). The implementation follows these two cases:

1. A non-standard-layout record warns without requiring a constant byte count.
2. Another complete pointee warns only when the byte count is compile-time
   known, covers at least the pointee size, and the pointee lacks a unique
   object representation.

LLVM applies the predicate independently to the first two operands and emits
at most one diagnostic per call. Padding and floating values are the principal
documented hazards. `cert-exp42-c` is an exact clang-tidy alias. The LLVM page
describes `cert-flp37-c` and `cert-oop57-cpp` as related rules, not aliases, so
integration must not give those rows full credit from this packet alone.

## FreeBASIC policy

The private implementation adds the following proof boundaries:

- The compiler must select a bodyless C-compatible function whose exact alias
  is `memcmp` or `__builtin_memcmp` and whose three formal roles are pointer,
  pointer and target-width size.
- Both compared operands must describe the same immediate pointee storage after
  const qualifiers are removed. Incompatible types stay quiet.
- Integer, enum, character and ordinary pointer values have unique object
  representations on the supported FreeBASIC targets.
- `Single`, `Double`, managed strings and fixed strings do not have unique byte
  forms for this value-comparison purpose.
- Types recurse through declared field order, actual byte offsets, target field
  sizes and fixed-array bounds. Interior padding, tail padding, a non-unique
  member or a non-unique array element makes the whole representation
  non-unique.
- A union is unique only when every member starts at offset zero, occupies the
  complete union and is itself unique.
- Inheritance or virtual dispatch is treated as non-plain layout and warns even
  when the byte count is runtime-unknown.
- A runtime-unknown or partial byte count stays quiet for otherwise standard
  layouts. Plain byte buffers, integer values, character values, pointer values
  and exact-width unions stay quiet.
- Bitfields stay unknown and quiet because schema 27 does not identify unnamed
  padding bits. Missing or unfinished layout facts are not guessed.
- Canonical symbol IDs are bounded by the validated contract table, not by the
  number of type rows. Repeated identical array receipts are accepted
  idempotently; conflicting receipts cause atomic refusal.
- Work is bounded at 32 million steps. Findings are planned before publication,
  and a call produces at most one warning.

## Candidate and focused evidence

| Input | SHA-256 |
| --- | --- |
| `fb_linter_suspicious_memcmp_candidate.exe` | `78A64F3A2FCF6C53C9678D1DC312E328177F4DF9FE65FFB76401D687749256AA` |
| `fb_linter_suspicious_memcmp.bi` | `E94A4D7F26DCB8D09A94EA61C9497D08B85C4E8FD78AF9B4F2CF19922C1A4471` |
| `SUSPICIOUS-MEMCMP-QUALIFICATION01.json` | `9ADFF811C25536D1B9837194020A1DE19AD0CA9383E9146C3238D96071E47F19` |
| `SUSPICIOUS-MEMCMP-SOURCE-LINT01.json` | `0249B16DCC7EAF42798BCF042CDB978BCDACD3B3C62E6DB39D6F29D2157F7024` |
| `UPSTREAM-LLVM.json` | `57FECFD86DD7EE343F282D5AD37549C2CB4F574159D7B2808E061CCD2AE55DF9` |

The 16 focused qualification cases pass:

- Win64, Win32 and Linux each publish the same 12 exact unsuppressed sites.
- Positive coverage includes tail padding, an over-complete extent, floating
  arrays, nested arrays of padded records, managed and fixed strings, packed
  floating storage, union slack, scalar floating storage, inheritance,
  `__builtin_memcmp` and a macro invocation.
- Negative coverage includes partial and runtime-unknown extents, packed
  integers, exact records, byte arrays, exact-width unions, integers, pointers,
  raw byte buffers, character storage, incompatible operands and a different
  external alias.
- Suppression on and off, diagnostic-only `--fix`, default-profile silence and
  no-semantic silence pass.
- Missing selected-call inputs, procedure linkage or aggregate field order each
  refuse atomically. A conflicting repeated array receipt also refuses without
  publishing a partial result.
- A source function named `memcmp` remains quiet.
- Live two-root jobs 1 and jobs 4 output is identical and ordered.
- The private 697-rule catalogue and explanation each contain exactly one
  `FBL-MEM-005` entry.
- Installed strict source lint covers nine private FreeBASIC inputs with zero
  errors, warnings or informational findings.

Fresh compiler exports produced the qualification models. The accepted semantic
compiler is `4B11C854`, the installed linter is `30B217D3`, and the private
candidate was built with threaded `C:\FreeBASIC\fbc.exe` `4BCCE809`.

## Adoption sequence

1. Verify the ready receipt, handoff, patch, module, upstream manifest,
   qualification receipt and shared input hashes.
2. Dry-run `suspicious-memcmp-linter.patch` before applying it. The patch adds
   the new module, include, dispatch, explicit semantic retention, catalogue
   entry and explanation.
3. Regenerate normal catalogue documentation if the integration task requires
   generated files beyond the private patch.
4. Build one combined threaded candidate from the integration task's stable
   source set. Do not rebuild the semantic compiler for this packet.
5. Run the focused qualification against the combined candidate, then include
   it in the integration task's already planned combined and installed gates.
   Do not repeat unrelated broad tests solely for this rule.
6. Only after combined and installed acceptance, map
   `bugprone-suspicious-memory-comparison` and exact alias `cert-exp42-c` to
   `FBL-MEM-005`. Audit the related FLP37 and OOP57 rows separately before
   assigning them full credit.

Official counts remain unchanged until dedicated integration accepts the
packet. The current authoritative open count remains 586.

<!-- end of UPSTREAM-SUSPICIOUS-MEMCMP-HANDOFF.md -->
