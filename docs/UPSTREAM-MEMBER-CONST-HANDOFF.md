# clang-tidy member-const handoff

Date: 2026-10-16

Owner: hard-rule worker

Integration owner: dedicated integration task

## Result

The private packet implements explicit-only `FBL-METH-009` as a conservative
FreeBASIC counterpart to clang-tidy
`readability-make-member-function-const`.

It recommends `Const` only when compiler-owned receiver paths prove that a
nonvirtual instance `Sub` or `Function` can be called through a const receiver.
The diagnostic names both required edits, the `TYPE` prototype and the
out-of-line definition. It does not offer an automatic rewrite.

## Safety proof

The implementation consumes schema-27 symbol, declaration, receiver, field,
formal, call-target, AST-parent, evaluation and procedure-body contracts. It
does not parse a signature or infer a selected name from spelling.

A candidate requires exactly one compiler-recorded prototype and definition,
one consistent receiver parameter/body-variable pair, a complete nonempty
body and a direct original definition site. It excludes constructors,
destructors, operators, properties, virtual and abstract methods, overrides,
static or already-Const methods, opaque bodies, synthetic routines, foreign
aliases, naked procedures, exported APIs when the existing avoidance option is
active, and every ByRef result.

Receiver paths are accepted only for these operations:

- a read of a public field
- a read of a private or protected scalar Boolean, numeric or enum field
- a call on the receiver to an exact public method already declared `Const`
- a call on a public field to an exact public method already declared `Const`
- a field passed ByVal or through an exact const formal without copyback
- `This` passed through an exact `ByRef As Const` formal without copyback

Assignment targets, compound writes, receiver or field addresses that escape,
writable arguments, private pointer/string/aggregate reads, private method
calls, non-Const receiver calls, non-Const calls on public UDT fields, indirect
calls and unknown paths reject the candidate. A call to another merely
candidate method is not assumed const. This follows clang-tidy's staged model:
after the callee is explicitly made const, a later run can review its caller.

Native evaluation receipts are validated before analysis. Parent walks,
symbols, candidates, declarations, findings and publication are bounded. Any
missing required capability, inconsistent identity or exhausted budget refuses
the rule atomically, before publication.

## Qualified behavior

`member_const_boundaries.bas` has ten exact findings at lines 28, 73, 77, 81,
85, 89, 93, 97, 101 and 109. These cover direct and explicit-`This` field
reads, private scalar state, public pointer reads, public existing-Const calls,
default ByVal arguments, `ByRef As Const` arguments, passing `This` as const,
a public nested Const call and multiple receiver reads.

Quiet controls cover direct and pointer-mediated mutation, receiver escape,
private pointer and string reads, a private Const method, a non-Const receiver
call, a non-Const nested-field call, mutable ByRef arguments, no-receiver and
empty methods, an already-Const method, virtual methods and overrides.

`MEMBER-CONST-QUALIFICATION01.json` records:

- identical ordered findings for Win64, Win32 and Linux text models
- Win64 jobs 1 and 4 parity
- line-local suppression and forced-unsuppressed behavior
- zero source-only findings
- atomic refusal when `procedure-typing-inputs` is unavailable
- one private catalogue occurrence
- a native runtime ending in `MEMBER_CONST_RUNTIME_PASS`

The runtime compiles all accepted FreeBASIC patterns with `Const` on both the
prototype and definition, then checks their results. Five authored FreeBASIC
files pass the installed strict nonsemantic linter with zero errors, warnings
and informational findings.

## Upstream pin

`UPSTREAM-CLANG-TIDY.json` pins LLVM revision
`57d73b3256ef7ac7fd74ce7b653e136670da97eb` and SHA-256 values for the checker,
header, test and documentation. The original sources are retained in the
private packet. The adaptation keeps clang-tidy's logical-constness boundary,
public-interface treatment, existing-public-Const call requirement and
staged rerun behavior, while replacing Clang matchers and fix-its with exact
FreeBASIC compiler contracts and diagnostic-only advice.

## Integration inputs

Private work directory: `build/member-const-work`

Product module:

- `fb_linter_member_const.bi`
- SHA-256 `5EEDB89CBB8DC86218FEDE35E3156CEA30C576B4E316157F8A997F69D28BED14`

Private candidate:

- `fb_linter_member_const_candidate.exe`
- SHA-256 `68F3B3D15F0BD12C5A8891055C3C02E25E0F1DAF36A470E30CB6F15C8BF0D0C1`

Primary qualification receipt:

- `MEMBER-CONST-QUALIFICATION01.json`
- SHA-256 `B7AC1B690BB72E7455C2A77D14671A62386DC7C1D00939860F89B638B1723CF3`

Installed source-lint receipt:

- `INSTALLED-SOURCE-LINT01.json`
- SHA-256 `70272253B2D26CA65EAEFB4FF845D7F2F9F03BC56F9380BAD09792F4FF50752B`

Upstream pin:

- `UPSTREAM-CLANG-TIDY.json`
- SHA-256 `E07301BBBDC1524B9448520A6E2EC1981FBC84082F188F9698FAB7BD1AD65697`

Retained real Win64 model and diagnostics:

- `member-const-boundaries-win64.fbcsem` SHA-256
  `25D9410757B9FCA4F986CBF4D13ECC78B59980FC95F6B21AAB0BD95782E8416A`
- `member-const-boundaries-win64.fbcdia` SHA-256
  `F9821F7DDBA71AF78F33DC4C0581916032DB5A921E9AD2D0B7DBFFB25A2F34BE`

Win32 and Linux model hashes are in the primary receipt. The private shell,
catalogue, semantic reader and contracts are qualification copies only.

## Shared-input proof

These shared hashes remained unchanged:

- `src/fb_linter.bas`: `85F152F7BF640B8C8A6C06C3F42F441D494BBF87BA7C60FA156FB8080B6E5998`
- `src/fb_linter_rule_catalog.bi`: `3B893003C1FA80D045DA24F37A3DB9CDCB4F65823775568AEB8EE1453452F514`
- `src/fb_linter_semantic.bi`: `7D33F31A8B4479F2D6B900E03546171178DC027B87B080742F9F0BCFD0836305`
- `src/fb_linter_semantic_contracts.bi`: `793CA6F706241D50121C99766CB7FF3783F2FEBF5E0A434C3C8A8AEE187E04C7`
- installed `fb_linter.exe`: `BD09C9B7A6994F983211732F4BFD82133633F7CC89AA8DD6B6BE29083FD6ABD0`
- semantic compiler: `B73CDB58991A9F42F3A8AC3DB0A7A4E9E74A42913DCBFADA5AB9CE8F89C6D2E8`

Schema 27 already supplies every required semantic fact. No compiler or reader
extension is justified by this packet.

## Integration instructions and remaining boundary

Dedicated integration should:

1. copy `fb_linter_member_const.bi` into `src`
2. include it immediately after `fb_linter_receiver_policy.bi`
3. dispatch `RunMemberConstChecks` immediately after `RunReceiverPolicyChecks`
4. add `FBL-METH-009` to the rule catalogue and rule summary
5. add `FBL-METH-009` beside `FBL-METH-002` at both semantic contract-retention
   gates shown by the private `fb_linter_semantic_contracts.bi`
6. run combined and installed acceptance before promotion

The clang-tidy inventory row should become partial, not implemented. Remaining
coverage includes writable shallow pointee operations that FreeBASIC permits
through a public pointer, const-safe ByVal copies of `This`, const-qualified
ByRef results, API-aware multi-file edit planning, macro-origin definition
sites and automatic fixes. Private aggregate/string/pointer state remains
intentionally quiet under the logical-constness policy.

Dedicated integration owns shared adoption, documentation and inventory edits,
combined qualification, installation, promotion and inventory credit. No
shared adoption or whole-linter claim is made by this packet.

<!-- end of UPSTREAM-MEMBER-CONST-HANDOFF.md -->
