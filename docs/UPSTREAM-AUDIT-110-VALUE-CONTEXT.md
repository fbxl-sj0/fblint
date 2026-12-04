# Value-context repair, batch 110

File: UPSTREAM-AUDIT-110-VALUE-CONTEXT.md

The qualified .109 image misses three necessary copy barriers in
`fixtures/test_value_context.bas`: lines 24, 26 and 41. A same-type `CInt`
around `Int` or `Fix` hides the rounding expression from the direct ByRef
argument check. Removing the rounding expression lets the callee modify
the original variable or the storage returned ByRef.

The native run retains 17 for `CInt(Int(StoredNumber))` and
`CInt(Fix(StoredNumber))`, but changes the variable to 99 for
`CInt(StoredNumber)`. A narrowing `CShort` actually produces a value and
must not be treated as a transparent cast. Calls returning a value and
calls returning a reference need separate treatment.

Ruff:RUF057 is reopened as partial. The audit returns from 810 to 811 open
entries until shared value-context infrastructure and its consumer are
qualified. The .109 qualification receipt remains historical evidence;
it is not sufficient for the newly discovered context. No FBC changes
or shared installation are part of this repair.

Evidence pins:

| Input | SHA256 |
| --- | --- |
| fixtures/test_value_context.bas | 17631F474FD8AD646DF93125B683E4C5A91C0A4D0C8694FAAC448E078DAE08B8 |
| value-context-110/native.tsv | 87CD90E9083F9112807F39FD30D6B9785900AD476FAB2FE7BD32632517EE4039 |
| value-context-110/baseline-109.csv | 59655FA413630E82B7E5FAB3CDE355164F4EA808AA80D4D335699FD02F9BF0D9 |
| value-context-110/runtime.exe | 24455C6749DE9BC442440C55D9903EE97FA19BC8BD1220BA5CB78E99134E3825 |
| fb_linter.candidate.exe (.109) | 0C721CBE6D1CE7D47BD45B022A587DBFFC247EB202D41F00B27E573D45163E42 |
| infrastructure-107/fbc.exe (model producer) | B32F02EE7579933B6FF7AD93EFA727EDBD8CC06944EA1DB444A82A3711360B8A |
| fbc.semantic.candidate.exe (runtime producer) | 83166DEAB34BAB87AE9538ADA337FAE61B1C652BED53ECD355675EF5C6D30160 |

Observed runtime output, exit 0:

```text
direct-int= 17
cast-int= 17
cast-fix= 17
cast-variable= 99
addition= 17
multiplication= 17
signed-cast=17
narrowing-cast= 17
reference-return= 17
 17            17            17            17
```

The unsafe .109 findings are 24:19, 26:19 and 41:19. The two useful findings
are 38:20 (narrowing conversion) and 40:19 (already-value call).

<!-- end of UPSTREAM-AUDIT-110-VALUE-CONTEXT.md -->
