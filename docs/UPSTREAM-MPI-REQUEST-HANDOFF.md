# MPI request lifecycle handoff

## Scope

This packet implements the FreeBASIC equivalent of Clang Static Analyzer
`clang-analyzer-optin.mpi.MPI-Checker` as proposed explicit-only warning
`FBL-PAIR-008`.

The private implementation is frozen under `build/mpi-request-work`. It does
not change the shared compiler, semantic readers, linter main, catalogue,
inventory, installed executable or combined qualification inputs.

## Upstream baseline

The pinned LLVM revision is
`a8c7d3e5a1b94e48dfcd3bea4d9bf69afe642c99`.

| Upstream input | SHA-256 |
| --- | --- |
| `MPIChecker.cpp` | `923C313ABF63D8166095B4837A900033A14C00645551E0D4A427C1C79470FDC4` |
| `MPIFunctionClassifier.cpp` | `D57A1E7F89657BD21594CD1791079F14A6BE8E8182AFF5F07A50B52FF4188D4C` |
| `MPITypes.h` | `EF36C2F1B835E1C78CAF58AB545431D17360AD671EDEB3B2AD7A4BD0679FFFC4` |
| `mpichecker.cpp` | `2216410423228F88B6104C4CAEBD7AC6E92313BB66FB248FD968E3093F9887A5` |
| `mpicheckernotes.cpp` | `E20D55579501181835AA4FD898D604FC2ABD2BB0987FFAF0356C22F659ACA44F` |

The retained copies use `checker-` and `test-` prefixes because Windows cannot
store the checker and test spellings as distinct case-only file names.

## FreeBASIC policy

The rule recognizes body-free direct C functions only. The exact external
alias, function arity, 32-bit C `int` result, request argument position and
32-bit C `int` request pointee must agree. Other MPI handle representations
are intentionally unconstrained because MPI implementations may define them
differently.

The following lifecycle states are followed through native evaluation order
and compiler control flow:

- a nonblocking operation creates an active request;
- another nonblocking operation on a possibly active request reports double
  use;
- `MPI_Wait` and each proved `MPI_Waitall` element complete a request;
- completion on a path with no prior nonblocking operation reports unmatched
  completion;
- a local request which can leave its procedure active reports its originating
  nonblocking operation;
- a direct assignment or address passed to an unmodelled call invalidates the
  affected state instead of guessing through the mutation.

Fields and constant fixed-array elements retain distinct storage identities.
`MPI_Waitall` requires a constant nonnegative count, a constant starting
subscript, consistent repeated fixed bounds and a matching compiler-exported
element count. It checks only the selected range. Dynamic indices, heap
extents, pointer aliases, indirect calls and wrapper effects remain unknown.
Shared, static, external and parameter storage does not receive a false local
scope-exit warning.

This packet intentionally includes `MPI_Irsend`. The pinned LLVM classifier
adds that identity to its point-to-point set but omits it from the nonblocking
set. Since the MPI routine is nonblocking and writes a request, reproducing
that omission would be incorrect for FreeBASIC users.

No automatic fix is offered.

## Frozen inputs

| Input | SHA-256 |
| --- | --- |
| `fb_linter_mpi_request.bi` | `54512E8DCEA710AD8913764FC68BD8CF70075F22D590E62A60AFF4D797A9645E` |
| `fb_linter_mpi_request_private.bas` | `8275C0205CE28A39876BA3B051C433915E74FA1F691F228D0408E4F451C8199B` |
| `mpi_request_probe.bas` | `2C6988985B23094B1805CC399EFBBFA40D51AB3E9EA2FCA236BEF6292E2050E9` |
| `mpi_request_edges.bas` | `E856C8866520BB0EFBDDC101BAAA875F18C3D9C67B581869E3317D94AEF03E41` |
| `mpi_request_families.bas` | `DB14418E50041E3A9FAD576CB87FC282C56658CE310C42976C8BC4226989FD8A` |
| `qualify_mpi_request.py` | `A81A1540BF5C0F4AE752D38282050FF56FE1C1D98FB4957876CA4BF70A36CB97` |
| `mpi_request_probe.fbcsem` | `A0C5841972AAFCA444742D5A647B3D2A2BFADBA9CC5749AB7243DB5B937017BD` |
| `mpi_request_edges.fbcsem` | `A2345D95AA55351EE7E44B24367A0D9FA320FF22F7856F7B2C33991F332ED5AE` |
| `mpi_request_families.fbcsem` | `25BCCE9EFE75510CDC5B04934E85E363FB369F84FE0C889D106A29CA0C363DF2` |
| `mpi_request_probe.fbcdia` | `C5BBFCFF2F25DBECBC78FADA037F44BC21C45408DCC531AE6BB22289F883A2DA` |
| `mpi_request_edges.fbcdia` | `6A0A09D2F9E8DD2931FE98C2711768EE563B3E5491021A63C8216891517F396E` |
| `mpi_request_families.fbcdia` | `94994FFBEF3ACB19A5909C40AB576ED1759B09DD9F5F5923AD0218E1C0B58C51` |
| `fb_linter_mpi_request_candidate.exe` | `10477047838757A1B7C1F31E2B6247357C275CCF4C1BD27870D9D84C957AA195` |
| `MPI-REQUEST-READY01.json` | `8361F367D956F78B3B1A39A9FA4A73A1A3187E0109AD13F545FDE777E01FF969` |

The compiler is
`C:\Nextcloud\games\FreeBASIC_packages\fbc\bin\fbc-semantic.exe`, SHA-256
`B73CDB58991A9F42F3A8AC3DB0A7A4E9E74A42913DCBFADA5AB9CE8F89C6D2E8`.
No compiler or reader extension is required.

## Focused qualification

`MPI-REQUEST-READY01.json` records 24 successful focused commands:

- eight exact core findings and two exact edge findings on each of Win32,
  Win64 and Linux;
- 22 exact double-use findings covering every supported nonblocking family,
  including `MPI_Irsend`;
- jobs 1 and 4 parity;
- binary and text semantic transport parity;
- explicit-only and no-semantic quiet behavior;
- live suppression and a non-writing fix dry run;
- byte-for-byte reproduction of all three full semantic models;
- five strict, warning-free authored FreeBASIC source checks;
- six damaged structural or control-flow models refused atomically;
- zero operational errors and unchanged shared-input hashes.

The core findings cover scalar double use, unmatched completion, normal and
conditional missing completion, field identity, exact `MPI_Waitall` ranges and
dynamic-index fail-closed behavior. Edge controls keep opaque mutation,
ordinary assignment, repeated completion, shared lifetime, matched subranges
and wrong signatures quiet while retaining branch-sensitive and unmatched
subrange findings.

## Integration recipe

The dedicated integration task owns these shared changes:

1. Copy `fb_linter_mpi_request.bi` into `src` without the private alias macro.
2. Include it after the semantic native-call, memory-size, pointer-flow and
   compiler-control-flow helpers it consumes.
3. Add explicit-only warning `FBL-PAIR-008` in category `pair`, with the three
   messages preserved from `MpiRequestPublish`.
4. Dispatch `RunMpiRequestChecks` through the normal context-rule boundary.
5. Add the catalogue documentation, generated inventory mapping and version
   update in the integration-owned change.
6. Build one combined `-mt` candidate and rerun this packet before combined
   qualification and installed promotion.

The private `FBL-PTR-046` identity exists only to exercise an already catalogued
explicit-only hook. It must not appear in the integrated rule.

The zero-length obsolete candidate and case-collision placeholders in the
private directory are discarded build artifacts, are absent from the receipt,
and consume no payload storage.
