<!--
Project: fb-linter declaration policy
File: UPSTREAM-IDENTIFIER-LENGTH-POLICY-HANDOFF.md
Purpose: Hand off compiler-owned identifier length configuration.
Responsibilities: Semantics, source origins, evidence and exact adoption inputs.
This file intentionally does NOT install tools or award inventory credit.
-->

# Configured identifier lengths, 2026-11-08

Owner: 01a11122-c112-7b00-9ebe-3a57f9e92562.
Private root: C:/fblint/build/identifier-length-policy-work.
Parent: empty String initializer READY D21EA964CA6390DC3B43C480B3953BA571AFD67E725E24EFAECAAAEFC5B2AB4B.

Existing explicit-selection-only FBL-NAME-006 now accepts
`--identifier-length-policy 'kind|minimum[|ignored-POSIX-ERE];...;lines|n'`.
The same quoted string is accepted by config key `identifier-length-policy`
and transported to process workers. Example: `variable|3;parameter|3;loop|2|^[ijk_]$;lines|3`.
Minima are inclusive: minimum3 reports length1/2. Without this policy, existing
min-ident-chars behavior, messages and sites remain unchanged. Whitespace-only
policy restores that legacy behavior. Existing FBL-NAME-006 registration,
engine ownership and default membership do not change. No automatic rename.

Kinds: all, variable, global, local, static, loop, constant, enum-member, field,
enum, type, type-alias, namespace, procedure, function, sub, method, property,
parameter. Exact kind overrides family, then all; locally declared FOR counters
are loop, while an existing counter retains its ordinary declaration kind.
Kinds come from accepted compiler declarations and explicit counter identities.
Original declaration spelling supplies case and length, including implicit and
whole-macro names. Source text does not infer types, bindings, roles or uses.

The per-kind ignored expression is a case-sensitive substring POSIX ERE,
matching the original checker convention; add anchors to require a whole name.
Existing AllowedShortIdentifiers, AllowedNames and AllowedNamePatterns still
apply, including the existing default short names. Clear AllowedShortIdentifiers
with CLI `--allowed-short-identifiers ';'` or config quoted empty string to
obtain only the configured exceptions. Foreign APIs and unchanged inherited
names retain their native exemptions; min-ident-chars-check-overrides opts in.

Optional lines|n counts inclusively from the declaration to the last physical
bound use inside a source-owned routine. Zero disables this exemption. Unused
eligible declarations span one line. Globals never receive the exemption.
Formal aliases and definition body variables use actual parameter identities;
prototype use sets stay separate. Shadowed locals stay separate. Macro uses
use physical invocation/evaluation origins, including #Line0 remapping.
Cross-file uses do not receive a comparable-line exemption. Missing required
formal body identity or use anchors refuse instead of pretending the name is
unused. This is a readability span, not lifetime or liveness analysis.

The provider requires existing variable/type/member/procedure spellings,
formal spans, macro origins, counter identities and binding scopes. Models are
closed by the existing semantic readers. Bound indices, regular-expression
work and publication have explicit budgets; backreferences are refused.
Policy entries are limited to32, minima0..128, regex1024bytes, input32768bytes
and span0..1000000lines. Physical sources are verified twice, findings staged
and publication admitted atomically. Compiler/wire/reader grammar are unchanged.

Consumer: `8B9C3A7A1409F72532206CA0E3213B689105931C0B88F4F20808DC581D6745D5`.
Producer: `C73DA01B95132C88A3E829A4247F768A1270DED2F5A39EF8C13B6794BA269ABF` reused unchanged; required semantic facts already exist.

Qualification: 87 focused checks.

- Three target checks each match25 exact sites on Win64, Win32 and Linux:
  kind precedence, inclusive boundaries, original-case exceptions, formals,
  local/existing loops, namespace/type/field/enum/constant, macros and remapping.
- Fourteen span checks exercise seven thresholds on Win64/Linux, unused names,
  comment/string non-uses, macro references, loops and independent prototypes.
- Thirteen configuration checks cover CLI/config precedence, disable entries,
  whitespace, common allowances and jobs1/2 shared-header deduplication.
  Twelve invalid policies refuse as usage errors.
- Ten unavailable/damaged model controls emit no findings, including a quiet
  declaration, loop role, body-variable identity and physical use anchor.
- Twenty-two workflow checks cover automatic export, workers, ignore/select,
  suppression, stale source, six encodings, binary and GAS64 bundles, implicit
  names in fblite/QB, macros, shadowing and inherited contracts. Fix mode leaves
  bytes unchanged with zero fixes. No-semantic mode emits no inferred advice.
  Native execution prints IDENTIFIER_LENGTH_NATIVE 42.
- Ten same-model predecessor/current checks preserve all legacy NAME006 sites
  and messages with absent/whitespace policy and all18 neighboring DECL031 sites.
- Help/settings checks pass. Adoption replays all three logical changes exactly.
  Strict installed lint covers 24 changed modules/fixtures with
  0 errors, 4 warnings and zero new advice against the predecessor.

The final runtime-checked streamed build takes 113.744s: graph837,
actual includes895, zero diagnostics/drift. Three physical/logical overlays:
src/fb_linter.bas, src/fb_linter_original_names.bi and the new focused
src/fb_linter_identifier_lengths.bi. Registry/engine dispatch/defaults unchanged.
Nine existing archives are reused without copies. One consumer and one small
native image are retained. Cleanup frees 114639805 generated bytes,
with exact-path/hash receipts, and removes this packet's empty E scratch.
Source/models remain C:/fblint; sealed parents and peer E trees remain intact.

Adoption: identifier-length-policy-consumer-adoption.patch, with exact preimages
and after hashes in IDENTIFIER-LENGTH-POLICY-ADOPTION-LINT01.json. Compose against
the current integration source; review conflicts rather than overwrite peers.
Main CLI/config/Options/include/help hooks and original-name routing must travel
with the new helper. Generic config worker transport is exercised, not replaced.

Original clang-tidy checker, tests, documentation and license are retained under
upstream at LLVM e44fff5decc7889bdf6b15bac4ff36563a6dfdbe. Reference:
https://github.com/llvm/llvm-project/blob/e44fff5decc7889bdf6b15bac4ff36563a6dfdbe/clang-tools-extra/clang-tidy/readability/IdentifierLengthCheck.cpp
Additional FreeBASIC kinds share the semantic naming vocabulary. C++ structured
bindings and catch-variable roles have no direct FreeBASIC declaration counterpart
and are not guessed. Regex syntax is POSIX ERE; this is not a C++ AST-equivalence claim.

Shared source application, combined/current-source acceptance, installation and
official inventory credit remain zero and belong to dedicated integration.
No unrelated broad tests ran. The full upstream-rule campaign remains active.

<!-- end of UPSTREAM-IDENTIFIER-LENGTH-POLICY-HANDOFF.md -->
