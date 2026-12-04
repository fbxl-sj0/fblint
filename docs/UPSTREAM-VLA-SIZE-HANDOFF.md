# Clang Static Analyzer VLA-size handoff

Date: 2026-10-16

Status: integration-ready private packet. No shared source, compiler source,
catalogue, generated artifact, installed image, or inventory row was changed.

## Rule mapping

- Upstream: `clang-analyzer-core.VLASize`
- Proposed FreeBASIC rule: explicit-only warning `FBL-ARR-014`
- Category: `arrays`
- Public entry point: `RunSemanticVlaSizeChecks`
- Private qualification alias: `FBL-DATA-006` through the frozen overwritten-
  value hook only. The alias is not part of the proposed integration.

LLVM's checker rejects undefined, zero, negative, and overflowing C VLA element
counts. A direct spelling port would be wrong for FreeBASIC because `ReDim`
uses an inclusive lower and upper bound. Negative bounds such as `-10 To -1`
are valid. FreeBASIC's runtime rejects a dimension only when its lower bound is
greater than its upper bound, and its native allocation arithmetic can overflow
when dimension counts and the element size are multiplied.

The proposed rule therefore reports an executed compiler-selected `ReDim` or
`ReDim Preserve` only when exact native facts prove either:

1. a lower bound is greater than its corresponding upper bound, or
2. the inclusive dimension counts multiplied by the element size exceed the
   target `size_t` width.

Unknown values are quiet. The warning offers review guidance and no automatic
rewrite.

## Upstream evidence

The original source and test are frozen under
`build/vla-size-work/upstream-llvm-5d85b8770a6d` at LLVM revision
`5d85b8770a6d322645b982948a10ba99f79d759d`.

- `VLASizeChecker.cpp`: `C9FF5FEA22F8C05124D88234E3A3D67F5067F2C10A6A3CA19C89173A29DD833B`
- `vla.c`: `C5565AF871D8E7F04FFA10FBF65E895B29C7F3EE083BA2D6400D5528E8905792`
- `REVISION.txt`: `29AA5E029DEF3B3314726FDB739EBE7F03F3B42E1537C765EFF13844156CC88C`

## Implementation boundary

`fb_linter_vla_size_rules.bi` is the new rule module. It uses the reusable
native integral-flow provider frozen with the packet:

- rule module: `5F39CC87F5F474A37DEC38E64F7E3FF778E7D7FB3F7506F7C67C0D2D7D300D37`
- integral arithmetic: `D4F01D5EA916130D06367323B8BD82B4718CA9CBA6E72455266AE1097DD83163`
- integral value flow: `BFB7DF8635848B1E3C2C3BB1252E03F794A51E7E82A3272F4C4D776C37A4BA84`
- private shell: `9EE7AF4BE963F312844AB667175BEA0A9DD7A9CEE31FC2428EFF41757ADEBC84`
- candidate executable: `299CD6FAA16905C93950FF16E5F9D4CDE411DCFCE22E96070883523A527B4BA4`

The two integral-flow files are byte-identical to the provider developed under
`build/write-exec-work`. Integration should adopt one shared copy, not duplicate
the provider. Its include guards make qualification safe when another packet
already supplies it.

The rule requires exact compiler-selected runtime calls to the four FreeBASIC
array allocation entry points, their six-formal cdecl contracts, complete
reverse native argument chains, selected target width, bound and element-size
integer types, and a complete per-procedure control-flow graph. Local scalar
values are propagated through assignments, arithmetic, joins, and unrelated
calls only while storage identity and alias facts make that safe. Address
escapes, ByRef writes, unknown calls, opaque flow, incomplete joins, and
unproved expressions erase values.

All size arithmetic uses unsigned words and `IntegralBound`; it never performs
host signed overflow. Full-width signed ranges, including the mathematical
`2^64` element count, are detected before addition or multiplication.

## Deliberate exclusions

The rule stays quiet for:

- valid negative ranges and one-element `0 To 0` ranges;
- unknown, possibly invalid, or path-dependent bounds;
- bounds modified through ByRef or address-visible storage;
- unreachable calls;
- phases containing unsupported `On Error`, `Resume`, or `Gosub` flow;
- macro-generated statements whose compiler record has no accepted parsed
  physical statement boundary;
- non-runtime procedures with similar names or aliases;
- malformed, missing, or inconsistent runtime and control-flow contracts.

It does not predict allocation exhaustion, diagnose taint, assume constructor
success, or infer a safe replacement bound.

## Qualification evidence

The final private candidate was compiled with `fbc64 -mt -w all -exx` and no
compiler warning. The main fixture and its retained Win64 and Win32 models are:

- source: `0227939418ECE3AC8CA1B4BF925A2F100C69FD239516CFD656FCBD8D24D11483`
- Win64 model: `4ADD6C806D6140BCDD46D8633B8A830B2640A9204FDC7C8BB214A35B40FA9E7E`
- Win32 model: `94E61867B218702431FBAAF2FCFEDAEDD47F48430E9D3A17DE58619A4CD77926`

`VLA-SIZE-NATIVE02.json`
(`C9448B15EA313E22570B1C6B6D5D983A971D66E87314B4C4BEB078711EB74BB8`)
passes nine cases. Ten exact sites agree across retained Win64 and Win32 text,
generated Linux text, generated Win64 binary, jobs 1 and 4, and live Win64
generation. The macro boundary and empty live module remain quiet. `--fix`
leaves the source byte-identical.

`VLA-SIZE-CONTRACTS02.json`
(`051F58656BF68482B76702AB7A12A85C78489CB50389C52FD6804178F231733C`)
passes twelve cases: one healthy round trip plus unavailable or missing
capabilities, missing or invalid argument count, missing default state, invalid
argument mode, missing phase membership, a dangling argument parent, invalid
runtime vararg mode, missing control block, and truncation. Every damaged model
produces zero findings and a nonzero operational failure.

The O0 and O3 runtime witnesses both exit zero and print
`VLA_SIZE_RUNTIME_PASS`. They prove that `-10 To -1` is accepted while
`0 To -1` raises runtime error 1.

- runtime source: `86CC1C072DFC1A4283BE7C79692A6B49ADF2C1F91E1080461E7F127A01769580`
- O0 executable: `FE74DE3AE235D1CDDF6FF93B5A12BDD488CAE0B30411D8DBA8615999C783D0CF`
- O3 executable: `E631C21F68A6367F717456668CBB164A31CC247E0BC84F0B980D5C09DB0FBDA4`

Strict nonsemantic lint of the seven authored FreeBASIC files reports zero
errors, warnings, and informational findings. The packet occupies 18,523,409
bytes across 26 files, including the 15.4 MB private candidate and 2.8 MB of
retained semantic evidence. No compiler build or extension was required; B73
already supplies every fact.

## Integration steps

The dedicated integration task owns these shared changes and acceptance:

1. Copy `fb_linter_vla_size_rules.bi` unchanged to `src`.
2. Adopt one shared copy of `fb_linter_integral_arithmetic.bi` and
   `fb_linter_integral_value_flow.bi` if those provider files have not already
   arrived through the write-execute packet. Verify the hashes above.
3. Include the rule module from `fb_linter.bas` and dispatch
   `RunSemanticVlaSizeChecks` with the other context rules.
4. Add explicit-only warning `FBL-ARR-014` to the catalogue and CLI
   description with category `arrays` and no fix kind.
5. Add `FBL-ARR-014` to the semantic-context and semantic-contract enable
   predicates so explicitly selecting it requests and validates compiler facts.
6. Rebuild generated catalogue/version artifacts, then run the two focused
   controllers against the combined candidate.
7. Run combined and installed acceptance before changing the inventory row
   from `deferred` to the accurate mapped or partial disposition.

No installed closure or inventory credit is claimed by this packet.

<!-- end of UPSTREAM-VLA-SIZE-HANDOFF.md -->
