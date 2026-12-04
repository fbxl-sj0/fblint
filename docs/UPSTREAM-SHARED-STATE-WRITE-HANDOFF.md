<!-- Project: fb-linter shared-state policy
File: UPSTREAM-SHARED-STATE-WRITE-HANDOFF.md
Purpose: Hand over native module-private shared-storage write analysis.
Responsibilities: Exact inputs, policy boundary, qualification and integration patch.
This file intentionally does NOT install tools or grant inventory credit.
-->

# Shared-state writes, 2026-11-07

All 36 focused checks pass on the final private image. Proposed explicit-only
lint `FBL-DATA-014`, category `data-flow`, provides a native counterpart of
[Pylint W0603](https://pylint.pycqa.org/en/latest/user_guide/messages/warning/global-statement.html)
and [Ruff PLW0603](https://docs.astral.sh/ruff/rules/global-statement/).
The original Ruff implementation and license are retained with exact hashes.
No Python/Ruff executable equivalence or whole-row closure is claimed.

FreeBASIC has no Python global-rebinding statement. The useful native policy
reviews a procedure's compiler-selected writes to module-private shared
storage. A declaration, read-only use, local shadow, static local, parameter
write or module initialization does not establish this dependency. Public,
external, COMMON, exported and linker-aliased ABI declarations are excluded.
The existing module-scope policy supplies the native linkage classification;
the word `public` in T's member-visibility field is not external linkage.

One finding is staged per canonical procedure/global pair, at its first
accepted write. Source assignments, compound assignments, managed strings,
array elements, owned record fields, FOR counters, READ, SWAP and compiler
write/read-write output accesses use original storage or independently bound
native lvalues. Constructors, destructors, property setters and operators are
ordinary source owners for this policy; a read-only getter stays quiet.

Permanent BYREF aliases use their actual initializing assignment, address or
folded OFFSET and canonical target. A plain pointer value does not establish
an address of that pointer's storage. Writing an alias to a global pointer
slot is distinct from writing through the pointer. Reference-to-record field
offsets retain the declared object, while another pointer indirection stops
proof. Dynamic-array reference lifetime, arbitrary address arithmetic and
interprocedural reference returns are not inferred.

Macro roles and surviving native associations use the existing independently
counted macro-access validators. Generated references retain their original
statement owner and physical invocation. Procedure/constant references do not
become variable-write roles. Physical field writes require a native storage
observation; a field symbol alone cannot distinguish local and shared
instances. Missing roles, storage, reference initialization, native field
links, macro counts/links or fresh source fingerprints refuse atomically.

This is an explicit source-assignment/access policy. It does not prove general
pointer or interprocedural effects, opaque execution, external memory APIs,
or descriptor-only REDIM/ERASE changes. Those broader shared-state cases remain
open. It offers no state/API rewrite and changes no default profile behavior.

Private root: `C:\fblint\build\shared-state-write-work`.
Parent NaN packet READY:
`BF176587C7FE2A62CD2B433320AF6C594F5CF3587A83D6533BACCE0BB7576508`.
Final consumer:
`F9ECA848F47EED5B1CC2BEC3C9E8E7282DD0BE9A9FA3D29335AEE058D064C6DF`.
Reused producer:
`5681FD0610303CBED073387C48B686F09E9F312F5ADE9D71F814FEF8A6AE1AAC`.
Build: 128.698 seconds, diagnostics zero, drift zero, source graph 809 and
actual include closure 867. No compiler facts, compiler source, reader grammar
or runtime changes are required by this packet.

Qualification receipts `SHARED-WRITE-*01.json` cover direct4, scope4,
controls11, workflow8, owners1, neighbors2, native1, registry4 and adoption1.
The four direct models agree on six exact sites: Win64 native text and stable
binary, Win32 stable text and Linux native text. Scope includes aliases,
chains, records, pointers, WITH, generated writes, native field output targets,
namespaces and ABI exclusions. Nine independently damaged fact variants and
one stale-source control refuse without partial findings. Automatic export,
workers, config, suppression and no-write fixes pass. Parent NaN findings and
the module-scope policy match exactly.

A same-producer BASIC object is linked by the SDK and actually executed. Seven
native observations distinguish direct/shared-alias updates from a pointee
write whose global pointer slot stays unchanged. Linter advice matches six
marked source sites. Installed strict lint reviewed all 24 private BASIC files:
zero errors and seven inherited help/password-policy advisories. The new rule,
input helper and fixtures have no lint findings.

`shared-write-consumer-adoption.patch` changes exactly ten files and is replayed
against exact bounded preimages with byte-for-byte postimage verification.
Adopt the two focused modules and compose the main/help, dispatcher, contract
retention and extra-fact request hooks after the sealed parent chain. Regenerate
the five registry surfaces from the composed explicit/model policy. Do not
replace current shared main/catalogue/semantic files with inherited private
snapshots. Shared source application, combined acceptance, installation and
official upstream mappings belong to dedicated integration.

The inherited private-producer boundary in
`UPSTREAM-ASSERTION-REPLAY-HANDOFF.md` remains in force. This packet does not
qualify the current live compiler or compose later peer changes. One current
consumer and one small native proof image are retained; the producer, SDK,
libraries and sealed ancestors are reused. No executable archive, compiler
tree copy or unrelated broad test campaign was created.

<!-- end of UPSTREAM-SHARED-STATE-WRITE-HANDOFF.md -->
