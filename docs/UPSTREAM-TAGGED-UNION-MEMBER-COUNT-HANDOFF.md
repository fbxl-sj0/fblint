# Tagged-union member-count handoff

Packet state: qualified private candidate, ready for dedicated integration.

Upstream rule: `clang-tidy bugprone-tagged-union-member-count`

FreeBASIC rule: `FBL-UDT-003`, explicit-only analyzer, category `udt`.

## Scope and policy

The rule recognizes a source UDT only when its direct scalar fields contain
exactly one compiler-proven enum type and exactly one compiler-proven union
type. Any number of ordinary fields may also exist. A second enum or union,
an array of either kind, a foreign/generated type, an unresolved alias or an
incomplete field list makes the structure quiet or causes an atomic analysis
refusal when required facts are incomplete.

The comparison uses distinct compiler constant values from the enum and direct
declared fields from the union. It does not count source spellings, infer a
runtime tag-to-member mapping or assume that ordinal values select fields.
By default it reports more payload alternatives than tag values. The
`--tagged-union-strict` option also reports more tag values than payload
alternatives.

The upstream counting-enumerator heuristic is preserved. It inspects only the
last declared enum element, matches configured prefixes and suffixes without
case sensitivity, and excludes the element only when its value equals the
distinct-value count minus one. Prefixes default to empty and suffixes default
to `count`. Explicit affixes are rejected when the heuristic is disabled.

FreeBASIC named nested enum and union declarations are supported and qualified.
C and C++ anonymous inline tag declarations have no separate FreeBASIC field
syntax to adapt. Typedef aliases, namespaces, macro-generated declarations and
included declarations retain canonical identities and physical report sites.
No automatic enum, layout or binary-format rewrite is offered.

No compiler change was required. Schema 27 already supplies canonical symbol
identities, finalized direct field order, enum declaration order and constant
values, type spellings, macro origins and verified source locations.

## Upstream reference

The pinned LLVM commit is
`d639a16cd99e19d4285bc22d4fce7626c124d5d0`.
`build/tagged-union-member-count-work/UPSTREAM-LLVM.json`, SHA-256
`9AD82A4DA8E48DDCD6B88284F8F21E43AB1A575EF2FE473E7A67C3336C87C397`,
records the official checker implementation, header, documentation, license and
all 12 focused upstream test files. The 16 copied files are nonempty and their
individual SHA-256 values are pinned in that manifest.

The adaptation retains the upstream structural matcher, distinct-value count,
last-element heuristic, case-insensitive affix lists, default mismatch direction
and strict reverse mismatch. System and `std` exclusions become the stronger
FreeBASIC requirement that the root, enum and union all have source origin.

## Qualified behavior

`build/tagged-union-member-count-work/TAGGED-UNION-QUALIFICATION01.json`,
SHA-256
`EC8D46F396047914B8D7ECC6E1EB7657923BC2D5CB1026C65528EB1A5E5785C4`,
records a focused PASS. The reproducible driver is
`qualify_tagged_union_member_count.ps1`, SHA-256
`E2A158EA34D0D1F98618ECF289C26F4F0C8EDCC84FA958E9F28A300C72D4DF73`.

The 11 focused cases establish:

- Win64 and Linux default analysis produce the same seven named findings.
- Strict mode adds only the proved more-tags-than-members structure.
- Disabling the count heuristic restores the final enumerator to the distinct
  tag count and removes only the count-sensitive finding.
- A mixed-case custom prefix matches the final auxiliary enumerator.
- Duplicate enum values count once; balanced structures stay quiet.
- Multiple enums, multiple unions, enum arrays and union arrays stay quiet.
- Ordinary extra fields do not hide a valid tagged-union structure.
- Namespaces, typedef aliases, nested declarations, macro invocation sites and
  included declaration sites are supported.
- Root and included physical suppressions are honored with
  `--honor-suppressions`.
- The rule and provider appear only in analyzer discovery and execution.
- Invalid affixes, contradictory heuristic configuration and a missing required
  semantic bundle refuse with status 2 and no partial findings.

The qualified multithreaded candidate is
`build/tagged-union-member-count-work/fb_linter_tagged_union_candidate.exe`,
SHA-256
`B4A6041EC218F8BFBF09E6F8B025ED447E7D8BA08347E4EE21ADFBFF17333458`.
It reports ruleset `2026.10.269`, built `2026-10-23 11:27:38`.

The private consumer is
`build/tagged-union-member-count-work/fb_linter_tagged_union_member_count.bi`,
SHA-256
`77E9AB4D637A221280BDEB4B57C1D1C9F1006E237BF9B81E52CA3AAC51EE8D63`.
The eight authored or modified FreeBASIC modules and fixtures pass the installed
strict no-semantic linter with zero errors, warnings and informational findings.
The copied private product main retains exactly the same two `FBL-SEC-004`
findings as its shared preimage, with line numbers shifted only by this packet.

## Adoption inputs

The adoption patch is
`build/tagged-union-member-count-work/tagged-union-member-count-linter.patch`,
SHA-256
`FD676CD378D0320901944B9974F65B38098FFD8BB6ABEE44093EB7064A49E213`.
`git apply --check` passes without changing shared source. The patch contains
only the new consumer, option wiring, explanations, analyzer and explicit rule
registration, dispatch and semantic-contract retention.

`TAGGED-UNION-ADOPTION01.json`, SHA-256
`21D00CCDE5322465836DAC4E1CA126E6EF760538B8674171A29E225E6340D808`,
pins the patch and exact shared bases:

- `fb_linter.bas`: `B028BADDBA5FACED8288139C63C27B3C770574D2F0D81CB2130D5FAA7E185382`
- `fb_linter_rule_catalog.bi`: `49B263F5CFDEC75775505BDAAE1CA39181E8D78631B21583DE8EBADC191CD5C9`
- `fb_linter_check_catalog.bi`: `AFBF7EAA0D3701655C4FE8FEA1137D2900ADD7CEDFF31F3AAE99F09F8B5D2D25`
- `fb_linter_check_dispatch.bi`: `59E21E603A469C09F5AFB5334737EFD5EDC3C66798502359E0EFB043471F6196`
- `fb_linter_semantic_contracts.bi`: `2CA799F0508E3DECF9F9C2C605D20AC37B1634C666834538D6D36F27D428888E`

The packet also observed integration-owned `fb_linter_semantic.bi` at
`96F4687FA452D260693828CF7E30C955B37DA414A64470A41D5EBF9539AA76FE`
and `fb_linter_engines.bi` at
`F9957DDF0C6B103DC98B6F503C89AAA3081B1EFE3D01B45DA1ABEE5CFBDF7910`.
Neither was modified. If counts or routing move, merge the bounded logical
additions rather than forcing the patch.

## Integration sequence

1. Confirm no newer `FBL-UDT-003` packet exists and verify the adoption base.
2. Apply the patch or merge its bounded additions while preserving combined
   counts, ruleset identity and peer changes.
3. Build the shared linter with the production multithreaded options.
4. Run `qualify_tagged_union_member_count.ps1` against the combined executable,
   or reproduce its focused cases with the pinned bundles and fixtures.
5. Run the integration task's combined qualification once, then update the
   official upstream inventory and release metadata.

The dedicated integration task owns shared-source application, combined build,
installation, official inventory credit and release qualification. This packet
does not claim any of those actions. No unrelated broad suite was run.

<!-- end of UPSTREAM-TAGGED-UNION-MEMBER-COUNT-HANDOFF.md -->
