# Selected member prerequisite review, 2026-10-15

The prerequisite described below is now implemented and qualified in the
private compiler and installed .237 reader. See
SELECTED-MEMBER-FACTS-HANDOFF.md for the exact contract and current receipts.
The union rule remains the easy worker's reservation; this common work does
not claim a consumer implementation or inventory closure.

The earlier storage-policy diagnosis overstates the missing compiler facts.
Do not add a second member-binding export to repair that diagnosis.

Both installed compiler 17C0FE and private compiler 6690C2 retain the reference
to `nested_value` at physical line 68, column 12 in the storage-policy fixture.
Its selected field belongs to `OuterOverlay`, a union. The final ordinary
`integer_value` reference is separately retained at column 25. The lowered
expression only retains the final field, so inspecting final AST nodes alone
misses the intermediate selection. `SELECTED-MEMBER-BASELINE01.json` records
the independently accepted comparison, without executing the fixture.

The compiler already retains query input roles. In the small probe,
`SizeOf(value.number)` has a selected `member-access` expression and
`size-query-input=expression`, with its original operand identity and
unevaluated input marker. `SizeOf(Overlay.number)` has a real field reference
binding and `size-query-input=type`, with operand zero. The result expressions
have compiler-owned source extents. These are semantic facts, not a license to
classify all bindings inside a query by textual containment. Nested queries
and type expressions must retain the role of each individual selection.
`SELECTED-MEMBER-QUERY-DETAILS01.json` records the accepted rows.

Macro-generated field references are retained as `MR symbol` records with a
unique `reference-<identity>` role and the actual invocation identity, even
when no physical B row can be emitted. For invocation rows, field 3 identifies
the definition and field 2 identifies the parent invocation. Confusing these
indices hides the real definition association. The selected field expression
also has macro provenance. `SELECTED-MEMBER-QUERY-BASELINE01.json` includes
both the builtin OffsetOf and an ordinary source macro.

Builtin OffsetOf can be distinguished from an ordinary source macro of the
same name using the selected definition's symbol identity and T origin.
The builtin definition is compiler-owned; after `#undef` and a source
redefinition the selected definition has a distinct symbol with source
origin. Both models pass the independent reader. A command-line attempt to
replace the builtin through `-d OFFSETOF=0` is rejected as a duplicate
definition. Do not exclude a source macro just because it is named OffsetOf.
`SELECTED-MEMBER-MACRO-ORIGIN01.json` records these three controls.

The upstream clang-tidy check matches a member expression whose object has
union type. It does not prove which field is active. Its source is
[ProTypeUnionAccessCheck.cpp](https://github.com/llvm/llvm-project/blob/main/clang-tools-extra/clang-tidy/cppcoreguidelines/ProTypeUnionAccessCheck.cpp).
The native equivalent must cover actual object member selections, including
intermediate selections and unevaluated expressions, while preserving the
distinction from type-member queries and builtin offset queries. Field owner
and object type must not be equated without checking anonymous/nested cases.

The mixed-role probe makes the remaining association precise. One macro
expansion contains `SizeOf(t.number)` and `(v).number`. Both selected field
references have the same symbol and invocation, with distinct reference IDs
294 and 353. The query result says `input=type`, while the second selection
has a member expression. No role is exported on those individual reference
IDs. Neither the invocation identity nor the field symbol alone distinguishes
their roles. `SELECTED-MEMBER-MIXED-ROLE01.json` records the accepted probe.
This is a narrower prerequisite than exporting member bindings again.

FBL-DESIGN-015 remains parked. This review does not qualify a union consumer,
prove complete per-occurrence role coverage, or close an inventory row.
The common prerequisite is an explicit association from each selected member
reference occurrence to its expression/type role. Preserve B and MR origins
and existing builtin identity rather than duplicating those facts. Coverage
must include intermediate selections, nested expression/type queries, direct
and anonymous members, With and pointer selections, nested macro expansions,
and source-redefined OffsetOf. A consumer must refuse incomplete coverage.
The common owner retains that prerequisite; the easy worker continues
FBL-DESIGN-014.

No product source, compiler executable or installed linter was changed by
this review. All owner-generated temporary models and generated C were
removed by bounded temporary-directory cleanup. The peer probe is preserved.

<!-- end of SELECTED-MEMBER-OWNER-REVIEW.md -->
