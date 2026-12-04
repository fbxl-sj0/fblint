# Include placement: Ruff PLC0415

Private packet: `C:\fblint\build\include-placement-work`.
Status: focused qualification complete, ready for dedicated integration.
Official inventory remains **586 open**, including this row, until dedicated
integration accepts the combined and installed tool.

## Scope and reference

The retained Ruff checker and fixture are pinned in `reference-pins.json` at
revision `8d122c1fd2b8f16d494ff8a8f8ee6f264bba7ceb`. The original checks native
module versus function/class scope, not indentation or source line ordering.
Its module-level conditionals stay quiet. Its TID253 exception reconciles two
Python runtime-import policies; that rule has no FreeBASIC runtime counterpart.

The FreeBASIC analogue is explicitly selected **FBL-INC-022**. It reviews active
source includes inside procedures and TYPE/UNION containers. Module/namespace
includes remain quiet, including module IF/FOR/SCOPE blocks. Enumeration
containers are not class-like TYPE bodies and do not create this naming or
placement policy boundary; an enum nested in a procedure still inherits the
procedure boundary. Inactive requests are absent. Once-skipped requests and
macro-expanded directives still count. Command-line preincludes are explicitly
compiler-origin, rather than inferred from missing source coordinates.

This is optional dependency-placement advice, not an assertion that includes
have Python import semantics. FreeBASIC invokes its program parser for included
files. A body-looking line in an include is not automatically parsed as a TYPE
field. Moving directives can change declarations, macros and conditional
compilation. There is no automatic relocation or insertion fix.

`--nested-include-allowlist` and the matching INI key accept an exact semicolon
list of requested spellings, empty by default. The qualified required-include
list parser supplies the same bounded input validation: 128 entries, 16384
input bytes, 4096 bytes per entry, no empty entries, controls or duplicates.
Case, separators, dot segments and filename whitespace remain significant.
Windows native UTF8/ANSI aliases reuse the already qualified native path view.
Generated or intentionally nested headers need a deliberate exact allowance or
ordinary narrow suppression. No filename-based exemption is invented.

## Native facts

The producer builds on the frozen qualified counted-include prerequisite,
`include-name-work/fbc-include-requests.exe`, hash `9FD143C7...5A23A94`, itself
based on the installed `.244` producer `4B11C854...77D977`.

In full models, the capability `include-request-scopes` requires one immutable
global-owner K property for every native INC request:

`include-request-scope:<INC identity>`

Its escaped TSV value contains four native identities, in order:

1. Current parser procedure symbol.
2. Current parser block symbol.
3. Current compiler namespace symbol.
4. Current semantic parser-construct identity, or zero when outside a construct.

The first native measurement proved why the fourth identity matters: an include
inside a plain TYPE can still have the surrounding module namespace and module
procedure. Checking namespace alone would silently miss the TYPE boundary.
`fbSemanticModelCurrentCompound()` is a read-only accessor to the existing
observer stack. It adds no parser mutation, storage layout change or new global
state. Header declarations are additive. Two source observation objects changed
after the first measurement; the unchanged semantic-model capability object was
reused. The final producer is `PLACEMENT-COMPILER02.json`; the initial three-ID
producer and earlier consumer builds are not final acceptance evidence.

The consumer follows real block owners and BLK parent identities with bounded
cycle guards. All quiet, allowed and positive requests require the same count,
source, module, origin, physical directive/invocation and scope closure before
any finding is published. Old, reduced, stale or incomplete models refuse
atomically. Compiler preincludes may precede parser initialization, but their
explicit origin must still be present. Macros use the existing verified
invocation anchor, never an invented filename-token range.

## Adoption boundary

This consumer combines the frozen include-name and required-include packets;
it does not replace their ready seals or award duplicate inventory credit.

- `include-placement-policy.patch`: own delta after the required-include packet.
- `include-placement-combined.patch`: combined linter delta from current shared sources.
- `placement-compiler/include-scopes.patch`: own compiler delta after counted includes.
- `placement-compiler/counted-include-scopes-combined.patch`: combined compiler delta
  against the exact frozen `.244` source baseline, not a blind patch to later work.

The dedicated integration owner must port these native observations alongside
later compiler changes, qualify the actual combined source/tool hashes, and
perform installed acceptance before changing the inventory disposition.
Shared compiler, readers, main, catalogue, inventory and installed images were
not modified by this packet. Earlier worker packets remain frozen.

## Qualification and storage

All **61 focused controls pass**: 22 scope/identity/refusal controls, 19 ordinary
CLI/configuration/encoding/suppression/binary/coexistence/lane controls, 13 native
backend comparisons, one actual serial reset, product lint, fixture lint and
four nonmutating adoption-context checks. Both real live roots pass at jobs1/4
with identical ordered findings, two accepted models and zero operational errors.
All 19 product and 17 fixture source files lint with zero errors/warnings/info.
`PLACEMENT-BUILD03.json` alone is the accepted consumer build: silent, exit0,
no timeout and no BASIC-source drift. Every final functional suite used that
image. Earlier prototype builds and failed controller expectations remain
historical, not acceptance credit. The final combined catalogue has 699 unique
IDs; only PLC0415/FBL-INC-022 is this packet's new inventory candidate.

`PLACEMENT-FREEZE01.json` SHA256:
`3BF9E3075DC6218E47ACCAF1F1747CBDA28CD2710EBF7098EBF58C0460550C00`.
`PLACEMENT-READY01.json` pins this handoff, all build inputs and retained evidence
after cleanup. Final identities:

| Artifact | SHA256 |
| --- | --- |
| Consumer | `C6A125B2B889E55A690567B6D0841304FABCAA3168CFA791183B7BDEBED2AA5D` |
| Producer | `DF46C9FF8931BE7B349AD608F75F447E348F896517A65D080A8AB5696368E949` |
| Policy | `ECBBED2472E99AD58C93214E009988CA153A4379004B4135EDF110F833FFADB2` |
| Own consumer patch | `0434DEB756CB3B9656B49E2ABB1271839584991F20A1DA86C8FF3A7B3F665F69` |
| Combined consumer patch | `365A405B61C19F065D9A6E1E1B1631889203E5D753FD7053B1B4CE57400BDE62` |
| Own compiler patch | `000064938131E6696C18F04E63F0CB1DE617F75610CB9059A071F02636C19E5D` |
| Combined compiler patch | `41BD2948262DBF48B40F52FD13B5EA0692081AF6D1D2C83CA45827EE598DCB55` |

Native Win64/Win32/Linux GCC generation is byte-identical to the installed
producer for off/full/bindings/expressions modes. Win64 GAS64 full generation
also matches. One real two-module run resets from one request to zero without
leaked scope observations. Backend comparisons are generation checks,
not native Linux execution or a whole-compiler regression claim. The GCC test
matrix uses the same output path for each baseline/new comparison; GAS64 also
requires that because the emitted filename itself appears in assembly metadata.

No broad regression rerun or installed replacement is authorized by this
handoff. Regenerable owned caches, objects and generated assembly/C are removed
only after the final source/tool freeze. One private consumer and one producer
are retained with sources, compact models and rebuild instructions.

<!-- end of UPSTREAM-INCLUDE-PLACEMENT-HANDOFF.md -->
