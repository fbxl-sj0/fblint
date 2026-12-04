# FBL-ORDER-001 current-pair qualification

Status: **upstream mapping accepted in shared source; candidate not installed**.

Clippy `arbitrary_source_item_ordering` is mapped to the existing opt-in
`FBL-ORDER-001`. Its declaration-order implementation and generated rule
catalogue entry were already present in shared source. This integration pass
requalified the current shared 774-input linter source manifest with the
2026.11.281 candidate (`A800DE6A0A98A9CE2B5C27EB36A10E02B166CA7A518B2FC2BCECF1D7CAA964C7`)
and current-source compiler (`37D44B994E27BC2B3E2189964157E1493A76883DEF9899A5F4EEB61D10963B4B`).
The source manifest had zero drift.

The rule accepts explicit groups of native module declarations and optional
alphabetical ordering within a group. It preserves physical source occurrences
and lexical ownership, excludes layout-sensitive type and enum contents, and
does not rewrite source or change default profiles.

All eight focused gates passed on the candidate/compiler pair: direct probes,
damaged-journal refusal, workflow and cache behavior, two-module atomic
refusal, target/dialect/encoding/include cases, configuration rejection,
adjacent-rule parity, and focused source lint. The source-lint gate covered 27
files with zero errors and two warnings. Those warnings are a 416-character
existing help line and the user-facing error path for invalid declaration-order
configuration.

The upstream inventory moved from 441 to 440 open rows: `deferred` changed from
182 to 181, `mapped` from 528 to 529, and `partial` remains 259. The inventory
refresh script now retains this source-qualified mapping. The installed default
remains ruleset 2026.10.280, SHA-256
`5C5C1AF1FCC4A7A0384142C8C25CA5ECC90EF335E806B81A2C49F0CF5F2400FA`.
This closes one upstream row only; it does not qualify or install the broader
2026.11.281 candidate, whose combined release gates remain blocked.

Evidence:

- `INTEGRATION-ORDER-001-QUALIFICATION-20261107.json` records the exact candidate,
  compiler, source manifest, READY packet, focused receipts, and inventory counts.
- `INTEGRATION-ORDER-001-EVIDENCE-20261107.zip` contains the current-pair build
  manifest, sealed packet, focused test scripts, and qualification receipts.
- `UPSTREAM-RULE-AUDIT.md` records the mapping decision and its limits.

<!-- end of INTEGRATION-ORDER-001-QUALIFICATION-20261107.md -->
