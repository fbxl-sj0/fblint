<!-- Project: fb-linter enum bitmask policies
File: UPSTREAM-SUSPICIOUS-ENUM-HANDOFF.md
Purpose: Hand over original enum-domain and bitmask-value checks.
Responsibilities: Exact rule boundary, adoption hooks and focused evidence.
This file intentionally does NOT install tools or close inventory.
-->

# Suspicious enum use, 2026-10-15

Proposed explicit-only warning `FBL-ENUM-008`, category `enum`, adapts clang-tidy
[`bugprone-suspicious-enum-usage`](https://clang.llvm.org/extra/clang-tidy/checks/bugprone/suspicious-enum-usage.html).
The original [SuspiciousEnumUsageCheck.cpp](https://github.com/llvm/llvm-project/blob/main/clang-tools-extra/clang-tidy/bugprone/SuspiciousEnumUsageCheck.cpp)
and header are retained under `build/suspicious-enum-work`. This is inspection
of the upstream implementation, not a differential clang-tidy executable test.

## Exact predicates

Default mode diagnoses a builtin `Or` whose original operands have distinct
native enum identities and overlapping inclusive minimum/maximum value ranges.
It deliberately uses the original interval predicate: disjoint actual value
sets with overlapping ranges still qualify. Disjoint ranges, same-type/alias
enums, explicitly integer-converted operands, `+` and compound assignments do
not produce this default diagnostic. Overloaded operators are excluded.

Optional strict mode reproduces the original possible-bitmask predicate:
one or two nonzero non-power-of-two members; fewer such members than half the
enum's member count using integer division; a nonconsecutive min/max span;
and no single-outlier exemption for a literal maximum containing all low bits.
Only automatic members and bare integer-literal initializers count as outliers.
Explicit expressions, aliases, casts, parentheses and unary-negative forms
remain distinct even if folding produces the same value.

Strict use contexts are same-enum `Or`/`+`, an enum combined with an ordinary
integer, and the enum RHS of `Or=`/`+=`. The compound LHS is not an additional
bitmask-use context. Distinct-enum `Or` retains the upstream default-case
precedence and does not generate strict diagnostics for those operands.

A direct enumerator use diagnoses its affected member declaration. Other
typed enum expressions diagnose the enum declaration. One warning per affected
declaration per accepted context includes the physical triggering-use location
in its message. This avoids repeated primary warnings while retaining the
upstream declaration/use relationship. Notes are represented in the warning
message instead of additional informational findings.

Native enums permit intentional composite and unnamed values. The message
asks for review and never claims that these are illegal values or C++ undefined
behavior. An executed native runtime proves5 contains bits1 and4, combining
with2 produces7, and an overlapping distinct-enum combination remains legal.
No swap, renumbering, masking or other automatic rewrite is offered.

## Semantic contract and ownership

The existing B73 producer `bin/fbc-semantic.exe` supplies complete enum groups,
ordered members, selected values, original initializer expression identities,
constant atoms, typed EX operations, compound assignment inputs and physical
origins. No compiler or reader extension/build is needed.

Native target enum widths are validated as4 or8 bytes. Values are normalized
through the existing enum value helpers. Power-of-two tests use target bit
patterns; the span check adds a bounded positive distance after guarding its
upper limit, avoiding signed subtraction overflow across both endpoints.
The consumer does not classify enum/type names or reparse initializer text.

Groups and original declaration forms remain module-local, including repeated
included declarations. Canonical identities only establish whether two enum
types are the same. Working arrays belong to the current pass, not a persistent
cache. Missing original operations, members, counts, atoms, initializers,
locations or capabilities refuse the context before publication. Source
fingerprints and a complete finding plan precede every published warning.

## Adoption

The sole authored rule module is `fb_linter_suspicious_enum.bi`.
`build_enum_candidate.py` contains exact private include/dispatcher/catalogue/
description/native-retention hooks plus the Boolean option field, default,
config, CLI, help and settings hooks. Public option:

```text
--[no-]suspicious-enum-strict
suspicious-enum-strict = true|false
```

Strict mode defaults to false. CLI can disable a configured true value. Both
modes retain jobs1/4 parity. No option is added to shared build inputs here.

The fixed private candidate is
`build/suspicious-enum-work/fb_linter_suspicious_enum_candidate.exe`, SHA-256
`E851EA84A6368D868C178296222613B51E33B01F85824E234FA6AF5E5A5A70D9`.
Its O0/-exx/-mt build is warning-clean. Keep the earlier accepted medium
packets frozen while adopting this separate module.

## Focused acceptance

`SUSPICIOUS-ENUM-READY01.json` records39 final focused controls:

- `SUSPICIOUS-ENUM-NATIVE01.json`:12 controls; two default/five strict exact
  main sites, both jobs1/4 modes, binary transport, Win32/Linux frontends,
  physical remapping, includes, macro operators, live generation and empty unit.
- `SUSPICIOUS-ENUM-CONTRACTS01.json`:11 controls; healthy raw-wire roundtrip
  and missing/contradictory groups, members, counts, original initializers,
  constants, compound inputs, operator origins, capability and reduced models.
- `SUSPICIOUS-ENUM-EDGES02.json`:12 controls; two default/eight strict boundary
  sites, generated/remapped enum declarations, thresholds, grouped/computed/
  negative initializers, compound RHS ownership, config/CLI/help/settings,
  renamed identities, unchanged fix bytes, declaration suppression, disabled
  semantics and the executed native composition proof.
- Four ready controls recheck both modes against the retained main model,
  the generated-member warning against its retained model, and clean strict
  source lint for all five authored FB files.

The earlier EDGES01 expectation omitted the enum-header warning for an enum
variable on a compound RHS. The original checker explicitly covers that case;
the fixture marker was corrected without changing the passing implementation.
That exploratory receipt is not an additional final control.

Final pins have zero drift. Work remains under the private rule directory and
this handoff/coordination documentation. Shared compiler, object, RTL, reader,
main, catalogue, inventory, generator, version and installed images are
unchanged. Dedicated integration owns actual common adoption, combined and
installed acceptance and promotion. No inventory, whole-source or native
Linux execution credit is claimed here.

<!-- end of UPSTREAM-SUSPICIOUS-ENUM-HANDOFF.md -->
