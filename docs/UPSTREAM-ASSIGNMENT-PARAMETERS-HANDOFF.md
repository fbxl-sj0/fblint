# Conditional assignment to scalar parameters: FBL-ASSIGN-015

Private implementation handoff, 2026-11-07. Owner:
`01a11122-c112-7b00-9ebe-3a57f9e92562`.

The existing explicit [conditional-assignment query](UPSTREAM-CONDITIONAL-ASSIGNMENT-HANDOFF.md)
now covers ordinary numeric and pointer body parameters passed ByVal or ByRef.
It reuses `FBL-ASSIGN-015`; no rule ID, default-profile change or automatic
rewrite is added. Shared composition and installed acceptance remain pending.

## Original rule and native behavior

The original Pylint W0160 checker and license are retained under
`build/assignment-parameters-work/upstream`, with commit and file hashes in
`PYLINT-PIN01.json`. Its optional checker recognizes two complete assignment
arms with matching named destinations. This overlaps the existing Ruff SIM108
counterpart, so it does not need a duplicate diagnostic or separate engine.

The audit's old eager-IIf rationale is stale. Native IIf evaluates its condition
and one selected arm. The existing query already relies on this behavior;
this packet extends destination eligibility and independently verifies the
runtime behavior for copied, referenced and aliased formal storage.

The native counterpart remains narrower than Python's dynamic assignment
semantics. Both arms must contain one built-in copy to the same eligible scalar.
The native IIf common type must equal the full destination type. Fields,
arrays, explicit dereferences, local reference aliases, hidden receivers,
function results, managed values, compound assignments and incomplete arms
remain excluded. Existing macro, keyword availability, cleanup, unsafe control
flow, physical-origin and suggested-line-length guards remain in force.

## Semantic binding proof

The compiler already exports the required facts. G field 7 links each source
formal to its actual body variable, including renamed prototype/body names,
overloads and method receivers. ByVal and ByRef parameter-variable attributes
must agree with that formal's passing mode and owner. Missing or contradictory
required relationships refuse before publication.

A source ByRef access is represented as an implicit dereference. Independent
`bound-value-symbol` and named-assignment receipts establish its declared body
variable. This admits the implicit access without admitting `*pointer` stores.
Local reference aliases and hidden receivers are excluded before requiring
the parameter-specific receipt, preserving valid unsupported code. A prototype
initially refused a local alias; the negative fixture exposed that ordering
error and the final query corrects it.

No destination name or branch structure is inferred from source text. The
existing source-byte lookup is retained solely for verified locations and
human-readable advice. No compiler, wire-format or registry change is needed.

## Private artifacts and qualification

Root: `C:\fblint\build\assignment-parameters-work`.

| Artifact | SHA-256 |
| --- | --- |
| Qualified private consumer | `4CB22A35A665DB501C92C09275C8FE56ECB3420A71F5FADD1D3BB177F6B84367` |
| Reused assertion-replay producer | `5681FD0610303CBED073387C48B686F09E9F312F5ADE9D71F814FEF8A6AE1AAC` |
| Parent password-method READY | `56096476EF8E8A125848486C27628B615B69C3EE4BBC7FF0585C29B15DBDB45B` |

The final build passed in 147.690 seconds with zero diagnostics or input drift:
792 source entries and 850 actual includes. Only the query and its explanation
change. One small historical signed-byte input is retained with identical bytes
to reach the parent's exact source cut; it produces no adoption delta. Shared
peer edits and sealed ancestor artifacts remain untouched. The unqualified
prototype build receipt and its refusal trace are retained without archiving
another executable.

All 41 focused checks pass: direct 4, scope 10, controls 14, workflow 9,
actual two-module checks 3 and native runtime 1. Direct cases produce 12 exact
findings each on Win64 text/binary, Win32 and Linux models, 48 in total. They
cover ByVal/ByRef numerics and pointers, null alternatives, self-reads, scalar
method parameters, renamed declarations and overloads, plus meaningful quiet
destination/type/control-flow cases.

Scope covers physical include locations despite `#Line`, three BOM encodings,
FB/FBLite/Deprecated/QB, macro inputs, removed IIf keywords and temporary cleanup.
The QB advice uses the compiler's actual `__IIF` spelling. Thirteen damaged
capability, formal, body-variable, mode, destination, type and keyword variants
refuse with no partial findings, after a passing baseline. Workflow verifies
automatic export, selection, config, suppression, non-writing fixes, unchanged
ordinary-local messages and the preserved narrow-type guard. Actual modules
verify complete reporting and atomic refusal for late capability/binding damage.

The runtime fixture is compiled to an object by the same private producer used
for semantic export. The SDK driver links that object without reparsing BASIC.
Eighty native comparisons pass for values and exact condition/selected-arm call
traces, including aliased ByRef formals and referenced pointer destinations.
The same fixture produces the three intended advice sites. This is native
Windows execution, not runtime qualification on the other exported targets.

Installed strict lint reviews all 23 owned BASIC files: zero errors and five
reviewed advisories. One concerns the deliberate runtime pass marker, one is
the inherited 416-character help line, and three are inherited credential-word
matches on the preceding password-policy include/explanation. No real secret,
debug logging defect or new suppression is introduced.

## Integration and remaining scope

The two-file adoption patch is replayed against exact parent preimages. The
inherited [private-producer compatibility boundary](UPSTREAM-ASSERTION-REPLAY-HANDOFF.md)
remains explicit; this is not current live compiler or installed-pair acceptance.
The W0160 inventory rationale should recognize this real native counterpart
and correct its evaluation claim, while preserving the documented exclusions.
No full upstream-row closure is claimed here.

Dedicated integration owns current-source composition, combined qualification,
installation and official mapping/credit. Shared application, acceptance,
installation and inventory credit remain zero. The full upstream-rule goal
remains active.

<!-- end of UPSTREAM-ASSIGNMENT-PARAMETERS-HANDOFF.md -->
