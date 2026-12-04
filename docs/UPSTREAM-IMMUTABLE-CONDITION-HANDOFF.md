# Immutable loop conditions: integration handoff

Clippy while_immutable_condition is implemented privately through existing
FBL-LOOP-017. The old bare-Boolean/single-reference restriction misses all 13
authored probe sites. The replacement finds those and nine loop-form sites on
Win64, Win32 and Linux. It proves stability of original condition inputs rather
than counting their other references. The official inventory remains partial
pending dedicated combined acceptance. This packet claims no installed
behavior, inventory credit or global completion.

Apply build/immutable-condition-work/immutable-condition-adoption.patch
(914DEC0253BEFF306AA3D6D22B4FC4E6AF83BE0BA1DB3E6EAA35741E2AF7E501)
above the sealed while-float-completion-work/WHILE-FLOAT-READY01.json
prerequisite (879EDB76266A7B60F569FA8309AF6086020D9023AE40AEFFA99FCA718D563404).
That prerequisite owns its enum compiler/native-reader dependency and the
proved-prefix compiler location change. This packet adds no further compiler
or reader change. Keep the current full reader files: this frozen graph
preserves the already-present numeric-conversion reader while applying the
bounded floating comment-location prerequisite.

The own patch changes fb_linter_loop_condition_rules.bi and
fb_linter_infinite_loop.bi and adds fb_linter_immutable_conditions.bi. The
loop-condition entry point delegates FBL-LOOP-017 to the new module. An explicit
optional policy reuses the existing infinite-loop block and storage-effect
index. The default FBL-LOOP-025 mode retains its exit and no-return exclusions.
No duplicate whole-program effect engine or new dispatch/catalogue entry is
introduced. Integration owns catalogue wording, registry regeneration and
cache/source version handling.

The original checker, registration, UI fixture and expected diagnostics are
retained with both licences at Clippy revision
aa80f9e2cf8e01661a1b679f65d3831b05b58c16; upstream-sources.json pins exact URLs
and hashes. Its advisory permits loops with break/return paths. This rule
likewise permits accepted Exit, Return and resolved Goto paths: an unchanged
predicate alone does not prove nontermination. Pure constant conditions stay
with other policies. There is no automatic rewrite or increment inference.

Original operands and parser predecessors retain group, cast, builtin
unary/binary and IIf inputs. Calls and overloaded operations refuse the proof.
Explicit dereferences and address expressions are not ordinary scalar reads.
Compiler literal storage uses FBC's LITERAL attribute, never its generated name.
Scalars include Boolean, integer, enum, floating and pointer values and builtin
string comparisons. Pointer values do not establish stability of pointed-to
memory. Local and ByVal dependencies must belong to the same procedure,
following accepted nested-scope ownership.

Selected member/index trees add the actual record/array storage and index
variables. Fixed arrays and record fields use whole-container dependencies:
any accepted write to that container invalidates the candidate. Compiler
descriptor relations identify array-address bookkeeping and connect descriptor
aliases to their underlying array. User publication remains an escape. Native
addresses introduced inside a fully proved pure condition implement builtin
reads and do not become invented source escapes.

Source access roles and lowered assignment/address nodes cover direct,
compound, nested, macro and field writes and writable aliases. Ordinary reads,
ByVal calls and exact selected ByRef Const inputs remain permitted. A lowered
ARG passes a pointer by value even for source ByRef Const; the selected formal
G contract, owner and const qualification own its language-level mode.
Runtime arrays, source ByRef parameters, shared/static inputs, escaped storage,
indirect loads, unclassified calls and opaque code remain refusal boundaries.
Other procedure-wide alias escapes conservatively disqualify a candidate
because FreeBASIC has no Rust borrow-lifetime guarantee. Missing required facts,
coverage, work budget or mapped report sites abort before publication.

Physical reports use accepted LOC/SRC/FILE ownership and bounded outward macro
origins. Full header macros, condition macros, continuations, colon forms,
pre/post While/Until, nested scopes, includes and physical #Line attribution
are covered. The rule remains explicitly selected lint.

Qualified consumer:
A900A2D8B761BFDFD48E2F20CD4D921E0A4B2BD8541796035E422EBC34239CF1.
Reused prerequisite producer:
BAFF2EF2264AE6E6B74C63CB426F62ED7BCD5AF429F7720C04EA9BD6677B7CE2.
The private graph freezes 649 shared inputs; the floating prerequisite and new
immutable helper bring it to 651. No shared compiler/consumer source, main,
catalogue, dispatch, inventory or installed image was modified.

All 32 focused controls and six adoption checks pass: six exact target cases,
ten CLI/transport cases, eleven unavailable/damaged/stale-model refusals,
three neighbor comparisons and two combined-selection checks. The 22 authored
sites agree across all targets. Live/text/binary transport, jobs 1/4, analyzer
ownership, disabled semantics, suppression and non-writing fix are covered.
FBL-LOOP-025 preserves all seven neighbor findings; FBL-LOOP-016 preserves all
18 selected floating findings and messages. Both policies compose correctly
with the new advisory. All five affected FreeBASIC inputs lint at zero errors,
warnings and info. The baseline and exact build inputs are separately pinned.
No unrelated broad suite or execution of unbounded fixtures was performed.

Captured preimage checks/application, bounded composition over current shared
sources and unchanged before/after registry generation all pass. One private
consumer image is retained and the producer is reused in place. Private
regenerable C/ASM and damaged-model copies are removed after qualification.
IMMUTABLE-CONDITION-READY01.json pins the packet and receipts. Dedicated
integration owns adoption/rebase, combined build/install acceptance and the
official inventory rationale. The medium reservation is released. Preserve
every peer reservation and earlier sealed READY packet.

<!-- end of UPSTREAM-IMMUTABLE-CONDITION-HANDOFF.md -->
