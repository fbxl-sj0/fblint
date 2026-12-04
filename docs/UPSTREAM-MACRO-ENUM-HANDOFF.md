# Integral macro groups: private integration handoff

Owner: `01a11122-c112-7b00-9ebe-3a57f9e92562`. Packet:
`C:\fblint\build\macro-enum-work`, above realloc READY `6E8B87D5`.
New explicit-only rule: `FBL-PP-008`, category `preproc`.
Consumer: `4D833CF210A4004EE422E3BA2F294011853D1451B3D5C690B53281FF0D1ACE71`.
Producer: `2550F1B15C95EB97573948771A9691F9691F6B6FEEAE7CCA3B9E5970144FB3A4`.
The final exact pin set is `MACRO-ENUM-READY01.json`.

## Behavior and upstream reference

The rule implements the useful FreeBASIC counterpart of clang-tidy
`modernize-macro-to-enum` and its `cppcoreguidelines-macro-to-enum` alias.
The original checker, integral-literal matcher, test and LLVM license are pinned
at revision `355c2aba516ab857960d40b123886e5fc9ed7be5` in `upstream/PIN01.json`.
Reference: [modernize-macro-to-enum](https://clang.llvm.org/extra/clang-tidy/checks/modernize/macro-to-enum.html).

Accepted object-like replacements must consist of native integral literals,
balanced grouping and supported native integral operators. Floating literals,
strings, calls, named operands, function-like definitions and statement forms
are excluded. FreeBASIC `/` and `^` produce floating values and are excluded.
This is a typed token-grammar classification, not evaluation: an unused
replacement such as `(1 \ 0)` can satisfy that grammar. Neither a warning nor
the compiler witness promises that evaluation succeeds or that an Enum has the
same value domain and representation. Advice requests a reviewed Enum or typed
Const and offers no automatic rewrite.

Consecutive candidate definitions form groups; comments may intervene, while
blank lines and nontrivia break groups. A preprocessing use, replacement-name
dependency, identical redefinition, changed definition or undefinition blocks
the affected group. Future-defined dependencies are retained too. Ordinary
source uses do not themselves block advice. A conditional immediately following
the last definition also excludes its preceding group, matching the upstream
policy. The consumer corroborates macro identities against accepted symbols and
excludes existing module declaration names.

Only module-scope definitions qualify. Native declaration spans and include
ancestry exclude definitions inside procedures, records and namespaces, including
definitions in files included from those scopes. Definitions in ordinary
conditionals are excluded. The guarded-header exception requires a native
top-level, selected, undefined-name `#ifndef` with the matching first guard
definition and a whole-file closing directive. Other guard spellings remain
excluded. SDK sources are excluded. UTF-8 BOM and both UTF-16 byte orders retain
their exact physical sites.

Active conditions use compiler-selected expansions, defined queries and native
preprocessor identifier witnesses. Inactive conditions use compiler-owned written
ranges only for exclusions, masking comments and strings under actual lexical
options. Source text supplies neither positive replacement classifications nor
condition truth. An unsupported extended-identifier boundary conservatively
suppresses its module. Any unsupported/truncated replacement also suppresses
its module because it could hide a dependency. Missing or contradictory required
facts refuse the selected analysis atomically. Live sources are checked before
analysis and again before publication, and finite work/site limits precede advice.

## Additive compiler contract

New capability: `macro-integral-replacement-inputs`, available only with full
facts and macro provenance. For every `MD`, exactly one property is emitted:
`K symbol <symbol> macro-integral-input:<MD>`.
Its decoded, tab-separated payload is:

```text
1  complete|unsupported  candidate(0|1)  token-count  literal-count  name-count  [names...]
```

Counts and field arity are canonical. Token count is at most 1024. Names are
native uppercase identifier/keyword spellings, with formal placeholders omitted.
Unsupported payloads have candidate and all counts zero. The module-global
namespace property `macro-integral-count:<module>` closes the MD coverage count.
The old replacement-token witness independently corroborates token counts,
formal closure and literal domains through native primitive types.

The producer reuses the existing original-token lexer observation with expansion
disabled. It adds no evaluation or callback execution. The old replacement
properties and coverage counter are unchanged. Four compiler checks prove
unchanged generated C, diagnostics and old-fact projections on Win64, Win32 and
Linux, plus unchanged Win64 C with observation disabled. A real unique-ID
push/read/pop callback sequence participates in those comparisons.

## Qualification and adoption

All 51 focused checks pass on the exact pair: compiler4, direct4, scope1,
edges6, controls22, workflows8, native1, neighbors3 and adoption2. Four native/
stable-v1 text/binary target cases each report six exact sites. Scope checks
exercise include guards, local includes and inactive conditions. Edge checks
cover lifetimes, future dependencies, no-argument macros, continuations, opaque
replacements and encoded sources. Twenty-one refusal cases plus their baseline
cover unavailable capabilities, malformed/orphaned/contradictory payloads,
missing coverage, the older producer and stale source.

Automatic model demand, jobs, ignore, no-semantic, configuration, honored
suppression and a no-write fix pass. One native program verifies six value/type
observations, including the Win64 unsigned-literal/ULong size counterexample.
The existing macro-parenthesis rule reports the same site on the parent and
current consumers using the additive model. Its reader accepts the new facts.
The new rule is explicit-only, and its explanation is checked.

Strict installed source lint checks 33 BASIC files: errors0,
warnings16. Findings are intentional fixture cases and inherited
main/generated catalogue help or pattern text. The three new rule modules and
compiler postimages have no lint findings. No warnings were suppressed to obtain
this result. Consumer compilation retains runtime checks and streams assembly.
Owned generated consumer/fixture C and object cleanup freed
111816228 bytes; the two small producer objects remain as bounded
link inputs for future packets. No tree copy or executable archive was made.

`macro-enum-consumer-adoption.patch` replays 11 exact source changes
over the sealed realloc parent: three rule modules, registration/explanation,
dispatch, native demand and retention, explicit engine policy and generated
registry inputs. `macro-integral-compiler-adoption.patch` replays three logical
changes: the new capability, replacement observer hook and classifier include.
Both patches pass byte-exact preimage/postimage replay. Registry generator and
all five generated source/document outputs are separately pinned. Integration
should regenerate these outputs after composing peer rules.

The actual producer reuses the sealed shared-array object graph, rebuilding
only semantic-model and semantic-macros. Retained AST/error headers have their
parent identities. The retained PP header independently matches the earlier
bool-literals producer receipt. Compiler postimages for the current-source
adoption patch are separate from private build relocation inputs; the
semantic-macros relocation is not a fourth logical adoption change. Preserve
current peer changes when composing these exact, bounded deltas. This private
producer does not qualify the evolving shared compiler source tree.

Dedicated integration owns shared composition, combined acceptance, official
upstream mappings, versions and installation. Shared application0, combined
acceptance0, installed0 and inventory credit0 are claimed by this packet.
The global rule campaign remains active.

<!-- end of UPSTREAM-MACRO-ENUM-HANDOFF.md -->
