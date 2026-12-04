# FreeBASIC include-cleaner handoff

Purpose: Hand off a qualified, conservative adaptation of clang-tidy
`misc-include-cleaner` to the dedicated integration owner.

## Scope and ownership

The hard-worker reservation is complete and released. The proposed public rule
is the explicit-only warning `FBL-INC-019`, category `inc`. All implementation,
fixtures, retained semantic models and focused controllers are frozen under
`C:\fblint\build\include-cleaner-work`.

The private executable uses `FBL-INC-011` only as a catalogue/reader alias. It
does not replace the existing include-cycle rule. Integration must assign
`FBL-INC-019`, add a distinct runner, update the generated catalogue and
inventory through the integration workflow, and qualify the combined tool.
No shared linter, catalogue, semantic reader, compiler, installed executable,
version or inventory input was changed by this packet.

## Upstream behavior reviewed

The reviewed LLVM revision is
`5d85b8770a6d322645b982948a10ba99f79d759d`. `REVISION.txt` pins the exact
checker, header and test hashes. The upstream checker gathers explicit symbol
and macro references in the main file, resolves provider headers, reports
unused direct includes, and can report missing direct includes. It exempts
configured, public and system headers and offers no removal fix in the reviewed
test.

FreeBASIC includes are textual program composition, not only declaration
providers. A header can add executable module statements, static storage,
constructors, procedure definitions, macros, conditional state, link inputs,
namespace imports, pragmas and compiler options. Treating a header as unused
from symbol references alone would be unsafe.

## FreeBASIC rule contract

The candidate builds one compiler-owned contribution ledger for every opened
direct include in one `.bas` root.

- A symbol declaration contributes when a binding outside its direct include
  subtree references the same canonical compiler identity.
- A macro contributes when an expansion or preprocessor defined-name probe
  outside its subtree consumes the active compiler definition.
- A direct aggregator contributes when its transitive declaration or macro is
  consumed. This preserves ordinary facade/reexport includes by default.
- Procedure definitions, static-duration storage, selected construction,
  executable top-level statements, library/link inputs and namespace imports
  retain the direct include even when no later reference exists.
- `#undef` and compiler directives without a complete schema-27 effect record
  conservatively retain the containing direct include. The byte scan can only
  suppress advice. It never supplies symbol or macro ownership.
- Active conditional includes, macro-generated include sites, system headers,
  ignored-header matches, repeatable sources and unresolved effects stay quiet.
- An unused warning is published only for an original physical direct include
  with no external declaration/macro use and no retained effect in its complete
  transitive subtree.
- Missing-direct advice is limited to a physical root reference whose exact
  provider is available only through a compiler preinclude/hidden input. A
  normal transitive provider is satisfied by its written direct facade.
- The rule offers no automatic removal or insertion. Both findings require
  human review.

The rule is bounded by direct-include, provider, path, key-byte and work limits.
It verifies every compiler-captured source revision before using locations. It
uses canonical host paths only for system/ignore policy, not to infer symbol
ownership. Unsupported or inconsistent facts fail atomically or retain the
affected include without advice.

## Qualification

`INCLUDE-CLEANER-NATIVE01.json` records 16 passing focused cases:

- retained Win64 text at jobs 1 and 4;
- generated Win32 and Linux text plus Win64 binary models;
- one unused declaration-only header;
- one unused macro-only header;
- one unused unconfigured facade with a transitive prototype;
- exact quiet controls for a used direct declaration, used transitive facade,
  expression macro, conditional-only macro, active conditional include,
  module executable statement, global constructor, `#undef`, pragma, linker
  library, namespace import, static storage and procedure definition;
- one exact missing-direct finding for a compiler preinclude provider;
- a declaration-only `Extern` block remains eligible for the unused warning.

The retained main model produces exactly one warning at
`include_cleaner_probe.bas:8`, the unused declaration-only header. The
preinclude model produces exactly one warning at
`include_cleaner_preinclude.bas:7`.

`INCLUDE-CLEANER-CONTRACTS01.json` records 17 passing damaged-fact cases.
Fifteen unavailable or inconsistent capability, binding, macro, header-policy,
source-parent and include-outcome mutations refuse with zero findings and an
operational error. Two individually uncertain mutations demonstrate safe
retention: a forged executable-statement classification cannot expose the
effect header, and a forged macro lifecycle cannot expose the physical
`#undef` header.

The installed `C:\fblint\fb_linter.exe` linted all 31 authored `.bas` and
`.bi` packet files with `--profile strict --honor-suppressions --no-semantic`.
The result was 0 errors, 0 warnings and 0 information findings.

## Integration instructions

1. Add `FBL-INC-019` as an explicit-only warning in category `inc`. Suggested
   description: `Direct include contributes no used declaration, macro, or
   retained compile/runtime effect; review removal or make the dependency
   explicit.`
2. Rename the private entry point to `RunIncludeCleanerChecks` and call it once
   per accepted root after native include facts are available. Do not replace
   `RunNativeIncludeRuleChecks` or `RunObjectInitializationChecks`.
3. Add `FBL-INC-019` to `SemanticIncludeRulesEnabled()` so dependency capture
   is retained. The implementation reads schema-27 rows directly and does not
   require `SemanticContractRulesEnabled()`.
4. Preserve the existing FBL-INC-018 facade policy. A path explicitly assigned
   a facade role must be retained even when this root does not consume a
   transitive declaration, unless a future separately qualified strict policy
   says otherwise.
5. Keep the warning non-fixing. Do not infer provider ownership from include
   spelling, basenames, source text or search paths.
6. Run the packet controllers unchanged after public-ID conversion, then run
   the dedicated combined-tool gates. Do not credit the inventory from this
   private packet alone.

Schema 27 already carries all facts needed for sound warnings. A future
compiler capability for active pragma/cmdline directives could reduce
conservative quiet cases, but no compiler change is required for this packet.

## Frozen pins

- Candidate: `AFACA248FDDF2A1AEDB0630408FE65577D79722FE33ED855F0323230E148A442`
- Rule module: `E6B3AF4E433D434863B66132A7BDF04FE67CE6543AEC1630746E6458DE3ED823`
- Private shell: `348DA2B9C8312C85361B1DF5A56D070BE4527BCB7D29BFD9D24284CF55600B07`
- Native receipt: `8A8C67823CB789277695DC4B32AC03EBBBF4F405782EA7BBDC2D79F807749295`
- Contract receipt: `497EC0DFEFC296058D551DC10FD1378AE1A248ED08801EFB6F12DF445B8B53B4`
- Retained main model: `90E4F5AC2D636AB895638049447BE525407EFB05D67F59983C2A2DBB3FF8B138`
- Retained directive model: `7D6A89280D09CE35EEBBE1EFD879C30EB8DE1E0DEF01D205E72DF5BC96DA0D04`
- Native compiler: `B73CDB58991A9F42F3A8AC3DB0A7A4E9E74A42913DCBFADA5AB9CE8F89C6D2E8`
- Installed linter: `BD09C9B7A6994F983211732F4BFD82133633F7CC89AA8DD6B6BE29083FD6ABD0`
- Shared main remained `85F152F7BF640B8C8A6C06C3F42F441D494BBF87BA7C60FA156FB8080B6E5998`.
- Shared catalogue remained `3B893003C1FA80D045DA24F37A3DB9CDCB4F65823775568AEB8EE1453452F514`.
- Shared semantic reader remained `7D33F31A8B4479F2D6B900E03546171178DC027B87B080742F9F0BCFD0836305`.
- Shared semantic contracts remained `793CA6F706241D50121C99766CB7FF3783F2FEBF5E0A434C3C8A8AEE187E04C7`.

The frozen packet contains 42 files and 16,835,278 bytes after transient C,
assembly, object and temporary-model cleanup. Dedicated integration owns all
shared edits, combined qualification, installation and inventory credit.

<!-- end of UPSTREAM-INCLUDE-CLEANER-HANDOFF.md -->
