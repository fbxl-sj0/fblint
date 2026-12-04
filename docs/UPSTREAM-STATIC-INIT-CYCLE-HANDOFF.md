# FreeBASIC static-initialization-cycle rule handoff

Status: integration-ready private packet. No shared linter source, compiler
source, catalogue, inventory, build input, installed image, or released
hard-rule packet was changed.

Proposed public rule: `FBL-INIT-006`, category `init`, explicit-only warning.

Private qualification alias: `FBL-INIT-002`. The alias temporarily replaces
the object-initialization dispatcher only inside the private shell because the
dedicated integration task owns the shared catalogue and dispatcher. It must
not survive integration.

Upstream rule: clang-tidy `misc-static-initialization-cycle` at LLVM revision
`5d85b8770a6d322645b982948a10ba99f79d759d`.

## Upstream behavior and FreeBASIC boundary

The pinned clang-tidy checker constructs a graph containing static variables
and global or static functions. Variable initializers and function bodies add
edges for static-variable reads and direct calls with definitions. Strongly
connected components containing at least one variable are initialization
cycles; recursive functions without a static variable are not reported.

The FreeBASIC implementation retains that useful graph model without importing
C++ initialization or undefined-behavior assumptions. A runtime probe proves
that a local UDT `Static` is initialized on first procedure entry and can
re-enter the containing procedure before its constructor completes. The graph
therefore models module storage and local `Static` storage separately and adds
the local initializer's dependencies to its containing procedure traversal.

An edge is accepted only from compiler-owned facts:

1. Static variable nodes come from validated `initializer-constructor`
   observations retained by the released global-initialization provider.
2. Variable references require an exact physical binding, statement owner,
   canonical static-duration symbol, and compiler access role `read`.
3. `SizeOf` and other unevaluated references are excluded using compiler-marked
   unevaluated expression intervals, not source-token recognition.
4. Procedure nodes require a source Function or Sub with a complete body and no
   compiler-marked opaque code. Module procedures and static UDT methods are
   supported.
5. Call edges require a selected direct target with a complete accepted body
   and either an original physical expression or physical source-call binding.
   The latter is required for FreeBASIC Subs, which have no result expression.
6. Macro expansions without an original physical declaration or call site do
   not add reportable graph edges.

The implementation uses two bounded iterative depth-first passes over forward
and reverse edges. It does not use host recursion and does not allocate from
sparse semantic IDs without checking the compiler model bounds. One original
physical variable declaration is reported per cyclic strongly connected
component. No automatic reorder or storage rewrite is offered.

## Deliberately quiet cases

The focused fixture proves these cases remain quiet:

- acyclic initialization chains;
- recursion containing only Functions or Subs and no static variable in the
  strongly connected component;
- `SizeOf` self-references and other unevaluated operands;
- address-only and ByRef uses;
- macro-generated declarations and references;
- direct calls without a complete source body;
- indirect or ambiguous targets, unknown aliases, and runtime helpers;
- const-qualified storage and generated scaffolding.

An incomplete call effect is not guessed from its name. A missing required
fact in an otherwise selected source edge fails analysis before publication.

## Private implementation

The packet is rooted at `build/static-init-cycle-work`:

- `fb_linter_static_init_cycle_rules.bi`: rule implementation,
  SHA-256 `F822E351057EE7A0AAC3DA796BD490F2ACF801B791253A334E2758FA54CAA8B4`.
- `fb_linter_static_init_cycle_private.bas`: frozen private shell,
  SHA-256 `A81FD6712DDCDF3E6BD5C4EF176C04C046D54E5D196A75AD94B8FED8E4DD364A`.
- `fb_linter_static_init_cycle_candidate.exe`: multithreaded warning-clean
  candidate,
  SHA-256 `EBC132FD7B8E2BB8389126B05BC9C3C112F603F562E1322E65ED7F53FB1F9100`.
- `STATIC-INIT-CYCLE-READY01.json`: packet summary,
  SHA-256 `D07616972FAFD22FB5D517864D195EE743E48AAC50997D4A2B723A87876AB334`.
- `STATIC-INIT-CYCLE-NATIVE01.json`: native qualification,
  SHA-256 `BC99782F78A2ABAD9D5C6723898E3DBDD47C3DFB105FBF232ECCEED478C3483E`.
- `STATIC-INIT-CYCLE-CONTRACTS01.json`: damaged-model contracts,
  SHA-256 `EEE32581D7F4D17CAC771F7E19E13318EF3F230E88F0CA955EE229DCD3BA90F3`.

The pinned upstream files are:

- `StaticInitializationCycleCheck.cpp`, SHA-256
  `3A9C773CC4FA505CA730DDDD82CEF39F8FF078B07AC30689464CD00C6C4AA5C8`;
- `StaticInitializationCycleCheck.h`, SHA-256
  `1ABB95F8CACA07DA09B1D8802ECACB9488A77D745EE0A9047116A886E2AC0D35`;
- `static-initialization-cycle.cpp`, SHA-256
  `7BF3EE3C1D69D625300667538F2FFEA3F3696CDD08BF4A8E68DE376BDB33E55C`.

The complete packet contains 27 files and 20,179,595 bytes, below 20 MiB.
Temporary compiler C, assembly, and object products were removed after use.

## Focused qualification

`STATIC-INIT-CYCLE-NATIVE01.json` records eleven passing cases:

- retained Win64 text model;
- jobs 1 and 4 parity;
- retained Win32 text model;
- generated Linux x86-64 text model;
- retained Win64 binary model;
- live Win64 compiler generation;
- an empty accepted module;
- non-writing fix-dry-run behavior;
- explicit selection with semantic analysis disabled;
- O0 and O3 first-entry runtime probes.

Every semantic target case reports exactly seven marked components: a direct
Function-mediated cycle, a longer Function chain, a direct variable cycle, a
self-cycle, a static UDT method cycle, a Function-to-Sub cycle, and a local
`Static` first-entry cycle. The runtime probes both print `BEFORE`, then
`REENTERED`, `CONSTRUCTOR 7`, `BODY`, and `AFTER` in that order, independently
confirming the local initialization model. The installed linter's strict
nonsemantic pass over all five authored FreeBASIC files reports zero errors,
zero warnings, and zero info.

`STATIC-INIT-CYCLE-CONTRACTS01.json` records sixteen passing refusal cases.
Unavailable call, macro, unevaluated, AST, or construction capabilities;
missing or conflicting access roles; missing binding ownership; damaged
unevaluated markers/ranges; missing or conflicting Sub call bindings; missing
native types; and damaged construction observations all produce zero findings
and a nonzero operational failure. SCC publication is atomic.

The candidate was built with:

```text
C:\FreeBASIC\fbc64.exe -mt -w all -exx -i ..\..\src \
  -x fb_linter_static_init_cycle_candidate.exe \
  fb_linter_static_init_cycle_private.bas
```

## Integration instructions

The dedicated integration task owns these actions:

1. Integrate `FBL-INIT-005` first, retaining its observation type and
   `GlobalInitReadObservations`/`GlobalInitSymbol` helpers. This module consumes
   those validated facts and must follow that include in the combined source.
2. Copy the cycle rule into `src`, rename `RunObjectInitializationChecks` to a
   distinct static-cycle runner, and preserve the released `FBL-INIT-002`
   object-initialization hook.
3. Change `STATIC_INIT_CYCLE_PRIVATE_RULE_ID` from the private alias to public
   `FBL-INIT-006`.
4. Add the one include, semantic dispatcher call, compiler-fact predicate,
   catalogue/explanation entry, rules documentation, version update, and one
   upstream inventory disposition under the integration reservation.
5. Rebuild the combined multithreaded candidate. Run these two focused
   controllers once against that image, then only the integration task's
   already-planned combined gate. Do not repeat unrelated broad tests for this
   packet.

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

<!-- end of UPSTREAM-STATIC-INIT-CYCLE-HANDOFF.md -->
