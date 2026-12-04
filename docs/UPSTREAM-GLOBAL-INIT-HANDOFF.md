# FreeBASIC global-initialization rule handoff

Status: integration-ready private packet. No shared linter source, compiler
source, catalogue, inventory, build input, installed image, or prior hard-rule
packet was changed.

Proposed public rule: `FBL-INIT-005`, category `init`, explicit-only warning.

Private qualification alias: `FBL-GLOB-011`, category `udt`. The alias exists
only because the dedicated integration task owns the shared catalogue. It must
not survive integration.

Upstream rule: clang-tidy `cppcoreguidelines-interfaces-global-init` at LLVM
revision `5d85b8770a6d322645b982948a10ba99f79d759d`.

## Upstream behavior and FreeBASIC boundary

The pinned clang-tidy checker reports a non-local variable definition when its
initializer refers to another non-local variable that has not yet been defined
in the same translation unit. It excludes constant initialization, local
storage, macro definitions, and references whose definition is already before
the initializer.

FreeBASIC requires primitive module initializers to be constant expressions,
so the useful analogue is a compiler-selected global UDT constructor. The
private rule reports an original physical declaration only when all of the
following are established by schema 27 facts:

1. The compiler selected an `initializer-constructor` for source-owned storage
   with static duration.
2. A physical source binding owned by that exact declaration statement has the
   compiler access role `read`.
3. The selected binding is mutable source storage owned by a namespace or UDT,
   not a constant, const-qualified object, automatic local, or local static.
4. The referenced canonical symbol has no non-`Extern` definition earlier in
   the same compiler module and source ordinal.
5. The declaration, construction observation, source context, native type,
   statement, binding ownership, access role, and source bytes all validate
   before any finding is published.

The diagnostic is anchored at the opening token of the affected global
declaration. No automatic rewrite is offered because moving initialization or
changing the storage boundary is an architectural decision.

## Deliberately quiet cases

The focused fixture proves that these cases remain quiet:

- a definition earlier in the same compiler module;
- language constants and const-qualified static storage;
- procedure-local static and automatic storage;
- an address-only reference;
- a ByRef argument, because writable aliasing is not a proved read;
- a dependency hidden behind a call without a complete effect summary;
- macro-generated declarations and macro-expanded references;
- compiler-generated scaffolding and unknown aliases.

The rule does not infer dependency edges from names, source spelling, call
names, or possible aliases. It makes no whole-program claim about linker or
module-constructor order.

## Private implementation

The packet is rooted at `build/global-init-work`:

- `fb_linter_global_init_rules.bi`: rule implementation,
  SHA-256 `C7742A3F90D9E9FA6A8BCBC6D4FBC92024276214346D793CBEEF71A5EAC2974F`.
- `fb_linter_global_init_private.bas`: frozen private shell,
  SHA-256 `75AFEC8841F6CD7E106877039D14D88B1AD6F23E6BC2D6C79C59D747D879C8C8`.
- `fb_linter_global_init_candidate.exe`: multithreaded warning-clean candidate,
  SHA-256 `0A7F35B557CF119F4528CB8A0E1B7BC7DE4DBF5D2D654706C85F320DDCAB5733`.
- `GLOBAL-INIT-READY01.json`: packet summary,
  SHA-256 `E5E71E2B0D2E1FD5F824A2DDF3E31528388B7F0A7635710A9B7B3B7F89D9D744`.
- `GLOBAL-INIT-NATIVE01.json`: native qualification,
  SHA-256 `2276B04F3C9A91F840169A7E0B0573000CF788A8001E91DF98A6F3895F149A51`.
- `GLOBAL-INIT-CONTRACTS01.json`: damaged-model contracts,
  SHA-256 `0131D5BC52CD786E5C38B91D278C31E84AD3D3AFC448AD711A163CE1A66BD670`.

The pinned upstream files are:

- `InterfacesGlobalInitCheck.cpp`, SHA-256
  `727C16A8B8ECEBFE268C54D136B2869819111C1EC7880956309B9D6CB475F6C4`;
- `InterfacesGlobalInitCheck.h`, SHA-256
  `15DF68253421CFC85A382F4DF5D90FC7B4BB1E6B4EFBAC429D979D4B600EA595`;
- `interfaces-global-init.cpp`, SHA-256
  `1887E0B3C2E7D93EFB935B2A72381619B9B1271D39A7B66E0B7581536F93322D`.

The complete packet contains 24 files and remains below 20 MiB. The compiler's
temporary C, assembly, and object products were removed after use.

## Focused qualification

`GLOBAL-INIT-NATIVE01.json` records nine passing cases:

- retained Win64 text model;
- jobs 1 and 4 parity;
- retained Win32 text model;
- generated Linux x86-64 text model;
- retained Win64 binary model;
- live Win64 compiler generation;
- an empty accepted module;
- non-writing fix-dry-run behavior;
- explicit selection with semantic analysis disabled.

All semantic target cases report exactly three marked sites: the direct
external read, the nested arithmetic read, and the forward declaration whose
definition occurs later. Every quiet boundary listed above is present in the
same fixture. The installed linter's strict nonsemantic pass over the four
authored FreeBASIC files reports zero errors, zero warnings, and zero info.

`GLOBAL-INIT-CONTRACTS01.json` records thirteen passing refusal cases. Missing
or unavailable capabilities, bad construction closure, omitted observation,
omitted legacy selection, missing or conflicting access role, missing,
malformed or duplicated declaration group, missing native type, dangling
statement, and invalid owner all produce zero findings and a nonzero
operational failure. Publication is atomic.

The candidate was built with:

```text
C:\FreeBASIC\fbc64.exe -mt -w all -exx -i ..\..\src \
  -x fb_linter_global_init_candidate.exe \
  fb_linter_global_init_private.bas
```

## Integration instructions

The dedicated integration task owns these actions:

1. Copy the rule module into `src` and rename its entry point from the private
   `RunStaticConstructionChecks` hook to a distinct global-initialization
   runner. The released `FBL-GLOB-011` implementation must remain intact.
2. Change `GLOBAL_INIT_PRIVATE_RULE_ID` to public `FBL-INIT-005` and change
   selection and reporting category from `udt` to `init`.
3. Add the one include, semantic dispatcher call, compiler-fact predicate,
   catalogue/explanation entry, rules documentation, version update, and the
   one upstream inventory disposition under the integration reservation.
4. Rebuild the combined multithreaded candidate from the integration-owned
   shared inputs. Do not reuse this private executable as the released image.
5. Run these two focused controllers once against the combined candidate, then
   run only the integration task's already-planned combined gate. Do not repeat
   unrelated broad tests on behalf of this packet.

Schema 27 already supplies every required fact. No FBC source, semantic reader,
or schema extension is needed.

## Shared-input stability

The following pins were unchanged before and after qualification:

- `src/fb_linter.bas`: `85F152F7BF640B8C8A6C06C3F42F441D494BBF87BA7C60FA156FB8080B6E5998`;
- `src/fb_linter_rule_catalog.bi`: `3B893003C1FA80D045DA24F37A3DB9CDCB4F65823775568AEB8EE1453452F514`;
- `src/fb_linter_semantic.bi`: `7D33F31A8B4479F2D6B900E03546171178DC027B87B080742F9F0BCFD0836305`;
- `src/fb_linter_semantic_contracts.bi`: `793CA6F706241D50121C99766CB7FF3783F2FEBF5E0A434C3C8A8AEE187E04C7`;
- installed `fb_linter.exe`: `BD09C9B7A6994F983211732F4BFD82133633F7CC89AA8DD6B6BE29083FD6ABD0`;
- B73 `fbc-semantic.exe`: `B73CDB58991A9F42F3A8AC3DB0A7A4E9E74A42913DCBFADA5AB9CE8F89C6D2E8`.

This packet claims no inventory closure, installed-image change, combined-tool
acceptance, or release credit. Those remain with the dedicated integration
task.

<!-- end of UPSTREAM-GLOBAL-INIT-HANDOFF.md -->
