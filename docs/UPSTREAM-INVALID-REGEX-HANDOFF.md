# Clippy invalid_regex: FBL-STR-034

The medium worker's private packet is `build/invalid-regex-work`.
`INVALID-REGEX-READY01.json` seals the exact source graph, implementation,
upstream reference, native bridge, candidate and focused acceptance receipts.
Dedicated integration owns adoption, build-system integration, registry
regeneration, official inventory credit, combined acceptance and installation.
This packet does not change shared build inputs or installed images.

The implementation reports a compiler-proved constant pattern rejected by its
selected regex parser. It uses the actual selected C argument values, formal
ABI, literal-pool bytes, native storage offsets, target endianness and code-unit
width. Explicit PCRE2 lengths preserve embedded NULs. Legacy entry points and
PCRE2's zero-terminated sentinel require a complete NUL unit inside proved
storage. Mutable pattern variables never inherit a constant from their initializer.
Findings use the physical call or macro invocation and publish atomically.
The rule is an explicit lint rule, disabled by default, with no automatic rewrite.

The original checker, UI test and expected diagnostics are retained from
rust-clippy revision `aa80f9e2cf8e01661a1b679f65d3831b05b58c16`, together
with its Apache and MIT licences. `upstream-sources.json` pins every URL and
download. Only `invalid_regex` is claimed; the original module also contains
other checks, which are outside this packet.

The implementation accepts twelve unambiguous C aliases: TRE narrow/wide,
PCRE2 POSIX, legacy PCRE compile/compile2 in 8/16/32-bit domains and PCRE2
compile in all three domains. It deliberately refuses the unqualified
`regcomp` alias because that name does not establish its provider. A source
body under a native alias, wrong signature, indirect callback, unknown value,
custom PCRE tables/context or unavailable semantic contract cannot establish
an invalid-pattern finding. TRE non-ASCII patterns require a target locale
contract and remain quiet. Wide TRE validation requires the target's wchar_t
width to match the validator; this Windows validator refuses Linux wide TRE.
PCRE16/32 are fixed-width APIs and do not depend on target wchar_t.

No new FBC fact or reader change is required. The producer is the sealed
while-float coordinate producer, SHA256
`BAFF2EF2264AE6E6B74C63CB426F62ED7BCD5AF429F7720C04EA9BD6677B7CE2`.
The private multithreaded, unoptimized consumer is
`DC789B4E11B197DF4D88A3218D0EFD25617F107D6721617281ECF8AF5EFF0FED`.
It compiled with all warnings enabled and no compiler output.

The 14-path `invalid-regex-adoption.patch`, SHA256
`823C90F1D33131F3A19187F15BD2616E206347873CE95184B3CC35FBF8217190`,
includes two new BASIC modules and three small native bridge sources. Its
other edits register the rule, dispatch it after the existing raw-regex policy
and request existing semantic inputs. Captured preimages and an exact patch
application are qualified. Generated registry deltas are included for review;
integration should regenerate them against the combined graph. The existing
raw-regex implementation changes only by including the new module at its end.

The bridge must be built and linked as part of adoption. `build_backend.py`
records the commands and exact headers/libraries used. It compiles with UCRT64
GCC, C11, `-O2 -Wall -Wextra -Werror`, then archives the two objects into
`native/libfblint_regex_validate.a`. The BASIC consumer links that archive plus
`pcre`, `pcre16`, `pcre32`, `pcre2-8`, `pcre2-16`, `pcre2-32`, `pcre2-posix`
and `tre`. The qualified toolchain is
`C:/freebasic-js/toolchain/ucrt64`; the SDK BASIC compiler is
`C:/FreeBASIC/fbc64.exe`. The bridge uses the matching native C headers,
including the current PCRE2 POSIX context layout, rather than the older SDK
BASIC regex bindings. The SDK GCC DLL-link failure was bypassed with the
already installed UCRT64 compiler; no SDK repair was made.

This candidate imports the eight corresponding regex DLLs from that UCRT64
toolchain. `support.py` prepends its `bin` directory during acceptance. Product
integration must supply these dependencies or select a qualified static-link
build; copying this EXE alone is not an installation. PCRE2 8/16/32 versions
are all `10.49 2026-09-28`. Validation describes these pinned native parsers;
parity with a differently versioned target library is not independently proved.
The test-only `regex-driver.dll` is not a product dependency. No regex library
is rebuilt and no pattern is matched or executed.

The result ABI is 272 bytes with a 256-byte terminated message and a 64-bit
code-unit offset. Both C static assertions and an actual BASIC-to-C runtime
probe verify it. Engine handles are released by the matching engine/width.
The bounded bridge refuses more than 65536 pattern units or more than 128
raw opening parentheses; these are resource limits, not syntax errors.
Unknown flags and unchecked UTF compilation are refused. Allocation failure
is operational failure, never an invalid-pattern finding. The PCRE allocation
failure probe restores the allocator hook in its isolated process.

All 80 focused controls pass: 42 native-engine checks, six target/API checks,
four source-form/body controls, ten public CLI/protocol controls, eleven damaged
or stale contract controls, five ownership/neighbor checks and two resource/ABI
runtime probes. The API fixtures contain seventeen marked failures for both
Win64 and Win32; Linux reports sixteen because wide TRE is refused. Six more
constant-expression, pointer-offset and macro sites agree on Win64 and Linux.
Includes and #Line map to physical files. Binary transport, jobs 1/4,
suppression and non-writing fix mode pass. The adjacent FBL-STR-033 matches
installed output exactly on its positive and quiet canonical fixtures. Seven
new BASIC implementation/fixture inputs lint at 0 errors, 0 warnings, 0 info.
Four adoption checks pass. Shared combined qualification remains integration's
responsibility; no upstream completion or inventory credit is claimed here.

All own build/test processes were terminal before generated C, assembler,
native intermediate objects and damaged-model copies were removed. The
storage receipt records exact removed sizes. The packet keeps one consumer,
the small native archive and test driver, authored sources, healthy semantic
models and qualification receipts. It reuses the sealed producer in place.

<!-- end of UPSTREAM-INVALID-REGEX-HANDOFF.md -->
