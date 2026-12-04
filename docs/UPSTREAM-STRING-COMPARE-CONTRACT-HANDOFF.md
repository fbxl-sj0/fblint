# Configured Compare/equality semantic contribution

Owner: medium worker `01a11122-c112-7b00-9ebe-3a57f9e92562`.
Private root: `C:\fblint\build\string-compare-operators-work`.
Rule: `FBL-STR-038`, clang-tidy `readability-string-compare`.

This completes the private UDT implementation above the sealed native/CRT
packet `string-compare-work/STRING-COMPARE-READY01.json` (`DE16E3C4`).
The parent packet remains unchanged. Current source composition, acceptance,
installation and inventory credit belong to the dedicated integration task.

The compiler exports the actual selected Compare procedure, original receiver
and argument types/identities, and the real ordered global equality-overload
selection, including ambiguity, access, const compatibility and written passing
mode. Independent expression-to-binding edges and module counts cover the new
records. The query uses bounded read-only node snapshots; it does not create
executable AST clones, labels, temporary references or replacement calls.

The consumer requires an explicit library assertion for each exact canonical
receiver type:

```text
--compare-equality-equivalent-types CompareProbe.TextValue
compare-equality-equivalent-types="CompareProbe.TextValue"
```

The assertion means Compare returns zero exactly when the selected equality
operator is true, with equivalent visible API effects. Method spelling supplies
no such assertion. The consumer checks matching parameter types/modes, actual
binding ownership, persistent aggregate operands and pure operand evaluation.
Defaults, inherited const receivers, virtual prototypes, selected member
overloads and results returned by reference are covered. Unsafe temporaries,
changed conversion domains, introduced aggregate copies, ambiguous/unavailable
equality, explicit passing overrides, ordering and integer bitwise Not are quiet.

Advice preserves Boolean normalization, normalized inversion and the original
result type. Runtime canaries prove that equality returning integer 7 cannot
replace an Integer -1 result directly, and that raw integer Not is unsuitable.
No automatic rewrite is provided.

The producer is `CA47EC0095682B857D153B6448054832E21160F62AFF411BD57A21CFBDB3C86D`.
The consumer is `AA5F69D4C54D12EB4F3602FA16ED34AD80B3339117F45537B99D74E4C6060429`.
Receipts `COMPARE-CONTRACT-*01.json` record:

- 27 semantic analyses over win64, win32 and Linux, with 54 expected sites.
- Nine exact parent/new generated-C and diagnostic comparisons, including a
  conditional aggregate receiver that would expose label allocation by cloning.
- 4,624 win64 runtime comparisons and eight canaries across O0/O2.
- 21 refusal/publication controls, four unchanged parser-recovery diagnostics,
  and four retained native/CRT analyses preserving 37 exact sites.
- Clean strict lint of 13 BASIC files and three CLI/configuration checks.
- Reproducible parent compiler image after PE timestamp/checksum normalization,
  stable build inputs and unchanged retained runtime objects.
- Exact thin-patch preimage/application/postimage checks and registry replay.

Consumer delta: `compare-contract-adoption.patch`, three files, above DE16E3C4.
Compiler delta: `compare-contract-compiler-adoption.patch`, six files, above
the retained container-data-pointer producer and selected parser parent.
The compiler patch is an LF-normalized derivative of the build receipt's
original patch; both are pinned. The public context header is included by
semantic-expressions.bi. No AST or FB_CALL_ARG_LIST layout changes are required.

The current compiler requires reconciliation in semantic-expressions.bi,
semantic-expressions.bas and semantic-model.bas. Its application check is
recorded and was not treated as acceptance. Reconcile the six-file contribution
with the current interfaces, compose the three-file consumer change, regenerate
the registry, then qualify the combined pair under the integration task's build
handoff. This worker has not modified shared build inputs or installed tools.

The UDT reservation is released when `COMPARE-CONTRACT-READY01.json` verifies.
Private target implementation is complete; shared acceptance and inventory
credit remain pending. The global upstream-rule goal remains active.
