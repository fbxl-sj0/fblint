# Native numeric byte conversions: medium-worker handoff

Proposed explicit-only warning `FBL-IO-025`, Clippy `host_endian_bytes`.
Owned packet: `C:\fblint\build\host-endian-work`.
Dedicated integration owns adoption, combined/installed qualification,
promotion and inventory credit. This packet changes no shared build inputs or
installed tools. Earlier packets remain frozen.

## Behavior and semantic boundary

The original Clippy checker restricts native-endian conversions themselves.
It does not require proof that bytes reach a portable file or protocol. Its
primitive-type resolution and external-macro exclusion prevent name-only
matching. The exact checker and four test/expected files are retained from
Rust Clippy revision `3bab72760884584f001c58f05cfe63c27db5158b` with URLs and
SHA-256 values in `upstream-sources.json`.

FreeBASIC's `MKD`, `MKS`, `MKI`, `MKL`, `MKSHORT`, `MKLONGINT` and string
`CVD`, `CVS`, `CVI`, `CVL`, `CVSHORT`, `CVLONGINT` have the corresponding
native-byte representation contract. `MKI`/`CVI` also select explicit16/32/64
widths or the current dialect's INTEGER width. The runtime copies numeric
bytes directly. The RISC OS double adapter normalizes its floating word layout
but still uses target byte order. Both runtime sources and the lexer enum are
pinned in `compiler-references.json`. No one-byte CHR policy, raw GET/PUT
serialization policy or portable pack/unpack API is invented.

The rule reports these exact compiler-selected operations, including integer
CV calls folded to constants. Numeric-to-numeric CV overloads reinterpret
numeric bits without producing or consuming byte strings and remain quiet.
Text formatting/parsing, source procedures, inactive preprocessing and opaque
generated operation tokens remain quiet. A forwarded macro argument is also
generated in the current producer, so it stays quiet. This is a conservative
attribution boundary, not proof of a portable byte order. Physical include and
remapped locations are supported. Const, default, query, nested and unreachable
parsed operations retain their native byte-order choices.

The message asks users to choose and document byte order and numeric width for
portable formats, or suppress this policy for intentional native formats. It
offers no automatic rewrite. Correct floating representations, evaluation,
widths and protocol requirements cannot be replaced by a universal byte swap.

## Compiler addition

Private compiler `fbc-host-endian.exe` SHA-256:
`31D0974E29849D3C537981D69270CBAE65145740809269FAD12875FED8EF642E`.
`HOST-ENDIAN-COMPILER05.json` pins the185-object Make-selected base graph,
three replacement objects and every build input. No RTL or shared objects are
rebuilt. The installed B73 compiler remains unchanged.

`endian-compiler/native-byte-inputs.patch` contains only the three owned changes:

- `parser/intrinsics/parser-quirk-string.bas`: capture immutable original
  operands before CV folding or call argument lowering; record selected byte
  operations and their widths. Numeric-only CV paths do not create a byte site.
- `tooling/semantic-expressions.bas`: export distinct result occurrences,
  exact keyword LOC/MR, K properties for kind/width/token/original operand and
  selected runtime procedure, independent H operation edges, and a per-module
  observation counter. The selected procedure survives the conversion wrapper
  that native INTEGER `CVI` can place around `fb_CVL`/`fb_CVLONGINT`. Folded
  decoders have callee0. No parser AST pointers are retained.
- `tooling/semantic-model.bas`: publish additive schema27 capability131
  `native-byte-conversion-inputs` and an independent module count. Private
  reservations120-130 are skipped, not impersonated. Merge the real peer
  producer cases during adoption. Reduced mode declares the capability
  unavailable and exports no operation payload.

The private observation declarations are local to the parser overlay. They can
move to the existing semantic observation interface when integration adopts the
patch. Do not copy private generated main, catalogue, dispatcher or contract
snapshots over newer shared files.

## Consumer adoption

Product module: `fb_linter_host_endian.bi`.
Include after `fb_linter_assertions.bi`, add a context runner for
`RunHostEndianChecks`, register `FBL-IO-025` in category `io`, and make explicit
selection request complete semantic contracts. The private builder records
the exact hooks. No arithmetic-constant retention hook is needed.

The consumer closes every module's H/K/count inventory before staging sites.
It checks original operand/result ownership and types, selected width and
lexer family, runtime procedure identity/origin, folded integer alternatives
and exact reporting origins. Missing or damaged capability, operation, callee,
ownership, coverage or location facts reject the rule atomically. B73 models
without the new capability are refused. Input facts never come from source
spelling. Source bytes are verified before publication and normal suppressions
are honored.

All scratch is per invocation. Work is bounded at64million steps, scratch
preflight at256MiB, and findings at100,000. Nested operations export inside-out;
bounded iterative merging restores physical source order before atomic
publication. Native and checked subjects have identical finding sites.

## Focused evidence

- `HOST-ENDIAN-NATIVE03.json`: ten controls. Twenty-two independently marked
  main sites agree on Win32/Win64/Linux and Win64 text/binary models. Includes,
  remapping, checked code, live acquisition, requested jobs1/4 and empty units
  pass.
- `HOST-ENDIAN-CONTRACTS01.json`: twenty-two controls, including healthy wire
  roundtrip and atomic refusal of missing capabilities, each group member,
  independent edge/count, entire operation, bad widths/kinds/tokens/operands,
  runtime identity/origin, location, reduced mode and the original B73 producer.
- `HOST-ENDIAN-EDGES04.json`: boundary, language, execution and two-root
  controls. Fifteen independently marked boundary sites agree across three
  targets. Suppression, fix-mode byte preservation, no-semantic quietness,
  source runtime-alias declarations, FB/FBLite/deprecated/QB choices, actual
  two-root jobs1/4 equality and checked subjects are covered. SDK and private
  compiler-generated main objects execute native byte-layout/width/roundtrip,
  folded CV and independently specified big-endian controls. SDK linking uses
  its own standalone runtime layout; no installation change is made.
- `HOST-ENDIAN-PRODUCER01.json`: six controls. Real facts and byte-identical
  full/off C output for Win64/Win32/Linux, Win64 assembly equality, reduced
  payload absence and two-unit counter reset.
- `HOST-ENDIAN-READY01.json`: final reduction, three retained real model and
  diagnostic pairs with source-ordered exact sites, and strict nonsemantic
  lint of four authored and three compiler overlay files at0/0/0. Its pin set
  is the acceptance boundary.

Private native linter SHA-256:
`BE2705A8BC498EB29F9F1D7F6421FA74B44592EBB0553BDFF3EB385E553D9551`.
The upstream fixture, runtime fixture, product module and compiler overlay are
frozen only after the final READY receipt succeeds. Earlier failed receipts
are not acceptance: they exposed a CVI wrapper omission and test-controller
marker/dialect mistakes, all corrected in the final receipts.

No native Linux/Win32 execution, whole-tree semantic lint, combined tool
qualification, installed acceptance, promotion or inventory closure is claimed.

<!-- end of UPSTREAM-HOST-ENDIAN-HANDOFF.md -->
