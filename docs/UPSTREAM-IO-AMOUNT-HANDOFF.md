# Discarded transfer amounts: medium-worker handoff

Proposed explicit-only warning `FBL-IO-026`, Clippy `unused_io_amount`.
Owned packet: `C:\fblint\build\unused-io-amount-work`.
Dedicated integration owns shared adoption, combined/installed qualification,
promotion and inventory credit. No shared compiler, reader or installed tool
changes are required. Earlier packets remain frozen.

## Behavior and source references

The exact Clippy checker and UI input/expected output are retained from revision
`3bab72760884584f001c58f05cfe63c27db5158b`. URLs and hashes are recorded in
`upstream-sources.json`. The original checker resolves the selected I/O method
and discarded-result patterns. FreeBASIC has no corresponding Rust trait API;
this adaptation uses native GET and exact external C transfer signatures.
It also follows an assigned private amount until a possible read, definite
overwrite or exit. Merely assigning an output does not prove it was used.

Native GET can return success after reading fewer bytes than requested. The
runtime zero-fills the remainder. Its optional final output reports the actual
amount; checking only GET's error status does not check that amount. Native PUT
has an error contract and no equivalent transferred-count output, so this rule
does not invent one. Arrays, dynamic/fixed strings, wide strings and large
offsets use their actual selected GET variants. Pinned parser, RTL adapter,
runtime and CRT references are listed in `compiler-references.json`.

The C boundary covers `read`, `write`, `_read`, `_write`, `readv`, `writev`,
`recv`, `send`, `recvmsg`, `sendmsg`, `fread` and `fwrite`. Each requires its
body-free C identity and exact target-dependent return/parameter signature.
Pointer formals include the CRT's ByRef As Any spelling. Unrelated aliases,
source bodies, wrong signatures, C++ linkage and indirect calls stay quiet.
The message says amount because fread/fwrite return object counts, rather
than universally bytes. It asks users to check completion or document intended
partial transfers. No automatic rewrite is offered.

## Consumer adoption

Copy only these four product modules:

- `fb_linter_unused_io_amount.bi`: runner, native operations and publication.
- `fb_linter_io_amount_flow.bi`: local access closure and bounded CFG traversal.
- `fb_linter_io_amount_calls.bi`: external signature and call-origin proofs.
- `fb_linter_io_amount_checked.bi`: exact checked-GET islands and definite writes.

Include the runner after `fb_linter_assertions.bi`, run
`FblintRunContextRule(RunUnusedIoAmountChecks, FilePath)`, register the ID in
category `io`, and request complete semantic contracts on explicit selection.
`build_amount_candidate.py` records exact private hooks, including explanation
text and catalogue count adjustment. No arithmetic constant retention hook is
needed. Do not replace shared main, catalogue, dispatcher, contracts or object
initializer with the private build snapshots.

Schema27 producer B73 already exports the required original GET inputs,
independent native observations, selected arguments, calls, bindings, access
roles, locations and native CFG. No new compiler capability is justified.
The pinned producer is `bin/fbc-semantic.exe`, SHA-256
`B73CDB58991A9F42F3A8AC3DB0A7A4E9E74A42913DCBFADA5AB9CE8F89C6D2E8`.

Native GET uses the original file-transfer group, selected runtime identity,
independent N-to-E observation and zero-based formal count ordinal. Discarded
source C calls can have no original E: their N-to-B source-binding observations
and original call-or-assignment statement identify the physical call token.
RETURN and implicit function-result storage remain consumers. Assigned results
follow original source identities through native conversions and assignments.

Only private direct scalar storage is tracked, including ByVal parameters.
ByRef/address escape, global/static/field/indexed output, temporaries and
function-result slots stay unknown. Partial or missing access roles exclude
the affected local. Original source references independently close binding
coverage; derived snapshots are not additional source reads. Names and source
text do not supply semantic input facts. Physical include/remapped origins
are supported; generated operation origins stay quiet.

A possible read along any accepted path keeps the rule quiet. Only a native
direct assignment or a proved GET count reset kills an earlier value. A buffer
write may fail and cannot establish that kill. A containing assignment that
overwrites the same GET output count with the error status loses the count.

Checked GET uses compiler-generated retry/next labels and fb_ErrorThrowAt.
The rule validates the exact LINK/branch/runtime/label island without changing
shared graph edges or confidence. With no local error control, an outside
handler cannot read a nonescaping private count; retry resets it and next
continues after it. Unknown island facts, unsafe argument effects, opaque
phases, ASM or legacy error-control tokens keep that local quiet. Stable token
IDs retain this guard after OPTION NOKEYWORD. The runtime count reset before
handle checks is pinned independently. Other unknown required contracts refuse
the whole rule before publishing any findings.

Scratch is per invocation, preflight-limited to256MiB, with64million work
steps, shared depth128 and at most100,000 findings. Source bytes are verified
before atomic publication. Suppressions are honored and fix mode preserves
source bytes.

## Focused qualification

- `IO-AMOUNT-NATIVE11.json`: ten controls. Sixteen exact independently marked
  sites agree across Win64/Win32/Linux, Win64 text/binary and requested jobs1/4.
  Checked code, include ownership, remapping, live acquisition and empty units
  pass.
- `IO-AMOUNT-EDGES05.json`: sixteen controls. Boundary sites are16 on Windows
  and20 on Linux, including four additional POSIX vector/message transfers.
  Renamed locals, fix preservation, suppression, disabled semantics, FB/FBLite/
  deprecated/QB choices, opaque legacy error flow and actual two-root jobs1/4
  equality pass. SDK and B73-generated checked main objects execute a real
  two-byte short read: native GET succeeds with count2 and a zero-filled tail;
  fread returns2 with no ferror and preserves the preinitialized tail.
- `IO-AMOUNT-CONTRACTS04.json`: twenty-three controls. Healthy wire roundtrip,
  required capability/group/observation/argument/identity/ownership/binding/
  location damage, partial access isolation and reduced-mode refusal pass.
- `IO-AMOUNT-CHECKED02.json`: six checked-wrapper controls. Runtime identity,
  retry label, phase confidence and unknown branch facts preserve conservative
  local behavior. Extensible unknown branch values do not invalidate other
  procedures. The earlier CHECKED01 expected atomic refusal here; that test
  expectation was corrected without a product change.
- `IO-AMOUNT-READY01.json`: final reduction, three retained actual model and
  diagnostic pairs with exact ordered findings, and strict source lint of
  four modules and three fixtures at0/0/0. Total focused controls59.

Private native image SHA-256:
`51257DCE000495EBD56FF0470403255DEE2E3AA6612896AF9F4EEBF9CF1EAFB2`.
Six bounded Python controllers cover build, native, edge/runtime, contract,
checked-wrapper and final handoff work. The READY pin set is the acceptance
boundary. Earlier failed exploratory receipts are not acceptance.

No native Linux/Win32 execution, whole-tree semantic lint, combined tool
qualification, installed acceptance, promotion or inventory closure is claimed.

<!-- end of UPSTREAM-IO-AMOUNT-HANDOFF.md -->
